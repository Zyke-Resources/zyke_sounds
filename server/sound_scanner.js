const fs = require("fs");
const path = require("path");

const validExtensions = new Set([".mp3", ".ogg", ".wav"]);
const soundRoot = path.join(GetResourcePath(GetCurrentResourceName()), "nui", "sounds");
const sounds = [];
const soundDurations = {};

// The NUI cannot read a clip's length before it has played it, so the server measures each file once here
function getOggDurationMs(data) {
	let sampleRate = 0;
	let preSkip = 0;

	const vorbisAt = data.indexOf("\x01vorbis", 0, "latin1");
	const opusAt = data.indexOf("OpusHead", 0, "latin1");

	if (vorbisAt >= 0 && (opusAt < 0 || vorbisAt < opusAt)) {
		sampleRate = data.readUInt32LE(vorbisAt + 12);
	} else if (opusAt >= 0) {
		sampleRate = 48000;
		preSkip = data.readUInt16LE(opusAt + 10);
	}

	if (sampleRate <= 0) return 0;

	// The last page that ends a packet holds the stream's sample count
	for (let at = data.lastIndexOf("OggS", data.length - 27, "latin1"); at >= 0; at = data.lastIndexOf("OggS", at - 1, "latin1")) {
		const granule = Number(data.readBigInt64LE(at + 6));
		if (granule > 0) return Math.round(((granule - preSkip) * 1000) / sampleRate);
	}

	return 0;
}

function getWavDurationMs(data) {
	let byteRate = 0;

	for (let at = 12; at + 8 <= data.length; ) {
		const chunkId = data.toString("latin1", at, at + 4);
		const chunkSize = data.readUInt32LE(at + 4);

		if (chunkId === "fmt ") byteRate = data.readUInt32LE(at + 16);
		if (chunkId === "data") {
			if (byteRate <= 0) return 0;

			return Math.round((Math.min(chunkSize, data.length - at - 8) * 1000) / byteRate);
		}

		at += 8 + chunkSize + (chunkSize % 2);
	}

	return 0;
}

const mp3Bitrates = [
	[0, 32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320],
	[0, 8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160],
];
const mp3SampleRates = [44100, 48000, 32000];

// Layer III frame header: sample rate, samples and bytes of the frame, or null when none starts here
function readMp3Frame(data, at) {
	if (at + 4 > data.length || data[at] !== 0xff || (data[at + 1] & 0xe6) !== 0xe2) return null;

	const version = (data[at + 1] >> 3) & 3;
	const bitrateIndex = data[at + 2] >> 4;
	const rateIndex = (data[at + 2] >> 2) & 3;
	if (version === 1 || bitrateIndex === 0 || bitrateIndex === 15 || rateIndex === 3) return null;

	const isMpeg1 = version === 3;
	const sampleRate = mp3SampleRates[rateIndex] / (isMpeg1 ? 1 : version === 2 ? 2 : 4);
	const samples = isMpeg1 ? 1152 : 576;
	const bitrate = mp3Bitrates[isMpeg1 ? 0 : 1][bitrateIndex] * 1000;
	const padding = (data[at + 2] >> 1) & 1;

	return { sampleRate, samples, isMpeg1, mono: data[at + 3] >> 6 === 3, size: Math.floor((samples / 8) * bitrate / sampleRate) + padding };
}

function getMp3DurationMs(data) {
	let at = 0;

	if (data.toString("latin1", 0, 3) === "ID3") {
		at = 10 + (((data[6] & 0x7f) << 21) | ((data[7] & 0x7f) << 14) | ((data[8] & 0x7f) << 7) | (data[9] & 0x7f));
	}

	while (at < data.length && !readMp3Frame(data, at)) at++;

	const first = readMp3Frame(data, at);
	if (!first) return 0;

	// A Xing or Info header in the first frame gives the frame count, and a LAME tag after it the encoder's silence
	const xingAt = at + 4 + (first.isMpeg1 ? (first.mono ? 17 : 32) : first.mono ? 9 : 17);
	const xingTag = data.toString("latin1", xingAt, xingAt + 4);
	const xingFlags = data[xingAt + 7];
	if ((xingTag === "Xing" || xingTag === "Info") && xingFlags & 1) {
		let samples = data.readUInt32BE(xingAt + 8) * first.samples;
		const lameAt = xingAt + 8 + [1, 2, 4, 8].reduce((size, flag, i) => size + (xingFlags & flag ? [4, 4, 100, 4][i] : 0), 0);

		if (lameAt + 24 <= data.length && /^(LAME|Lavc|Lavf)/.test(data.toString("latin1", lameAt, lameAt + 4))) {
			samples -= (data[lameAt + 21] << 4) + (data[lameAt + 22] >> 4) + (((data[lameAt + 22] & 0x0f) << 8) | data[lameAt + 23]);
		}

		return Math.round((samples * 1000) / first.sampleRate);
	}

	let samples = 0;
	for (let frame = first; frame && frame.size > 0; frame = readMp3Frame(data, at)) {
		samples += frame.samples;
		at += frame.size;
	}

	return Math.round((samples * 1000) / first.sampleRate);
}

const durationReaders = { ".ogg": getOggDurationMs, ".wav": getWavDurationMs, ".mp3": getMp3DurationMs };

function getFileDurationMs(fullPath, extension) {
	try {
		return durationReaders[extension](fs.readFileSync(fullPath));
	} catch (err) {
		return 0;
	}
}

function scanDirectory(directory) {
	let entries = [];

	try {
		entries = fs.readdirSync(directory, { withFileTypes: true });
	} catch (err) {
		console.log(`^1[ERROR] Zyke Sounds could not scan ${directory}: ${err.message}^7`);

		return;
	}

	for (const entry of entries) {
		const fullPath = path.join(directory, entry.name);
		let isDirectory = entry.isDirectory();
		let isFile = entry.isFile();

		if (entry.isSymbolicLink()) {
			try {
				const stat = fs.statSync(fullPath);
				isDirectory = stat.isDirectory();
				isFile = stat.isFile();
			} catch (err) {
				continue;
			}
		}

		if (isDirectory) {
			scanDirectory(fullPath);
			continue;
		}

		if (!isFile) continue;

		const extension = path.extname(entry.name).toLowerCase();
		if (!validExtensions.has(extension)) continue;

		const soundName = path.relative(soundRoot, fullPath).split(path.sep).join("/");
		const durationMs = getFileDurationMs(fullPath, extension);

		sounds.push(soundName);
		if (durationMs > 0) soundDurations[soundName] = durationMs;
	}
}

scanDirectory(soundRoot);
sounds.sort((a, b) => a.localeCompare(b));

exports("GetDiscoveredSounds", () => sounds);
exports("GetDiscoveredSoundDurations", () => soundDurations);
