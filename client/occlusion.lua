-- How muffled a sound is and where the listener hears it from: straight through the open, around a corner or over a
-- low wall, or room to room through an MLO's doorways and windows

---@class SoundOcclusion
---@field amount number @ 0.0 clear to 1.0 as muffled as a wall
---@field via? vector3 @ Where the sound reaches the listener from, nil when straight from the source
---@field length? number @ Metres the sound travels to get there, nil when straight from the source
---@field deep boolean @ Measured past the straight line, which costs up to a dozen rays
---@field open boolean @ Both ends outside or in the same room, so the straight line alone can clear it
---@field places string @ Both ends' interiors and rooms
---@field at integer
---@field lineAt integer @ When the straight line was last checked
---@field listenerPos vector3
---@field sourcePos vector3

---@class SoundPlaces
---@field listenerInterior integer @ 0 outside, limbo included
---@field listenerRoom? integer @ Nil when unknown
---@field soundInterior integer
---@field soundRoom? integer
---@field key string

---@class SoundRaySource
---@field entity? integer @ Entity the sound plays on
---@field root? integer @ Entity at the top of its attachments
---@field ignored? table<integer, true> @ Entities the sound passes through

local occlusionSettings = (Config.Settings.spatialAudio or {}).occlusion or {}
local cornerAmount = tonumber(occlusionSettings.corner) or 0.6
local usePortals = occlusionSettings.portals ~= false

-- One ray plus one per entity passed through
local maxRaySteps = 4
-- Map; skips glass, see-through and no-collision
local rayFlags = 1
local rayOptions = 7

-- Metres around the source
local spreadRadius = 1.2
-- Metres to the side, at either end
local cornerOffset = 2.5

-- Metres of route cost for a way out with no line to the other end
local blockedExitCost = 10.0

-- How long and how far either end may move before a result is measured again
local recheckMs = 250
-- Metres
local recheckMove = 0.5

-- The same for results that needed the search past the straight line
local deepRecheckMs = 750
-- Metres
local deepRecheckMove = 1.0

-- In the open only a move changes them, unlike a door on a route
local openDeepRecheckMs = 2000

-- Searches past the straight line, shared by all sounds
local deepBudget = 2
local budgetMs = 100
local budgetStartedAt, budgetUsed = 0, 0

local up = vector3(0.0, 0.0, 1.0)

-- Clear of the ground the sound stands on
local sourceLift = vector3(0.0, 0.0, 0.3)

---@param entity integer
---@return integer
local function getAttachRoot(entity)
    local root = entity

    for _ = 1, 4 do
        local parent = GetEntityAttachedTo(root)
        if (parent == 0) then break end

        root = parent
    end

    return root
end

-- The entity carrying the sound and everything attached with it, such as a tow truck's bed and the car on it
---@param hitEntity integer
---@param source SoundRaySource
---@return boolean
local function isPassedThrough(hitEntity, source)
    if (hitEntity == 0 or not DoesEntityExist(hitEntity)) then return false end
    if (hitEntity == source.entity) then return true end
    if (source.ignored and source.ignored[hitEntity]) then return true end

    return source.root ~= nil and getAttachRoot(hitEntity) == source.root
end

-- A ray skips one entity, so each one passed through starts the next ray just past its hit
---@param from vector3
---@param to vector3
---@param source SoundRaySource
---@return boolean blocked
local function isPathBlocked(from, to, source)
    if (#(to - from) < 0.05) then return false end

    local direction = norm(to - from)
    local skip = source.entity or 0

    for _ = 1, maxRaySteps do
        local _, hit, hitPos, _, hitEntity = GetShapeTestResult(StartExpensiveSynchronousShapeTestLosProbe(from.x, from.y, from.z, to.x, to.y, to.z, rayFlags, skip, rayOptions))
        if (hit ~= 1) then return false end
        if (not isPassedThrough(hitEntity, source)) then return true end

        skip = hitEntity
        from = hitPos + direction * 0.01
    end

    return false
end

---@param a vector3
---@param b vector3
---@return vector3 side @ Level and square to the line between them
local function getSide(a, b)
    local line = b - a
    local side = vector3(-line.y, line.x, 0.0)
    if (#side < 0.01) then return vector3(1.0, 0.0, 0.0) end

    return norm(side)
end

-- The straight line first, then points around the source for a sound partly behind an edge, then the corners at
-- either end for a sound behind a wall it can come round
---@param listenerPos vector3
---@param sourcePos vector3
---@param source SoundRaySource
---@return number amount
---@return vector3? via
---@return number? length
---@return boolean deep @ The straight line was blocked, so the search ran
local function measureOpen(listenerPos, sourcePos, source)
    if (not isPathBlocked(listenerPos, sourcePos, source)) then return 0.0, nil, nil, false end

    local side = getSide(listenerPos, sourcePos)
    local clear = 0

    for _, offset in ipairs({up * spreadRadius, side * spreadRadius, side * -spreadRadius}) do
        if (not isPathBlocked(listenerPos, sourcePos + offset, source)) then clear += 1 end
    end

    if (clear > 0) then return 1.0 - clear * 0.25, nil, nil, true end

    for _, corner in ipairs({listenerPos + side * cornerOffset, listenerPos - side * cornerOffset, sourcePos + side * cornerOffset, sourcePos - side * cornerOffset}) do
        if (not isPathBlocked(listenerPos, corner, source) and not isPathBlocked(corner, sourcePos, source)) then
            return cornerAmount, corner, #(corner - listenerPos) + #(sourcePos - corner), true
        end
    end

    return 1.0, nil, nil, true
end

-- Each side inside a building finds its way out to limbo, and the open part between the two exits is measured like
-- any outdoor sound. A way out that faces away from the other end costs more, so a door in sight wins over a window
-- round the back
---@param listener {pos: vector3, interior: integer, room: integer}
---@param sound {pos: vector3, interior: integer, room: integer}
---@param source SoundRaySource
---@return number amount
---@return vector3? via
---@return number? length
local function measureThroughExits(listener, sound, source)
    local amount, length = 0.0, 0.0
    local listenerExit, soundExit = listener.pos, sound.pos
    local via

    ---@param target vector3
    ---@return fun(portal: SoundPortal): number
    local function getExitCost(target)
        return function(portal)
            local side = GetPortalSidePoint(portal, 0)

            return #(target - side) + (isPathBlocked(side, target, source) and blockedExitCost or 0.0)
        end
    end

    if (listener.interior ~= 0) then
        local route = FindSoundRoute(listener.interior, listener.room, listener.pos, 0, sound.pos, getExitCost(sound.pos))
        if (not route) then return 1.0 end

        local exit = route.portals[#route.portals]

        listenerExit = GetPortalSidePoint(exit, 0)
        via = route.portals[1].center
        amount += route.amount
        length += route.length + #(listenerExit - exit.center)
    end

    if (sound.interior ~= 0) then
        local route = FindSoundRoute(sound.interior, sound.room, sound.pos, 0, listenerExit, getExitCost(listenerExit))
        if (not route) then return 1.0 end

        local exit = route.portals[#route.portals]

        soundExit = GetPortalSidePoint(exit, 0)
        via = via or soundExit
        amount += route.amount
        length += route.length + #(soundExit - exit.center)
    end

    local openAmount, corner, openLength = measureOpen(listenerExit, soundExit, source)

    if (listener.interior == 0 and corner) then via = corner end

    return math.min(1.0, amount + openAmount), via, length + (openLength or #(soundExit - listenerExit))
end

-- Limbo is the outside around a building, so it counts as outside, and a room means nothing outside. Next to a
-- building the game flips between the two, which would otherwise measure every sound again
---@param soundData SoundDataWithLocation | SoundDataWithEntity
---@param entity? integer
---@param ped integer
---@return SoundPlaces
local function getPlaces(soundData, entity, ped)
    local listenerInterior, listenerRoom = GetListenerPlace(ped)
    local soundInterior, soundRoom = GetSoundPlace(soundData, entity)

    if (listenerInterior == 0 or listenerRoom == 0) then listenerInterior, listenerRoom = 0, nil end
    if (soundInterior == 0 or soundRoom == 0) then soundInterior, soundRoom = 0, nil end

    return {
        listenerInterior = listenerInterior,
        listenerRoom = listenerRoom,
        soundInterior = soundInterior,
        soundRoom = soundRoom,
        key = ("%d:%d:%d:%d"):format(listenerInterior, listenerRoom or -1, soundInterior, soundRoom or -1),
    }
end

---@param places SoundPlaces
---@param listenerPos vector3
---@param sourcePos vector3
---@param source SoundRaySource
---@return number amount
---@return vector3? via
---@return number? length
---@return boolean deep
---@return boolean open
local function measure(places, listenerPos, sourcePos, source)
    local listenerInterior, listenerRoom = places.listenerInterior, places.listenerRoom
    local soundInterior, soundRoom = places.soundInterior, places.soundRoom

    if (listenerInterior == soundInterior and (listenerInterior == 0 or listenerRoom == soundRoom)) then
        local amount, via, length, deep = measureOpen(listenerPos, sourcePos, source)

        return amount, via, length, deep, true
    end

    -- Without portals, or with a room the game can't place, another building is a wall and the same one is open
    if (not usePortals or (listenerInterior ~= 0 and not listenerRoom) or (soundInterior ~= 0 and not soundRoom)) then
        if (listenerInterior ~= soundInterior) then return 1.0, nil, nil, false, false end

        local amount, via, length, deep = measureOpen(listenerPos, sourcePos, source)

        return amount, via, length, deep, true
    end

    listenerRoom, soundRoom = listenerRoom or 0, soundRoom or 0

    if (listenerInterior == soundInterior) then
        local route = FindSoundRoute(listenerInterior, listenerRoom, listenerPos, soundRoom, sourcePos)
        if (not route) then return 1.0, nil, nil, true, false end

        return route.amount, route.portals[1].center, route.length + #(sourcePos - route.portals[#route.portals].center), true, false
    end

    local amount, via, length = measureThroughExits(
        {pos = listenerPos, interior = listenerInterior, room = listenerRoom},
        {pos = sourcePos, interior = soundInterior, room = soundRoom},
        source
    )

    return amount, via, length, true, false
end

---@param now integer
---@return boolean
local function hasDeepBudget(now)
    if (now - budgetStartedAt >= budgetMs) then budgetStartedAt, budgetUsed = now, 0 end

    return budgetUsed < deepBudget
end

-- Measured again once an end moves or the result gets old. A search past the straight line runs less often and
-- within a budget shared by all sounds; until it runs again, the straight line alone is checked, so a sound that
-- comes into view clears at once. A change of room on either end always measures again
---@param soundData SoundDataWithLocation | SoundDataWithEntity
---@param listenerPos vector3 @ Camera position
---@param sourcePos vector3
---@param entity? integer @ Entity the sound plays on
---@param ped integer
---@param ignored? table<integer, true> @ Entities the sound passes through
---@return SoundOcclusion
function GetSoundOcclusion(soundData, listenerPos, sourcePos, entity, ped, ignored)
    local now = GetGameTimer()
    local places = getPlaces(soundData, entity, ped)
    local cached = soundData.occlusion
    local target = sourcePos + sourceLift

    ---@type SoundRaySource
    local source = {entity = entity, root = entity and getAttachRoot(entity), ignored = ignored}

    if (cached and cached.places == places.key) then
        local age = now - cached.at
        local moved = math.max(#(cached.listenerPos - listenerPos), #(cached.sourcePos - sourcePos))

        if (not cached.deep and age < recheckMs and moved < recheckMove) then return cached end

        local deepMs = cached.open and openDeepRecheckMs or deepRecheckMs

        if (cached.deep and ((age < deepMs and moved < deepRecheckMove) or not hasDeepBudget(now))) then
            if (not cached.open or now - cached.lineAt < recheckMs) then return cached end

            cached.lineAt = now
            if (isPathBlocked(listenerPos, target, source)) then return cached end
        end
    end

    local amount, via, length, deep, open = measure(places, listenerPos, target, source)

    if (deep) then budgetUsed += 1 end

    ---@type SoundOcclusion
    local occlusion = {
        amount = amount,
        via = via,
        length = length,
        deep = deep,
        open = open,
        places = places.key,
        at = now,
        lineAt = now,
        listenerPos = listenerPos,
        sourcePos = sourcePos,
    }

    soundData.occlusion = occlusion

    return occlusion
end