local OFFSETS = {
    ["Z"]            = 0x198,
    ["Y"]            = 0x19C,
    ["X"]            = 0x1A0,
    ["Z speed"]      = 0x108,
    ["Y speed"]      = 0x13C,
    ["X speed"]      = 0x104,
    ["main speed"]   = 0x0F0,
    ["sub speed"]    = 0x0F4,
    ["inf skill G"]  = 0x135,
    ["respawn"]      = 0x0E8,
    ["rp system"]    = 0x02C,
    ["weapon"]       = 0x02E,
    ["timer"]        = 0x0D0,
    ["script sys"]   = 0x134,
    ["cooldown 0"]   = 0x0B5,
    ["hook"]         = 0x174,
    ["hide"]         = 0x1B8,
    ["Delete sys"]   = 0x000,
    ["check"]        = 0x1D4
}

local realKeyData = {
  [1]={z={261.2665,-256.5806,261.2665,-256.5806,261.2665,-256.5806,261.2665,-256.5806}, x={71.68717,0.10532,44.69466,0.10532,-44.18560,0.10532,-71.52375,0.10532}, y={48.21943365,48.21943365,48.21943365,48.21943365,48.21943365,48.21943365,48.21943365,48.21943365}},
  [2]={z={-261.2665,256.5806,-261.2665,256.5806,-261.2665,256.5806,-261.2665,256.5806}, x={71.68717,0.10532,44.69466,0.10532,-44.18560,0.10532,-71.52375,0.10532}, y={48.21943365,48.21943365,48.21943365,48.21943365,48.21943365,48.21943365,48.21943365,48.21943365}},
  [3]={z={175.71618,-200.07823,208.81658,-200.07823,175.71618,-200.07823,208.81658,-200.07823}, x={-144.57347,128.38220,-111.58444,128.38220,-111.58444,128.38220,-144.57347,128.38220}, y={38.3997101,38.4000153,38.3997101,38.4000153,38.3997101,38.4000153,38.3997101,38.4000153}},
  [4]={z={-175.71618,200.07823,-208.81658,200.07823,-175.71618,200.07823,-208.81658,200.07823}, x={144.57347,-128.38220,111.58444,-128.38220,111.58444,-128.38220,144.57347,-128.38220}, y={38.4000153,38.3997101,38.4000153,38.3997101,38.4000153,38.3997101,38.4000153,38.3997101}},
  [5]={z={242.23381,-250.27249,242.23381,-250.27249,242.23381,-250.27249,242.23381,-250.27249}, x={60.50044,-0.42039,37.09999,-0.42039,-37.09999,-0.42039,-60.50044,-0.42039}, y={19.2000463,54.3999939,19.2000463,54.3999939,19.2000463,54.3999939,19.2000463,54.3999939}},
  [6]={z={-242.23381,250.27249,-242.23381,250.27249,-242.23381,250.27249,-242.23381,250.27249}, x={60.50044,-0.42039,37.09999,-0.42039,-37.09999,-0.42039,-60.50044,-0.42039}, y={19.2000463,54.3999939,19.2000463,54.3999939,19.2000463,54.3999939,19.2000463,54.3999939}},
  [7]={z={161.88835,-169.05087,161.88835,-169.05087,161.88835,-169.05087,161.88835,-169.05087}, x={158.02603,-124.86391,142.92604,-124.86391,105.92604,-124.86391,90.92604,-124.86391}, y={0.00002479,0.00001708,0.00002479,0.00001708,0.00002479,0.00001708,0.00002479,0.00001708}},
  [8]={z={-161.88835,169.05087,-161.88835,169.05087,-161.88835,169.05087,-161.88835,169.05087}, x={-158.02603,124.86391,-142.92604,124.86391,-105.92604,124.86391,-90.92604,124.86391}, y={0.00001708984382,0.00002479553223,0.00001708984382,0.00002479553223,0.00001708984382,0.00002479553223,0.00001708984382,0.00002479553223}},
}

local userKeyMap = {
    [1] = {even = {1}, odd = {2}},
    [2] = {even = {3}, odd = {4}},
    [3] = {even = {5}, odd = {6}},
    [4] = {even = {7}, odd = {8}},
}

local scanRange = nil
local rangeFailCount = 0
local RANGE_FAIL_LIMIT = 5

-- Toggle states
local isShootEnabled = false
local isReloadEnabled = false
local isGunDamageUpEnabled = false
local isSkillDamageUpEnabled = false
local isRespawnEnabled = false
local isSpeedEnabled = false
local isNoClipEnabled = false
local isRecoilEnabled = false
local isBlackHoleEnabled = false
local isBlackHoleFixedEnabled = false
local isBavaHackEnabled = false
local isKhaosHackEnabled = false
local isAlternatelyEnabled = false
local isMagoHackEnabled = false
local isCookerHackEnabled = false
local isKdaBoosterEnabled = false
local isAimBotEnabled = false
local isAimAssistEnabled = false
local isAssistDisableSubWeapon = false
local isAllEnemyEnabled = false
local isSkillDamageDisableMainWeapon = false

local speedMultiplier = 5.0
local currentBaseAddr = nil

-- Enemy room pointer system (no memory scan)
local enemyRoomBase = nil
local enemyRoomFound = false
local nextEnemyPtrPoll = 0
local nextEnemyListWrite = 0
local lastEnemyListJson = ""

-- Enemy player data
local enemyPlayers = {}
local enemyToggleStates = {}
local lastEnemyScanList = {}
local lastEnemyScanMap = {}
local ENEMY_LIST_PATHS = {
    "/sdcard/Download/MCO_GG_command.json",
    "/storage/emulated/0/Download/MCO_GG_command.json"
}
local ENEMY_STATE_PATHS = {
    "/sdcard/Download/MCO_GG_enemy_state.json",
    "/storage/emulated/0/Download/MCO_GG_enemy_state.json"
}

local STATUS_PATHS = {
    "/sdcard/Download/MCO_GG_status.json",
    "/storage/emulated/0/Download/MCO_GG_status.json"
}

-- View angle addresses (cached)
local yawAddress = nil
local pitchAddress = nil
local mainBssRange = nil
local myBase1 = nil
local myBase2 = nil
local myBase3 = nil
local myBase4 = nil
local myBase5 = nil

-- Xa region reload & one-punch cache
local xaReloadAddress = nil
local xaOnePunchAddress = nil
local xaRespawnAddress = nil
local xaSkillDamageAddress = nil
local xaNoClipMatchAddress = nil
local xaNoClipTownAddress = nil
local xaRecoilAddress = nil
local xaSpreadJumpZoomAddress = nil
local xaSpreadMoveZoomAddress = nil
local xaSpreadJumpAddress = nil
local xaSpreadShootZoomAddress = nil
local xaSpreadIdleZoomAddress = nil
local xaSpreadIdleAddress = nil
local xaSpread1Address = nil
local xaSpread2Address = nil

-- Aim assist settings
local assistLockZonePos = 15
local assistSmoothAimPos = 30

local function getLockZone()
    return 0.05 + (assistLockZonePos * 0.005)
end

local function getSmoothAim()
    return 0.05 + (assistSmoothAimPos * 0.005)
end

-- Cached values
local last_mago = nil
local last_yspeed = nil
local blackHoleFixedX = nil
local blackHoleFixedY = nil
local blackHoleFixedZ = nil
local blackHoleHackCooldownOriginal = nil
local blackHoleHackCooldownBase = nil
local cookerHackCooldownOriginal = nil
local cookerHackCooldownBase = nil
local kdaBoosterCooldownOriginal = nil
local kdaBoosterCooldownBase = nil
local alternatelyNextSwapAt = 0
local alternatelyUseBava = true
local effectiveBavaHackEnabled = false
local effectiveKhaosHackEnabled = false
local effectiveMagoHackEnabled = false
local effectiveCookerHackEnabled = false
local magoHackActiveBase = nil
local effectiveAimAssistEnabled = false
local effectiveSkillDamageUpEnabled = false
local lastWeaponByte = nil

-- Self scan request flag
local pendingSelfScan = false

local EXPECTED_TARGET_PACKAGE = "com.gameparadiso.milkchoco"

local function keepGameGuardianHidden()
    pcall(function() gg.setVisible(false) end)
    pcall(function() gg.hideUiButton() end)
end
keepGameGuardianHidden()

local function readTextFromPaths(paths)
    for _, path in ipairs(paths) do
        local f = io.open(path, "r")
        if f then
            local text = f:read("*a")
            f:close()
            collectgarbage()
            return text
        end
    end
    collectgarbage()
    return nil
end

local function writeTextToPaths(paths, text)
    for _, path in ipairs(paths) do
        local f = io.open(path, "w")
        if f then
            f:write(text)
            f:close()
            collectgarbage()
            return true
        end
    end
    collectgarbage()
    return false
end

local function jsonEscape(s)
    if not s then return "" end
    s = tostring(s)
    s = s:gsub("\\", "\\\\")
    s = s:gsub('"', '\\"')
    s = s:gsub("\r", "\\r")
    s = s:gsub("\n", "\\n")
    return s
end

local function jsonNumber(text, key)
    if not text then return nil end
    local v = text:match('"' .. key .. '"%s*:%s*([%-%.%d]+)')
    if v then return tonumber(v) end
    return nil
end

local lastStatusId = 0
local lastStatusBase = ""

local function syncStatusFile(id, baseAddr)
    if id == nil then id = 0 end
    local base = ""
    if baseAddr ~= nil then
        base = string.format("%X", baseAddr)
    end
    if id ~= lastStatusId or base ~= lastStatusBase then
        writeTextToPaths(STATUS_PATHS, string.format("{\"version\":1,\"id\":%d,\"base\":\"%s\"}", id, jsonEscape(base)))
        lastStatusId = id
        lastStatusBase = base
    end
end

local function loadEnemyToggleStates()
    local text = readTextFromPaths(ENEMY_STATE_PATHS)
    if not text or text == "" then return end
    for id in text:gmatch('"(%d+)"%s*:%s*true') do
        enemyToggleStates[tonumber(id)] = true
    end
    for id in text:gmatch('"(%d+)"%s*:%s*false') do
        enemyToggleStates[tonumber(id)] = false
    end
end

local function saveEnemyToggleStates()
    local parts = {"{\"version\":1,\"states\":{"}
    local first = true
    for id, enabled in pairs(enemyToggleStates) do
        if type(id) == "number" then
            if not first then parts[#parts + 1] = "," end
            parts[#parts + 1] = string.format("\"%d\":%s", id, enabled and "true" or "false")
            first = false
        end
    end
    parts[#parts + 1] = "}}"
    writeTextToPaths(ENEMY_STATE_PATHS, table.concat(parts))
end

local function writeEnemyListFile(list)
    local cur = readTextFromPaths(ENEMY_LIST_PATHS)
    local enemyPart = '"enemies":['
    for i, e in ipairs(list) do
        if i > 1 then enemyPart = enemyPart .. "," end
        enemyPart = enemyPart .. string.format('{"id":%d,"name":"%s","enabled":%s}', e.id, jsonEscape(e.name), e.enabled and "true" or "false")
    end
    enemyPart = enemyPart .. ']'
    local newJson
    if cur then
        cur = cur:gsub(',"enemies":%[.-%]', '')
        cur = cur:gsub('"enemies":%[.-%]', '')
        cur = cur:gsub('%}%s*$', '')
        newJson = cur .. ',' .. enemyPart .. '}'
    else
        newJson = '{' .. enemyPart .. '}'
    end
    newJson = newJson:gsub('"action"%s*:%s*"[^"]*"', '"action":"sync"')
    if newJson == lastEnemyListJson then return end
    lastEnemyListJson = newJson
    writeTextToPaths(ENEMY_LIST_PATHS, newJson)
end

local function writeMagoDeniedFile()
    local cur = readTextFromPaths(ENEMY_LIST_PATHS)
    local seq = jsonNumber(cur, "commandSeq") or 0
    local uid = jsonNumber(cur, "userId") or 0
    writeTextToPaths(ENEMY_LIST_PATHS, string.format("{\"version\":1,\"commandSeq\":%d,\"userId\":%d,\"action\":\"magoDenied\"}", seq, uid))
end

local function writeBaseChangedFile()
    local cur = readTextFromPaths(ENEMY_LIST_PATHS)
    local seq = jsonNumber(cur, "commandSeq") or 0
    local uid = jsonNumber(cur, "userId") or 0
    writeTextToPaths(ENEMY_LIST_PATHS, string.format("{\"version\":1,\"commandSeq\":%d,\"userId\":%d,\"action\":\"baseChanged\"}", seq, uid))
end

local function rebuildEnemyPlayers()
    enemyPlayers = {}
    for _, e in ipairs(lastEnemyScanList) do
        local enabled = enemyToggleStates[e.id]
        if enabled == nil then
            enabled = true
            enemyToggleStates[e.id] = true
        end
        if enabled then
            table.insert(enemyPlayers, {base = e.base, id = e.id, name = e.name})
        end
    end
end

loadEnemyToggleStates()

local function ensureTargetSelected()
    local ok, pkg = pcall(function() return gg.getTargetPackage() end)
    if not ok then return true end
    if pkg == nil then return true end
    if pkg ~= EXPECTED_TARGET_PACKAGE then
        gg.toast("Select target: " .. EXPECTED_TARGET_PACKAGE)
        return false
    end
    return true
end

while not ensureTargetSelected() do
    keepGameGuardianHidden()
    gg.sleep(800)
end

-- Memory read/write helpers
local function readByte(addr)
    local r = gg.getValues({{address = addr, flags = gg.TYPE_BYTE}})
    if r and r[1] then return r[1].value & 0xFF end
    return nil
end

local function readDword(addr)
    local r = gg.getValues({{address = addr, flags = gg.TYPE_DWORD}})
    if r and r[1] then return r[1].value end
    return nil
end

local function readFloat(addr)
    local r = gg.getValues({{address = addr, flags = gg.TYPE_FLOAT}})
    if r and r[1] then return r[1].value end
    return nil
end

local function writeFloat(addr, val)
    gg.setValues({{address = addr, flags = gg.TYPE_FLOAT, value = val}})
end

local function writeDword(addr, val)
    gg.setValues({{address = addr, flags = gg.TYPE_DWORD, value = val}})
end

local function writeByte(addr, val)
    gg.setValues({{address = addr, flags = gg.TYPE_BYTE, value = val}})
end

local function readString(addr, maxLen)
    local str = ""
    for i = 0, maxLen - 1, 4 do
        local val = readDword(addr + i)
        if not val then break end
        for b = 0, 3 do
            local byte = (val >> (b * 8)) & 0xFF
            if byte == 0 then return str end
            str = str .. string.char(byte)
        end
    end
    return str
end

local function isValidID(id)
    return id and id ~= 0
end

local function getDeltaAngle(target, current)
    local diff = (target - current) % (2 * math.pi)
    if diff > math.pi then
        diff = diff - (2 * math.pi)
    elseif diff < -math.pi then
        diff = diff + (2 * math.pi)
    end
    return diff
end

-- Xa region (REGION_CODE_APP) scan logic
local function setupXaAddresses()
    if xaReloadAddress ~= nil and xaOnePunchAddress ~= nil and xaRespawnAddress ~= nil
        and xaSkillDamageAddress ~= nil and xaNoClipMatchAddress ~= nil and xaNoClipTownAddress ~= nil
        and xaRecoilAddress ~= nil and xaSpreadJumpZoomAddress ~= nil and xaSpreadMoveZoomAddress ~= nil
        and xaSpreadJumpAddress ~= nil and xaSpreadShootZoomAddress ~= nil and xaSpreadIdleZoomAddress ~= nil
        and xaSpreadIdleAddress ~= nil and xaSpread1Address ~= nil and xaSpread2Address ~= nil then
        return true
    end

    local ranges = gg.getRangesList("split_config.arm64_v8a.apk")
    if not ranges or #ranges == 0 then
        ranges = gg.getRangesList("base.apk")
    end

    local mainXa = nil
    local biggestSize = 0

    for _, v in ipairs(ranges) do
        if v.state == "Xa" or v.state == "X" then
            local size = v["end"] - v.start

            -- Use only the largest Xa region
            if size > biggestSize and size > 0x100000 then
                biggestSize = size
                mainXa = v
            end
        end
    end

    if not mainXa then
        return false
    end

    -- Restore saved offsets
    xaRespawnAddress      = mainXa.start + 0x26BCD48
    xaSkillDamageAddress  = mainXa.start + 0x2863D0C
    xaNoClipMatchAddress  = mainXa.start + 0x2913E50
    xaNoClipTownAddress   = mainXa.start + 0x29175AC
    xaRecoilAddress       = mainXa.start + 0x2918D58
    xaSpreadJumpZoomAddress  = mainXa.start + 0x2918F88
    xaSpreadMoveZoomAddress  = mainXa.start + 0x2918FA8
    xaSpreadJumpAddress      = mainXa.start + 0x2918FB0
    xaSpreadShootZoomAddress = mainXa.start + 0x2918FD0
    xaSpreadIdleZoomAddress  = mainXa.start + 0x2918FF0
    xaSpreadIdleAddress      = mainXa.start + 0x2918FF8
    xaReloadAddress       = mainXa.start + 0x2B1DD18
    xaSpread1Address      = mainXa.start + 0x2B1DD30
    xaSpread2Address      = mainXa.start + 0x2B1DD48
    xaOnePunchAddress     = mainXa.start + 0x2B1DD78

    return true
end

-- Cross-reference logic
local function setupViewAddresses()
    if pitchAddress ~= nil and yawAddress ~= nil then
        return true
    end

    local ranges = gg.getRangesList("split_config.arm64_v8a.apk:bss")
    if not ranges or #ranges == 0 then
        ranges = gg.getRangesList("base.apk:bss")
    end

    local mainBss = nil
    local biggestSize = 0

    for _, v in ipairs(ranges) do
        local size = v["end"] - v.start

        -- Skip small dummy bss regions
        if size > biggestSize and size > 0x100000 then
            biggestSize = size
            mainBss = v
        end
    end

    if not mainBss then
        return false
    end
    mainBssRange = mainBss

    -- Restore saved offsets
    pitchAddress = mainBss.start + 0x9130D4
    yawAddress   = mainBss.start + 0x9130D8
    myBase1      = mainBss.start + 0x7fad0c
    myBase2      = mainBss.start + 0x7fad0b
    myBase3      = mainBss.start + 0x7fad0a
    myBase4      = mainBss.start + 0x7fad09
    myBase5      = mainBss.start + 0x7fad08

    return true
end

local function discoverBaseFromBss()
    if not mainBssRange then
        setupViewAddresses()
    end
    if not (myBase1 and myBase2 and myBase3 and myBase4 and myBase5) then return nil end

    local b1 = readByte(myBase1)
    local b2 = readByte(myBase2)
    local b3 = readByte(myBase3)
    local b4 = readByte(myBase4)
    local b5 = readByte(myBase5)
    if b1 == nil or b2 == nil or b3 == nil or b4 == nil or b5 == nil then return nil end

    local ptr = ((b1 & 0xFF) << 32) | ((b2 & 0xFF) << 24) | ((b3 & 0xFF) << 16) | ((b4 & 0xFF) << 8) | (b5 & 0xFF)
    if ptr <= 0x100000 then return nil end
    local chk = readByte(ptr + OFFSETS["check"])
    if chk == nil or chk == 0 then return nil end
    return ptr
end

-- === Enemy room pointer system (replaces memory scan) ===

-- Phase 1: Find the active 0x107000 room by monitoring F1EF8-F1EFC for changes
local function findActiveEnemyRoom()
    gg.clearResults()
    gg.setRanges(gg.REGION_OTHER)
    local ranges = gg.getRangesList()
    local rooms = {}
    for _, range in ipairs(ranges) do
        local size = range['end'] - range.start
        if size == 0x107000 then
            table.insert(rooms, range.start)
        end
    end
    if #rooms == 0 then return nil end

    local addrs = {}
    for _, roomBase in ipairs(rooms) do
        for off = 0xF1EF8, 0xF1EFC do
            table.insert(addrs, {address = roomBase + off, flags = gg.TYPE_BYTE})
        end
    end

    local init = gg.getValues(addrs)
    local initMap = {}
    for _, item in ipairs(init) do initMap[item.address] = item.value end

    gg.toast("Monitoring " .. #rooms .. " rooms for enemy...")
    for _ = 1, 200 do
        gg.sleep(50)
        local cur = gg.getValues(addrs)
        for _, item in ipairs(cur) do
            if item.value ~= initMap[item.address] then
                for _, roomBase in ipairs(rooms) do
                    if item.address >= roomBase + 0xF1EF8 and item.address <= roomBase + 0xF1EFC then
                        return roomBase
                    end
                end
            end
        end
    end
    return nil
end

-- Phase 2: Read 5 bytes at room+F1EF8-F1EFC, reverse, validate, get enemy base
local function readEnemyFromRoom(roomBase)
    if not roomBase then return nil end

    local addrs = {}
    for off = 0xF1EF8, 0xF1EFC do
        table.insert(addrs, {address = roomBase + off, flags = gg.TYPE_BYTE})
    end
    local bytes = gg.getValues(addrs)
    if not bytes or #bytes ~= 5 then return nil end

    local b0 = bytes[1].value  -- F1EF8
    local b1 = bytes[2].value  -- F1EF9
    local b2 = bytes[3].value  -- F1EFA
    local b3 = bytes[4].value  -- F1EFB
    local b4 = bytes[5].value  -- F1EFC
    if not (b0 and b1 and b2 and b3 and b4) then return nil end

    -- Last nibble must be 8
    if (b0 & 0x0F) ~= 8 then return nil end

    -- Upper byte must match my base's upper byte (only if > 32-bit)
    if currentBaseAddr and currentBaseAddr > 0xFFFFFFFF then
        local myUpper = (currentBaseAddr >> 32) & 0xFF
        if (b4 & 0xFF) ~= myUpper then return nil end
    end

    -- Construct pointer: reversed order (F1EFC becomes MSB)
    local ptr = ((b4 & 0xFF) << 32) | ((b3 & 0xFF) << 24) | ((b2 & 0xFF) << 16) | ((b1 & 0xFF) << 8) | (b0 & 0xFF)
    if ptr <= 0x100000 then return nil end

    -- Enemy base = ptr - 0x198
    local enemyBase = ptr - 0x198
    if enemyBase <= 0 then return nil end

    -- Verify with check byte
    local chk = readByte(enemyBase + OFFSETS["check"])
    if chk == nil or chk == 0 then return nil end

    -- Verify ID
    local idVal = readDword(enemyBase)
    if not idVal or not isValidID(idVal) then return nil end

    return enemyBase, idVal
end

local function scanAndFilterEnemies()
    if not currentBaseAddr then return end
    keepGameGuardianHidden()

    if not enemyRoomFound then
        enemyRoomBase = findActiveEnemyRoom()
        if enemyRoomBase then
            enemyRoomFound = true
        else
            gg.toast("No active enemy room found")
            return
        end
    end

    local enemyBase, enemyId = readEnemyFromRoom(enemyRoomBase)
    if not enemyBase or not enemyId then return end

    local enemyName = readString(enemyBase + 0x090, 100)
    if enemyName == "" then enemyName = "Unknown" end

    local my0C8 = readByte(currentBaseAddr + 0x0C8) or 0
    local enemy0C8 = readByte(enemyBase + 0x0C8) or 0
    local myParity = my0C8 % 2
    local enemyParity = enemy0C8 % 2

    if not isAllEnemyEnabled and myParity == enemyParity then return end

    local enabled = enemyToggleStates[enemyId]
    if enabled == nil then
        enabled = true
        enemyToggleStates[enemyId] = true
    end

    lastEnemyScanList = {}
    lastEnemyScanMap = {}
    local entry = {base = enemyBase, id = enemyId, name = enemyName}
    lastEnemyScanMap[enemyId] = entry
    table.insert(lastEnemyScanList, entry)

    rebuildEnemyPlayers()
    saveEnemyToggleStates()

    local out = {}
    for _, e in ipairs(lastEnemyScanList) do
        local eEnabled = enemyToggleStates[e.id]
        if eEnabled == nil then eEnabled = true end
        table.insert(out, {id = e.id, name = e.name, enabled = eEnabled})
    end
    writeEnemyListFile(out)

    gg.toast("Enemy found via pointer\nID: " .. enemyId)

    keepGameGuardianHidden()
    last_mago = nil
    last_yspeed = nil
    setupViewAddresses()
end

local function runAdvancedCombatFeatures(baseAddr)
    local mago   = readFloat(baseAddr + OFFSETS["timer"])
    local yspeed = readFloat(baseAddr + OFFSETS["Y speed"])
    local z = readFloat(baseAddr + OFFSETS["Z"])
    local y = readFloat(baseAddr + OFFSETS["Y"])
    local x = readFloat(baseAddr + OFFSETS["X"])
    
    if not (z and y and x) then return end

    if isBlackHoleEnabled then
        local bhChanged = effectiveBavaHackEnabled or effectiveKhaosHackEnabled or effectiveMagoHackEnabled or effectiveCookerHackEnabled or (mago ~= last_mago) or (yspeed ~= last_yspeed)
        if isBlackHoleFixedEnabled and blackHoleFixedX == nil then
            bhChanged = true
        end
        if bhChanged then
            local bx, by, bz
            if isBlackHoleFixedEnabled and blackHoleFixedX ~= nil and blackHoleFixedY ~= nil and blackHoleFixedZ ~= nil then
                bx, by, bz = blackHoleFixedX, blackHoleFixedY, blackHoleFixedZ
            else
                bx, by, bz = x, y, z
                if yawAddress and pitchAddress then
                    local yaw   = readFloat(yawAddress)
                    local pitch = readFloat(pitchAddress)
                    if yaw and pitch then
                        local r = 12
                        local dx = r * math.cos(pitch) * math.cos(yaw)
                        local dy = r * math.sin(pitch)
                        local dz = r * math.cos(pitch) * math.sin(yaw)
                        bx = bx + dx; by = by + dy + 3; bz = bz + dz
                    end
                end
                if isBlackHoleFixedEnabled then
                    blackHoleFixedX, blackHoleFixedY, blackHoleFixedZ = bx, by, bz
                end
            end
            if bx == bx and by == by and bz == bz and not (bx == 0 and by == 0 and bz == 0) then
                for _, enemy in ipairs(enemyPlayers) do
                    local enemyBase = enemy.base
                    local rv = gg.getValues({{address = enemyBase + OFFSETS["rp system"], flags = gg.TYPE_WORD}})
                    local rpv = rv and rv[1] and rv[1].value
                    if rpv then
                        if rpv >= 32768 then rpv = rpv - 65536 end
                        if rpv > 0 then
                            writeFloat(enemyBase + 0x198, bz)
                            writeFloat(enemyBase + 0x19C, by)
                            writeFloat(enemyBase + 0x1A0, bx)
                        end
                    end
                end
            end
        end
    end

    local aliveEnemies = {}
    for _, enemy in ipairs(enemyPlayers) do
        local enemyBase = enemy.base
        local r = gg.getValues({{address = enemyBase + OFFSETS["rp system"], flags = gg.TYPE_WORD}})
        local v = r and r[1] and r[1].value
        if v then
            if v >= 32768 then v = v - 65536 end
            if v > 0 then
                table.insert(aliveEnemies, enemyBase)
            end
        end
    end

    local curYaw, curPitch
    if yawAddress and pitchAddress then
        curYaw = readFloat(yawAddress); curPitch = readFloat(pitchAddress)
    end

    if isAimBotEnabled and yawAddress and pitchAddress then
        local best = math.huge
        local ty, tp
        for _, base in ipairs(aliveEnemies) do
            local tx  = readFloat(base + 0x1A0)
            local tyt = readFloat(base + 0x19C)
            local tz  = readFloat(base + 0x198)
            if tx and tyt and tz then
                local dx = tz - z
                local dy = tyt - y - 4
                local dz = tx - x
                local dist = math.sqrt(dx*dx + dy*dy + dz*dz)
                if dist < best then
                    best = dist
                    ty = math.atan2(dx, dz)
                    tp = math.atan2(dy, math.sqrt(dx*dx + dz*dz))
                end
            end
        end
        if ty and tp then
            writeFloat(yawAddress,   ty)
            writeFloat(pitchAddress, tp)
        end
    end

    if effectiveAimAssistEnabled and yawAddress and pitchAddress and curYaw and curPitch then
        local best = math.huge
        local diffY, diffP
        for _, base in ipairs(aliveEnemies) do
            local tx  = readFloat(base + 0x1A0)
            local tyt = readFloat(base + 0x19C)
            local tz  = readFloat(base + 0x198)
            if tx and tyt and tz then
                local dx = tz - z
                local dy = tyt - y - 4
                local dz = tx - x
                
                local ey = math.atan2(dx, dz)
                local ep = math.atan2(dy, math.sqrt(dx*dx + dz*dz))
                
                local dyaw   = getDeltaAngle(ey, curYaw)
                local dpitch = getDeltaAngle(ep, curPitch)
                local totalDiff = math.abs(dyaw) + math.abs(dpitch)
                
                if totalDiff < best and totalDiff < getLockZone() then
                    best = totalDiff
                    diffY = dyaw
                    diffP = dpitch
                end
            end
        end
        if diffY and diffP then
            local f = getSmoothAim()
            writeFloat(yawAddress,   curYaw   + (diffY * f))
            writeFloat(pitchAddress, curPitch + (diffP * f))
        end
    end

    last_mago = mago
    last_yspeed = yspeed
end

local function readWeaponByte(baseAddr)
    if baseAddr == nil then return nil end
    if OFFSETS["weapon"] == nil then return nil end
    return readByte(baseAddr + OFFSETS["weapon"])
end

local function computeEffectiveAimAssistEnabled(baseAddr)
    if not isAimAssistEnabled then return false end
    if isAssistDisableSubWeapon then
        local w = readWeaponByte(baseAddr)
        if w == 1 then return false end
    end
    return true
end

local function computeEffectiveSkillDamageUpEnabled(baseAddr)
    if not isSkillDamageUpEnabled then return false end
    if isSkillDamageDisableMainWeapon then
        local w = readWeaponByte(baseAddr)
        if w == 0 then return false end
    end
    return true
end

local function updateXaCodes()
    if not setupXaAddresses() then return end

    if isRespawnEnabled then
        writeDword(xaRespawnAddress, 505415680)
    else
        writeDword(xaRespawnAddress, 505415712)
    end

    if isReloadEnabled then
        writeDword(xaReloadAddress, 505925632)
    else
        writeDword(xaReloadAddress, -1136562176)
    end

    if isGunDamageUpEnabled then
        writeDword(xaOnePunchAddress, 505925632)
    else
        writeDword(xaOnePunchAddress, 506335232)
    end

    effectiveSkillDamageUpEnabled = computeEffectiveSkillDamageUpEnabled(currentBaseAddr)
    if effectiveSkillDamageUpEnabled then
        writeDword(xaSkillDamageAddress, 1384718338)
    else
        writeDword(xaSkillDamageAddress, -1203335166)
    end

    if isNoClipEnabled then
        writeFloat(xaNoClipMatchAddress, 100.0)
        writeFloat(xaNoClipTownAddress, 100.0)
    else
        writeFloat(xaNoClipMatchAddress, 0.01)
        writeFloat(xaNoClipTownAddress, 0.01)
    end

    if isRecoilEnabled then
        writeDword(xaRecoilAddress, 505942016)
        writeDword(xaSpread1Address, 505942016)
        writeDword(xaSpread2Address, 505942016)
        writeDword(xaSpreadIdleAddress, 505942016)
        writeDword(xaSpreadIdleZoomAddress, 505942016)
        writeDword(xaSpreadJumpAddress, 505942016)
        writeDword(xaSpreadJumpZoomAddress, 505942016)
        writeDword(xaSpreadMoveZoomAddress, 505942016)
        writeDword(xaSpreadShootZoomAddress, 505942016)
    else
        writeDword(xaRecoilAddress, -1124072416)
        writeDword(xaSpread1Address, -1119869952)
        writeDword(xaSpread2Address, -1119870976)
        writeDword(xaSpreadIdleAddress, -1119871328)
        writeDword(xaSpreadIdleZoomAddress, -1119867232)
        writeDword(xaSpreadJumpAddress, -1119868256)
        writeDword(xaSpreadJumpZoomAddress, -1119864160)
        writeDword(xaSpreadMoveZoomAddress, -1119865184)
        writeDword(xaSpreadShootZoomAddress, -1119866208)
    end
end

local function updateEffectiveWeaponModes(baseAddr)
    local w = readWeaponByte(baseAddr)
    if w ~= nil then lastWeaponByte = w end
    effectiveAimAssistEnabled = computeEffectiveAimAssistEnabled(baseAddr)
    local nextSkill = computeEffectiveSkillDamageUpEnabled(baseAddr)
    if effectiveSkillDamageUpEnabled ~= nextSkill then
        effectiveSkillDamageUpEnabled = nextSkill
        updateXaCodes()
    else
        effectiveSkillDamageUpEnabled = nextSkill
    end
end

local function getDeleteSysC0(baseAddr)
    local delSys = baseAddr + OFFSETS["Delete sys"]
    if delSys then return delSys + 0x0C8 end
    return nil
end

local function getDataForUserSelection(num, baseAddr)
    local a = getDeleteSysC0(baseAddr)
    if not a then return {} end
    local v = readByte(a)
    if not v then return {} end
    
    local mode = (v % 2 == 1) and "odd" or "even"
    local indices = userKeyMap[num] and userKeyMap[num][mode]
    if not indices then return {} end
    
    local ds = {}
    for i, idx in ipairs(indices) do ds[i] = realKeyData[idx] end
    return ds
end

local function executeCaptureSequence(num, baseAddr)
    if not baseAddr then return end
    local ds = getDataForUserSelection(num, baseAddr)
    
    for _, data in ipairs(ds) do
        gg.setValues({{address = baseAddr + OFFSETS["script sys"], flags = gg.TYPE_DWORD, value = 1}})
        for i = 1, #data.z do
            local valuesToSet = {}
            if OFFSETS["Z"] then table.insert(valuesToSet, {address = baseAddr + OFFSETS["Z"], flags = gg.TYPE_FLOAT, value = data.z[i]}) end
            if OFFSETS["X"] then table.insert(valuesToSet, {address = baseAddr + OFFSETS["X"], flags = gg.TYPE_FLOAT, value = data.x[i]}) end
            if OFFSETS["Y"] then table.insert(valuesToSet, {address = baseAddr + OFFSETS["Y"], flags = gg.TYPE_FLOAT, value = data.y[i]}) end
            
            gg.setValues(valuesToSet)
            if i % 2 == 1 then gg.sleep(200) else gg.sleep(400) end
        end
    end
end


-- External UI bridge (MCO Remote APK)
local uiBridgeLastSeq = -1
local uiBridgeLastText = nil
local uiBridgeLastToast = 0
local uiBridgeMissingToast = 0
local uiBridgeSuppressToastUntil = 0

local function uiJsonBool(text, key)
    local v = text:match('"' .. key .. '"%s*:%s*(true)')
    if v == "true" then return true end
    v = text:match('"' .. key .. '"%s*:%s*(false)')
    if v == "false" then return false end
    return nil
end

local function uiJsonString(text, key)
    return text:match('"' .. key .. '"%s*:%s*"([^"]*)"')
end

local function uiApplyBool(text, key, current)
    local v = uiJsonBool(text, key)
    if v == nil then return current end
    return v
end

local function applyUiBridgeCommand()
    keepGameGuardianHidden()
    local text = readTextFromPaths(ENEMY_LIST_PATHS)
    if not text or text == "" then
        local now = os.time()
        if now - uiBridgeMissingToast >= 15 then
            uiBridgeMissingToast = now
            gg.toast("MCO Remote waiting: command file not found")
        end
        return
    end

    local seq = jsonNumber(text, "commandSeq")
    if seq == nil then return end
    if seq == uiBridgeLastSeq and text == uiBridgeLastText then return end
    uiBridgeLastSeq = seq
    uiBridgeLastText = text

    local oldReload = isReloadEnabled
    local oldGunDamage = isGunDamageUpEnabled
    local oldSkillDamage = isSkillDamageUpEnabled
    local oldRespawn = isRespawnEnabled
    local oldNoClip = isNoClipEnabled
    local oldRecoil = isRecoilEnabled

    isShootEnabled = uiApplyBool(text, "shoot", isShootEnabled)
    isReloadEnabled = uiApplyBool(text, "reload", isReloadEnabled)
    local legacyDamageUp = uiJsonBool(text, "damageUp")
    if legacyDamageUp ~= nil then
        isGunDamageUpEnabled = legacyDamageUp
        isSkillDamageUpEnabled = legacyDamageUp
    end
    isGunDamageUpEnabled = uiApplyBool(text, "damageUpGun", isGunDamageUpEnabled)
    isSkillDamageUpEnabled = uiApplyBool(text, "damageUpSkill", isSkillDamageUpEnabled)
    isRespawnEnabled = uiApplyBool(text, "respawn", isRespawnEnabled)
    isSpeedEnabled = uiApplyBool(text, "speed", isSpeedEnabled)
    isNoClipEnabled = uiApplyBool(text, "noClip", isNoClipEnabled)
    isRecoilEnabled = uiApplyBool(text, "recoil", isRecoilEnabled)
    isBlackHoleEnabled = uiApplyBool(text, "blackHole", isBlackHoleEnabled)
    local oldFixed = isBlackHoleFixedEnabled
    isBlackHoleFixedEnabled = uiApplyBool(text, "blackHoleFixed", isBlackHoleFixedEnabled)
    if oldFixed ~= isBlackHoleFixedEnabled then
        blackHoleFixedX = nil
        blackHoleFixedY = nil
        blackHoleFixedZ = nil
    end
    if not isBlackHoleFixedEnabled then
        blackHoleFixedX = nil
        blackHoleFixedY = nil
        blackHoleFixedZ = nil
    end
    isBavaHackEnabled = uiApplyBool(text, "bavaHack", isBavaHackEnabled)
    isKhaosHackEnabled = uiApplyBool(text, "khaosHack", isKhaosHackEnabled)
    isAlternatelyEnabled = uiApplyBool(text, "alternately", isAlternatelyEnabled)
    isMagoHackEnabled = uiApplyBool(text, "magoHack", isMagoHackEnabled)
    isCookerHackEnabled = uiApplyBool(text, "cookerHack", isCookerHackEnabled)
    isKdaBoosterEnabled = uiApplyBool(text, "kdaBooster", isKdaBoosterEnabled)
    isAimBotEnabled = uiApplyBool(text, "aimBot", isAimBotEnabled)
    isAimAssistEnabled = uiApplyBool(text, "aimAssist", isAimAssistEnabled)
    isAssistDisableSubWeapon = uiApplyBool(text, "assistDisableSubWeapon", isAssistDisableSubWeapon)
    local oldAllEnemy = isAllEnemyEnabled
    isAllEnemyEnabled = uiApplyBool(text, "allEnemy", isAllEnemyEnabled)
    isSkillDamageDisableMainWeapon = uiApplyBool(text, "skillDamageDisableMainWeapon", isSkillDamageDisableMainWeapon)

    -- allEnemy turned off: immediately filter out same-parity enemies from list
    if oldAllEnemy and not isAllEnemyEnabled and currentBaseAddr then
        local my0C8 = readByte(currentBaseAddr + 0x0C8) or 0
        local filtered = {}
        for _, e in ipairs(enemyPlayers) do
            local enemy0C8 = readByte(e.base + 0x0C8) or 0
            if (my0C8 % 2) ~= (enemy0C8 % 2) then
                table.insert(filtered, e)
            end
        end
        enemyPlayers = filtered
        -- Immediately write updated list to UI file
        local out = {}
        for _, e in ipairs(enemyPlayers) do
            local eEnabled = enemyToggleStates[e.id]
            if eEnabled == nil then eEnabled = true end
            table.insert(out, {id = e.id, name = e.name, enabled = eEnabled})
        end
        writeEnemyListFile(out)
    end

    if isAimAssistEnabled then
        isAimBotEnabled = false
        isBlackHoleEnabled = false
    elseif isAimBotEnabled then
        isBlackHoleEnabled = false
    elseif isBlackHoleEnabled then
        isAimBotEnabled = false
        isAimAssistEnabled = false
    end
    if isBavaHackEnabled then
        isKhaosHackEnabled = false
        isCookerHackEnabled = false
    end
    if isAlternatelyEnabled then
        isBavaHackEnabled = false
        isKhaosHackEnabled = false
        isCookerHackEnabled = false
    end
    if isMagoHackEnabled then
        isBavaHackEnabled = false
        isKhaosHackEnabled = false
        isAlternatelyEnabled = false
        isCookerHackEnabled = false
    end
    if isCookerHackEnabled then
        isBavaHackEnabled = false
        isKhaosHackEnabled = false
        isAlternatelyEnabled = false
        isMagoHackEnabled = false
    end
    if isBavaHackEnabled or isKhaosHackEnabled or isAlternatelyEnabled or isMagoHackEnabled or isCookerHackEnabled then
        isKdaBoosterEnabled = false
    elseif isKdaBoosterEnabled then
        isBavaHackEnabled = false
        isKhaosHackEnabled = false
        isAlternatelyEnabled = false
        isMagoHackEnabled = false
        isCookerHackEnabled = false
    end

    local spd = jsonNumber(text, "speedMultiplier")
    if spd and spd >= 1 and spd <= 15 then speedMultiplier = spd end

    local lock = jsonNumber(text, "lockZonePos")
    if lock and lock >= 1 and lock <= 100 then assistLockZonePos = math.floor(lock) end

    local smooth = jsonNumber(text, "smoothAimPos")
    if smooth and smooth >= 1 and smooth <= 100 then assistSmoothAimPos = math.floor(smooth) end

    if oldReload ~= isReloadEnabled or oldGunDamage ~= isGunDamageUpEnabled or oldSkillDamage ~= isSkillDamageUpEnabled
        or oldRespawn ~= isRespawnEnabled or oldNoClip ~= isNoClipEnabled then
        updateXaCodes()
    end
    if oldRecoil ~= isRecoilEnabled then
        updateXaCodes()
    end

    local action = uiJsonString(text, "action")
    if action == "selfScan" then
        keepGameGuardianHidden()
        pendingSelfScan = true
        gg.toast("Self scan requested")
    elseif action == "scanEnemies" then
        keepGameGuardianHidden()
        enemyRoomFound = false
        enemyRoomBase = nil
        enemyPlayers = {}
        lastEnemyScanList = {}
        lastEnemyScanMap = {}
        scanAndFilterEnemies()
    elseif action == "enemyList" then
        local out = {}
        local seen = {}
        for _, e in ipairs(enemyPlayers) do
            if not seen[e.id] then
                seen[e.id] = true
                local enabled = enemyToggleStates[e.id]
                if enabled == nil then enabled = true end
                table.insert(out, {id = e.id, name = e.name, enabled = enabled})
            end
        end
        writeEnemyListFile(out)
    elseif action == "enemyToggle" then
        local enemyId = jsonNumber(text, "enemyId")
        local enemyEnabled = uiJsonBool(text, "enemyEnabled")
        if enemyId and enemyEnabled ~= nil then
            enemyToggleStates[enemyId] = enemyEnabled
            saveEnemyToggleStates()
            rebuildEnemyPlayers()
            local out = {}
            local seen = {}
            for _, e in ipairs(enemyPlayers) do
                if not seen[e.id] then
                    seen[e.id] = true
                    local enabled = enemyToggleStates[e.id]
                    if enabled == nil then enabled = true end
                    table.insert(out, {id = e.id, name = e.name, enabled = enabled})
                end
            end
            writeEnemyListFile(out)
        end
    elseif action == "capture1" and currentBaseAddr then
        keepGameGuardianHidden()
        executeCaptureSequence(1, currentBaseAddr)
    elseif action == "capture2" and currentBaseAddr then
        keepGameGuardianHidden()
        executeCaptureSequence(2, currentBaseAddr)
    elseif action == "capture3" and currentBaseAddr then
        keepGameGuardianHidden()
        executeCaptureSequence(3, currentBaseAddr)
    elseif action == "capture4" and currentBaseAddr then
        keepGameGuardianHidden()
        executeCaptureSequence(4, currentBaseAddr)
    elseif action == "cooltime0" then
        if not currentBaseAddr then
            gg.toast("Base not ready. Set your ID and run Self Scan.")
            uiBridgeSuppressToastUntil = math.max(uiBridgeSuppressToastUntil, os.time() + 2)
        else
            keepGameGuardianHidden()
            local addr = currentBaseAddr + OFFSETS["cooldown 0"]
            local orig = readByte(addr) or 0
            writeByte(addr, -1)
            gg.sleep(400)
            writeByte(addr, orig)
        end
    end

    local now = os.time()
    if now ~= uiBridgeLastToast then
        uiBridgeLastToast = now
        if now >= uiBridgeSuppressToastUntil then
            gg.toast("MCO Remote synced")
        end
    end
end

local function runShootMode(baseAddr)
    gg.setValues({
        {address = baseAddr + OFFSETS["main speed"], flags = gg.TYPE_FLOAT, value = -1000.0},
        {address = baseAddr + OFFSETS["sub speed"], flags = gg.TYPE_FLOAT, value = -1000.0},
    })
end

local function runRespawnMode(baseAddr)
    local targetAddr = baseAddr + OFFSETS["respawn"]
    local v = readDword(targetAddr)
    if v ~= nil then
        if v ~= 0 and v ~= 1 then
            gg.setValues({
                {address = targetAddr, flags = gg.TYPE_DWORD, value = 1}
            })
        end
    end
end

local function runSpeedMode(baseAddr)
    local xSpeedAddr = baseAddr + OFFSETS["X speed"]
    local zSpeedAddr = baseAddr + OFFSETS["Z speed"]
    
    local origX = readFloat(xSpeedAddr)
    local origZ = readFloat(zSpeedAddr)
    
    if origX ~= nil and origZ ~= nil then
        local inputX = origX
        local inputZ = origZ
        if math.abs(inputX) < 0.05 then inputX = 0 end
        if math.abs(inputZ) < 0.05 then inputZ = 0 end
        
        if inputX ~= 0 or inputZ ~= 0 then
            if math.abs(origX) <= (speedMultiplier + 1.0) and math.abs(origZ) <= (speedMultiplier + 1.0) then
                local length = math.sqrt((inputX * inputX) + (inputZ * inputZ))
                
                if length > 0 then
                    local dirX = inputX / length
                    local dirZ = inputZ / length
                    
                    local targetX = dirX * speedMultiplier
                    local targetZ = dirZ * speedMultiplier
                    
                    gg.setValues({
                        {address = xSpeedAddr, flags = gg.TYPE_FLOAT, value = targetX},
                        {address = zSpeedAddr, flags = gg.TYPE_FLOAT, value = targetZ}
                    })
                end
            end
        end
    end
end

local function restoreBlackHoleHackCooldown()
    if blackHoleHackCooldownOriginal ~= nil and blackHoleHackCooldownBase ~= nil then
        writeByte(blackHoleHackCooldownBase + OFFSETS["cooldown 0"], blackHoleHackCooldownOriginal)
        if not isKdaBoosterEnabled then
            writeByte(blackHoleHackCooldownBase + OFFSETS["inf skill G"], 0)
        end
    end
    blackHoleHackCooldownOriginal = nil
    blackHoleHackCooldownBase = nil
end

local function updateEffectiveBlackHoleModes()
    if isBlackHoleEnabled and isAlternatelyEnabled then
        local now = os.time()
        if alternatelyNextSwapAt == 0 then
            alternatelyUseBava = true
            alternatelyNextSwapAt = now + 3
        elseif now >= alternatelyNextSwapAt then
            alternatelyUseBava = not alternatelyUseBava
            alternatelyNextSwapAt = now + 3
        end
        effectiveBavaHackEnabled = alternatelyUseBava
        effectiveKhaosHackEnabled = not alternatelyUseBava
        effectiveMagoHackEnabled = false
        effectiveCookerHackEnabled = false
    elseif isBlackHoleEnabled and isMagoHackEnabled then
        alternatelyNextSwapAt = 0
        effectiveBavaHackEnabled = false
        effectiveKhaosHackEnabled = false
        effectiveMagoHackEnabled = true
        effectiveCookerHackEnabled = false
    else
        alternatelyNextSwapAt = 0
        effectiveBavaHackEnabled = isBavaHackEnabled
        effectiveKhaosHackEnabled = isKhaosHackEnabled
        effectiveMagoHackEnabled = isMagoHackEnabled
        effectiveCookerHackEnabled = isCookerHackEnabled
    end
end

local function restoreMagoHackState()
    if magoHackActiveBase ~= nil then
        writeFloat(magoHackActiveBase + OFFSETS["timer"], 0)
        writeByte(magoHackActiveBase + OFFSETS["inf skill G"], 0)
        writeFloat(magoHackActiveBase + OFFSETS["hide"], 0)
    end
    magoHackActiveBase = nil
end

local function runMagoHackLocks(baseAddr)
    local active = isBlackHoleEnabled and effectiveMagoHackEnabled
    if not active then
        restoreMagoHackState()
        return
    end
    if baseAddr == nil then return end
    local cd0 = readByte(baseAddr + OFFSETS["cooldown 0"])
    if cd0 ~= 20 then
        restoreMagoHackState()
        writeMagoDeniedFile()
        gg.toast("Change to Mago")
        uiBridgeSuppressToastUntil = math.max(uiBridgeSuppressToastUntil, os.time() + 2)
        return
    end
    magoHackActiveBase = baseAddr
    gg.setValues({
        {address = baseAddr + OFFSETS["timer"], flags = gg.TYPE_FLOAT, value = 0.07},
        {address = baseAddr + OFFSETS["hide"], flags = gg.TYPE_FLOAT, value = -5},
        {address = baseAddr + OFFSETS["inf skill G"], flags = gg.TYPE_BYTE, value = 1},
    })
end

local function runBlackHoleHackLocks(baseAddr)
    local active = isBlackHoleEnabled and (effectiveBavaHackEnabled or effectiveKhaosHackEnabled)
    if not active then
        restoreBlackHoleHackCooldown()
        return
    end
    if baseAddr == nil then return end
    if blackHoleHackCooldownBase ~= baseAddr then
        if blackHoleHackCooldownOriginal ~= nil and blackHoleHackCooldownBase ~= nil then
            restoreBlackHoleHackCooldown()
        end
        blackHoleHackCooldownOriginal = readByte(baseAddr + OFFSETS["cooldown 0"])
        blackHoleHackCooldownBase = baseAddr
    end
    local cooldownValue = effectiveBavaHackEnabled and 25 or 29
    gg.setValues({
        {address = baseAddr + OFFSETS["timer"], flags = gg.TYPE_FLOAT, value = 0.98},
        {address = baseAddr + OFFSETS["cooldown 0"], flags = gg.TYPE_BYTE, value = cooldownValue},
        {address = baseAddr + OFFSETS["inf skill G"], flags = gg.TYPE_BYTE, value = 1},
    })
end

local function restoreCookerHackCooldown()
    if cookerHackCooldownOriginal ~= nil and cookerHackCooldownBase ~= nil then
        writeByte(cookerHackCooldownBase + OFFSETS["cooldown 0"], cookerHackCooldownOriginal)
        if not (isKdaBoosterEnabled or (isBlackHoleEnabled and (effectiveBavaHackEnabled or effectiveKhaosHackEnabled or effectiveMagoHackEnabled))) then
            writeByte(cookerHackCooldownBase + OFFSETS["inf skill G"], 0)
        end
    end
    cookerHackCooldownOriginal = nil
    cookerHackCooldownBase = nil
end

local function runCookerHackLocks(baseAddr)
    local active = isBlackHoleEnabled and effectiveCookerHackEnabled
    if not active then
        restoreCookerHackCooldown()
        return
    end
    if baseAddr == nil then return end
    if cookerHackCooldownBase ~= baseAddr then
        if cookerHackCooldownOriginal ~= nil and cookerHackCooldownBase ~= nil then
            restoreCookerHackCooldown()
        end
        cookerHackCooldownOriginal = readByte(baseAddr + OFFSETS["cooldown 0"])
        cookerHackCooldownBase = baseAddr
    end
    gg.setValues({
        {address = baseAddr + OFFSETS["timer"], flags = gg.TYPE_FLOAT, value = 0.48},
        {address = baseAddr + OFFSETS["cooldown 0"], flags = gg.TYPE_BYTE, value = 24},
        {address = baseAddr + OFFSETS["inf skill G"], flags = gg.TYPE_BYTE, value = 1},
    })
end

local function restoreKdaBoosterCooldown()
    if kdaBoosterCooldownOriginal ~= nil and kdaBoosterCooldownBase ~= nil then
        writeByte(kdaBoosterCooldownBase + OFFSETS["cooldown 0"], kdaBoosterCooldownOriginal)
        if not (isBlackHoleEnabled and (effectiveBavaHackEnabled or effectiveKhaosHackEnabled or effectiveMagoHackEnabled or effectiveCookerHackEnabled)) then
            writeByte(kdaBoosterCooldownBase + OFFSETS["inf skill G"], 0)
        end
    end
    kdaBoosterCooldownOriginal = nil
    kdaBoosterCooldownBase = nil
end

local function runKdaBoosterLocks(baseAddr)
    if not isKdaBoosterEnabled then
        restoreKdaBoosterCooldown()
        return
    end
    if baseAddr == nil then return end
    if kdaBoosterCooldownBase ~= baseAddr then
        if kdaBoosterCooldownOriginal ~= nil and kdaBoosterCooldownBase ~= nil then
            restoreKdaBoosterCooldown()
        end
        kdaBoosterCooldownOriginal = readByte(baseAddr + OFFSETS["cooldown 0"])
        kdaBoosterCooldownBase = baseAddr
    end
    gg.setValues({
        {address = baseAddr + OFFSETS["cooldown 0"], flags = gg.TYPE_BYTE, value = 14},
        {address = baseAddr + OFFSETS["inf skill G"], flags = gg.TYPE_BYTE, value = 1},
    })
end

local scanProgress = {
    xaDone = false,
    viewDone = false
}

keepGameGuardianHidden()
gg.toast("Script launched asynchronously. Starting background scan...")

while true do
    if not scanProgress.xaDone then
        gg.toast("[Background] Scanning Xa region (reload/one-punch)...")
        keepGameGuardianHidden()
        if setupXaAddresses() then
            scanProgress.xaDone = true
        else
            gg.toast("[Background] Xa scan failed")
        end
    end

    if not scanProgress.viewDone then
        gg.toast("[Background] Scanning view base (Yaw/Pitch)...")
        keepGameGuardianHidden()
        if setupViewAddresses() then
            scanProgress.viewDone = true
        else
            gg.toast("[Background] View scan failed")
        end
    end

    if scanProgress.xaDone and scanProgress.viewDone then
        break
    end
    gg.sleep(100)
end

gg.toast("MCO Remote bridge ready")
keepGameGuardianHidden()
syncStatusFile(0, nil)

while true do
    keepGameGuardianHidden()
    if not ensureTargetSelected() then
        gg.sleep(800)
        goto continue_main
    end

    applyUiBridgeCommand()

    if pendingSelfScan then
        pendingSelfScan = false
        restoreBlackHoleHackCooldown()
        restoreCookerHackCooldown()
        restoreMagoHackState()
        restoreKdaBoosterCooldown()
        if isBlackHoleFixedEnabled then
            isBlackHoleFixedEnabled = false
            blackHoleFixedX = nil
            blackHoleFixedY = nil
            blackHoleFixedZ = nil
            writeBaseChangedFile()
        end
        currentBaseAddr = nil
        scanRange = nil
        rangeFailCount = 0
        enemyPlayers = {}
        lastEnemyScanList = {}
        lastEnemyScanMap = {}
        last_mago = nil
        last_yspeed = nil
        syncStatusFile(0, nil)
        gg.toast("Self scan starting...")
        gg.sleep(100)
        goto continue_main
    end

    local baseAddr = currentBaseAddr
    if baseAddr ~= nil then
        local chk = readByte(baseAddr + OFFSETS["check"])
        if chk == nil or chk == 0 then
            baseAddr = nil
            currentBaseAddr = nil
        end
    end

    if baseAddr == nil then
        restoreBlackHoleHackCooldown()
        restoreCookerHackCooldown()
        restoreMagoHackState()
        restoreKdaBoosterCooldown()
        if isBlackHoleFixedEnabled then
            isBlackHoleFixedEnabled = false
            blackHoleFixedX = nil
            blackHoleFixedY = nil
            blackHoleFixedZ = nil
            writeBaseChangedFile()
        end

        enemyPlayers = {}
        lastEnemyScanList = {}
        lastEnemyScanMap = {}
        syncStatusFile(0, nil)

        local foundBase = discoverBaseFromBss()

        if not foundBase then
            gg.toast("Searching base...")
            gg.sleep(700)
            goto continue_main
        end

        currentBaseAddr = foundBase
        baseAddr = foundBase
        local idVal = readDword(baseAddr) or 0
        syncStatusFile(idVal, baseAddr)

        local newBase = baseAddr & 0xFFFF000000
        scanRange = { min = newBase, max = newBase + 0xFFFFFF }
        rangeFailCount = 0
        enemyPlayers = {}
        last_mago = nil
        last_yspeed = nil
        scanAndFilterEnemies()
    else
        local idVal = readDword(baseAddr) or 0
        syncStatusFile(idVal, baseAddr)
    end

    local checkAddr = baseAddr + OFFSETS["check"]
    local nextMyBasePollAt = 0

    while true do
        keepGameGuardianHidden()
        if not ensureTargetSelected() then
            gg.sleep(800)
            break
        end

        applyUiBridgeCommand()
        local idVal = readDword(baseAddr) or 0
        syncStatusFile(idVal, baseAddr)
        updateEffectiveBlackHoleModes()
        updateEffectiveWeaponModes(baseAddr)

        local nowClock = os.clock()
        if nowClock >= nextMyBasePollAt then
            nextMyBasePollAt = nowClock + 0.10
            local observed = discoverBaseFromBss()
            if observed ~= nil and observed ~= baseAddr then
                if isBlackHoleFixedEnabled then
                    isBlackHoleFixedEnabled = false
                    blackHoleFixedX = nil
                    blackHoleFixedY = nil
                    blackHoleFixedZ = nil
                    writeBaseChangedFile()
                end
                baseAddr = observed
                currentBaseAddr = observed
                checkAddr = baseAddr + OFFSETS["check"]
                local newBase = baseAddr & 0xFFFF000000
                scanRange = { min = newBase, max = newBase + 0xFFFFFF }
                rangeFailCount = 0
                enemyRoomFound = false
                enemyRoomBase = nil
                enemyPlayers = {}
                lastEnemyScanList = {}
                lastEnemyScanMap = {}
                last_mago = nil
                last_yspeed = nil
                scanAndFilterEnemies()
            end
        end

        if pendingSelfScan then
            pendingSelfScan = false
            restoreBlackHoleHackCooldown()
            restoreCookerHackCooldown()
            restoreMagoHackState()
            restoreKdaBoosterCooldown()
            if isBlackHoleFixedEnabled then
                isBlackHoleFixedEnabled = false
                blackHoleFixedX = nil
                blackHoleFixedY = nil
                blackHoleFixedZ = nil
                writeBaseChangedFile()
            end
            currentBaseAddr = nil
            scanRange = nil
            rangeFailCount = 0
            enemyPlayers = {}
            syncStatusFile(0, nil)
            gg.toast("Self scan starting...")
            break
        end

        local byteVal = readByte(checkAddr)
        if byteVal == nil or byteVal == 0 then
            gg.toast("Address lost → switching to rescan")
            restoreBlackHoleHackCooldown()
            restoreCookerHackCooldown()
            restoreMagoHackState()
            restoreKdaBoosterCooldown()
            if isBlackHoleFixedEnabled then
                isBlackHoleFixedEnabled = false
                blackHoleFixedX = nil
                blackHoleFixedY = nil
                blackHoleFixedZ = nil
                writeBaseChangedFile()
            end
            currentBaseAddr = nil
            enemyPlayers = {}
            syncStatusFile(0, nil)
            break
        end

        if gg.isVisible() then
            keepGameGuardianHidden()
            gg.toast("Use the MCO Remote floating menu")
            gg.sleep(200)
        end

        if isShootEnabled then runShootMode(baseAddr) end
        if isSpeedEnabled then runSpeedMode(baseAddr) end
        runKdaBoosterLocks(baseAddr)
        runMagoHackLocks(baseAddr)
        runBlackHoleHackLocks(baseAddr)
        runCookerHackLocks(baseAddr)
        runAdvancedCombatFeatures(baseAddr)

        -- Poll enemy pointer at ~50ms intervals (with parity filter)
        local ptrClock = os.clock()
        if enemyRoomFound and ptrClock >= nextEnemyPtrPoll then
            nextEnemyPtrPoll = ptrClock + 0.05
            local eb, eid = readEnemyFromRoom(enemyRoomBase)
            if eb and eid then
                local my0C8 = readByte(currentBaseAddr + 0x0C8) or 0
                local enemy0C8 = readByte(eb + 0x0C8) or 0
                if isAllEnemyEnabled or (my0C8 % 2) ~= (enemy0C8 % 2) then
                    local found = false
                    for _, e in ipairs(enemyPlayers) do
                        if e.id == eid then
                            e.base = eb
                            found = true
                            break
                        end
                    end
                    if not found then
                        local ename = readString(eb + 0x090, 100)
                        if ename == "" then ename = "Unknown" end
                        table.insert(enemyPlayers, {base = eb, id = eid, name = ename})
                        -- Immediately write to UI file so it reflects right away
                        local out = {}
                        local seen = {}
                        for _, pe in ipairs(enemyPlayers) do
                            if not seen[pe.id] then
                                seen[pe.id] = true
                                local eEnabled = enemyToggleStates[pe.id]
                                if eEnabled == nil then eEnabled = true end
                                table.insert(out, {id = pe.id, name = pe.name, enabled = eEnabled})
                            end
                        end
                        writeEnemyListFile(out)
                        nextEnemyListWrite = os.time() + 1.0
                    end
                end
            end
        end

        -- Write enemy list file periodically so UI reflects changes
        local listClock = os.time()
        if enemyRoomFound and listClock >= nextEnemyListWrite then
            nextEnemyListWrite = listClock + 1.0
            local out = {}
            local seen = {}
            for _, e in ipairs(enemyPlayers) do
                if not seen[e.id] then
                    seen[e.id] = true
                    local eEnabled = enemyToggleStates[e.id]
                    if eEnabled == nil then eEnabled = true end
                    table.insert(out, {id = e.id, name = e.name, enabled = eEnabled})
                end
            end
            writeEnemyListFile(out)
        end

        if isSpeedEnabled then
            gg.sleep(1)
        elseif effectiveAimAssistEnabled or isAimBotEnabled or isBlackHoleEnabled or isKdaBoosterEnabled then
            gg.sleep(10)
        else
            gg.sleep(20)
        end
    end
    ::continue_main::
end