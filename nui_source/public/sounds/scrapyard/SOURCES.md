# Scrapyard sounds: sources

Every clip is cut from a recording on Freesound, released under CC0 1.0 (no attribution needed) or Creative
Commons Attribution (CC BY 3.0 or 4.0, credit required: author, title, link and licence, as below). Each licence
was checked on the sound's own page on 2026-12-03. The clips were cut from the sounds' HQ previews, mixed to mono
at 44.1 kHz and encoded as Vorbis (quality 3). `tools/sounds/build_sounds.py` rebuilds every file from
`tools/sounds/sources.json`, which holds each cut's start, end and playback rate.

Edits: "rate" plays the cut slower (pitch and tempo together) for a bigger object than the one recorded. Loops
repeat without a click: `pack_idle` holds 20 whole firing cycles of the engine (found by the autocorrelation of
its 0.6 to 2 kHz envelope); the others, which have no steady cycle, cross-fade their end into their start (equal
power).

Loudness: integrated loudness (EBU R128, loops over three passes), true peak at most -1.5 dBTP (loops -3).
Heavy machine sounds sit at -14 to -18 LUFS, mid-size impacts at -19 to -21, hand-tool and small sounds at -21
to -24. Transients that would pass the peak ceiling first have up to 6 dB of their tips limited (10 dB for
`glass_burst`); a few still sit below their group's level and the table shows it. `clamp_off` and `weigh_beep`
are levelled by their peak.

| Clip | Length | Level | What it is | Source | Author | Licence | Edit |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `pack_start` | 5.52 s | -17.1 LUFS | The baler's diesel power pack cranking, catching and settling to idle | [FORD LTL 9000_engine start and idle.wav](https://freesound.org/s/435656/) | YellowJacketStudios | CC0 1.0 | 0.08-5.60 s |
| `pack_idle` | 4.05 s, loop | -20.0 LUFS | The power pack idling, a whole number of firing cycles | [FORD LTL 9000_engine start and idle.wav](https://freesound.org/s/435656/) | YellowJacketStudios | CC0 1.0 | 8.00-16.00 s |
| `hydraulic_whine` | 4.00 s, loop | -20.0 LUFS | A baler's hydraulic pump under load: a 300/600 Hz whine over the motor | [Hydraulic Press Cardboard Compressor (Bailer) - Industrial Machinery](https://freesound.org/s/831889/) | JotrainG | CC BY 4.0 | 18.00-24.00 s |
| `lid_crunch` | 2.94 s | -15.1 LUFS | The lid meeting the roof: heavy thumps of a car body crushed by a machine | [S37-25 Car body crushed by machine; leaks and moans.wav](https://freesound.org/s/675480/) | craigsmith | CC0 1.0 | 1.95-4.60 s at 0.9 speed |
| `lid_crush` | 6.00 s, loop | -17.0 LUFS | The shell crushing under the lid as it travels, sheet metal folding and creaking | [S37-25 Car body crushed by machine; leaks and moans.wav](https://freesound.org/s/675480/) | craigsmith | CC0 1.0 | 5.20-12.40 s at 0.9 speed |
| `glass_burst` | 1.48 s | -24.3 LUFS | Car glass bursting, then the pieces falling and trickling | [Car Headlight Smashing Inside Garage](https://freesound.org/s/877216/) | tonu.muzic | CC0 1.0 | 10.12-11.60 s |
| `side_groan` | 6.00 s, loop | -18.0 LUFS | Steel groaning and creaking as the side wall squeezes | [S35-22 Steel girders wrench and tear; creaking metal.wav](https://freesound.org/s/675486/) | craigsmith | CC0 1.0 | 2.20-9.80 s at 0.85 speed |
| `bale_drop` | 3.25 s | -17.9 LUFS | A heavy steel lump dropping onto steel, slowed for a bale | [Loud Bang Crashing Metal Chunk Dropped in Metal Dumpster](https://freesound.org/s/859154/) | qubodup | CC0 1.0 | 0.00-2.60 s at 0.8 speed |
| `gate_clang` | 3.30 s | -19.7 LUFS | A big steel gate swinging shut against its post, ringing out | [big-gate-close.wav](https://freesound.org/s/339369/) | newagesoup | CC BY 4.0 | 0.10-3.40 s |
| `latch_bar` | 1.53 s | -19.1 LUFS | A steel latch bar dropping into its keeper | [metal-gate-lock.wav](https://freesound.org/s/339367/) | newagesoup | CC BY 4.0 | 9.02-10.40 s at 0.9 speed |
| `relief_hiss` | 2.60 s | -21.0 LUFS | A relief valve blowing off: pressure hissing out and dying away | [20061111AirCompressorRelease.wav](https://freesound.org/s/25709/) | daveincamas | CC BY 4.0 | 0.60-3.20 s |
| `fuel_hiss` | 1.05 s | -22.0 LUFS | Fuel misting from the seams under pressure, a short hiss | [Gas Leak](https://freesound.org/s/274752/) | kwahmah_02 | CC BY 3.0 | 1.00-2.05 s |
| `elec_crackle` | 1.50 s | -20.0 LUFS | Electric sparks crackling and spitting | [Electric Sparks, Railway, A.wav](https://freesound.org/s/412313/) | InspectorJ | CC BY 4.0 | 4.95-6.45 s |
| `short_bang` | 2.35 s | -15.8 LUFS | A short circuit: a hard electrical bang and its tail | [Short circuit, A](https://freesound.org/s/576590/) | Moulaythami | CC BY 4.0 | 0.95-3.30 s |
| `fire_loop` | 8.00 s, loop | -18.1 LUFS | A car on fire: a low roar with crackles | [Fire Auto - car on fire](https://freesound.org/s/563765/) | florianreichelt | CC0 1.0 | 1.00-10.00 s |
| `impact_gun` | 1.42 s | -17.0 LUFS | An air impact gun hammering a wheel nut loose, three bursts | [Air Impact Wrench](https://freesound.org/s/349398/) | sevenbsb | CC0 1.0 | 4.36-5.78 s |
| `wheel_drop` | 1.40 s | -22.2 LUFS | A wheel dropped, bouncing on its tyre and settling | [file0545 bouncing tire.mp3](https://freesound.org/s/85298/) | smokeyvw | CC BY 4.0 | 1.95-3.35 s |
| `punch_strike_1` | 0.72 s | -20.7 LUFS | A hammer striking a steel punch (first strike) | [hammer_on_metal_plate_02.wav](https://freesound.org/s/273975/) | magedu | CC BY 4.0 | 8.93-9.65 s |
| `punch_strike_2` | 0.72 s | -20.7 LUFS | A hammer striking a steel punch (second strike, a different blow) | [hammer_on_metal_plate_02.wav](https://freesound.org/s/273975/) | magedu | CC BY 4.0 | 15.71-16.43 s |
| `punch_pierce` | 0.48 s | -18.0 LUFS | The punch going through a hollow steel tank: a dull hollow thunk | [Metal Canister Impact Hard](https://freesound.org/s/650573/) | h2p34 | CC0 1.0 | 0.38-0.86 s |
| `funnel_stream` | 2.00 s, loop | -23.0 LUFS | Liquid running into a metal vessel, slowed for a heavier stream | [Pour Water in Metal Pot](https://freesound.org/s/634134/) | Erbsland-Music | CC0 1.0 | 0.60-2.85 s at 0.9 speed |
| `plug_ratchet` | 0.64 s | -23.6 LUFS | A socket ratchet clicking round | [Tools Ratchet.wav](https://freesound.org/s/181634/) | CapsLok | CC0 1.0 | 0.12-0.70 s at 0.9 speed |
| `clamp_off` | 0.53 s | peak -6 dB | A battery clamp twisted off its post: a short dull metal scrape | [metal scrape solid small short](https://freesound.org/s/770810/) | jerry.berumen | CC BY 4.0 | 3.50-3.90 s at 0.75 speed |
| `bonnet_creak` | 2.94 s | -21.3 LUFS | An old car's panel creaking open on dry hinges, slowed for a bonnet | [Squeaky Car Door](https://freesound.org/s/262325/) | coltures | CC0 1.0 | 10.95-13.45 s at 0.85 speed |
| `hose_pop` | 0.73 s | -27.7 LUFS | A rubber suction letting go: a wet pop | [Plunger Pop](https://freesound.org/s/342815/) | ralph.whitehead | CC0 1.0 | 35.57-36.30 s |
| `radiator_tear` | 1.44 s | -21.0 LUFS | Thin aluminium tearing on metal, slowed | [aluminum tearing on metal take one.wav](https://freesound.org/s/463857/) | 17nflores2 | CC0 1.0 | 1.50-2.65 s at 0.8 speed |
| `loom_tear` | 1.70 s | -21.8 LUFS | A plastic clip snapping, then a cable loom dragged out rattling | [Break_Zip_Tie](https://freesound.org/s/789951/); [Vacuum Chord Being Pulled Out 03 - Rattle](https://freesound.org/s/184311/) | Mediasaur, swiftoid | CC0 1.0 | 0.00-0.08 s; 0.45-2.10 s, -2 dB |
| `hoist_chain` | 2.00 s, loop | -22.0 LUFS | A hand chain running through a ratchet chain pulley | [chain being pulled on ratchet pulley](https://freesound.org/s/832096/) | pnwheeler | CC0 1.0 | 3.40-9.80 s |
| `engine_thud` | 1.03 s | -15.4 LUFS | An engine block landing on a wooden pallet: a deep thud under the wood's knock | [wood_pallet_impacts.flac](https://freesound.org/s/590130/); [Heavy Metal Thud on Ground](https://freesound.org/s/640204/) | Troutpack, 7of9Designs | CC BY 4.0, CC0 1.0 | 4.93-5.70 s at 0.75 speed; 0.08-0.70 s at 0.85 speed, -4 dB |
| `cutter_stroke` | 1.00 s | -21.0 LUFS | One stroke of a chain pipe cutter: a heavy ratchet over steel biting steel | [Tools Ratchet.wav](https://freesound.org/s/181634/); [Pipe Cutter - Stereo](https://freesound.org/s/562110/) | CapsLok, angelkunev | CC0 1.0 | 1.20-1.72 s at 0.7 speed; 2.50-3.30 s at 0.8 speed, -9 dB |
| `bead_break` | 1.20 s | -16.1 LUFS | A tyre bead breaking free of its rim: a creak then a deep pop | [Tire Machine Removing Tire From Wheel](https://freesound.org/s/863984/) | j_soundeffects | CC BY 4.0 | 91.70-92.90 s |
| `weigh_beep` | 0.55 s | peak -6 dB | A display's piezo beep as the weight settles, pitched down | [stopwatch beep.wav](https://freesound.org/s/668985/) | vestibule-door | CC0 1.0 | 0.27-0.60 s at 0.6 speed |
| `ticket_print` | 2.72 s | -24.0 LUFS | A thermal ticket printer feeding | [Thermal printer](https://freesound.org/s/741673/) | alexdarek | CC BY 4.0 | 0.18-2.90 s |
| `fork_pick` | 1.05 s | -18.1 LUFS | Forklift forks taking a steel load: a heavy clunk of steel on steel | [Machine_Electric_Stacker_Forks_Raising_Sequence_Stereo](https://freesound.org/s/877385/) | Nox_Sound | CC0 1.0 | 3.15-4.20 s |
| `fork_set` | 0.96 s | -16.0 LUFS | A heavy steel load set down on the ground: a dull deep thud | [Heavy Metal Thud on Ground](https://freesound.org/s/640204/); [CLANGING AND DROPPING METAL IN THE DIRT.wav](https://freesound.org/s/376665/) | 7of9Designs, Alex_hears_things | CC0 1.0 | 0.08-0.74 s at 0.85 speed; 10.00-10.90 s, -8 dB |
| `cart_gravel` | 4.00 s, loop | -23.0 LUFS | A cart's wheels rolling over gravel | [wagon cart on gravel](https://freesound.org/s/486410/) | Martineerok | CC BY 4.0 | 2.50-8.00 s |
| `battery_bin` | 1.15 s | -22.3 LUFS | A heavy block set down into a plastic bin | [OBJHsehld_Dropping stuff into the trash bin](https://freesound.org/s/823222/) | dhi67540 | CC BY 4.0 | 6.45-7.60 s |
| `part_cage` | 1.02 s | -20.1 LUFS | A metal part thrown onto scrap, the mesh cage rattling under it | [Dropped Scrap Metal](https://freesound.org/s/847481/); [metal_cage_rattle](https://freesound.org/s/768294/) | gettinsomegamesounds, Chuksums | CC0 1.0 | 1.18-2.20 s; 2.20-2.95 s, -7 dB |
