-- Routes sound between an MLO's rooms through its portals. Portals are part of every MLO, as the game draws its rooms
-- through them, so this also works in custom MLOs that ship no audio occlusion data

---@class SoundPortal
---@field from integer @ Room index on one side
---@field to integer @ Room index on the other side
---@field center vector3
---@field normal vector3 @ Points from the from room to the to room
---@field shut? boolean @ A shut door or window fills it, nil until checked
---@field checkedAt? integer

---@class SoundInterior
---@field portals SoundPortal[]
---@field byRoom table<integer, SoundPortal[]>

---@class SoundRoute
---@field portals SoundPortal[] @ In the order the route passes them
---@field length number @ Metres from the start to the last portal
---@field amount number @ 0.0 clear to 1.0 as muffled as a wall

local occlusionSettings = (Config.Settings.spatialAudio or {}).occlusion or {}
local openPortalAmount = tonumber(occlusionSettings.openPortal) or 0.2
local shutPortalAmount = tonumber(occlusionSettings.shutPortal) or 0.7

-- Metres of route cost per portal
local openPortalCost = 2.0
local shutPortalCost = 15.0

-- Mirror portals lead nowhere
local mirrorPortalFlag = 4

-- Metres either side of the portal centre
local shutCheckReach = 0.6
-- Map and objects; options 4 skip only no-collision, so glass counts
local shutCheckFlags = 17
local shutCheckOptions = 4
local shutCheckMs = 500

-- While unknown, as the interior may not be loaded yet
local placeRecheckMs = 1000

local roomProbeModel = `prop_golf_ball`
local roomProbe

---@type table<integer, SoundInterior>
local interiors = {}

---@param a vector3
---@param b vector3
---@return vector3
local function cross(a, b)
    return vector3(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x)
end

---@param position vector3 @ Interior space
---@param origin vector3
---@param rotation vector4 @ Quaternion
---@return vector3
local function toWorld(position, origin, rotation)
    local axis = rotation.xyz
    local twice = cross(axis, position) * 2.0

    return origin + position + twice * rotation.w + cross(axis, twice)
end

-- Built once per interior, as its portals never move. Nil while it has none to read, such as before it loads
---@param interiorId integer
---@return SoundInterior?
local function getInterior(interiorId)
    local cached = interiors[interiorId]
    if (cached) then return cached end

    local count = GetInteriorPortalCount(interiorId)
    if (count <= 0) then return nil end

    local origin = vector3(GetInteriorPosition(interiorId))
    local rotation = vector4(GetInteriorRotation(interiorId))
    local interior = {portals = {}, byRoom = {}}

    for i = 0, count - 1 do
        local from, to = GetInteriorPortalRoomFrom(interiorId, i), GetInteriorPortalRoomTo(interiorId, i)

        if (from ~= to and GetInteriorPortalFlag(interiorId, i) & mirrorPortalFlag == 0) then
            local corners = {}

            for corner = 0, 3 do
                corners[corner + 1] = toWorld(vector3(GetInteriorPortalCornerPosition(interiorId, i, corner)), origin, rotation)
            end

            local center = (corners[1] + corners[2] + corners[3] + corners[4]) / 4
            ---@cast center vector3

            ---@type SoundPortal
            local portal = {
                from = from,
                to = to,
                center = center,
                normal = norm(cross(corners[2] - corners[1], corners[3] - corners[2])),
            }

            interior.portals[#interior.portals + 1] = portal

            for _, room in ipairs({from, to}) do
                interior.byRoom[room] = interior.byRoom[room] or {}
                interior.byRoom[room][#interior.byRoom[room] + 1] = portal
            end
        end
    end

    interiors[interiorId] = interior

    return interior
end

-- A check older than shutCheckMs is not trusted, so a door seen shut once is looked at again when a route wants it
---@param portal SoundPortal
---@param now integer
---@return boolean? shut @ Nil when not checked lately
local function getKnownShut(portal, now)
    if (not portal.checkedAt or now - portal.checkedAt >= shutCheckMs) then return nil end

    return portal.shut
end

---@param portal SoundPortal
---@param now integer
---@return boolean shut
local function isPortalShut(portal, now)
    local known = getKnownShut(portal, now)
    if (known ~= nil) then return known end

    local from, to = portal.center - portal.normal * shutCheckReach, portal.center + portal.normal * shutCheckReach
    local _, hit = GetShapeTestResult(StartExpensiveSynchronousShapeTestLosProbe(from.x, from.y, from.z, to.x, to.y, to.z, shutCheckFlags, 0, shutCheckOptions))

    portal.shut, portal.checkedAt = hit == 1, now

    return portal.shut
end

---@param portal SoundPortal
---@param now integer
---@return number
local function getPortalCost(portal, now)
    return getKnownShut(portal, now) and shutPortalCost or openPortalCost
end

---@class SoundRouteNode
---@field portal SoundPortal
---@field room integer @ Room the portal leads into
---@field cost number
---@field previous? SoundRouteNode
---@field done? boolean

-- Cheapest way between two rooms, by portal and the side it is entered from. Portals not checked lately count as open
---@param interior SoundInterior
---@param fromRoom integer
---@param fromPos vector3
---@param toRoom integer
---@param toPos vector3
---@param finishCost? fun(portal: SoundPortal): number @ Metres from the last portal to toPos
---@param now integer
---@return SoundPortal[]? portals
local function findPortals(interior, fromRoom, fromPos, toRoom, toPos, finishCost, now)
    ---@type table<SoundPortal, SoundRouteNode[]>
    local nodes = {}
    ---@type SoundRouteNode[]
    local open = {}

    ---@param portal SoundPortal
    ---@param room integer
    ---@param cost number
    ---@param previous? SoundRouteNode
    local function reach(portal, room, cost, previous)
        local side = room == portal.to and 2 or 1
        nodes[portal] = nodes[portal] or {}

        local node = nodes[portal][side]
        if (node and node.cost <= cost) then return end

        -- The cheaper node replaces it, so the old one is skipped when it comes up
        if (node) then node.done = true end

        node = {portal = portal, room = room, cost = cost, previous = previous}
        nodes[portal][side] = node
        open[#open + 1] = node
    end

    for _, portal in ipairs(interior.byRoom[fromRoom] or {}) do
        reach(portal, portal.from == fromRoom and portal.to or portal.from, #(portal.center - fromPos) + getPortalCost(portal, now))
    end

    local best, bestCost

    while (#open > 0) do
        local index = 1

        for i = 2, #open do
            if (open[i].cost < open[index].cost) then index = i end
        end

        local node = table.remove(open, index)
        if (bestCost and node.cost >= bestCost) then break end

        if (not node.done) then
            node.done = true

            if (node.room == toRoom) then
                local cost = node.cost + (finishCost and finishCost(node.portal) or #(node.portal.center - toPos))

                if (not bestCost or cost < bestCost) then best, bestCost = node, cost end
            else
                for _, portal in ipairs(interior.byRoom[node.room] or {}) do
                    if (portal ~= node.portal) then
                        reach(portal, portal.from == node.room and portal.to or portal.from, node.cost + #(portal.center - node.portal.center) + getPortalCost(portal, now), node)
                    end
                end
            end
        end
    end

    if (not best) then return nil end

    local portals = {}
    local node = best

    while (node) do
        table.insert(portals, 1, node.portal)

        node = node.previous
    end

    return portals
end

-- Routes again when a portal on the way turns out shut, as another way round may then be better.
-- The length runs from fromPos to the last portal, toPos only steers which way is taken
---@param interiorId integer
---@param fromRoom integer
---@param fromPos vector3
---@param toRoom integer @ 0 for the way out of the building
---@param toPos vector3
---@param finishCost? fun(portal: SoundPortal): number @ Metres from the last portal to toPos
---@return SoundRoute?
function FindSoundRoute(interiorId, fromRoom, fromPos, toRoom, toPos, finishCost)
    local interior = getInterior(interiorId)
    if (not interior) then return nil end

    local now = GetGameTimer()
    local portals

    for _ = 1, 4 do
        portals = findPortals(interior, fromRoom, fromPos, toRoom, toPos, finishCost, now)
        if (not portals) then return nil end

        local changed = false

        for i = 1, #portals do
            local assumedShut = getKnownShut(portals[i], now) == true

            if (isPortalShut(portals[i], now) ~= assumedShut) then changed = true end
        end

        if (not changed) then break end
    end

    local length, amount = 0.0, 0.0
    local last = fromPos

    for i = 1, #portals do
        length += #(portals[i].center - last)
        amount += portals[i].shut and shutPortalAmount or openPortalAmount
        last = portals[i].center
    end

    return {portals = portals, length = length, amount = math.min(1.0, amount)}
end

-- A point just past the portal on the side of the given room, clear of the door frame
---@param portal SoundPortal
---@param room integer
---@return vector3
function GetPortalSidePoint(portal, room)
    return portal.center + portal.normal * (room == portal.to and 0.3 or -0.3)
end

-- Nil while its model loads
---@return integer?
local function getRoomProbe()
    if (roomProbe and DoesEntityExist(roomProbe)) then return roomProbe end

    if (not HasModelLoaded(roomProbeModel)) then
        RequestModel(roomProbeModel)

        return nil
    end

    roomProbe = CreateObjectNoOffset(roomProbeModel, 0.0, 0.0, 0.0, false, false, false)

    SetEntityVisible(roomProbe, false, false)
    SetEntityCollision(roomProbe, false, false)
    FreezeEntityPosition(roomProbe, true)
    SetModelAsNoLongerNeeded(roomProbeModel)

    return roomProbe
end

---@param entity integer
---@return integer interiorId @ 0 outside
---@return integer? room @ Nil when unknown, 0 is the interior's limbo
local function getEntityRoom(entity)
    local interiorId = GetInteriorFromEntity(entity)
    if (interiorId == 0) then return 0, nil end

    local room = GetInteriorRoomIndexByHash(interiorId, GetRoomKeyFromEntity(entity))

    return interiorId, room >= 0 and room or nil
end

-- There is no native for the room at a position, so a probe is moved there and the game places it in a room.
-- GetInteriorAtCoords can't be used: it answers for anywhere in an interior's bounds, such as the street outside a wall
---@param coords vector3
---@return integer interiorId @ 0 outside
---@return integer? room @ Nil when unknown
local function getRoomAtCoords(coords)
    local probe = getRoomProbe()

    if (probe) then
        SetEntityCoordsNoOffset(probe, coords.x, coords.y, coords.z, false, false, false)

        local interiorId, room = getEntityRoom(probe)
        if (interiorId ~= 0) then return interiorId, room end
    end

    -- The probe reads as outside on top of another object, so the collision's interior is taken then
    return GetInteriorFromCollision(coords.x, coords.y, coords.z), nil
end

-- Where a sound is: an entity's room follows the entity, a location sound's is looked up until it is known
---@param soundData SoundDataWithLocation | SoundDataWithEntity
---@param entity? integer
---@return integer interiorId @ 0 outside
---@return integer? room @ Nil when unknown, 0 is the interior's limbo
function GetSoundPlace(soundData, entity)
    if (entity) then return getEntityRoom(entity) end

    local place = soundData.place
    local now = GetGameTimer()

    if (not place or (place.room == nil and now - place.checkedAt >= placeRecheckMs)) then
        local interiorId, room = getRoomAtCoords(soundData.location)

        place = {interior = interiorId, room = room, checkedAt = now}
        soundData.place = place
    end

    return place.interior, place.room
end

---@param ped integer
---@return integer interiorId @ 0 outside
---@return integer? room @ Nil when unknown, 0 is the interior's limbo
function GetListenerPlace(ped)
    return getEntityRoom(ped)
end

AddEventHandler("onResourceStop", function(resource)
    if (resource ~= ResName) then return end
    if (roomProbe and DoesEntityExist(roomProbe)) then DeleteEntity(roomProbe) end
end)