local name, Watch = ...
local _, class = UnitClass("player")
if class ~= "HUNTER" then return end
Watch.enabled = true

local secret = issecretvalue or function() return false end
local function plain(value)
    if not secret(value) then return value end
end
local function safe(fn, ...)
    if not fn then return end
    local ok, a, b, c, d, e, f, g = pcall(fn, ...)
    if ok then return plain(a), plain(b), plain(c), plain(d), plain(e), plain(f), plain(g) end
end

Watch.icon = "Interface\\Icons\\INV_Weapon_Bow_07"
Watch.contexts = {
    {"world", "Open world"}, {"resting", "City / Inn (resting)"},
    {"party", "Dungeon"}, {"raid", "Raid"}, {"pvp", "Battleground / Arena"},
}
local aspectDefaults = {
    world = "off", resting = "off", party = 13165, raid = 13165,
}
local defaults = {
    combatOnly = true, hideMounted = true, aspectSound = true, trueshotReminder = true,
    battlegroundHawkReminder = true,
    autoTrack = true, trackNPCs = false, combatTrack = false, pvpTracking = "humanoids",
    trackingLocked = false, trackingDelayMs = 1000,
    feignAlert = true, feignSound = true, ammoAlert = true, ammoSound = true,
    ammoOutOfCombatOnly = true,
    petPresenceAlert = false, petHappinessAlert = true, petGrowlAlert = true, petSound = true,
    ammoThreshold = 1000, iconSize = 44, x = 0, y = 160,
}
Watch.criticalAmmoThreshold = 400
Watch.numericRanges = {
    ammoThreshold = {1, 10000},
}

function Watch.DefaultValue(key)
    return aspectDefaults[key] or defaults[key]
end

function Watch.ClampNumber(key, value)
    local range = Watch.numericRanges[key]
    return math.max(range[1], math.min(range[2], math.floor(value)))
end
Watch.trackingDelays = {500, 1000, 2000}
Watch.iconSizes = {24, 32, 40, 44, 48, 56, 64, 72, 80}
local trueshotID = 19506
local trueshotRanks = {[19506] = true, [20905] = true, [20906] = true}
local knowsTrueshot
local aspectIDs = {13165, 13163, 5118, 13159, 13161, 20043, 34074, 61846, 82661, 109260}
local aspectLabels = {
    [13165] = "Aspect of the Hawk", [13163] = "Aspect of the Monkey",
    [5118] = "Aspect of the Cheetah", [13159] = "Aspect of the Pack",
    [13161] = "Aspect of the Beast", [20043] = "Aspect of the Wild",
    [34074] = "Aspect of the Viper", [61846] = "Aspect of the Dragonhawk",
    [82661] = "Aspect of the Fox", [109260] = "Aspect of the Iron Hawk",
}
local rankedAspects = {
    [14318] = 13165, [14319] = 13165, [14320] = 13165, [14321] = 13165,
    [14322] = 13165, [25296] = 13165, [27044] = 13165, [49051] = 13165, [49052] = 13165,
    [20190] = 20043, [27045] = 20043, [49071] = 20043,
}
local trackingIDs = {[1] = 1494, [2] = 19879, [3] = 19878, [4] = 19880,
                     [5] = 19882, [6] = 19884, [7] = 19883}
local pvpTrackingIDs = {humanoids = trackingIDs[7], hidden = 19885}
local creatureNames = {
    Beast = 1, Dragonkin = 2, Demon = 3, Elemental = 4, Giant = 5, Undead = 6, Humanoid = 7,
    Wildtier = 1, Drachkin = 2, ["Dämon"] = 3, Elementar = 4, Riese = 5, Untoter = 6,
}
local aspectByName, knownAspects, trackedByName, trackedByID = {}, {}, {}, {}
local events = CreateFrame("Frame")
local db

local function spellName(id)
    return safe(C_Spell.GetSpellName, id)
end

local function refreshSpells()
    wipe(aspectByName)
    wipe(knownAspects)
    wipe(trackedByName)
    wipe(trackedByID)
    Watch.aspects = {}
    Watch.hasAspect = false
    local learned = {}
    local bank = Enum.SpellBookSpellBank.Player
    for line = 1, safe(C_SpellBook.GetNumSpellBookSkillLines) or 0 do
        local skill = safe(C_SpellBook.GetSpellBookSkillLineInfo, line)
        if skill then
            for slot = skill.itemIndexOffset + 1, skill.itemIndexOffset + skill.numSpellBookItems do
                local label = safe(C_SpellBook.GetSpellBookItemName, slot, bank)
                if label then learned[label] = true end
            end
        end
    end
    knowsTrueshot = learned[spellName(trueshotID)]
    for id in pairs(trueshotRanks) do
        knowsTrueshot = knowsTrueshot or safe(C_SpellBook.IsSpellKnown, id)
            or safe(IsPlayerSpell, id) or safe(IsSpellKnown, id)
    end
    for _, id in ipairs(aspectIDs) do
        local label = spellName(id)
        if label then
            aspectByName[label] = id
            local known = learned[label] or safe(C_SpellBook.IsSpellKnown, id)
                or safe(IsPlayerSpell, id) or safe(IsSpellKnown, id)
            Watch.aspects[#Watch.aspects + 1] = {id, aspectLabels[id], known}
            if known then
                knownAspects[id] = true
                Watch.hasAspect = true
            end
        end
    end
    trackedByID[pvpTrackingIDs.hidden] = true
    for _, id in pairs(trackingIDs) do trackedByID[id] = true end
    for id in pairs(trackedByID) do
        local label = spellName(id)
        if label then trackedByName[label] = id end
    end
end

local function ping(enabled)
    if enabled then PlaySound(SOUNDKIT.RAID_WARNING or 8959, "Master") end
end

local hud = CreateFrame("Frame", nil, UIParent)
hud:SetSize(defaults.iconSize, defaults.iconSize)
hud:SetFrameStrata("HIGH")
hud:SetClampedToScreen(true)
hud:SetMovable(true)
hud:RegisterForDrag("LeftButton")
local aspectIcon = hud:CreateTexture(nil, "ARTWORK")
aspectIcon:SetAllPoints()
local ok, proc = pcall(CreateFrame, "Frame", nil, hud, "ActionButtonSpellAlertTemplate")
local pulse
if ok and proc and proc.ProcStartAnim and proc.ProcLoop then
    proc:SetPoint("CENTER", hud, "CENTER")

    proc:Hide()
else
    if ok and proc then proc:Hide() end
    proc = nil
    pulse = aspectIcon:CreateAnimationGroup()
    pulse:SetLooping("BOUNCE")
    local fade = pulse:CreateAnimation("Alpha")
    fade:SetFromAlpha(1)
    fade:SetToAlpha(0.65)
    fade:SetDuration(0.65)
end

local function animateAlert(show)
    if proc then
        if show and not proc:IsShown() then
            proc:Show()
            proc.ProcStartAnim:Play()
        elseif not show and proc:IsShown() then
            proc:Hide()
            proc.ProcStartAnim:Stop()
            proc.ProcLoop:Stop()
        end
    elseif show then
        if not pulse:IsPlaying() then pulse:Play() end
    else
        pulse:Stop()
    end
end

hud:Hide()

local function placeHUD()
    hud:ClearAllPoints()
    hud:SetPoint("CENTER", UIParent, "CENTER", db.x, db.y)
end
hud:SetScript("OnDragStart", function(self) self:StartMoving() end)
hud:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local x, y = self:GetCenter()
    local cx, cy = UIParent:GetCenter()
    if x and cx then db.x, db.y = x - cx, y - cy end
    placeHUD()
end)

local activeAspect, previewAspect, pendingAspect, activeTrueshot
local dismissedAspect, dismissedContext
local unlocked = false
local dismountUntil = 0
local function render()
    local moveIcon = unlocked and (safe(C_Spell.GetSpellTexture, 13165) or Watch.icon)
    local hideReminder = db.hideMounted and (IsMounted() or GetTime() < dismountUntil)
    local texture = previewAspect or moveIcon
    if not texture and not hideReminder then texture = activeAspect or activeTrueshot end
    if texture then aspectIcon:SetTexture(texture) end
    hud:SetShown(not not texture)
    hud:EnableMouse(unlocked or (activeAspect ~= nil and not hideReminder and previewAspect == nil))
    animateAlert(not not texture)
end

local function announce(alert, message, chatMessage, sound)
    local text = ("HunterWatch %s: %s"):format(alert, message)
    RaidNotice_AddMessage(RaidWarningFrame, text, ChatTypeInfo.RAID_WARNING, 6)
    DEFAULT_CHAT_FRAME:AddMessage("HunterWatch: " .. chatMessage, 1, 1, 1)
    ping(sound)
end

local feignMessage = "Still targeted"
local feignChat = "A creature is still targeting you after Feign Death."

local function aspectTexture(expected)
    if aspectLabels[expected] then
        return safe(C_Spell.GetSpellTexture, expected)
    end
    for _, aspect in ipairs(Watch.aspects) do
        if aspect[3] then return safe(C_Spell.GetSpellTexture, aspect[1]) end
    end
    return safe(C_Spell.GetSpellTexture, aspectIDs[1])
end

local function expectedAspect()
    local context = Watch.Context()
    if context == "pvp" then
        local _, instanceType = IsInInstance()
        return instanceType == "pvp" and db.battlegroundHawkReminder and 13165 or "off"
    end
    return db[context]
end

local previewTimer
function Watch.Test(kind)
    if kind == "feign" then
        announce("Feign Death Alert", feignMessage .. " (test)", "Test · " .. feignChat, db.feignSound)
    elseif kind == "pet" then
        announce("Pet Alert", "Pet below Happy (test)", "Test · Feed your pet to reach Happy (125% damage).", db.petSound)
    elseif kind == "ammo" then
        announce("Ammo Alert", "50 shots left (test)", "Test · You have 50 shots left in your ammo bag.", db.ammoSound)
    else
        local texture = aspectTexture(expectedAspect())
        if not texture then return end
        if previewTimer then previewTimer:Cancel() end
        previewAspect = texture
        ping(db.aspectSound)
        render()
        previewTimer = C_Timer.NewTimer(4, function()
            previewAspect = nil
            previewTimer = nil
            render()
        end)
    end
end
function Watch.SetIconSize()
    local size = db.iconSize
    hud:SetSize(size, size)
    if proc then proc:SetSize(size * 1.4, size * 1.4) end
end

function Watch.ToggleMove()
    unlocked = not unlocked
    if not unlocked then hud:StopMovingOrSizing() end
    render()
    return unlocked
end
function Watch.ResetPosition()
    db.x, db.y = defaults.x, defaults.y
    placeHUD()
end

function Watch.Context()
    local _, kind = IsInInstance()
    if kind == "arena" or kind == "pvp" then return "pvp" end
    if kind == "raid" or kind == "party" then return kind end
    if IsResting() then return "resting" end
    return "world"
end

local function aspectID(id)
    return aspectLabels[id] and id or rankedAspects[id] or (id and aspectByName[spellName(id)])
end

-- Returns an aspect ID, false for a readable absence, or nil for hidden data.
local function readAspect()
    local function directAspect(id, canonical)
        local aura = safe(C_UnitAuras.GetPlayerAuraBySpellID, id)
        if not aura then return end
        local instance = plain(aura.auraInstanceID)
        if canonical == 13165 then return canonical, instance end
        local source = plain(aura.sourceUnit)
        if source then
            if source == "player" or safe(UnitIsUnit, source, "player") == true then return canonical, instance end
        else
            local own = plain(aura.isFromPlayerOrPlayerPet)
            if own == true or (own == nil and canonical ~= 13159 and canonical ~= 20043) then
                return canonical, instance
            end
        end
    end
    for _, id in ipairs(aspectIDs) do
        local found, instance = directAspect(id, id)
        if found then return found, "buff by spell ID", instance end
    end
    for id, canonical in pairs(rankedAspects) do
        local found, instance = directAspect(id, canonical)
        if found then return found, "ranked buff by spell ID", instance end
    end

    local hawkName = spellName(13165)
    local hawkAura = hawkName and safe(C_UnitAuras.GetAuraDataBySpellName, "player", hawkName, "HELPFUL")
    if hawkAura then return 13165, "buff by spell name", plain(hawkAura.auraInstanceID) end

    local function scanHelpful(filter)
        local uncertain = false
        for index = 1, 255 do
            local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, "player", index, filter)
            if not ok or secret(aura) then return nil end
            if not aura then
                if not uncertain then return false end
                return nil
            end
            local id = plain(aura.spellId)
            local label = plain(aura.name)
            local aspect = aspectID(id) or aspectByName[label]
            if aspect and (aspect ~= 13159 and aspect ~= 20043 or plain(aura.sourceUnit) == "player") then
                return aspect, plain(aura.auraInstanceID)
            end
            if not label and not id then uncertain = true end
        end
    end

    local found, instance = scanHelpful("HELPFUL|PLAYER")
    if found then return found, "own buff", instance end
    local anyHelpful, helpfulInstance = scanHelpful("HELPFUL")
    if anyHelpful then return anyHelpful, "buff", helpfulInstance end

    for index = 1, safe(GetNumShapeshiftForms) or 0 do
        local _, active, _, spellID = safe(GetShapeshiftFormInfo, index)
        local aspect = active and aspectID(spellID)
        if aspect then return aspect, "stance bar" end
    end
    if found == false or anyHelpful == false then return false end
end

local lastAspect, lastAspectAt, lastAspectSource
local lastAspectInstance, removedAspectInstance
local function observedAspect()
    local aspect, source, instance = readAspect()
    local now = GetTime()
    if (not aspect or source == "stance bar") and lastAspectInstance
        and C_UnitAuras.GetAuraDataByAuraInstanceID then
        local ok, aura = pcall(C_UnitAuras.GetAuraDataByAuraInstanceID, "player", lastAspectInstance)
        if ok and not secret(aura) and aura == nil then
            removedAspectInstance, lastAspectInstance = lastAspectInstance, nil
            lastAspect, lastAspectAt, lastAspectSource = false, GetTime(), "aspect buff removed"
        end
    end

    if removedAspectInstance and (instance == removedAspectInstance or source == "stance bar") then
        aspect = nil
    end
    if aspect == nil and removedAspectInstance then return false, "aspect buff removed" end
    if aspect ~= nil then
        if instance or aspect ~= lastAspect then lastAspectInstance = instance end
        if instance then removedAspectInstance = nil end
        lastAspect, lastAspectAt, lastAspectSource = aspect, now, "recent reading"
        return aspect, source
    end
    if lastAspectAt and now - lastAspectAt <= 3 then return lastAspect, lastAspectSource end
end

local aspectSettlingUntil = 0
local bgCheetahHint = false
local wasMounted = false
local recoveringFromDeath = false
local reviveTimer
local hiddenAuraStatus = "Aura data hidden by WoW"

local function auraHidden(spellID)
    return C_Secrets and safe(C_Secrets.ShouldSpellAuraBeSecret, spellID) == true
end

local function aspectAuraHidden(expected)
    if expected ~= "any" then return auraHidden(expected) end
    for id in pairs(knownAspects) do
        if auraHidden(id) then return true end
    end
    return false
end

local function aspectStatus()
    local expected = expectedAspect()
    if expected == "off" then return expected, "reminder disabled here" end
    if safe(UnitIsDeadOrGhost, "player") then return expected, "player is dead" end
    if recoveringFromDeath then return expected, "waiting for buffs after revival" end
    if aspectAuraHidden(expected) then
        local _, instanceType = IsInInstance()
        if expected == 13165 and knownAspects[expected] and instanceType == "pvp"
            and bgCheetahHint
            and (not db.combatOnly or InCombatLockdown())
            and (not db.hideMounted or (not IsMounted() and GetTime() >= dismountUntil)) then
            return expected, "Cheetah cast in battleground; aura data hidden by WoW", true
        end
        return expected, hiddenAuraStatus
    end
    local pending = pendingAspect == expected
    if db.hideMounted and IsMounted() then return expected, "mounted", pending end
    local settling = GetTime() < aspectSettlingUntil
    local actual, source
    if not settling then actual, source = observedAspect() end

    if actual and (expected == "any" or expected == actual) then
        return expected, ("%s active (%s)"):format(aspectLabels[actual], source), false, true
    end
    if pending then
        local reason = actual and (aspectLabels[actual] .. " active") or "waiting for aspect confirmation"
        return expected, reason .. "; warning remains active", true
    end

    if db.combatOnly and not InCombatLockdown() then return expected, "combat only" end
    if safe(UnitOnTaxi, "player") or safe(UnitInVehicle, "player") then
        return expected, "on a flight path or in a vehicle"
    end
    if settling then return expected, "aspect change settling" end
    if expected == "any" and not Watch.hasAspect then return expected, "no learned aspect" end
    if expected ~= "any" and not knownAspects[expected] then return expected, "required aspect not learned" end
    if actual == nil then return expected, "aspect data unavailable" end
    if actual then
        return expected, ("%s active (%s), requested aspect missing"):format(aspectLabels[actual], source), true
    end
    return expected, source and "no active aspect (recent reading)" or "no active aspect", true
end

local function trueshotStatus()
    if not knowsTrueshot then return "not learned" end
    if not db.trueshotReminder then return "reminder disabled" end
    local _, instanceType = IsInInstance()
    if instanceType == "arena" then return "reminder disabled in arenas" end
    if auraHidden(trueshotID) then return hiddenAuraStatus end
    if recoveringFromDeath or safe(UnitIsDeadOrGhost, "player") then
        return "waiting until revival"
    end
    if db.hideMounted and (IsMounted() or GetTime() < dismountUntil) then return "mounted" end
    if safe(UnitOnTaxi, "player") or safe(UnitInVehicle, "player") then return "on a flight path or in a vehicle" end

    for id in pairs(trueshotRanks) do
        if safe(C_UnitAuras.GetPlayerAuraBySpellID, id) then return "active" end
    end
    local label = spellName(trueshotID)
    if label and safe(C_UnitAuras.GetAuraDataBySpellName, "player", label, "HELPFUL") then
        return "active"
    end
    local auras = safe(C_UnitAuras.GetUnitAuras, "player", "HELPFUL")
    if type(auras) ~= "table" then return "aura data unavailable" end
    local uncertain = false
    for _, value in ipairs(auras) do
        local aura = plain(value)
        local id = aura and plain(aura.spellId)
        local auraName = aura and plain(aura.name)
        if trueshotRanks[id] or (label and auraName == label) then return "active" end
        if not id and not auraName then uncertain = true end
    end
    if uncertain then return "aura data unavailable" end
    if instanceType ~= "pvp" and instanceType ~= "party" and not InCombatLockdown() then
        return "missing; reminder only in battlegrounds, dungeons or combat"
    end
    return "missing", true
end

local function updateAspect()
    local previousIcon = activeAspect or activeTrueshot
    local expected, _, missing, satisfied = aspectStatus()
    if not db.battlegroundHawkReminder or (satisfied and expected == 13165) then
        bgCheetahHint = false
    end
    if dismissedAspect and (satisfied or expected ~= dismissedAspect or Watch.Context() ~= dismissedContext) then
        dismissedAspect, dismissedContext = nil, nil
    end
    local texture = missing and not dismissedAspect and aspectTexture(expected) or nil
    pendingAspect = texture and expected or nil
    activeAspect = texture
    local _, missingTrueshot = trueshotStatus()
    activeTrueshot = missingTrueshot and safe(C_Spell.GetSpellTexture, trueshotID) or nil
    local icon = activeAspect or activeTrueshot
    if icon and icon ~= previousIcon then ping(db.aspectSound) end
    render()
end

local function beginAspectRecovery()
    recoveringFromDeath = true
    bgCheetahHint = false
    if reviveTimer then
        reviveTimer:Cancel()
        reviveTimer = nil
    end
    dismissedAspect, dismissedContext = nil, nil
    lastAspect, lastAspectAt, lastAspectSource = nil, nil, nil
    lastAspectInstance, removedAspectInstance = nil, nil
    updateAspect()
end

local function checkAfterRevive()
    if not recoveringFromDeath then return end
    if reviveTimer then reviveTimer:Cancel() end
    reviveTimer = C_Timer.NewTimer(0.55, function()
        reviveTimer = nil
        if safe(UnitIsDeadOrGhost, "player") ~= false then return end
        recoveringFromDeath = false
        updateAspect()
        Watch.UpdatePet()
    end)
end

hud:SetScript("OnMouseUp", function(_, button)
    if button ~= "LeftButton" or unlocked or previewAspect or not pendingAspect then return end
    dismissedAspect, dismissedContext = pendingAspect, Watch.Context()
    if pendingAspect == 13165 and dismissedContext == "pvp" then bgCheetahHint = false end
    updateAspect()
end)

local function updateMountState()
    local mounted = IsMounted()
    if wasMounted and not mounted then
        lastAspectAt = nil
        local grace = expectedAspect() == 5118 and 2 or 0.45
        dismountUntil = GetTime() + grace
        aspectSettlingUntil = math.max(aspectSettlingUntil, dismountUntil)
        C_Timer.After(grace + 0.01, updateAspect)
    end
    wasMounted = mounted
    updateAspect()
end

Watch.UpdateAspect = updateAspect

local auraRecheck
local function updatePlayerAuras(updateInfo)
    local update = plain(updateInfo)
    local removed = update and plain(update.removedAuraInstanceIDs)
    if lastAspectInstance and removed then
        for _, instance in ipairs(removed) do
            if plain(instance) == lastAspectInstance then
                lastAspect, lastAspectAt, lastAspectSource = false, GetTime(), "aspect buff removed"
                removedAspectInstance, lastAspectInstance = lastAspectInstance, nil
                break
            end
        end
    end

    local added = update and plain(update.addedAuras)
    for _, value in ipairs(added or {}) do
        local aura = plain(value)
        if aura and plain(aura.isHelpful) == true then
            local aspect = aspectID(plain(aura.spellId)) or aspectByName[plain(aura.name)]
            if aspect and (aspect ~= 13159 and aspect ~= 20043 or plain(aura.sourceUnit) == "player") then
                lastAspect, lastAspectAt, lastAspectSource = aspect, GetTime(), "buff update"
                lastAspectInstance = plain(aura.auraInstanceID)
                removedAspectInstance = nil
                break
            end
        end
    end
    updateAspect()
    if not auraRecheck then
        auraRecheck = C_Timer.NewTimer(0.15, function()
            auraRecheck = nil
            updateAspect()
        end)
    end
end

local function checkAspectAfterCast(aspect)
    local _, instanceType = IsInInstance()
    if aspect == 13165 then
        bgCheetahHint = false
    elseif aspect == 5118 and instanceType == "pvp" and db.battlegroundHawkReminder then
        bgCheetahHint = true
        dismissedAspect, dismissedContext = nil, nil
    end
    removedAspectInstance = nil
    if aspect ~= lastAspect then lastAspectInstance = nil end
    local now = GetTime()
    lastAspect, lastAspectAt, lastAspectSource = aspect, now, "recent cast"
    aspectSettlingUntil = math.max(aspectSettlingUntil, now + 0.35)
    updateAspect()
    C_Timer.After(0.36, updateAspect)
    C_Timer.After(3.05, updateAspect)
end

local function trackingEntries()
    local entries = {}
    local count = safe(C_Minimap.GetNumTrackingTypes) or 0
    for index = 1, count do
        local value, _, active, _, _, id = safe(C_Minimap.GetTrackingInfo, index)
        local label = value
        if type(value) == "table" then
            label, active, id = plain(value.name), plain(value.active), plain(value.spellID)
        end
        id = trackedByID[id] and id or trackedByName[label]
        if id and active ~= nil then entries[id] = {index, active == true or active == 1} end
    end
    return entries
end

local generation = 0
local targetChangedAt
local waitForNewTarget = false
local inPvPInstance = false
local managedPvPTracking = {}
local activePvPTracking
local pvpExitAt
local pvpClearTimer
local function wantedTracking()
    local pvpTracking = pvpTrackingIDs[db.pvpTracking]
    local _, instanceType = IsInInstance()
    if instanceType == "arena" then return nil, nil, "automatic tracking disabled in arenas" end
    if instanceType == "pvp" then
        if not pvpTracking then return nil, nil, "PvP tracking disabled" end
        return pvpTracking, true, "battleground"
    end
    if waitForNewTarget then return nil, nil, "waiting for a new target after PvP" end
    if safe(UnitExists, "target") ~= true then return nil, nil, "no readable target" end
    if safe(UnitIsDeadOrGhost, "target") ~= false then
        return nil, nil, "target is dead or its status is unavailable"
    end
    local attackable = safe(UnitCanAttack, "player", "target")
    local isPlayer = safe(UnitIsPlayer, "target")
    if isPlayer == nil or attackable == nil then return nil, nil, "target data unavailable" end
    if isPlayer then
        if not attackable then return nil, nil, "player target is not attackable" end
        if not pvpTracking then return nil, nil, "PvP tracking disabled" end
        return pvpTracking, true, "hostile player"
    end
    if not db.autoTrack then return nil, nil, "target matching disabled" end
    if not attackable and (not db.trackNPCs or safe(UnitPlayerControlled, "target") ~= false) then
        return nil, nil, "target is not attackable"
    end
    if db.trackingLocked then return nil, nil, "creature tracking locked" end
    if InCombatLockdown() and not db.combatTrack then
        return nil, nil, "creature combat switching disabled"
    end
    local creature, typeID = safe(UnitCreatureType, "target")
    local wanted = trackingIDs[typeID or creatureNames[creature]]
    if not wanted then
        return nil, nil, (creature or typeID) and "no tracking for this type" or "creature type unavailable"
    end
    return wanted, isPlayer, creature
end

local function updateTracking()
    generation = generation + 1
    local current = generation
    local _, instanceType = IsInInstance()
    if instanceType == "arena" then return end
    local pvpHere = instanceType == "pvp"
    if inPvPInstance ~= pvpHere then
        inPvPInstance = pvpHere
        activePvPTracking = nil
        if pvpHere then
            waitForNewTarget = false
            pvpExitAt = nil
            wipe(managedPvPTracking)
            if pvpClearTimer then
                pvpClearTimer:Cancel()
                pvpClearTimer = nil
            end
        else
            waitForNewTarget = true
            pvpExitAt = next(managedPvPTracking) and GetTime() or nil
        end
    end
    if pvpExitAt then
        -- Tracking can be unavailable or restored by the client during the zone load.
        if InCombatLockdown() or pvpClearTimer then return end
        local elapsed = GetTime() - pvpExitAt
        local entries = trackingEntries()
        local needsConfirmation = false
        for id in pairs(managedPvPTracking) do
            local entry = entries[id]
            if not entry or entry[2] then needsConfirmation = true end
        end
        if elapsed < 2 or (elapsed < 4 and needsConfirmation) then
            pvpClearTimer = C_Timer.NewTimer(0.35, function()
                pvpClearTimer = nil
                updateTracking()
            end)
        else
            pvpExitAt = nil
        end
        for id in pairs(managedPvPTracking) do
            local entry = entries[id]
            if entry and entry[2] then pcall(C_Minimap.SetTracking, entry[1], false) end
        end
        if pvpClearTimer then return end
        wipe(managedPvPTracking)
    end
    if targetChangedAt and not pvpHere then
        local remaining = db.trackingDelayMs / 1000 - (GetTime() - targetChangedAt)
        if remaining > 0 then
            C_Timer.After(remaining + 0.01, function()
                if current == generation then updateTracking() end
            end)
            return
        end
    end
    local wanted, isPlayer = wantedTracking()
    if not wanted then return end

    local function confirm(retry)
        if current ~= generation or wantedTracking() ~= wanted then return end
        local entries = trackingEntries()
        local entry = entries[wanted]
        if not entry then return end
        if pvpHere then activePvPTracking = entry[2] and wanted or nil end
        if not entry[2] then
            if retry then
                pcall(C_Minimap.SetTracking, entry[1], true)
                C_Timer.After(0.25, function() confirm(false) end)
            end
            return
        end
        for id, other in pairs(entries) do
            if id ~= wanted and other[2] then pcall(C_Minimap.SetTracking, other[1], false) end
        end
    end

    local entry = trackingEntries()[wanted]
    if not entry then return end
    if pvpHere then managedPvPTracking[wanted] = true end
    if entry[2] then
        confirm(false)
        return
    end
    pcall(C_Minimap.SetTracking, entry[1], true)
    C_Timer.After(0.25, function() confirm(false) end)
    if isPlayer then C_Timer.After(1.6, function() confirm(true) end) end
end

local function trackingTargetChanged()
    local pvpHere = Watch.Context() == "pvp"
    if not pvpHere and not inPvPInstance and safe(UnitExists, "target") == true then
        waitForNewTarget = false
    end
    targetChangedAt = GetTime()
    updateTracking()
end

local function pvpTrackingChanged()
    local wanted = pvpTrackingIDs[db.pvpTracking]
    local _, instanceType = IsInInstance()
    if not wanted or instanceType ~= "pvp" then return end
    local entry = trackingEntries()[wanted]
    if not entry then return end
    local wasActive = activePvPTracking == wanted
    activePvPTracking = entry[2] and wanted or nil
    if wasActive and not activePvPTracking then updateTracking() end
end

local ammoStatus, warnedAmmo
local countedAmmo, lowAmmoWarned, criticalAmmoWarned
local function warnAmmo(status, ammo, message, chatMessage)
    if status == ammoStatus and ammo == warnedAmmo then return end
    ammoStatus, warnedAmmo = status, ammo
    announce("Ammo Alert", message, chatMessage, db.ammoSound)
end

local function countAmmoInBags(ammo, bagSubclass)
    local found, readable, total = false, true, 0
    for bag = Enum.BagIndex.Bag_1, Enum.BagIndex.Bag_4 do
        local slot = safe(C_Container.ContainerIDToInventoryID, bag)
        local bagItem = slot and safe(GetInventoryItemID, "player", slot)
        if bagItem then
            local _, _, _, _, _, class, subclass = safe(C_Item.GetItemInfoInstant, bagItem)
            if class == Enum.ItemClass.Quiver and subclass == bagSubclass then
                found = true
                if ammo then
                    local slots = safe(C_Container.GetContainerNumSlots, bag)
                    if not slots or slots == 0 then readable = false end
                    for index = 1, slots or 0 do
                        local ok, info = pcall(C_Container.GetContainerItemInfo, bag, index)
                        if not ok or secret(info) then
                            readable = false
                        elseif info then
                            local itemID = plain(info.itemID)
                            if not itemID then
                                readable = false
                            elseif itemID == ammo then
                                local count = plain(info.stackCount)
                                if count then total = total + count else readable = false end
                            end
                        end
                    end
                end
            end
        end
    end
    return found, readable and total or nil
end

local function ammoSnapshot()
    local ammo = safe(GetInventoryItemID, "player", INVSLOT_AMMO or 0)
    local ranged = safe(GetInventoryItemID, "player", INVSLOT_RANGED or 18)
    local classID, subclass
    if ranged then
        local _, _, _, _, _, itemClass, itemSubclass = safe(C_Item.GetItemInfoInstant, ranged)
        classID, subclass = itemClass, itemSubclass
    end
    if classID ~= 2 or (subclass ~= 2 and subclass ~= 3 and subclass ~= 18) then return false end
    local gun = subclass == 3
    local required = gun and "bullets" or "arrows"
    local bagName = gun and "ammo pouch" or "quiver"
    local bagSubclass = gun and Enum.ItemQuiverSubclass.Ammopouch or Enum.ItemQuiverSubclass.Quiver
    local found, count = countAmmoInBags(ammo, bagSubclass)
    if not found then return true, ammo end
    if not ammo then return true, nil, nil, required, false, bagName end
    local _, _, _, _, _, ammoClass, ammoSubclass = safe(C_Item.GetItemInfoInstant, ammo)
    local expectedSubclass = gun and 3 or 2
    local mismatch = ammoClass ~= nil and ammoSubclass ~= nil
        and (ammoClass ~= Enum.ItemClass.Projectile or ammoSubclass ~= expectedSubclass)
    return true, ammo, count, required, mismatch, bagName
end

local function updateAmmo()
    if not db.ammoAlert then
        ammoStatus = nil
        countedAmmo, lowAmmoWarned, criticalAmmoWarned = nil, nil, nil
        return
    end
    if db.ammoOutOfCombatOnly and InCombatLockdown() then return end
    local ranged, ammo, count, required, mismatch, bagName = ammoSnapshot()
    if not ranged or not bagName then
        ammoStatus = nil
    elseif not ammo then
        warnAmmo("missing:" .. required, nil, "No ammo equipped. Equip " .. required,
            ("You have no ammunition selected. Equip %s for your weapon."):format(required))
    elseif mismatch then
        warnAmmo("mismatch:" .. required, ammo, "Wrong ammo. Equip " .. required,
            ("Your selected ammunition does not match your weapon. Equip %s."):format(required))
    elseif count == nil then
        return
    else
        if countedAmmo ~= ammo then
            countedAmmo, lowAmmoWarned, criticalAmmoWarned = ammo, nil, nil
        end
        local low = count <= db.ammoThreshold
        local critical = count <= Watch.criticalAmmoThreshold
        local warnLow = low and not lowAmmoWarned
        local warnCritical = critical and not criticalAmmoWarned
        lowAmmoWarned, criticalAmmoWarned = low, critical

        if count == 0 then
            warnAmmo("empty", ammo, ("No selected ammo in %s"):format(bagName),
                ("Your %s has none of the ammunition you selected."):format(bagName))
            return
        end
        ammoStatus = nil
        if warnCritical then
            announce("Ammo Alert", ("Only %d shots in %s"):format(count, bagName),
                ("You have only %d shots left in your %s."):format(count, bagName), db.ammoSound)
        elseif warnLow then
            announce("Ammo Alert", ("%d shots in %s"):format(count, bagName),
                ("You have %d shots left in your %s."):format(count, bagName), db.ammoSound)
        end
    end
end

local plates = {}
local feignRun = 0
local duelActive = false

local function enemiesStillTargeting()
    local attackers = {}
    local function inspect(unit)
        if safe(UnitCanAttack, "player", unit) ~= true
            or safe(UnitPlayerControlled, unit) ~= false
            or safe(UnitIsDeadOrGhost, unit) ~= false
            or safe(UnitIsUnit, unit .. "target", "player") ~= true then return end
        local reaction = safe(UnitReaction, unit, "player")
        if not reaction or reaction >= 4 then return end
        local guid = safe(UnitGUID, unit)
        if guid then attackers[guid] = true end
        if plates[unit] then attackers[plates[unit]] = true end
    end
    for _, unit in ipairs({"target", "focus", "mouseover", "pettarget"}) do inspect(unit) end
    for unit in pairs(plates) do inspect(unit) end
    return attackers
end

local function feignWarningAllowed()
    if not db.feignAlert or duelActive or Watch.Context() == "pvp" then return false end
    local hostilePlayerUnit = safe(UnitPlayerControlled, "target") == true
        and safe(UnitCanAttack, "player", "target") == true
    return not hostilePlayerUnit
end

local function scheduleFeignCheck()
    feignRun = feignRun + 1
    local run = feignRun
    C_Timer.After(0.45, function()
        if run ~= feignRun or not feignWarningAllowed() then return end
        local first = enemiesStillTargeting()
        if not next(first) then return end
        C_Timer.After(0.45, function()
            if run ~= feignRun or not feignWarningAllowed() then return end
            for key in pairs(enemiesStillTargeting()) do
                if first[key] then
                    announce("Feign Death Alert", feignMessage, feignChat, db.feignSound)
                    return
                end
            end
        end)
    end)
end

local petWarningDetails = {
    missing = {"Pet missing", "Your pet is not summoned."},
    dead = {"Pet dead", "Your pet is dead. Use Revive Pet."},
    happiness = {"Pet below Happy", "Feed your pet to reach Happy (125% damage)."},
}
local petWarning, petCheckQueued
local petDismissed, seenPet = false, false

local function petStatus()
    local exists = safe(UnitExists, "pet")
    if exists == nil then return "status unavailable" end
    if not exists then
        if petDismissed then return "dismissed" end
        local pets = safe(C_StableInfo and C_StableInfo.GetActivePetList)
        local hasPet = type(pets) == "table" and next(pets) ~= nil
        if hasPet or (type(pets) ~= "table" and seenPet) then return "missing", "missing" end
        return "no active pet registered"
    end

    seenPet = true
    local dead = safe(UnitIsDeadOrGhost, "pet")
    if dead == true then return "dead", "dead" end
    if dead == nil then return "status unavailable" end

    local mood = safe(C_PetInfo and C_PetInfo.GetPetHappiness) or safe(GetPetHappiness)
    if mood == 3 then return "Happy (125% damage)" end
    if mood == 2 then return "Content (100% damage)", "happiness" end
    if mood == 1 then return "Unhappy (75% damage)", "happiness" end
    return "happiness unavailable"
end

local growlWarned = false

local function growlAutocast()
    local growl = spellName(2649)
    if not growl or safe(UnitExists, "pet") ~= true
        or safe(UnitIsDeadOrGhost, "pet") ~= false then return end

    local petBank = Enum.SpellBookSpellBank.Pet
    local count = safe(C_SpellBook.HasPetSpells) or 0
    for slot = 1, count do
        if safe(C_SpellBook.GetSpellBookItemName, slot, petBank) == growl then
            local allowed, enabled = safe(C_SpellBook.GetSpellBookItemAutoCast, slot, petBank)
            if allowed and enabled ~= nil then return enabled end
        end
    end
    for slot = 1, NUM_PET_ACTION_SLOTS or 10 do
        local name, _, isToken, _, allowed, enabled = safe(GetPetActionInfo, slot)
        if not isToken and name == growl and allowed and enabled ~= nil then return enabled end
    end
end

local function hasOtherTank()
    local context = Watch.Context()
    if context ~= "party" and context ~= "raid" then return false end
    if IsInRaid() then
        for index = 1, GetNumGroupMembers() do
            local unit = "raid" .. index
            if safe(UnitIsUnit, unit, "player") == false and safe(UnitGroupRolesAssigned, unit) == "TANK" then
                return true
            end
        end
    else
        for index = 1, GetNumSubgroupMembers() do
            if safe(UnitGroupRolesAssigned, "party" .. index) == "TANK" then return true end
        end
    end
    return false
end

local function updateGrowl()
    if not db.petGrowlAlert or not hasOtherTank() then
        growlWarned = false
        return
    end
    local enabled = growlAutocast()
    if enabled == false then
        growlWarned = false
    elseif enabled == true and not growlWarned and not InCombatLockdown() then
        growlWarned = true
        announce("Pet Alert", "Growl autocast is on", "Your group has a tank. Consider turning off Growl autocast.", db.petSound)
    end
end

local function updatePet()
    if recoveringFromDeath or safe(UnitIsDeadOrGhost, "player")
        or IsMounted() or safe(UnitOnTaxi, "player") or safe(UnitInVehicle, "player") then
        return
    end
    updateGrowl()
    if not db.petPresenceAlert and not db.petHappinessAlert then
        petWarning = nil
        return
    end

    local status, warning = petStatus()
    if status == "status unavailable" or status == "happiness unavailable" then return end
    if warning == "happiness" then
        if not db.petHappinessAlert then warning = nil end
    elseif not db.petPresenceAlert then
        warning = nil
    end
    if warning == petWarning then return end
    petWarning = warning
    local detail = petWarningDetails[warning]
    if detail then announce("Pet Alert", detail[1], detail[2], db.petSound) end
end

local function queuePetCheck()
    if petCheckQueued then return end
    petCheckQueued = true
    C_Timer.After(0.7, function()
        petCheckQueued = false
        updatePet()
    end)
end

Watch.UpdatePet = updatePet

function Watch.Check()
    local function report(message)
        DEFAULT_CHAT_FRAME:AddMessage("HunterWatch — " .. message)
    end

    local context = Watch.Context()
    local expected, reason = aspectStatus()
    local choice = aspectLabels[expected] or (expected == "any" and "Any aspect" or "No reminder")
    for _, row in ipairs(Watch.contexts) do
        if row[1] == context then
            report(("Aspects (%s, %s): %s."):format(row[2], choice, reason))
            break
        end
    end

    report("Trueshot Aura: " .. trueshotStatus() .. ".")
    report("Pet: " .. petStatus() .. ".")

    local wanted, _, detail = wantedTracking()
    if wanted then
        local entry = trackingEntries()[wanted]
        local status = entry and (entry[2] and "active" or "switch pending or blocked") or "unavailable in the tracking menu"
        if detail then status = detail .. "; " .. status end
        report(("Tracking: %s (%s)."):format(spellName(wanted) or tostring(wanted), status))
    else
        report("Tracking: " .. detail .. ".")
    end

    local ranged, ammo, count, required, mismatch, bagName = ammoSnapshot()
    local ammoDetail = "no compatible ranged weapon detected"
    if ranged then
        if not bagName then
            ammoDetail = "no matching quiver or ammo pouch equipped"
        elseif ammo then
            local item = safe(C_Item.GetItemNameByID, ammo) or ("item " .. ammo)
            local status = mismatch and ("wrong ammunition; equip " .. required)
                or (count and ("%d shots in your %s"):format(count, bagName) or "count unavailable")
            ammoDetail = item .. ", " .. status
        else
            ammoDetail = "no ammunition selected"
        end
    end
    report(("Ammunition: %s (threshold %d; warning %s)."):format(
        ammoDetail, db.ammoThreshold, db.ammoAlert and "on" or "off"))
end

function Watch.Apply()
    updateAspect()
    updateAmmo()
end
Watch.UpdateTracking = updateTracking
Watch.UpdateAmmo = updateAmmo

function Watch.CancelFeignCheck()
    feignRun = feignRun + 1
end

function Watch.RestoreOptions(keys)
    for _, key in ipairs(keys) do db[key] = Watch.DefaultValue(key) end
end

local handlers = {
    PLAYER_ENTERING_WORLD = function()
        wasMounted = IsMounted()
        dismountUntil = 0
        aspectSettlingUntil = 0
        bgCheetahHint = false
        lastAspect, lastAspectAt, lastAspectSource = nil, nil, nil
        lastAspectInstance, removedAspectInstance = nil, nil
        targetChangedAt = nil
        duelActive = false
        feignRun = feignRun + 1
        refreshSpells()
        if safe(UnitIsDeadOrGhost, "player") then beginAspectRecovery() else checkAfterRevive() end
        updateAspect()
        updateAmmo()
        updateTracking()
        queuePetCheck()
        if inPvPInstance then
            C_Timer.After(0.5, function()
                local _, instanceType = IsInInstance()
                if inPvPInstance and instanceType ~= "pvp" then updateTracking() end
            end)
        end
    end,
    SPELLS_CHANGED = function() refreshSpells(); updateAspect(); updateTracking() end,
    UNIT_AURA = function(unit, updateInfo)
        if unit == "player" then updatePlayerAuras(updateInfo) end
    end,
    PLAYER_REGEN_DISABLED = function()
        dismissedAspect, dismissedContext = nil, nil
        updateAspect()
        updateTracking()
    end,
    PLAYER_REGEN_ENABLED = function()
        updateAspect()
        updateTracking()
        if db.ammoOutOfCombatOnly then updateAmmo() end
        queuePetCheck()
    end,
    PLAYER_MOUNT_DISPLAY_CHANGED = function()
        updateMountState()
        queuePetCheck()
    end,
    PLAYER_DEAD = function()
        beginAspectRecovery()
        petWarning = nil
    end,
    PLAYER_ALIVE = function()
        checkAfterRevive()
        queuePetCheck()
    end,
    PLAYER_UNGHOST = function()
        checkAfterRevive()
        queuePetCheck()
    end,
    UNIT_PET = function(unit) if unit == "player" then queuePetCheck() end end,
    UNIT_HAPPINESS = function(unit) if unit == "pet" or unit == nil then queuePetCheck() end end,
    UNIT_FLAGS = function(unit) if unit == "pet" then queuePetCheck() end end,
    UNIT_HEALTH = function(unit)
        if unit == "pet" and db.petPresenceAlert then
            local dead = safe(UnitIsDeadOrGhost, "pet")
            if dead ~= nil and dead ~= (petWarning == "dead") then queuePetCheck() end
        end
    end,
    PLAYER_TARGET_CHANGED = trackingTargetChanged,
    MINIMAP_UPDATE_TRACKING = pvpTrackingChanged,
    DUEL_COUNTDOWN = function()
        duelActive = true
        feignRun = feignRun + 1
    end,
    DUEL_FINISHED = function() duelActive = false end,
    UNIT_FACTION = function(unit) if unit == "target" or unit == "player" then updateTracking() end end,
    UNIT_FORM_CHANGED = function(unit) if unit == "target" then updateTracking() end end,
    GROUP_ROSTER_UPDATE = function()
        updateAspect()
        queuePetCheck()
    end,
    PLAYER_ROLES_ASSIGNED = queuePetCheck,
    PET_BAR_UPDATE = queuePetCheck,
    ADDON_RESTRICTION_STATE_CHANGED = function()
        C_Timer.After(0, updateAspect)
        queuePetCheck()
    end,
    ZONE_CHANGED = updateAspect,
    ZONE_CHANGED_NEW_AREA = function() updateAspect(); updateTracking() end,
    PLAYER_EQUIPMENT_CHANGED = updateAmmo,
    UNIT_INVENTORY_CHANGED = function(unit) if unit == "player" then updateAmmo() end end,
    BAG_UPDATE_DELAYED = updateAmmo,
    BAG_CONTAINER_UPDATE = updateAmmo,
    NAME_PLATE_UNIT_ADDED = function(unit) plates[unit] = {} end,
    NAME_PLATE_UNIT_REMOVED = function(unit) plates[unit] = nil end,
    UNIT_SPELLCAST_SUCCEEDED = function(unit, _, spellID)
        if unit ~= "player" then return end
        spellID = plain(spellID)
        if not spellID then return end
        local aspect = aspectID(spellID)
        if aspect then checkAspectAfterCast(aspect) end
        if spellID == 2641 then
            petDismissed = true
            queuePetCheck()
        elseif spellID == 883 or spellID == 982 or spellID == 1515 or spellID == 6991 then
            if spellID ~= 6991 then petDismissed = false end
            queuePetCheck()
        end
        if spellID == 5384 and feignWarningAllowed() then
            scheduleFeignCheck()
        end
    end,
}
handlers.PLAYER_UPDATE_RESTING = updateAspect
handlers.UPDATE_SHAPESHIFT_FORM = updateAspect

events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, event, ...)
    if event == "ADDON_LOADED" then
        if ... ~= name then return end
        HunterWatchDB = type(HunterWatchDB) == "table" and HunterWatchDB or {}
        db = HunterWatchDB
        if db.pvpTracking == nil and db.pvpTrack == false then db.pvpTracking = "off" end
        if db.pvpTracking ~= "off" and not pvpTrackingIDs[db.pvpTracking] then
            db.pvpTracking = defaults.pvpTracking
        end
        for key, value in pairs(defaults) do
            if type(db[key]) ~= type(value) then db[key] = value end
        end
        for key, value in pairs(aspectDefaults) do
            local saved = db[key]
            if saved ~= "any" and saved ~= "off" and not aspectLabels[saved] then db[key] = value end
        end
        if not db.ammoDefaultUpdated then
            if db.ammoThreshold == 200 then db.ammoThreshold = defaults.ammoThreshold end
            db.ammoDefaultUpdated = true
        end
        for key in pairs(Watch.numericRanges) do
            db[key] = Watch.ClampNumber(key, db[key])
        end
        db.cheetahDismountDelayMs = nil
        db.aspectInterval = nil
        local closestDelay = defaults.trackingDelayMs
        for _, delay in ipairs(Watch.trackingDelays) do
            if math.abs(db.trackingDelayMs - delay) < math.abs(db.trackingDelayMs - closestDelay) then
                closestDelay = delay
            end
        end
        db.trackingDelayMs = closestDelay
        local validSize = false
        for _, size in ipairs(Watch.iconSizes) do
            if db.iconSize == size then
                validSize = true
                break
            end
        end
        if not validSize then db.iconSize = defaults.iconSize end
        Watch.db = db
        Watch.SetIconSize()
        placeHUD()
        refreshSpells()
        Watch.CreateOptions()
        for signal in pairs(handlers) do
            if not C_EventUtils or C_EventUtils.IsEventValid(signal) then self:RegisterEvent(signal) end
        end
        self:UnregisterEvent("ADDON_LOADED")
    else
        handlers[event](...)
    end
end)