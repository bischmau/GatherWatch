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
    {"world", "Open world"}, {"capital", "Capital city"},
    {"party", "Dungeon"}, {"raid", "Raid"}, {"pvp", "Battleground / Arena"},
}
local aspectDefaults = {
    world = "off", capital = "off", party = 13165, raid = 13165, combatAspect = "off",
}
local defaults = {
    combatOnly = true, hideMounted = true, aspectSound = true, trueshotReminder = true,
    muteCheetahWarning = false,
    ammoWarningDuration = 6, feignWarningDuration = 6, petWarningDuration = 6,
    battlegroundHawkReminder = true,
    battlegroundTrueshotReminder = true,
    mainSpec = 0,
    autoTrack = true, trackMarksmanshipOnly = true, trackNonAttackable = false, combatTrack = false, pvpTracking = "humanoids",
    trackingLocked = false, trackingDelayMs = 1000, trackOnInstanceEntry = true,
    feignAlert = false, feignSound = true, ammoAlert = true, ammoSound = true,
    ammoOutOfCombatOnly = true,
    petPresenceAlert = false, petHealthAlert = false, petHappinessAlert = true, petGrowlAlert = true, petSound = true,
    petHealthThreshold = 25, petBeastMasteryOnly = false,
    ammoThreshold = 0, iconSize = 44, x = 0, y = 160,
    raidCheck = true, raidFoodID = 250072, raidFlaskID = 13511, raidElixirID = 13452,
    raidFoodMinimum = 20, raidFlaskMinimum = 2, raidElixirMinimum = 5, raidAmmoMinimum = 1600,
    raidWaterMinimum = 20, raidHealingPotionMinimum = 5, raidManaPotionMinimum = 5,
    raidDurabilityMinimum = 75, raidEquipmentSet = -1,
}
Watch.numericRanges = {
    petHealthThreshold = {1, 100},
    ammoWarningDuration = {4, 15}, feignWarningDuration = {4, 15}, petWarningDuration = {4, 15},
    ammoThreshold = {0, 10000},
    raidFoodID = {0, 9999999}, raidFlaskID = {0, 9999999}, raidElixirID = {0, 9999999},
    raidFoodMinimum = {0, 1000}, raidFlaskMinimum = {0, 1000}, raidElixirMinimum = {0, 1000},
    raidWaterMinimum = {0, 1000}, raidHealingPotionMinimum = {0, 1000}, raidManaPotionMinimum = {0, 1000},
    raidAmmoMinimum = {0, 10000}, raidDurabilityMinimum = {0, 100},
}

function Watch.DefaultValue(key)
    return aspectDefaults[key] or defaults[key]
end

function Watch.ClampNumber(key, value)
    local range = Watch.numericRanges[key]
    local minimum = range[1]
    return math.max(minimum, math.min(range[2], math.floor(value)))
end
Watch.trackingDelays = {500, 1000, 2000}
Watch.iconSizes = {24, 32, 40, 44, 48, 56, 64, 72, 80}
local trueshotID = 19506
local trueshotRanks = {
    [1299346] = true, [1299348] = true, [19506] = true, [20905] = true, [20906] = true,
}
local knowsTrueshot
local aspectIDs = {13165, 13163, 5118, 13159, 13161, 20043, 34074, 61846, 82661, 109260}
local aspectLabels = {
    [13165] = "Aspect of the Hawk", [13163] = "Aspect of the Monkey",
    [5118] = "Aspect of the Cheetah", [13159] = "Aspect of the Pack",
    [13161] = "Aspect of the Beast", [20043] = "Aspect of the Wild",
    [34074] = "Aspect of the Viper", [61846] = "Aspect of the Dragonhawk",
    [82661] = "Aspect of the Fox", [109260] = "Aspect of the Iron Hawk",
}
local function shortAspectName(id)
    local name = aspectLabels[id]
    return name and (name:gsub("^Aspect of the ", ""))
end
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
    local mendPetName = spellName(136)
    Watch.mendPetSpell = (learned[mendPetName] or safe(C_SpellBook.IsSpellKnown, 136)
        or safe(IsPlayerSpell, 136) or safe(IsSpellKnown, 136)) and mendPetName or nil
    knowsTrueshot = false
    for id in pairs(trueshotRanks) do
        knowsTrueshot = knowsTrueshot or learned[spellName(id)] or safe(C_SpellBook.IsSpellKnown, id)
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
local function createAlertGlow(parent)
    local ok, glow = pcall(CreateFrame, "Frame", nil, parent, "ActionButtonSpellAlertTemplate")
    if not ok or not glow then return end
    glow:Hide()
    if not glow.ProcStartAnim or not glow.ProcLoop then return end
    glow:SetPoint("CENTER", parent, "CENTER")
    return glow
end

local proc = createAlertGlow(hud)
local pulse
if not proc then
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

local activeAspect, pendingAspect, activeTrueshot
local aspectTooltipRule, aspectTooltipReason
local aspectTooltipFonts = {}
local dismissedAspect, dismissedContext
local unlocked = false
local dismountUntil = 0
local lastVisibleReminderIcon
local function reminderHiddenByMount()
    return db.hideMounted and (IsMounted() or GetTime() < dismountUntil)
end

local function restoreAspectTooltipFonts()
    for line, font in pairs(aspectTooltipFonts) do
        line:SetFont(unpack(font))
    end
    wipe(aspectTooltipFonts)
end

local function shrinkAspectTooltipLine(index, amount)
    local line = _G[GameTooltip:GetName() .. "TextLeft" .. index]
    if not line then return end
    local path, size, flags = line:GetFont()
    if not path or not size or size <= 8 then return end
    aspectTooltipFonts[line] = {path, size, flags}
    line:SetFont(path, math.max(8, size - amount), flags)
end

local function hideAspectTooltip(self)
    if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
end

local function showAspectTooltip(self)
    if not pendingAspect or unlocked or reminderHiddenByMount() then return end
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:ClearLines()
    local required = (shortAspectName(pendingAspect) or "Aspect") .. " required"
    GameTooltip:AddLine(required)
    local detail = aspectTooltipReason or aspectTooltipRule
    if aspectTooltipRule and aspectTooltipReason then
        detail = aspectTooltipRule .. " · " .. aspectTooltipReason
    end
    if detail then GameTooltip:AddLine(detail, 1, 1, 1, true) end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("LMB: Dismiss alert", 0.75, 0.75, 0.75, true)
    shrinkAspectTooltipLine(1, 2)
    shrinkAspectTooltipLine(GameTooltip:NumLines(), 1)
    GameTooltip:Show()
end

GameTooltip:HookScript("OnTooltipCleared", restoreAspectTooltipFonts)
GameTooltip:HookScript("OnHide", restoreAspectTooltipFonts)
hud:SetScript("OnEnter", showAspectTooltip)
hud:SetScript("OnLeave", hideAspectTooltip)
hud:SetScript("OnHide", hideAspectTooltip)

local function render()
    local moveIcon = unlocked and Watch.icon
    local hideReminder = reminderHiddenByMount()
    local texture = Watch.aspectPreview and aspectIcon.previewTexture or moveIcon
    if not texture and not hideReminder then texture = activeAspect or activeTrueshot end
    if unlocked or hideReminder or not activeAspect then hideAspectTooltip(hud) end
    if texture then aspectIcon:SetTexture(texture) end
    hud:SetShown(not not texture)
    hud:EnableMouse(unlocked or (activeAspect ~= nil and not hideReminder))
    animateAlert(not not texture)
end

local testPrefix = "Test · "
local warningYellow = "|cffffff00"
local chatIndentMeasure

local function alignChatDetails(prefix, message)
    if not message:find("\n", 1, true) then return message end
    local frame = DEFAULT_CHAT_FRAME
    local font, size, flags = frame:GetFont()
    if not font or not size then return message end
    if not chatIndentMeasure then
        chatIndentMeasure = frame:CreateFontString(nil, "OVERLAY")
        chatIndentMeasure:Hide()
    end
    chatIndentMeasure:SetFont(font, size, flags)
    chatIndentMeasure:SetText(prefix .. "|")
    local prefixWidth = chatIndentMeasure:GetStringWidth()
    chatIndentMeasure:SetText("|")
    local markerWidth = chatIndentMeasure:GetStringWidth()
    chatIndentMeasure:SetText(" |")
    local space = chatIndentMeasure:GetStringWidth() - markerWidth
    if space <= 0 then return message end
    local inset = 14 / frame:GetEffectiveScale()
    local indent = math.max(0, math.floor((prefixWidth - markerWidth - inset) / space + 0.5)) + 2
    return (message:gsub("\n", "\n" .. string.rep(" ", indent)))
end

local function chatWarning(category, message, prefixColor, test)
    local prefix = "HW - " .. category .. ":"
    local testText = test and testPrefix or ""
    message = alignChatDetails(testText .. prefix .. " ", message)
    local testLabel = test and ("|cff9a9a9a" .. testText .. "|r") or ""
    DEFAULT_CHAT_FRAME:AddMessage(testLabel .. (prefixColor or warningYellow) .. prefix .. "|r " .. message, 1, 1, 1)
end

local warningDurationKeys = {
    Ammo = "ammoWarningDuration", Feign = "feignWarningDuration", Pet = "petWarningDuration",
}

local function announce(category, message, chatMessage, sound, test)
    local title = category .. " Alert"
    local text = title .. ": " .. message
    RaidWarningUtil.AddMessage((test and testPrefix or "") .. text, ChatTypeInfo.RAID_WARNING, db[warningDurationKeys[category]])
    if chatMessage then chatWarning(title, chatMessage, nil, test) end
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
    if context == "inn" then return "off" end
    if context == "pvp" then
        local _, instanceType = IsInInstance()
        return instanceType == "pvp" and db.battlegroundHawkReminder and 13165 or "off",
            "Battleground"
    end
    if db.combatAspect ~= "off" and InCombatLockdown() then return db.combatAspect, "Combat" end
    for _, row in ipairs(Watch.contexts) do
        if row[1] == context then return db[context], row[2] end
    end
    return db[context]
end

local function aspectSoundEnabled(expected)
    return db.aspectSound and (not db.muteCheetahWarning or (expected ~= 5118 and expected ~= 13159))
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

local capitalMaps = {
    [1453] = true, -- Stormwind
    [1454] = true, -- Orgrimmar
    [1455] = true, -- Ironforge
    [1456] = true, -- Thunder Bluff
    [1457] = true, -- Darnassus
    [1458] = true, -- Undercity
}

function Watch.Context()
    local _, kind = IsInInstance()
    if kind == "arena" or kind == "pvp" then return "pvp" end
    if kind == "raid" or kind == "party" then return kind end
    local mapID = safe(C_Map.GetBestMapForUnit, "player")
    if capitalMaps[mapID] then return "capital" end
    if IsResting() then return "inn" end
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
local cheetahAfterCombatUntil = 0
local aspectAfterZoneUntil = 0
local wasIndoorsInCapital = false
local cityCheetahGraceUntil = 0
local cityCheetahTicker
local cheetahInteractionTypes, openCheetahInteractions = {}, {}
local cheetahAfterInteractionUntil = 0
for _, interaction in ipairs({
    "Gossip", "QuestGiver", "Merchant", "Vendor", "Trainer", "TalentMaster",
    "SpecializationMaster", "Banker", "GuildBanker", "MailInfo", "Auctioneer",
    "StableMaster", "TaxiNode", "Binder", "BattleMaster",
}) do
    local interactionType = Enum.PlayerInteractionType and Enum.PlayerInteractionType[interaction]
    if interactionType then cheetahInteractionTypes[interactionType] = true end
end
local bgCheetahHint = false
-- nil means unknown, false means no active aspect, and a number is an aspect ID.
local combatAspectReading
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

local function isMountSpell(spellID)
    if not spellID or not C_MountJournal then return false end
    local mountID = safe(C_MountJournal.GetMountFromSpell, spellID)
    return type(mountID) == "number" and mountID > 0
end

local function playerCastSpellID()
    return select(9, UnitCastingInfo("player"))
end

local function aspectStatus(expected)
    expected = expected or expectedAspect()
    if expected == "off" then return expected, "reminder disabled here" end
    if expected == 5118 and next(openCheetahInteractions) then
        return expected, "Cheetah reminder paused during interaction"
    end
    if expected == 5118 and GetTime() < cheetahAfterInteractionUntil then
        return expected, "waiting to recheck Cheetah after interaction"
    end
    if expected == 5118 and Watch.Context() == "capital" then
        if safe(IsIndoors) == true then return expected, "Cheetah reminder paused indoors in capital cities" end
        if isMountSpell(safe(playerCastSpellID)) then return expected, "casting a mount" end
        if GetTime() < cityCheetahGraceUntil then return expected, "waiting to mount" end
    end
    if expected == "any" and not Watch.hasAspect then return expected, "no learned aspect" end
    if expected ~= "any" and not knownAspects[expected] then return expected, "required aspect not learned" end
    if safe(UnitIsDeadOrGhost, "player") then return expected, "player is dead" end
    if recoveringFromDeath then return expected, "waiting for buffs after revival" end
    if GetTime() < aspectAfterZoneUntil then
        return expected, "waiting to recheck aspect after changing zones"
    end
    if expected == 5118 and GetTime() < cheetahAfterCombatUntil and not InCombatLockdown() then
        return expected, "waiting to recheck Cheetah after combat"
    end
    if aspectAuraHidden(expected) then
        if Watch.Context() ~= "pvp" and InCombatLockdown() and combatAspectReading ~= nil
            and not reminderHiddenByMount()
            and not safe(UnitOnTaxi, "player") and not safe(UnitInVehicle, "player") then
            if combatAspectReading == false then
                return expected, "No aspect at last readable check", true, false, "No aspect active"
            end
            if expected == "any" or expected == combatAspectReading then
                return expected, "Required aspect at last readable check", false, true
            end
            return expected, "Different aspect at last readable check", true, false,
                shortAspectName(combatAspectReading) .. " active"
        end
        local _, instanceType = IsInInstance()
        if expected == 13165 and knownAspects[expected] and instanceType == "pvp"
            and bgCheetahHint
            and (not db.combatOnly or InCombatLockdown())
            and (not db.hideMounted or (not IsMounted() and GetTime() >= dismountUntil)) then
            return expected, "Cheetah cast in battleground; aura data hidden by WoW", true, false, "Cheetah cast"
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
        return expected, reason .. "; warning remains active", true, false,
            actual and (shortAspectName(actual) .. " active") or "Waiting for confirmation"
    end

    if db.combatOnly and not InCombatLockdown() then return expected, "combat only" end
    if safe(UnitOnTaxi, "player") or safe(UnitInVehicle, "player") then
        return expected, "on a flight path or in a vehicle"
    end
    if settling then return expected, "aspect change settling" end
    if actual == nil then return expected, "aspect data unavailable" end
    if actual then
        return expected, ("%s active (%s), requested aspect missing"):format(aspectLabels[actual], source), true,
            false, shortAspectName(actual) .. " active"
    end
    return expected, source and "no active aspect (recent reading)" or "no active aspect", true, false, "No aspect active"
end

local function readTrueshotAura()
    for id in pairs(trueshotRanks) do
        local aura = safe(C_UnitAuras.GetPlayerAuraBySpellID, id)
        if aura then return aura end
    end
    local label = spellName(trueshotID)
    local namedAura = label and safe(C_UnitAuras.GetAuraDataBySpellName, "player", label, "HELPFUL")
    if namedAura then return namedAura end
    for id in pairs(trueshotRanks) do
        if auraHidden(id) then return nil, hiddenAuraStatus end
    end
    local auras = safe(C_UnitAuras.GetUnitAuras, "player", "HELPFUL")
    if type(auras) ~= "table" then return nil, "aura data unavailable" end
    local uncertain = false
    for _, value in ipairs(auras) do
        local aura = plain(value)
        local id = aura and plain(aura.spellId)
        local auraName = aura and plain(aura.name)
        if trueshotRanks[id] or (label and auraName == label) then return aura end
        if not id and not auraName then uncertain = true end
    end
    if uncertain then return nil, "aura data unavailable" end
    return false
end

local trueshotWasMissing = false
local trueshotInstance

local function trueshotStatus()
    local _, instanceType = IsInInstance()
    local blocked
    if not knowsTrueshot then blocked = "not learned"
    elseif not db.trueshotReminder then blocked = "reminder disabled"
    elseif instanceType == "pvp" and not db.battlegroundTrueshotReminder then
        blocked = "reminder disabled in battlegrounds"
    elseif instanceType == "arena" then blocked = "reminder disabled in arenas"
    elseif recoveringFromDeath or safe(UnitIsDeadOrGhost, "player") then blocked = "waiting until revival"
    elseif db.hideMounted and (IsMounted() or GetTime() < dismountUntil) then blocked = "mounted"
    elseif safe(UnitOnTaxi, "player") or safe(UnitInVehicle, "player") then blocked = "on a flight path or in a vehicle"
    end
    if blocked then
        trueshotWasMissing = false
        trueshotInstance = nil
        return blocked
    end

    local inCombat = InCombatLockdown()
    local inBattleground = instanceType == "pvp"
    local useLastReading = inBattleground or (instanceType == "none" and inCombat)
    local active, reason = readTrueshotAura()
    if active ~= nil or not useLastReading then
        trueshotWasMissing = (inBattleground or instanceType == "none") and active == false
    end
    if active then
        trueshotInstance = plain(active.auraInstanceID)
        return "active"
    end
    if active == nil then
        if trueshotWasMissing then return "missing at last check; current aura data unavailable", true end
        return reason
    end
    trueshotInstance = nil
    if not inBattleground and instanceType ~= "party" and not inCombat then
        return "missing; reminder inactive outside combat here"
    end
    return "missing", true
end

local function updateAspect()
    local context = Watch.Context()
    if context == "capital" then
        local indoors = safe(IsIndoors)
        if indoors == false and wasIndoorsInCapital then
            local mountGrace = 4
            cityCheetahGraceUntil = GetTime() + mountGrace
            if dismissedAspect == 5118 and dismissedContext == "capital" then
                dismissedAspect, dismissedContext = nil, nil
            end
            C_Timer.After(mountGrace, updateAspect)
        elseif indoors == true then
            cityCheetahGraceUntil = 0
        end
        if indoors ~= nil then wasIndoorsInCapital = indoors end
    else
        wasIndoorsInCapital = false
        cityCheetahGraceUntil = 0
    end
    local watchIndoors = context == "capital" and (db.capital == 5118 or db.combatAspect == 5118)
    if watchIndoors and not cityCheetahTicker then
        cityCheetahTicker = C_Timer.NewTicker(0.5, function()
            local indoors = safe(IsIndoors)
            if indoors ~= nil and indoors ~= wasIndoorsInCapital then updateAspect() end
        end)
    elseif not watchIndoors and cityCheetahTicker then
        cityCheetahTicker:Cancel()
        cityCheetahTicker = nil
    end
    if context == "pvp" or IsMounted() or recoveringFromDeath
        or safe(UnitIsDeadOrGhost, "player") or safe(UnitOnTaxi, "player") then
        combatAspectReading = nil
    elseif Watch.hasAspect and not InCombatLockdown() and GetTime() >= aspectSettlingUntil
        and not aspectAuraHidden("any") then
        combatAspectReading = observedAspect()
    end
    local expected, tooltipRule = expectedAspect()
    local _, _, missing, satisfied, tooltipReason = aspectStatus(expected)
    if not db.battlegroundHawkReminder or (satisfied and expected == 13165) then
        bgCheetahHint = false
    end
    if dismissedAspect and (satisfied or expected ~= dismissedAspect or Watch.Context() ~= dismissedContext) then
        dismissedAspect, dismissedContext = nil, nil
    end
    local texture = missing and not dismissedAspect and aspectTexture(expected) or nil
    local refreshTooltip = pendingAspect ~= expected or aspectTooltipReason ~= tooltipReason
        or aspectTooltipRule ~= tooltipRule
    pendingAspect = texture and expected or nil
    aspectTooltipRule = texture and tooltipRule or nil
    aspectTooltipReason = texture and tooltipReason or nil
    activeAspect = texture
    local _, missingTrueshot = trueshotStatus()
    activeTrueshot = missingTrueshot and safe(C_Spell.GetSpellTexture, trueshotID) or nil
    local icon = not reminderHiddenByMount() and (activeAspect or activeTrueshot) or nil
    if icon and icon ~= lastVisibleReminderIcon then
        ping(aspectSoundEnabled(activeAspect and expected))
    end
    lastVisibleReminderIcon = icon
    render()
    if refreshTooltip and GameTooltip:IsShown() and GameTooltip:IsOwned(hud) then showAspectTooltip(hud) end
end

local function beginAspectRecovery()
    recoveringFromDeath = true
    bgCheetahHint = false
    combatAspectReading = nil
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
        Watch.UpdateTracking()
    end)
end

hud:SetScript("OnMouseUp", function(_, button)
    if button ~= "LeftButton" or unlocked or not pendingAspect then return end
    dismissedAspect, dismissedContext = pendingAspect, Watch.Context()
    hideAspectTooltip(hud)
    if pendingAspect == 13165 and dismissedContext == "pvp" then bgCheetahHint = false end
    updateAspect()
end)

local function updateMountState()
    local mounted = IsMounted()
    if wasMounted and not mounted then
        lastAspectAt = nil
        local grace = expectedAspect() == 5118 and 4 or 0.45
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
    if removed and (lastAspectInstance or trueshotInstance) then
        for _, value in ipairs(removed) do
            local instance = plain(value)
            if instance and instance == trueshotInstance then
                trueshotInstance = nil
                local _, instanceType = IsInInstance()
                trueshotWasMissing = instanceType == "none" or instanceType == "pvp"
            end
            if instance and instance == lastAspectInstance then
                combatAspectReading = false
                lastAspect, lastAspectAt, lastAspectSource = false, GetTime(), "aspect buff removed"
                removedAspectInstance, lastAspectInstance = lastAspectInstance, nil
            end
        end
    end

    local added = update and plain(update.addedAuras)
    local foundAspect
    for _, value in ipairs(added or {}) do
        local aura = plain(value)
        if aura and plain(aura.isHelpful) == true then
            local spellID = plain(aura.spellId)
            if trueshotRanks[spellID] then
                trueshotInstance = plain(aura.auraInstanceID)
                trueshotWasMissing = false
            end
            local aspect = not foundAspect and (aspectID(spellID) or aspectByName[plain(aura.name)])
            if aspect and (aspect ~= 13159 and aspect ~= 20043 or plain(aura.sourceUnit) == "player") then
                lastAspect, lastAspectAt, lastAspectSource = aspect, GetTime(), "buff update"
                combatAspectReading = aspect
                lastAspectInstance = plain(aura.auraInstanceID)
                removedAspectInstance = nil
                foundAspect = true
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
    combatAspectReading = aspect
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
local activePvPTracking
local trackingClearPending = false
Watch.hunterSpecNames = {"Beast Mastery", "Marksmanship", "Survival"}

local function primaryHunterTree()
    if not C_SpecializationInfo or not C_Traits then return false end
    local specGroup = safe(C_SpecializationInfo.GetActiveSpecGroup)
    if not specGroup then return false end
    local configID = safe(C_SpecializationInfo.GetCombatConfigIDForSpecGroup, specGroup)
    local config = configID and safe(C_Traits.GetConfigInfo, configID)
    local treeID = config and config.treeIDs and config.treeIDs[1]
    local groups = treeID and safe(C_Traits.GetGroupDisplayInfoByTreeID, treeID)
    if not groups or #groups ~= 3 then return false end

    -- Forever displays the Hunter trees in Beast Mastery, Marksmanship, Survival order.
    local bm, mm, survival = groups[1].groupID, groups[2].groupID, groups[3].groupID
    local currencies = safe(C_Traits.GetGroupCurrencyInfo, configID, {bm, mm, survival})
    if not currencies then return false end
    local points = {}
    for _, group in ipairs(currencies) do
        local currency = group.currencyInfos and group.currencyInfos[1]
        points[group.traitNodeGroupID] = currency and currency.spent or 0
    end
    local primary, highest = nil, 0
    for index, group in ipairs(groups) do
        local spent = points[group.groupID] or 0
        if spent > highest then
            primary, highest = index, spent
        elseif spent == highest then
            primary = nil
        end
    end
    return primary
end

local function pveTrackingAllowed()
    return not db.trackMarksmanshipOnly or primaryHunterTree() == 2
end

local function wantedTracking()
    local pvpTracking = pvpTrackingIDs[db.pvpTracking]
    local _, instanceType = IsInInstance()
    if instanceType == "arena" then return nil, nil, "automatic tracking disabled in arenas" end
    if instanceType == "pvp" then
        if not pvpTracking then return nil, nil, "PvP tracking disabled" end
        return pvpTracking, true, "battleground"
    end
    if instanceType == "party" or instanceType == "raid" then
        return nil, nil, "target matching disabled in dungeons and raids"
    end
    if waitForNewTarget then return nil, nil, "waiting for a new target after leaving an instance" end
    if safe(UnitExists, "target") ~= true then return nil, nil, "no readable target" end
    if safe(UnitIsDeadOrGhost, "target") ~= false then
        return nil, nil, "target is dead or its status is unavailable"
    end
    local attackable = safe(UnitCanAttack, "player", "target")
    local isPlayer = safe(UnitIsPlayer, "target")
    if isPlayer == nil or attackable == nil then return nil, nil, "target data unavailable" end
    if isPlayer and attackable then
        if not pvpTracking then return nil, nil, "PvP tracking disabled" end
        return pvpTracking, true, "hostile player"
    end
    if not db.autoTrack then return nil, nil, "target matching disabled" end
    if not pveTrackingAllowed() then return nil, nil, "automatic PvE tracking requires Marksmanship" end
    if not attackable and not db.trackNonAttackable then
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
    return wanted, false, creature
end

local instanceEntryTracking = {
    [33] = trackingIDs[6], -- Shadowfang Keep
    [36] = trackingIDs[7], -- The Deadmines
    [48] = trackingIDs[1], -- Wailing Caverns
    [189] = trackingIDs[7], -- Scarlet Monastery
    [209] = trackingIDs[7], -- Zul'Farrak
    [229] = trackingIDs[2], -- Blackrock Spire
    [230] = trackingIDs[7], -- Blackrock Depths
    [249] = trackingIDs[2], -- Onyxia's Lair
    [289] = trackingIDs[6], -- Scholomance
    [329] = trackingIDs[6], -- Stratholme
    [409] = trackingIDs[4], -- Molten Core
    [469] = trackingIDs[2], -- Blackwing Lair
    [533] = trackingIDs[6], -- Naxxramas
}
local appliedInstanceTracking

local function trackingInstanceID()
    return plain(select(8, GetInstanceInfo()))
end

local mainSpecInstance
function Watch.CheckMainSpecOnEntry(alreadyInside)
    local _, kind = IsInInstance()
    if kind ~= "party" and kind ~= "pvp" and kind ~= "raid" then
        mainSpecInstance = nil
        return
    end
    local id = trackingInstanceID()
    if not id or (mainSpecInstance and mainSpecInstance.id == id and mainSpecInstance.kind == kind) then return end
    local entry = {id = id, kind = kind}
    mainSpecInstance = entry
    if alreadyInside or db.mainSpec == 0 then return end

    C_Timer.After(4, function()
        local _, currentKind = IsInInstance()
        if mainSpecInstance ~= entry or currentKind ~= kind or trackingInstanceID() ~= id then return end
        local expected = Watch.hunterSpecNames[db.mainSpec]
        local current = primaryHunterTree()
        if expected and current and current ~= db.mainSpec then
            chatWarning("Spec Alert", ("%s active. Main spec: %s."):format(Watch.hunterSpecNames[current], expected))
        end
    end)
end

local function updateTracking()
    generation = generation + 1
    local current = generation
    local _, instanceType = IsInInstance()
    local instanceID
    if instanceType == "party" or instanceType == "raid" then
        instanceID = trackingInstanceID()
        if instanceID and instanceID ~= appliedInstanceTracking then
            appliedInstanceTracking = nil
        end
    else
        appliedInstanceTracking = nil
    end
    if trackingClearPending or safe(UnitIsDeadOrGhost, "player") ~= false then return end
    local pvpHere = instanceType == "pvp"
    if inPvPInstance ~= pvpHere then
        inPvPInstance = pvpHere
        activePvPTracking = nil
        if pvpHere then waitForNewTarget = false end
    end
    if instanceType == "arena" then return end
    local preset
    if instanceID ~= appliedInstanceTracking and db.trackOnInstanceEntry
        and not db.trackingLocked and not InCombatLockdown() and pveTrackingAllowed() then
        preset = instanceEntryTracking[instanceID]
    end
    if not preset and targetChangedAt and not pvpHere then
        local remaining = db.trackingDelayMs / 1000 - (GetTime() - targetChangedAt)
        if remaining > 0 then
            C_Timer.After(remaining + 0.01, function()
                if current == generation then updateTracking() end
            end)
            return
        end
    end
    local wanted, isPlayer = preset, false
    if not wanted then wanted, isPlayer = wantedTracking() end
    if not wanted then return end

    local function confirm(retry)
        if current ~= generation then return end
        if preset then
            if appliedInstanceTracking == instanceID or trackingInstanceID() ~= instanceID then return end
        elseif wantedTracking() ~= wanted then
            return
        end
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
        if preset then appliedInstanceTracking = instanceID end
        for id, other in pairs(entries) do
            if id ~= wanted and other[2] then pcall(C_Minimap.SetTracking, other[1], false) end
        end
    end

    local entry = trackingEntries()[wanted]
    if not entry then return end
    if entry[2] then
        confirm(false)
        return
    end
    pcall(C_Minimap.SetTracking, entry[1], true)
    C_Timer.After(0.25, function() confirm(false) end)
    if preset or isPlayer then C_Timer.After(1.6, function() confirm(true) end) end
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
local homeAmmoGroup, groupAmmoPending
local finishRaidCheckAfterAmmo
local function warnAmmo(status, ammo, message, chatMessage, groupCheck)
    if not groupCheck and status == ammoStatus and ammo == warnedAmmo then return end
    ammoStatus, warnedAmmo = status, ammo
    announce("Ammo", message, chatMessage, db.ammoSound)
end

local function countAmmoInBags(ammo, bagSubclass)
    local found, readable, total, totalSlots = false, true, 0, 0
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
                    totalSlots = totalSlots + (slots or 0)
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
    return found, readable and total or nil, totalSlots
end

local function ammoThresholds(ammo, slots)
    if not ammo or not slots or slots == 0 then return end
    local capacity = slots * (safe(C_Item.GetItemMaxStackSizeByID, ammo) or 200)
    local chatThreshold = db.ammoThreshold > 0 and db.ammoThreshold or math.floor(capacity / 2)
    return chatThreshold, math.floor(capacity / 4)
end

local function rangedWeaponSubclass()
    local ranged = safe(GetInventoryItemID, "player", INVSLOT_RANGED or 18)
    local classID, subclass
    if ranged then
        local _, _, _, _, _, itemClass, itemSubclass = safe(C_Item.GetItemInfoInstant, ranged)
        classID, subclass = itemClass, itemSubclass
    end
    if classID == 2 and (subclass == 2 or subclass == 3 or subclass == 18) then return subclass end
end

local function ammoSnapshot()
    local ammo = safe(GetInventoryItemID, "player", INVSLOT_AMMO or 0)
    local subclass = rangedWeaponSubclass()
    if not subclass then return false end
    local gun = subclass == 3
    local required = gun and "bullets" or "arrows"
    local bagName = gun and "ammo pouch" or "quiver"
    local bagSubclass = gun and Enum.ItemQuiverSubclass.Ammopouch or Enum.ItemQuiverSubclass.Quiver
    local found, count, slots = countAmmoInBags(ammo, bagSubclass)
    if not found then return true, ammo end
    if not ammo then return true, nil, nil, required, false, bagName end
    local _, _, _, _, _, ammoClass, ammoSubclass = safe(C_Item.GetItemInfoInstant, ammo)
    local expectedSubclass = gun and 3 or 2
    local mismatch = ammoClass ~= nil and ammoSubclass ~= nil
        and (ammoClass ~= Enum.ItemClass.Projectile or ammoSubclass ~= expectedSubclass)
    return true, ammo, count, required, mismatch, bagName, slots
end

local function updateAmmoAlerts()
    if not db.ammoAlert then
        ammoStatus = nil
        countedAmmo, lowAmmoWarned, criticalAmmoWarned = nil, nil, nil
        groupAmmoPending = nil
        return
    end
    if db.ammoOutOfCombatOnly and InCombatLockdown() then return end
    local ranged, ammo, count, required, mismatch, bagName, slots = ammoSnapshot()
    local groupCheck = groupAmmoPending and Watch.Context() ~= "pvp"
    if not ranged or not bagName or not ammo or mismatch or count ~= nil then
        groupAmmoPending = nil
    end
    if not ranged or not bagName then
        ammoStatus = nil
    elseif not ammo then
        warnAmmo("missing:" .. required, nil, "Equip " .. required,
            ("No ammunition selected.\nEquip %s for your weapon."):format(required), groupCheck)
    elseif mismatch then
        warnAmmo("mismatch:" .. required, ammo, "Use " .. required,
            ("Wrong ammunition.\nEquip %s for your weapon."):format(required), groupCheck)
    elseif count == nil then
        return
    else
        if countedAmmo ~= ammo then
            countedAmmo, lowAmmoWarned, criticalAmmoWarned = ammo, nil, nil
        end
        local chatThreshold, raidThreshold = ammoThresholds(ammo, slots)
        local low = chatThreshold and count <= chatThreshold
        local critical = raidThreshold and count <= raidThreshold
        local warnLow = low and not lowAmmoWarned
        local warnCritical = critical and not criticalAmmoWarned
        lowAmmoWarned, criticalAmmoWarned = low, critical

        if count == 0 then
            warnAmmo("empty", ammo, ("None in %s"):format(bagName),
                ("Your %s has none of the ammunition you selected."):format(bagName), groupCheck)
            return
        end
        ammoStatus = nil
        if warnCritical or (groupCheck and critical) then
            announce("Ammo", ("Only %d shots in %s"):format(count, bagName), nil, db.ammoSound)
        end
        if warnLow or (groupCheck and low) then
            chatWarning("Ammo Alert", ("You have %d shots left in your %s."):format(count, bagName))
        end
    end
end

local function updateAmmo()
    updateAmmoAlerts()
    if not finishRaidCheckAfterAmmo then return end
    if groupAmmoPending and db.ammoOutOfCombatOnly and InCombatLockdown() then return end

    -- If the retry could not read ammo data, let the raid report run anyhow.
    -- Later inventory changes still use the normal ammunition alert rules.
    groupAmmoPending = nil
    local finish = finishRaidCheckAfterAmmo
    finishRaidCheckAfterAmmo = nil
    finish()
end

local function updateAmmoGroup(initialize)
    local grouped = safe(IsInGroup, LE_PARTY_CATEGORY_HOME)
    local raiding = safe(IsInRaid, LE_PARTY_CATEGORY_HOME)
    if grouped == nil or raiding == nil then return end
    local group = raiding and "raid" or (grouped and "party" or "solo")
    if initialize or group ~= homeAmmoGroup then
        homeAmmoGroup = group
        groupAmmoPending = not initialize and group ~= "solo" and Watch.Context() ~= "pvp"
        if groupAmmoPending then
            updateAmmo()
            return group
        end
    elseif Watch.Context() == "pvp" then
        groupAmmoPending = nil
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
                    announce("Feign", feignMessage, feignChat, db.feignSound)
                    return
                end
            end
        end)
    end)
end

local petWarningDetails = {
    missing = {"Missing", "Your pet is missing"},
    dead = {"Dead", "Your pet is dead"},
    happiness = {"Below Happy", "Feed your pet for 125% damage"},
}

function Watch.Test(kind)
    if kind == "aspect" then
        local preview = {}
        Watch.aspectPreview = preview
        aspectIcon.previewTexture = aspectTexture(13165) or Watch.icon
        render()
        ping(aspectSoundEnabled(13165))
        C_Timer.After(5, function()
            if Watch.aspectPreview ~= preview then return end
            Watch.aspectPreview = nil
            aspectIcon.previewTexture = nil
            render()
        end)
    elseif kind == "feign" then
        announce("Feign", feignMessage, feignChat, db.feignSound, true)
    elseif kind == "ammo" then
        announce("Ammo", "50 shots left", "You have 50 shots left in your ammo bag.", db.ammoSound, true)
    elseif kind == "pet" then
        local detail = petWarningDetails.dead
        announce("Pet", detail[1], detail[2], db.petSound, true)
    end
end
local petWarning, petCheckQueued
local petHealthHighlight, petHealthCurve, petHealthCurveThreshold
local petHappinessClick
local petDismissed, seenPet, petKnownDead = false, false, false
local petHappinessCheckAt = 0
local petHappinessTimer
local nextPetHappinessWarning = 0
local petDeathWarnAt
local petHappinessDelay = 60
local petDeathAfterCombatAt = 0
local petMissingAfterTalentChangeAt = 0
local revivePetSpells = {[982] = true, [23499] = true}


local function petStatus()
    local exists = safe(UnitExists, "pet")
    if exists == nil then return "status unavailable" end
    if not exists then
        if petDismissed then return "dismissed" end
        if petKnownDead then return "dead", "dead" end
        local pets = safe(C_StableInfo and C_StableInfo.GetActivePetList)
        local hasPet = type(pets) == "table" and next(pets) ~= nil
        if hasPet or (type(pets) ~= "table" and seenPet) then return "missing", "missing" end
        return "no active pet registered"
    end

    seenPet = true
    local dead = safe(UnitIsDeadOrGhost, "pet")
    if dead ~= nil then petKnownDead = dead end
    if dead == true then return "dead", "dead" end
    if dead == nil then return "status unavailable" end
    if GetTime() < petHappinessCheckAt then return "waiting to check happiness" end

    local mood = safe(C_PetInfo and C_PetInfo.GetPetHappiness) or safe(GetPetHappiness)
    if mood == 3 then return "Happy (125% damage)", nil, true end
    if mood == 2 then return "Content (100% damage)", "happiness", true end
    if mood == 1 then return "Unhappy (75% damage)", "happiness", true end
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
        announce("Pet", "Growl autocast on", "Growl autocast is on (tank assigned).", db.petSound)
    end
end

local function stopPetHappinessTimer()
    if not petHappinessTimer then return end
    petHappinessTimer:Cancel()
    petHappinessTimer = nil
end

local function scheduleFirstPetHappinessCheck()
    local checkAt = GetTime() + petHappinessDelay
    petHappinessCheckAt = checkAt
    local function tryCheck()
        if petHappinessCheckAt ~= checkAt then return end
        Watch.UpdatePet()
        if petHappinessCheckAt == checkAt and GetTime() < checkAt + 8 then
            C_Timer.After(0.5, tryCheck)
        end
    end
    C_Timer.After(petHappinessDelay, tryCheck)
end

local function syncPetHappinessClick()
    if InCombatLockdown() then return end
    local spell = db.petHealthAlert and Watch.mendPetSpell or nil
    if not petHappinessClick and spell and PetFrameHappiness then
        local button = CreateFrame("Button", nil, PetFrameHappiness, "SecureActionButtonTemplate")
        button:SetAllPoints()
        button:EnableMouse(true)
        button:SetMouseMotionEnabled(false)
        button:SetPassThroughButtons("RightButton", "MiddleButton", "Button4", "Button5")
        button:RegisterForClicks("LeftButtonDown", "LeftButtonUp")
        button:SetAttribute("type1", "spell")
        button:Hide()
        petHappinessClick = button
    end
    if not petHappinessClick or petHappinessClick.mendPetSpell == spell then return end

    petHappinessClick:SetAttribute("spell", spell)
    petHappinessClick.mendPetSpell = spell
    if spell then
        RegisterStateDriver(petHappinessClick, "visibility", "[@player,dead] hide; [@pet,exists,nodead] show; hide")
    else
        UnregisterStateDriver(petHappinessClick, "visibility")
        petHappinessClick:Hide()
    end
end

local function readPetHealthFraction()
    local health = safe(UnitHealth, "pet")
    local maxHealth = safe(UnitHealthMax, "pet")
    if health and maxHealth and maxHealth > 0 then return health / maxHealth end
    local fraction = safe(UnitHealthPercent, "pet", false)
    if type(fraction) == "number" then return fraction end
end

local function updatePetHealth()
    if not db.petHealthAlert or (db.petBeastMasteryOnly and primaryHunterTree() ~= 1)
        or safe(UnitExists, "pet") == false
        or safe(UnitIsDeadOrGhost, "pet") == true
        or recoveringFromDeath or safe(UnitIsDeadOrGhost, "player") then
        if petHealthHighlight then petHealthHighlight:SetAlpha(0) end
        return
    end

    if not petHealthHighlight then
        if not PetFrameHappiness then return end
        petHealthHighlight = CreateFrame("Frame", nil, PetFrameHappiness)
        petHealthHighlight:SetAllPoints()
        petHealthHighlight:SetAlpha(0)
        local texture = petHealthHighlight:CreateTexture(nil, "ARTWORK")
        texture:SetAllPoints()
        texture:SetTexture(safe(C_Spell.GetSpellTexture, 136) or "Interface\\Icons\\Ability_Hunter_MendPet")
        local glow = createAlertGlow(petHealthHighlight)
        if glow then
            glow:ClearAllPoints()
            glow:SetPoint("TOPLEFT", petHealthHighlight, "TOPLEFT", -5, 5)
            glow:SetPoint("BOTTOMRIGHT", petHealthHighlight, "BOTTOMRIGHT", 5, -5)
            petHealthHighlight:HookScript("OnHide", function()
                glow.ProcStartAnim:Stop()
                glow.ProcLoop:Stop()
            end)
            petHealthHighlight:HookScript("OnShow", function() glow.ProcStartAnim:Play() end)
            glow:Show()
            if petHealthHighlight:IsVisible() then glow.ProcStartAnim:Play() end
        end

    end
    local threshold = db.petHealthThreshold / 100
    local fraction = readPetHealthFraction()
    if fraction then
        local low = fraction > 0 and fraction < threshold
        petHealthHighlight:SetAlpha(low and 1 or 0)
        return
    end

    if threshold ~= petHealthCurveThreshold and C_CurveUtil and C_CurveUtil.CreateCurve and Enum.LuaCurveType then
        petHealthCurve = C_CurveUtil.CreateCurve()
        petHealthCurve:SetType(Enum.LuaCurveType.Step)
        petHealthCurve:AddPoint(0, 0)
        petHealthCurve:AddPoint(0.000001, 1)
        petHealthCurve:AddPoint(threshold, 0)
        if threshold < 1 then petHealthCurve:AddPoint(1, 0) end
        petHealthCurveThreshold = threshold
    end
    if petHealthCurve then
        -- WoW drives the icon opacity without exposing restricted pet health.
        local ok, alpha = pcall(UnitHealthPercent, "pet", false, petHealthCurve)
        if ok and (secret(alpha) or type(alpha) == "number") then
            petHealthHighlight:SetAlpha(alpha)
            return
        end
    end
    petHealthHighlight:SetAlpha(0)
end

local function updatePet(afterCombat)
    syncPetHappinessClick()
    updatePetHealth()
    if db.petBeastMasteryOnly and primaryHunterTree() ~= 1 then
        petWarning, petDeathWarnAt, growlWarned = nil, nil, false
        petHappinessCheckAt = 0
        stopPetHappinessTimer()
        return
    end
    if not db.petHappinessAlert then
        petHappinessCheckAt = 0
        stopPetHappinessTimer()
    end
    if recoveringFromDeath or safe(UnitIsDeadOrGhost, "player")
        or IsMounted() or safe(UnitOnTaxi, "player") or safe(UnitInVehicle, "player") then
        return
    end
    updateGrowl()
    if not db.petPresenceAlert and not db.petHappinessAlert then
        petWarning = nil
        petDeathWarnAt = nil
        return
    end

    if db.petHappinessAlert and petHappinessCheckAt == 0 and petKnownDead
        and safe(UnitExists, "pet") == true and safe(UnitIsDeadOrGhost, "pet") == false then
        scheduleFirstPetHappinessCheck()
    end
    local status, warning, happinessRead = petStatus()
    if status == "status unavailable" then return end
    local firstHappinessCheck = happinessRead and petHappinessCheckAt > 0
    if firstHappinessCheck then petHappinessCheckAt = 0 end
    if warning == "happiness" then
        if not db.petHappinessAlert then warning = nil end
    elseif not db.petPresenceAlert or (warning == "missing" and primaryHunterTree() ~= 1) then
        warning = nil
    end
    if warning == "missing" and GetTime() < petMissingAfterTalentChangeAt then return end
    if warning ~= "dead" then
        petDeathWarnAt = nil
    elseif warning ~= petWarning then
        if InCombatLockdown() then return end
        local now = GetTime()
        if not petDeathWarnAt then
            if now < petDeathAfterCombatAt then
                petDeathWarnAt = petDeathAfterCombatAt
            else
                local deadline = now + 4
                petDeathWarnAt = deadline
                C_Timer.After(4, function()
                    if petDeathWarnAt == deadline then updatePet() end
                end)
            end
        end
        if now < petDeathWarnAt or now < petDeathAfterCombatAt then return end
    end
    local previousWarning = petWarning
    petWarning = warning
    local detail = petWarningDetails[warning]
    if warning == "happiness" then
        local now = GetTime()
        if firstHappinessCheck or (afterCombat == true and not InCombatLockdown()
            and now >= nextPetHappinessWarning) then
            chatWarning("Pet Alert", detail[2])
            nextPetHappinessWarning = now + 300
        end
    elseif detail and warning ~= previousWarning then
        announce("Pet", detail[1], detail[2], db.petSound)
    end
end

local function queuePetCheck()
    if petCheckQueued then return end
    petCheckQueued = true
    C_Timer.After(0.7, function()
        petCheckQueued = false
        updatePet()
    end)
end

local function queuePetCheckAfterTalentChange()
    local delay = 2
    local readyAt = GetTime() + delay
    petMissingAfterTalentChangeAt = readyAt
    queuePetCheck()
    C_Timer.After(delay, function()
        if petMissingAfterTalentChangeAt == readyAt then
            petMissingAfterTalentChangeAt = 0
            updatePet()
        end
    end)
end

Watch.UpdatePet = updatePet

local function report(message)
    DEFAULT_CHAT_FRAME:AddMessage("HW - " .. message, 1, 1, 1)
end

local function checkAspects()
    local context = Watch.Context()
    if context == "inn" then
        report("Aspects: reminder disabled in inns.")
        return
    end
    local expected, reason = aspectStatus()
    local choice = aspectLabels[expected] or (expected == "any" and "Any aspect" or "No reminder")
    for _, row in ipairs(Watch.contexts) do
        if row[1] == context then
            report(("Aspects (%s, %s): %s."):format(row[2], choice, reason))
            break
        end
    end

end

local function checkTrueshot()
    local status, missing = trueshotStatus()
    if missing and activeAspect then status = status .. "; aspect warning shown first" end
    report("Trueshot Aura: " .. status .. ".")
end

local function checkPet()
    report("Pet: " .. petStatus() .. ".")
end

local function checkTracking()
    local wanted, _, detail = wantedTracking()
    if wanted then
        local entry = trackingEntries()[wanted]
        local status = entry and (entry[2] and "active" or "switch pending or blocked") or "unavailable in the tracking menu"
        if detail then status = detail .. "; " .. status end
        report(("Tracking: %s (%s)."):format(spellName(wanted) or tostring(wanted), status))
    else
        report("Tracking: " .. detail .. ".")
    end
end

local function checkAmmo()
    local ranged, ammo, count, required, mismatch, bagName, slots = ammoSnapshot()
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
    local chatThreshold, raidThreshold = ammoThresholds(ammo, slots)
    local thresholdText = chatThreshold and ("chat %d, raid warning %d"):format(chatThreshold, raidThreshold)
        or "automatic thresholds unavailable"
    report(("Ammunition: %s (%s; warning %s)."):format(
        ammoDetail, thresholdText, db.ammoAlert and "on" or "off"))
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

local raidAmmoBySubclass = {
    [2] = {
        [18042] = true, -- Thorium Headed Arrow
        [12654] = true, -- Doomshot
        [274387] = true, -- Swiftfeather Arrow
    },
    [3] = {
        [15997] = true, -- Thorium Shells
        [13377] = true, -- Miniature Cannon Balls
        [274388] = true, -- Swiftstrike Shot
    },
}

local function raidItemCounts(id)
    local carried = safe(C_Item.GetItemCount, id, false)
    local withBank = safe(C_Item.GetItemCount, id, true, false, false, false)
    local bank = carried and withBank and math.max(0, withBank - carried)
    return carried, bank
end

local raidWaterIDs = {
    8766, 287964, -- Morning Glory Dew
    8078, 8079, -- Conjured Sparkling Water, Conjured Crystal Water
    13724, 19301, 19318, -- Enriched Manna Biscuit, Alterac Manna Biscuit, Bottled Alterac Spring Water
}

local function raidSupplyCounts(ids, extraID)
    local total, bankTotal = 0, 0
    for _, id in ipairs(ids) do
        local count, bank = raidItemCounts(id)
        if count == nil then return end
        total, bankTotal = total + count, bankTotal + (bank or 0)
    end
    if extraID and extraID > 0 then
        local count, bank = raidItemCounts(extraID)
        if count == nil then return end
        total, bankTotal = total + count, bankTotal + (bank or 0)
    end
    return total, bankTotal
end

local function warnPartyWater()
    if not db.raidCheck or db.raidWaterMinimum <= 0 then return end
    local count = raidSupplyCounts(raidWaterIDs)
    if count and count < db.raidWaterMinimum then
        chatWarning("Water Alert", ("Water %d/%d."):format(count, db.raidWaterMinimum))
    end
end

local function raidAmmoCount(projectileSubclass)
    local accepted = raidAmmoBySubclass[projectileSubclass]
    local total = 0
    for bag = Enum.BagIndex.Backpack, Enum.BagIndex.Bag_4 do
        local slots = safe(C_Container.GetContainerNumSlots, bag)
        if slots == nil then return end
        for slot = 1, slots do
            local ok, item = pcall(C_Container.GetContainerItemInfo, bag, slot)
            if not ok or secret(item) then return end
            if item then
                local id = plain(item.itemID)
                if not id then return end
                if accepted[id] then
                    local count = plain(item.stackCount)
                    if not count then return end
                    total = total + count
                end
            end
        end
    end
    local bankTotal = 0
    for id in pairs(accepted) do
        local _, bank = raidItemCounts(id)
        bankTotal = bankTotal + (bank or 0)
    end
    return total, bankTotal
end

function Watch.RaidEquipmentSetChoices()
    local choices = {{-1, "No set check"}}
    local ids = safe(C_EquipmentSet and C_EquipmentSet.GetEquipmentSetIDs)
    local selected = db.raidEquipmentSet
    local found = false
    for _, value in ipairs(ids or {}) do
        local id = plain(value)
        local label = id and safe(C_EquipmentSet.GetEquipmentSetInfo, id)
        if label then
            choices[#choices + 1] = {id, label}
            if id == selected then found = true end
        end
    end
    if selected >= 0 and not found then choices[#choices + 1] = {selected, "Set unavailable"} end
    return choices
end

local function reportRaidCheck(test)
    local results = {}
    local function addResult(message, met, row)
        if met then return end
        row = row or results
        row[#row + 1] = warningYellow .. message .. "|r"
    end
    local function checkCount(label, count, minimum, bank, row)
        if count == nil then
            addResult(label .. " unavailable", false, row)
            return
        end
        local message = ("%s %d/%d"):format(label, count, minimum)
        if bank and bank > 0 then message = message .. (" (bank: %d)"):format(bank) end
        addResult(message, count >= minimum, row)
    end
    local foodAndWater = {}
    if db.raidFoodID > 0 and db.raidFoodMinimum > 0 then
        local count, bank = raidItemCounts(db.raidFoodID)
        checkCount("Buff food", count, db.raidFoodMinimum, bank, foodAndWater)
    end
    if db.raidWaterMinimum > 0 then
        local count, bank = raidSupplyCounts(raidWaterIDs)
        checkCount("Water", count, db.raidWaterMinimum, bank, foodAndWater)
    end
    if #foodAndWater > 0 then results[#results + 1] = table.concat(foodAndWater, " · ") end

    local flasksAndElixirs = {}
    if db.raidFlaskID > 0 and db.raidFlaskMinimum > 0 then
        local count, bank = raidItemCounts(db.raidFlaskID)
        checkCount("Flasks", count, db.raidFlaskMinimum, bank, flasksAndElixirs)
    end
    if db.raidElixirID > 0 and db.raidElixirMinimum > 0 then
        local count, bank = raidItemCounts(db.raidElixirID)
        checkCount("Elixirs", count, db.raidElixirMinimum, bank, flasksAndElixirs)
    end
    if #flasksAndElixirs > 0 then results[#results + 1] = table.concat(flasksAndElixirs, " · ") end

    local potions = {}
    if db.raidHealingPotionMinimum > 0 then
        local maxHealth = safe(UnitHealthMax, "player")
        -- Compare the Restored potion's 30% heal to the minimum Major roll.
        local restoredID = maxHealth and maxHealth * 0.30 >= 1312 and 282011
        local count, bank = raidSupplyCounts({13446}, restoredID)
        checkCount("Heal", count, db.raidHealingPotionMinimum, bank, potions)
    end
    if db.raidManaPotionMinimum > 0 then
        local maxMana = safe(UnitPowerMax, "player", 0)
        -- Compare the Restored potion's 20% mana to the minimum Major roll.
        local restoredID = maxMana and maxMana * 0.20 >= 1350 and 282013
        local count, bank = raidSupplyCounts({13444}, restoredID)
        checkCount("Mana", count, db.raidManaPotionMinimum, bank, potions)
    end
    if #potions > 0 then results[#results + 1] = table.concat(potions, " · ") end
    if db.raidAmmoMinimum > 0 then
        local subclass = rangedWeaponSubclass()
        if subclass then
            local gun = subclass == 3
            local count, bank = raidAmmoCount(gun and 3 or 2)
            checkCount(gun and "Bullets (Thorium+)" or "Arrows (Thorium+)", count, db.raidAmmoMinimum, bank)
        else
            addResult("No compatible ranged weapon", false)
        end
    end
    local durabilityAndEquipment = {}
    if db.raidDurabilityMinimum > 0 then
        local lowest
        for slot = 1, 19 do
            local current, maximum = safe(GetInventoryItemDurability, slot)
            if current and maximum and maximum > 0 then
                local durability = current / maximum * 100
                if not lowest or durability < lowest then lowest = durability end
            end
        end
        if lowest then
            local minimum = db.raidDurabilityMinimum
            local displayed = math.floor(lowest * 10) / 10
            local message = ("Durability %g%%"):format(displayed)
            if lowest <= minimum then message = message .. (" (minimum %d%%)"):format(minimum) end
            addResult(message, lowest >= minimum, durabilityAndEquipment)
        else
            addResult("Durability unavailable", false, durabilityAndEquipment)
        end
    end
    if db.raidEquipmentSet >= 0 then
        local name, _, _, equipped = safe(C_EquipmentSet and C_EquipmentSet.GetEquipmentSetInfo, db.raidEquipmentSet)
        if name and equipped ~= nil then
            local message = "Equipment: " .. name
            if not equipped then message = message .. " (not equipped)" end
            addResult(message, equipped, durabilityAndEquipment)
        else
            addResult("Equipment unavailable", false, durabilityAndEquipment)
        end
    end
    if #durabilityAndEquipment > 0 then results[#results + 1] = table.concat(durabilityAndEquipment, " · ") end
    if db.mainSpec > 0 then
        local specAbbreviations = {"BM", "MM", "SV"}
        local current = primaryHunterTree()
        if current ~= db.mainSpec then
            local currentSpec = specAbbreviations[current] or "unavailable"
            addResult(("Spec: %s (active: %s)"):format(specAbbreviations[db.mainSpec], currentSpec), false)
        end
    end
    if #results == 0 then return end
    chatWarning("Raid check", table.concat(results, "\n"), "|cffffffff", test)
end

function Watch.TestRaidCheck()
    reportRaidCheck(true)
end

local function checkFeign()
    if not feignWarningAllowed() then
        report("Feign Death: PvE check unavailable or disabled.")
    elseif next(enemiesStillTargeting()) then
        report("Feign Death: A hostile creature is currently targeting you.")
    else
        report("Feign Death: No detectable hostile creature is targeting you.")
    end
end

local manualChecks = {
    aspects = checkAspects, trueshot = checkTrueshot, tracking = checkTracking,
    pet = checkPet, feign = checkFeign, ammo = checkAmmo,
    raid = function() reportRaidCheck() end,
}

function Watch.Check(kind)
    if kind and kind ~= "" then
        local check = manualChecks[kind]
        if not check then return false end
        check()
    else
        checkAspects()
        checkTrueshot()
        checkPet()
        checkTracking()
        checkAmmo()
    end
    return true
end

local inHomeRaid, raidCheckTimer, raidCheckReady
local function updateRaidCheck()
    if not raidCheckReady then return end
    local joined = safe(IsInRaid, LE_PARTY_CATEGORY_HOME)
    if joined == nil or joined == inHomeRaid then return end
    inHomeRaid = joined
    finishRaidCheckAfterAmmo = nil
    if raidCheckTimer then
        raidCheckTimer:Cancel()
        raidCheckTimer = nil
    end
    if not joined or not db.raidCheck or Watch.Context() == "pvp" then return end
    raidCheckTimer = C_Timer.NewTimer(0.7, function()
        raidCheckTimer = nil
        local function finish()
            if db.raidCheck and safe(IsInRaid, LE_PARTY_CATEGORY_HOME) == true and Watch.Context() ~= "pvp" then
                reportRaidCheck()
            end
        end
        if groupAmmoPending then
            finishRaidCheckAfterAmmo = finish
            updateAmmo()
        else
            finish()
        end
    end)
end

local function delayAspectAfterZoneChange(delay)
    delay = delay or 2
    local deadline = GetTime() + delay
    if deadline <= aspectAfterZoneUntil then return end
    aspectAfterZoneUntil = deadline
    C_Timer.After(delay, function()
        if aspectAfterZoneUntil == deadline then updateAspect() end
    end)
end

local runtime = {nextSpeedWarning = 0}
function runtime.checkCombatWarnings()
    if not InCombatLockdown() or safe(UnitIsDeadOrGhost, "player") ~= false then return end
    local aspect = observedAspect()
    if aspect == nil then aspect = combatAspectReading or (lastAspectInstance and lastAspect) end
    local now = GetTime()
    if aspect == 5118 or aspect == 13159 then
        if now >= runtime.nextSpeedWarning then
            runtime.nextSpeedWarning = now + 5
            RaidWarningUtil.AddMessage(aspectLabels[aspect] .. " active in combat!", ChatTypeInfo.RAID_WARNING, 4)
            ping(aspectSoundEnabled(aspect))
        end
    else
        runtime.nextSpeedWarning = 0
    end

    if primaryHunterTree() ~= 2 then
        runtime.trackingWarningShown = false
        return
    end
    local entries = trackingEntries()
    for _, entry in pairs(entries) do
        if entry[2] then
            runtime.trackingWarningShown = false
            return
        end
    end
    if next(entries) and not runtime.trackingWarningShown then
        runtime.trackingWarningShown = true
        chatWarning("Tracking Alert", "No tracking active.")
    end
end

function runtime.finishInstanceExit()
    local exit = runtime.exitCleanup
    if not exit or InCombatLockdown() then return end
    local entries = trackingEntries()
    for _, entry in pairs(entries) do
        if entry[2] then pcall(C_Minimap.SetTracking, entry[1], false) end
    end
    local aspect, _, instance = readAspect()
    if exit.finalPass then
        if aspect and not exit.aspectRecast and aspect == exit.aspect and instance == exit.auraInstance then
            chatWarning("Aspect Alert", ("Remove %s from your buffs."):format(aspectLabels[aspect]))
        end
        runtime.exitCleanup = nil
        trackingClearPending = false
        updateTracking()
        return
    end

    exit.aspect, exit.auraInstance = aspect, instance
    if aspect and instance and not exit.aspectRecast then
        safe(C_UnitAuras.CancelAuraByInstanceID, "player", instance)
    end
    exit.finalPass = true
    C_Timer.After(1, function()
        if runtime.exitCleanup == exit then runtime.finishInstanceExit() end
    end)
end

function runtime.checkInstanceExit()
    local _, kind = IsInInstance()
    local instanced = kind == "party" or kind == "raid" or kind == "pvp"
    local id = instanced and trackingInstanceID() or nil
    if runtime.lastInstanceKind and (kind ~= runtime.lastInstanceKind or (id and runtime.lastInstanceID and id ~= runtime.lastInstanceID)) then
        local exit = {}
        runtime.exitCleanup = exit
        appliedInstanceTracking = nil
        trackingClearPending = true
        waitForNewTarget = not instanced
        C_Timer.After(0.5, function()
            if runtime.exitCleanup == exit then runtime.finishInstanceExit() end
        end)
    end
    runtime.lastInstanceKind = instanced and kind or nil
    runtime.lastInstanceID = id or (instanced and runtime.lastInstanceID or nil)
end

local handlers = {
    PLAYER_ENTERING_WORLD = function(isInitialLogin, isReloadingUI)
        runtime.checkInstanceExit()
        Watch.CheckMainSpecOnEntry(isInitialLogin or isReloadingUI)
        stopPetHappinessTimer()
        wipe(openCheetahInteractions)
        cheetahAfterInteractionUntil = 0
        trueshotWasMissing = false
        trueshotInstance = nil
        if isInitialLogin or isReloadingUI then inHomeRaid = safe(IsInRaid, LE_PARTY_CATEGORY_HOME) end
        raidCheckReady = true
        updateRaidCheck()
        if updateAmmoGroup(isInitialLogin or isReloadingUI or homeAmmoGroup == nil) == "party" then
            warnPartyWater()
        end
        delayAspectAfterZoneChange(isInitialLogin and 4 or 2)
        wasMounted = IsMounted()
        wasIndoorsInCapital = false
        cityCheetahGraceUntil = 0
        dismountUntil = 0
        aspectSettlingUntil = 0
        cheetahAfterCombatUntil = 0
        bgCheetahHint = false
        combatAspectReading = nil
        lastAspect, lastAspectAt, lastAspectSource = nil, nil, nil
        lastAspectInstance, removedAspectInstance = nil, nil
        targetChangedAt = nil
        duelActive = false
        feignRun = feignRun + 1
        refreshSpells()
        syncPetHappinessClick()
        if safe(UnitIsDeadOrGhost, "player") then beginAspectRecovery() else checkAfterRevive() end
        updateAspect()
        updateAmmo()
        updateTracking()
        queuePetCheck()
        if InCombatLockdown() and not runtime.combatWarnings then
            runtime.combatWarnings = C_Timer.NewTicker(1, runtime.checkCombatWarnings)
        end
        C_Timer.After(0.75, function()
            runtime.checkInstanceExit()
            updateTracking()
        end)
    end,
    SPELLS_CHANGED = function()
        refreshSpells()
        syncPetHappinessClick()
        updateAspect()
        updateTracking()
    end,
    TRAIT_CONFIG_UPDATED = function()
        refreshSpells()
        updateAspect()
        updateTracking()
        queuePetCheckAfterTalentChange()
    end,
    ACTIVE_TALENT_GROUP_CHANGED = function()
        updateTracking()
        queuePetCheckAfterTalentChange()
    end,
    UNIT_AURA = function(unit, updateInfo)
        if unit == "player" then updatePlayerAuras(updateInfo) end
    end,
    PLAYER_REGEN_DISABLED = function()
        petDeathWarnAt = nil
        if not runtime.combatWarnings then runtime.combatWarnings = C_Timer.NewTicker(1, runtime.checkCombatWarnings) end
        stopPetHappinessTimer()
        dismissedAspect, dismissedContext = nil, nil
        updateAspect()
        updateTracking()
        queuePetCheck()
    end,
    PLAYER_REGEN_ENABLED = function()
        local petDeathDeadline = GetTime() + 4
        petDeathAfterCombatAt = petDeathDeadline
        C_Timer.After(4, function()
            if db.petPresenceAlert and petDeathAfterCombatAt == petDeathDeadline then updatePet() end
        end)
        if runtime.combatWarnings then runtime.combatWarnings:Cancel() end
        runtime.combatWarnings, runtime.trackingWarningShown, runtime.nextSpeedWarning = nil, false, 0
        runtime.finishInstanceExit()
        syncPetHappinessClick()
        stopPetHappinessTimer()
        if db.petHappinessAlert then
            petHappinessTimer = C_Timer.NewTimer(4, function()
                petHappinessTimer = nil
                updatePet(true)
            end)
        end
        cheetahAfterCombatUntil = GetTime() + 2
        C_Timer.After(2, function()
            if expectedAspect() == 5118 then updateAspect() end
        end)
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
        generation = generation + 1
        beginAspectRecovery()
        updatePetHealth()
        petWarning = nil
        stopPetHappinessTimer()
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
    UNIT_MAXHEALTH = function(unit) if unit == "pet" then updatePetHealth() end end,
    UNIT_HEALTH = function(unit)
        if unit == "pet" then updatePetHealth() end
        if unit == "pet" and (db.petPresenceAlert or db.petHappinessAlert) then
            local dead = safe(UnitIsDeadOrGhost, "pet")
            if dead == true then petKnownDead = true end
            if dead == true and db.petPresenceAlert and petWarning ~= "dead" then
                updatePet()
            elseif dead == false and (petKnownDead or petWarning == "dead") then
                queuePetCheck()
            end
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
        updateRaidCheck()
        if raidCheckReady and updateAmmoGroup(false) == "party" then
            warnPartyWater()
        end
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
    ZONE_CHANGED_INDOORS = updateAspect,
    PLAYER_INTERACTION_MANAGER_FRAME_SHOW = function(interactionType)
        interactionType = plain(interactionType)
        if not cheetahInteractionTypes[interactionType] then return end
        openCheetahInteractions[interactionType] = true
        if expectedAspect() == 5118 then updateAspect() end
    end,
    PLAYER_INTERACTION_MANAGER_FRAME_HIDE = function(interactionType)
        interactionType = plain(interactionType)
        if not openCheetahInteractions[interactionType] then return end
        openCheetahInteractions[interactionType] = nil
        if not next(openCheetahInteractions) then
            local delay = 4
            local deadline = GetTime() + delay
            cheetahAfterInteractionUntil = deadline
            C_Timer.After(delay, function()
                if cheetahAfterInteractionUntil == deadline then updateAspect() end
            end)
        end
    end,
    ZONE_CHANGED_NEW_AREA = function()
        runtime.checkInstanceExit()
        combatAspectReading = nil
        trueshotWasMissing = false
        trueshotInstance = nil
        delayAspectAfterZoneChange()
        updateAspect()
        updateTracking()
    end,
    PLAYER_EQUIPMENT_CHANGED = updateAmmo,
    UNIT_INVENTORY_CHANGED = function(unit) if unit == "player" then updateAmmo() end end,
    BAG_UPDATE_DELAYED = updateAmmo,
    BAG_CONTAINER_UPDATE = updateAmmo,
    NAME_PLATE_UNIT_ADDED = function(unit) plates[unit] = {} end,
    NAME_PLATE_UNIT_REMOVED = function(unit) plates[unit] = nil end,
    UNIT_SPELLCAST_START = function(unit, _, spellID)
        if unit == "player" and Watch.Context() == "capital" and isMountSpell(plain(spellID)) then
            C_Timer.After(0, updateAspect)
        end
    end,
    UNIT_SPELLCAST_STOP = function(unit, _, spellID)
        if unit == "player" and Watch.Context() == "capital" and isMountSpell(plain(spellID)) then
            cityCheetahGraceUntil = math.max(cityCheetahGraceUntil, GetTime() + 0.25)
            C_Timer.After(0.25, updateAspect)
        end
    end,
    UNIT_SPELLCAST_SUCCEEDED = function(unit, _, spellID)
        if unit ~= "player" then return end
        spellID = plain(spellID)
        if not spellID then return end
        local aspect = aspectID(spellID)
        if aspect then
            if runtime.exitCleanup then runtime.exitCleanup.aspectRecast = true end
            checkAspectAfterCast(aspect)
        end
        if trueshotRanks[spellID] then
            trueshotWasMissing = false
            C_Timer.After(0, updateAspect)
        end
        if spellID == 2641 then
            petDismissed = true
            petKnownDead = false
            petHappinessCheckAt = 0
            queuePetCheck()
        elseif spellID == 883 or revivePetSpells[spellID] or spellID == 1515 or spellID == 6991 then
            if spellID ~= 6991 then petDismissed = false end
            if spellID == 883 or spellID == 1515 then petKnownDead = false end
            if db.petHappinessAlert and (spellID == 883 or revivePetSpells[spellID]) then
                scheduleFirstPetHappinessCheck()
            end
            queuePetCheck()
        end
        if spellID == 5384 and feignWarningAllowed() then
            scheduleFeignCheck()
        end
    end,
}
handlers.PLAYER_UPDATE_RESTING = function()
    delayAspectAfterZoneChange()
    updateAspect()
end
handlers.UPDATE_SHAPESHIFT_FORM = updateAspect

events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, event, ...)
    if event == "ADDON_LOADED" then
        if ... ~= name then return end
        HunterWatchDB = type(HunterWatchDB) == "table" and HunterWatchDB or {}
        db = HunterWatchDB
        if not db.raidDefaultsUpdated and db.raidCheck == false
            and db.raidFoodID == 0 and db.raidFlaskID == 0
            and db.raidFoodMinimum == 5 and db.raidFlaskMinimum == 1
            and db.raidAmmoMinimum == 1000 and db.raidDurabilityMinimum == 20 then
            db.raidCheck, db.raidFoodID, db.raidFlaskID = nil, nil, nil
            db.raidFoodMinimum, db.raidAmmoMinimum, db.raidDurabilityMinimum = nil, nil, nil
        end
        db.raidDefaultsUpdated = true
        if not db.raidSupplyDefaultsUpdated then
            if db.raidFoodID == defaults.raidFoodID and db.raidFoodMinimum == 10 then
                db.raidFoodMinimum = defaults.raidFoodMinimum
            end
    if db.raidFlaskID == defaults.raidFlaskID and db.raidFlaskMinimum == 1 then
                db.raidFlaskMinimum = defaults.raidFlaskMinimum
            end
            db.raidSupplyDefaultsUpdated = true
        end
        if not db.raidFlaskMinimumUpdated then
            if db.raidFlaskID == defaults.raidFlaskID and db.raidFlaskMinimum == 5 then
                db.raidFlaskMinimum = defaults.raidFlaskMinimum
            end
            db.raidFlaskMinimumUpdated = true
        end
        if not db.raidAmmoMinimumUpdated then
            if db.raidAmmoMinimum == 1500 then db.raidAmmoMinimum = defaults.raidAmmoMinimum end
            db.raidAmmoMinimumUpdated = true
        end
        if not db.raidDurabilityMinimumUpdated then
            if db.raidDurabilityMinimum == 50 then db.raidDurabilityMinimum = defaults.raidDurabilityMinimum end
            db.raidDurabilityMinimumUpdated = true
        end
        if db.trackNonAttackable == nil then db.trackNonAttackable = db.trackNPCs end
        if db.pvpTracking == nil and db.pvpTrack == false then db.pvpTracking = "off" end
        if db.pvpTracking ~= "off" and not pvpTrackingIDs[db.pvpTracking] then
            db.pvpTracking = defaults.pvpTracking
        end
        if type(db.raidWarningDuration) == "number" then
            for _, key in pairs(warningDurationKeys) do
                if db[key] == nil then db[key] = db.raidWarningDuration end
            end
        end
        db.raidWarningDuration = nil
        for key, value in pairs(defaults) do
            if type(db[key]) ~= type(value) then db[key] = value end
        end
        if db.capital == nil then db.capital = db.resting end
        for key, value in pairs(aspectDefaults) do
            local saved = db[key]
            if saved ~= "any" and saved ~= "off" and not aspectLabels[saved] then db[key] = value end
        end
        if not db.ammoDefaultUpdated then
            if db.ammoThreshold == 200 then db.ammoThreshold = defaults.ammoThreshold end
            db.ammoDefaultUpdated = true
        end
        if not db.ammoAutomaticThresholdUpdated then
            if db.ammoThreshold == 1000 then db.ammoThreshold = defaults.ammoThreshold end
            db.ammoAutomaticThresholdUpdated = true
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
