local name, Watch = ...

local secret = issecretvalue or function() return false end
local function plain(value)
    if not secret(value) then return value end
end
local function safe(fn, ...)
    if not fn then return end
    local ok, a, b, c, d, e, f, g = pcall(fn, ...)
    if ok then return plain(a), plain(b), plain(c), plain(d), plain(e), plain(f), plain(g) end
end

Watch.icon = "Interface\\Icons\\Trade_Mining"
local defaults = {tracking = "auto", sound = true, chat = false, iconSize = 44, x = -144, y = 160,
    world = true, capital = true, party = true, raid = true, pvp = true,
    pick = true, knife = true, spanner = true, microAdjustor = true, runedRod = true, trainer = true,
    loginDelay = 4, zoneDelay = 2, reviveDelay = 0.55,
    raidWarning = true, raidWarningDuration = 6, cooldownChat = true,
    alchemyCooldowns = true, moonclothCooldown = true, saltCooldown = true, linkReagentBag = true}
local db, unlocked, missing, preview, waiting
local delayKey, alertDeadline
local trackingBeforeCombat
local minerals, herbs = 2580, 2383
local labels = {[minerals] = "Find Minerals", [herbs] = "Find Herbs"}
local trackedByID = {[minerals] = true, [herbs] = true}
local trackedByName = {}

function Watch.DefaultValue(key)
    return defaults[key]
end

function Watch.ClampNumber(key, value)
    if key == "loginDelay" or key == "zoneDelay" or key == "reviveDelay" then
        local seconds = key == "reviveDelay" and math.floor(value * 100 + 0.5) / 100 or math.floor(value)
        return math.max(0, math.min(60, seconds))
    end
    if key == "raidWarningDuration" then return math.max(4, math.min(15, math.floor(value))) end
    return math.max(20, math.min(128, math.floor(value)))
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
local trackingIcon = hud:CreateTexture(nil, "ARTWORK")
trackingIcon:SetAllPoints()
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
    pulse = trackingIcon:CreateAnimationGroup()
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
hud:SetScript("OnDragStart", function(self) if unlocked then self:StartMoving() end end)
hud:SetScript("OnDragStop", function(self)
    if not unlocked then return end
    self:StopMovingOrSizing()
    local x, y = self:GetCenter()
    local cx, cy = UIParent:GetCenter()
    if x and cx then db.x, db.y = x - cx, y - cy end
    placeHUD()
end)
function Watch.SetIconSize()
    local size = db.iconSize
    hud:SetSize(size, size)
    if proc then proc:SetSize(size * 1.4, size * 1.4) end
end


local details = hud:CreateFontString(nil, "OVERLAY", "GameFontNormal")
details:SetPoint("TOP", hud, "BOTTOM", 0, -8)
local messages = {}
local icons = {
    pick = "Interface\\Icons\\INV_Pick_02", knife = "Interface\\Icons\\INV_Misc_Pelt_Wolf_01",
    spanner = "Interface\\Icons\\INV_Misc_Wrench_01", microAdjustor = "Interface\\Icons\\INV_Misc_Screwdriver_02",
    runedRod = "Interface\\Icons\\INV_Staff_01",
    trainer = "Interface\\Icons\\INV_Misc_Book_09",
}

local function hideTooltip(self)
    if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
end
local function visibleTracking()
    if not unlocked and not preview and not waiting and labels[missing] then return missing end
end

local function clickableTracking()
    local id = visibleTracking()
    if id and (not InCombatLockdown() or id == trackingBeforeCombat) then return id end
end

hud:SetScript("OnEnter", function(self)
    if unlocked then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText("GatherWatch")
    if clickableTracking() then
        GameTooltip:AddLine("LMB: Enable tracking", 0.75, 0.75, 0.75, true)
    end
    GameTooltip:AddLine("RMB: Dismiss alert", 0.75, 0.75, 0.75, true)
    GameTooltip:Show()
end)
hud:SetScript("OnLeave", hideTooltip)
hud:SetScript("OnHide", hideTooltip)

local function render()
    if not InCombatLockdown() then trackingBeforeCombat = visibleTracking() end
    local id = preview and minerals or (not waiting and missing) or (unlocked and minerals)
    hud:EnableMouse(id ~= nil)
    if id then
        details:SetText((preview or waiting) and "" or table.concat(messages, "\n"))
        trackingIcon:SetTexture(icons[id] or safe(C_Spell.GetSpellTexture, id)
            or (id == herbs and "Interface\\Icons\\Trade_Herbalism" or Watch.icon))
        hud:Show()
    end
    animateAlert(id ~= nil)
    if not id then hud:Hide() end
end

function Watch.ToggleMove()
    unlocked = not unlocked
    hideTooltip(hud)
    if not unlocked then hud:StopMovingOrSizing() end
    render()
    return unlocked
end
function Watch.ResetPosition()
    db.x, db.y = defaults.x, defaults.y
    placeHUD()
end

local function trackingEntries(findInactive)
    local entries = not findInactive and {}
    local count = safe(C_Minimap.GetNumTrackingTypes) or 0
    for index = 1, count do
        local value, _, active, _, _, id = safe(C_Minimap.GetTrackingInfo, index)
        local label = value
        if type(value) == "table" then
            label, active, id = plain(value.name), plain(value.active), plain(value.spellID)
        end
        id = trackedByID[id] and id or trackedByName[label]
        if id and active ~= nil then
            local enabled = active == true or active == 1
            if findInactive then
                if id == findInactive and not enabled then return index end
            else
                entries[id] = enabled
            end
        end
    end
    return entries
end

local function needed(entries)
    if db.tracking == "auto" then
        if entries[minerals] or entries[herbs] then return end
        if entries[minerals] == false then return minerals end
        if entries[herbs] == false then return herbs end
    elseif entries[db.tracking] == false then
        return db.tracking
    end
end

local function report(message)
    DEFAULT_CHAT_FRAME:AddMessage("|cffe8bd72GW -|r " .. message, 1, 1, 1)
end

local function showWarning(message, chat, test)
    local prefix = "GatherWatch Alert:"
    if chat then
        local marker = test and "|cff9a9a9aTest ·|r " or ""
        DEFAULT_CHAT_FRAME:AddMessage(marker .. "|cffffff00" .. prefix .. "|r " .. message, 1, 1, 1)
    end
    if db.raidWarning and RaidWarningFrame and RaidNotice_AddMessage then
        local color = ChatTypeInfo and ChatTypeInfo.RAID_WARNING
        if color then
            local marker = test and "Test · " or ""
            RaidNotice_AddMessage(RaidWarningFrame, marker .. prefix .. " " .. message, color, db.raidWarningDuration)
        end
    end
end

local professions = {
    {id = 186, name = "Mining", spell = minerals, tools = {
        {key = "pick", name = "Mining Pick", items = {2901, 260811}},
    }},
    {id = 182, name = "Herbalism", spell = herbs},
    {id = 393, name = "Skinning", tools = {
        {key = "knife", name = "Skinning Knife", items = {7005, 260811, 12709, 19901}},
    }},
    {id = 171, name = "Alchemy"},
    {id = 164, name = "Blacksmithing"},
    {id = 185, name = "Cooking"},
    {id = 333, name = "Enchanting", tools = {
        {key = "runedRod", name = "Runed Copper Rod", item = 6218, rank = 1, nextRank = 100},
        {key = "runedRod", name = "Runed Silver Rod", item = 6339, rank = 100, nextRank = 150},
        {key = "runedRod", name = "Runed Golden Rod", item = 11130, rank = 150, nextRank = 200},
        {key = "runedRod", name = "Runed Truesilver Rod", item = 11145, rank = 200, nextRank = 290},
        {key = "runedRod", name = "Runed Arcanite Rod", item = 16207, rank = 290},
    }},
    {id = 202, name = "Engineering", tools = {
        {key = "spanner", name = "Arclight Spanner", item = 6219, rank = 50},
        {key = "microAdjustor", name = "Gyromatic Micro-Adjustor", item = 10498, rank = 175},
    }},
    {id = 129, name = "First Aid"},
    {id = 165, name = "Leatherworking"},
    {id = 197, name = "Tailoring"},
}
local professionsByID = {}
for _, profession in ipairs(professions) do professionsByID[profession.id] = profession end

local capitals = {[1453]=true, [1454]=true, [1455]=true, [1456]=true, [1457]=true, [1458]=true}
local areas = {world="Open world", capital="Capital city", party="Dungeon", raid="Raid", pvp="PvP"}
local function context()
    local _, kind = IsInInstance()
    if kind == "arena" or kind == "pvp" then return "pvp" end
    if kind == "party" or kind == "raid" then return kind end
    return capitals[safe(C_Map.GetBestMapForUnit, "player")] and "capital" or "world"
end

local learned, entries, area
local function readSkills()
    learned = false
    for _, p in ipairs(professions) do
        p.known, p.rank, p.cap = false, nil, nil
    end
    for _, slot in pairs({safe(GetProfessions)}) do
        local _, _, rank, cap, _, _, id = safe(GetProfessionInfo, slot)
        local p = professionsByID[id]
        if p then learned, p.known, p.rank, p.cap = true, true, rank, cap end
    end
    local firstAid = professionsByID[129]
    if not firstAid.known and C_TradeSkillUI then
        local info = safe(C_TradeSkillUI.GetProfessionInfoBySkillLineID, firstAid.id)
        local rank = info and plain(info.skillLevel)
        local cap = info and plain(info.maxSkillLevel)
        if rank and rank > 0 then
            learned, firstAid.known, firstAid.rank, firstAid.cap = true, true, rank, cap
        end
    end
end

local function hasTool(items)
    local readable = true
    for _, id in ipairs(items) do
        local count = safe(C_Item.GetItemCount, id, false)
        if count and count > 0 then return true end
        if not count then readable = false end
    end
    if readable then return false end
end

local function hasToolInBags(item)
    if not C_Container or not C_Container.GetContainerItemID then return end
    for bag = 0, (NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS) do
        local slots = safe(C_Container.GetContainerNumSlots, bag)
        if not slots then return end
        for slot = 1, slots do
            if C_Container.GetContainerItemID(bag, slot) == item then return true end
        end
    end
    return false
end

local function readTools()
    for _, p in ipairs(professions) do
        if p.known and p.tools then
            for _, tool in ipairs(p.tools) do
                tool.required = not tool.rank or (p.rank and p.rank >= tool.rank
                    and (not tool.nextRank or p.rank < tool.nextRank))
                if tool.required then
                    if tool.item then
                        tool.present = hasToolInBags(tool.item)
                    else
                        tool.present = hasTool(tool.items)
                    end
                end
            end
        end
    end
end

local function atLimit(p)
    return p.rank and p.cap and p.cap > 0 and p.rank >= p.cap and p.cap < 300
end

local cooldownGroups = {
    { key = "transmute", profession = 171, label = "Alchemy transmutations",
        spells = {17187, 1317279, 17559, 17560, 17561, 17562, 17563, 17564, 17565, 17566, 22732} },
    { key = "gold", profession = 171, label = "Transmute: Iron to Gold", spells = {11479} },
    { key = "truesilver", profession = 171, label = "Transmute: Mithril to Truesilver", spells = {11480} },
    { key = "mooncloth", profession = 197, label = "Mooncloth", spells = {18560} },
    { key = "salt", profession = 165, label = "Salt Shaker (Refined Deeprock Salt)", item = 15846, rank = 250 },
}
local cooldownOptions = {[171] = "alchemyCooldowns", [197] = "moonclothCooldown", [165] = "saltCooldown"}
local professionRecipe = {}
for _, group in ipairs(cooldownGroups) do
    for _, id in ipairs(group.spells or {}) do professionRecipe[id] = true end
end

local function spellRemaining(id, now)
    local trades = C_TradeSkillUI
    local recipe = trades and safe(trades.GetRecipeInfo, id)
    local known = recipe and plain(recipe.learned)
    if not known and C_SpellBook then
        known = safe(C_SpellBook.IsSpellKnown, id, Enum.SpellBookSpellBank.Player)
    end
    if not known then return end

    local seconds = trades and safe(trades.GetRecipeCooldown, id)
    if type(seconds) == "number" and seconds > 0 then return seconds end

    local spell = safe(C_Spell.GetSpellCooldown, id)
    local start = spell and plain(spell.startTime)
    local duration = spell and plain(spell.duration)
    if start and duration and duration > 2 and plain(spell.isEnabled) then
        return math.max(0, start + duration - now)
    end
    return 0
end

local function groupRemaining(group, now)
    if group.item then
        local count = safe(C_Item.GetItemCount, group.item, false)
        if count == 0 then return nil, true end
        if not count then return end
        local start, duration, enabled = safe(C_Container and C_Container.GetItemCooldown, group.item)
        if not start or not duration or enabled ~= 1 then return end
        if duration > 2 then
            return math.max(0, start + duration - now)
        end
        return 0
    end

    local remaining
    for _, id in ipairs(group.spells) do
        local seconds = spellRemaining(id, now)
        if seconds then remaining = math.max(remaining or 0, seconds) end
    end
    return remaining
end

local function canTrackCooldown(group)
    local profession = professionsByID[group.profession]
    return profession.known and (not group.rank or (profession.rank and profession.rank >= group.rank))
end

local characterKey
local function getCharacterKey()
    if not characterKey then
        local player = safe(UnitFullName, "player")
        local realm = safe(GetRealmName)
        if player and realm and realm ~= "" then characterKey = player .. "-" .. realm end
    end
    return characterKey
end

local function cooldownStatus(seconds)
    if seconds <= 0 then return "ready" end
    local rounded = math.ceil(seconds)
    return ("%dh %02dm %02ds remaining"):format(
        math.floor(rounded / 3600), math.floor(rounded / 60) % 60, rounded % 60)
end

function Watch.CheckCooldowns()
    readSkills()
    local now, uptime = GetServerTime(), GetTime()
    local combat = InCombatLockdown()
    local current = getCharacterKey()
    local saved = current and GatherWatchCooldowns[current]
    local found = false
    for _, group in ipairs(cooldownGroups) do
        if canTrackCooldown(group) then
            local deadline = combat and saved and saved[group.key] or db.cooldownEnds[group.key]
            local remaining = not combat and groupRemaining(group, uptime) or nil
            if remaining or (combat and deadline) then
                found = true
                local seconds = math.max(remaining or 0, (deadline or now) - now)
                local status = cooldownStatus(seconds)
                report(group.label .. " - " .. status .. (combat and " (last known)" or ""))
            end
        end
    end
    if not found then
        report(combat and "No saved cooldowns for this character." or "No supported cooldowns for this character.")
    end

    local alts = {}
    for character, cooldowns in pairs(GatherWatchCooldowns) do
        if character ~= current and next(cooldowns) then alts[#alts + 1] = character end
    end
    if #alts == 0 then return report("No other characters with saved cooldowns yet.") end
    table.sort(alts)
    for _, character in ipairs(alts) do
        local cooldowns, lines = GatherWatchCooldowns[character], {}
        for _, group in ipairs(cooldownGroups) do
            local deadline = cooldowns[group.key]
            if deadline then
                lines[#lines + 1] = group.label .. " - " .. cooldownStatus(deadline - now)
            end
        end
        if #lines > 0 then report(character .. " (last known) - " .. table.concat(lines, " / ")) end
    end
end

local cooldownTimer, cooldownRefresh, scheduledCooldown
local cooldownLoginDelay, announceReadyCooldowns, saltTransferDelay
local function updateCooldowns()
    local deadlines = db.cooldownEnds
    local nextDeadline, ready
    if not InCombatLockdown() then
        local canAnnounce = not cooldownLoginDelay and not UnitIsDeadOrGhost("player")
        local announceAll = canAnnounce and announceReadyCooldowns
        if canAnnounce then announceReadyCooldowns = nil end
        local now, uptime = GetServerTime(), GetTime()
        local character = getCharacterKey()
        local saved = character and (GatherWatchCooldowns[character] or {})
        for _, group in ipairs(cooldownGroups) do
            local key = group.key
            local deadline = deadlines[key]
            local knownSaltEnd = group.item and math.max(deadline or 0, saved and saved[key] or 0)
            local saltStillCooling = knownSaltEnd and knownSaltEnd > now
            if not canTrackCooldown(group) then
                if not saltStillCooling and not (group.item and saltTransferDelay) then
                    deadlines[key] = nil
                    if saved then saved[key] = nil end
                end
            else
                local remaining, unavailable = groupRemaining(group, uptime)
                if group.item then
                    -- World transfers can expose stale item cooldown and inventory readings.
                    if remaining and saltStillCooling then
                        remaining = math.max(remaining, knownSaltEnd - now)
                    elseif remaining == 0 and saltTransferDelay then
                        remaining = nil
                    end
                    if saltStillCooling or saltTransferDelay then unavailable = nil end
                end
                if saved then
                    if remaining then
                        saved[key] = remaining > 0 and now + math.ceil(remaining) or 0
                    elseif unavailable then
                        saved[key] = nil
                    end
                end
                local reminders = db[cooldownOptions[group.profession]]
                if reminders and remaining and remaining > 0 then
                    deadline = now + math.ceil(remaining)
                    deadlines[key] = deadline
                elseif reminders and remaining and canAnnounce and (announceAll or (deadline and deadline <= now)) then
                    deadlines[key] = nil
                    deadline = nil
                    showWarning(group.label .. " - cooldown ready.", db.cooldownChat)
                    ready = true
                end
                if reminders and remaining and deadline and (canAnnounce or deadline > now)
                    and (not nextDeadline or deadline < nextDeadline) then
                    nextDeadline = deadline
                end
            end
        end
        if saved then GatherWatchCooldowns[character] = next(saved) and saved or nil end
        if ready then ping(db.sound) end
    end
    if nextDeadline == scheduledCooldown then return end
    if cooldownTimer then cooldownTimer:Cancel() end
    cooldownTimer, scheduledCooldown = nil, nil
    if nextDeadline then
        -- Recheck distant deadlines before they exceed the client timer's duration limit.
        local delay = math.min(86400, math.max(0.1, nextDeadline - GetServerTime()))
        cooldownTimer = C_Timer.NewTimer(delay, function()
            cooldownTimer, scheduledCooldown = nil, nil
            updateCooldowns()
        end)
        scheduledCooldown = nextDeadline
    end
end

local function queueCooldownUpdate()
    if cooldownRefresh then return end
    cooldownRefresh = C_Timer.NewTimer(0.2, function()
        cooldownRefresh = nil
        updateCooldowns()
    end)
end

local active, nextActive = {}, {}
hud:SetScript("OnMouseUp", function(_, button)
    if unlocked then return end
    if button == "LeftButton" then
        local id = clickableTracking()
        if id then
            local index = trackingEntries(id)
            if index then safe(C_Minimap.SetTracking, index, true) end
        end
        return
    end
    if button ~= "RightButton" then return end
    if preview then
        preview:Cancel()
        preview = nil
    elseif missing and not waiting then
        -- Keep each dismissed warning quiet while it persists in this context.
        for key in pairs(active) do active[key] = area end
        missing = nil
        for i = #messages, 1, -1 do messages[i] = nil end
    end
    render()
end)

local function update(event)
    local full = not event or event == "PLAYER_ENTERING_WORLD" or not entries
    local skills = full or event == "SKILL_LINES_CHANGED" or event == "SPELLS_CHANGED"
    if skills then
        readSkills()
        for id, label in pairs(labels) do
            trackedByName[safe(C_Spell.GetSpellName, id) or label] = id
        end
    end
    if skills or event == "MINIMAP_UPDATE_TRACKING" then
        entries = trackingEntries()
        for _, p in ipairs(professions) do
            if p.spell and not p.known then entries[p.spell] = nil end
        end
    end
    if learned and (skills or event == "BAG_UPDATE_DELAYED" or event == "PLAYER_EQUIPMENT_CHANGED") then
        readTools()
    end
    if full or event:find("^ZONE_CHANGED") then area = context() end

    if waiting then return end
    local first, changed, sound
    local count = 0
    local function warn(key, icon, text)
        if active[key] == area then
            nextActive[key] = area
            return
        end
        first = first or icon
        nextActive[key] = true
        if not active[key] then
            sound = true
            showWarning(text, db.chat)
        end
        if not labels[icon] then
            count = count + 1
            if messages[count] ~= text then changed = true end
            messages[count] = text
        end
    end
    if learned and db[area] and not UnitIsDeadOrGhost("player") then
        local id = needed(entries)
        if id then warn(id, id, labels[id] .. " is inactive.") end
        for _, p in ipairs(professions) do
            if p.known then
                if p.tools then
                    for _, tool in ipairs(p.tools) do
                        if tool.required and db[tool.key] and tool.present == false then
                            warn(tool.item or tool.key, tool.key, "Missing " .. tool.name)
                        end
                    end
                end
                if db.trainer and atLimit(p) then
                    warn(p.id, "trainer", p.name .. " " .. p.cap .. " - visit a trainer")
                end
            end
        end
    end
    for i = #messages, count + 1, -1 do messages[i] = nil changed = true end
    active, nextActive = nextActive, active
    for key in pairs(nextActive) do nextActive[key] = nil end
    if missing ~= first or changed then
        missing = first
        render()
    end
    if sound then ping(db.sound) end
end
local function delayAlerts(key, restart)
    local delay = db[key]
    local deadline = GetTime() + delay
    if waiting and not restart and deadline <= alertDeadline then return end
    if waiting then waiting:Cancel() end
    waiting = nil
    if delay > 0 then
        delayKey, alertDeadline = key, deadline
        waiting = C_Timer.NewTimer(delay, function()
            waiting = nil
            update()
            render()
        end)
    end
    render()
end

function Watch.Apply()
    if waiting then delayAlerts(delayKey, true) end
    Watch.SetIconSize()
    update()
    updateCooldowns()
end

function Watch.RestoreOptions(keys)
    for _, key in ipairs(keys) do db[key] = defaults[key] end
end

function Watch.Test()
    if preview then preview:Cancel() end
    preview = C_Timer.NewTimer(4, function()
        preview = nil
        render()
    end)
    render()
    ping(db.sound)
    local cooldownChat = db.cooldownChat and (db.alchemyCooldowns or db.moonclothCooldown or db.saltCooldown)
    showWarning("Find Minerals is inactive.", db.chat or cooldownChat, true)
end

function Watch.Check()
    update()
    report(areas[area] .. (db[area] and " - alerts enabled" or " - alerts disabled"))
    if not learned then return report("No supported professions detected.") end
    for _, p in ipairs(professions) do
        if p.known then
            local line = p.name .. " " .. (p.rank or "?") .. "/" .. (p.cap or "?")
            if atLimit(p) then line = line .. " - visit a trainer" end
            if p.spell then
                local state = entries[p.spell]
                line = line .. " - " .. labels[p.spell] .. " " ..
                    (state == nil and "unavailable" or state and "active" or "inactive")
            end
            if p.tools then
                for _, tool in ipairs(p.tools) do
                    if tool.required then
                        line = line .. " - " .. tool.name .. " " ..
                            (tool.present == nil and "unknown" or tool.present and "available" or "missing")
                    end
                end
            end
            report(line)
        end
    end
end
local function linkReagentBag()
    local reagent = Enum.BagIndex.ReagentBag
    local backpack = Enum.BagIndex.Backpack
    if not reagent or not ToggleBag or not OpenBag or not CloseBag
        or not IsAnyStandardHeldBagOpen or not IsBagOpen then return end

    hooksecurefunc("ToggleBag", function(bagID)
        if db.linkReagentBag and plain(bagID) == backpack and not InCombatLockdown()
            and not InputUtil.IsGamepadUIEnabled() and IsBagOpen(backpack)
            and not IsBagOpen(reagent) and C_Container.GetContainerNumSlots(reagent) > 0 then
            OpenBag(reagent)
        end
    end)

    local closePending
    EventRegistry:RegisterCallback("ContainerFrame.CloseBag", function(_, frame)
        if not db.linkReagentBag or closePending then return end
        local bagID = plain(frame:GetID())
        if not bagID or bagID < backpack or bagID >= reagent
            or InCombatLockdown() or InputUtil.IsGamepadUIEnabled() then return end
        if not IsBagOpen(reagent) then return end

        -- Wait for Blizzard to finish closing and updating its bag frames.
        closePending = true
        C_Timer.After(0, function()
            closePending = nil
            if db.linkReagentBag and not InCombatLockdown() and not InputUtil.IsGamepadUIEnabled()
                and not IsAnyStandardHeldBagOpen() and IsBagOpen(reagent) then
                CloseBag(reagent)
            end
        end)
    end)
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, event, addon, isReloadingUi)
    if event == "ADDON_LOADED" then
        if addon ~= name then return end
        self:UnregisterEvent(event)
        GatherWatchDB = GatherWatchDB or {}
        GatherWatchCooldowns = GatherWatchCooldowns or {}
        db = GatherWatchDB
        Watch.db = db
        if type(db.cooldownEnds) ~= "table" then db.cooldownEnds = {} end
        if db.cooldowns == false then
            for _, key in pairs(cooldownOptions) do db[key] = false end
        end
        db.cooldowns = nil
        if not db.hudPositionMigrated then
            -- Move the former default away from the class reminder icons.
            if db.x == 0 and db.y == 160 then db.x = defaults.x end
            db.hudPositionMigrated = true
        end
        for key, value in pairs(defaults) do
            if db[key] == nil then db[key] = value end
        end
        db.iconSize = Watch.ClampNumber("iconSize", tonumber(db.iconSize) or defaults.iconSize)
        local legacyDelay = tonumber(db.delay)
        for _, key in ipairs({"loginDelay", "zoneDelay", "reviveDelay"}) do
            local value = legacyDelay and legacyDelay ~= 3 and math.floor(legacyDelay) or tonumber(db[key])
            db[key] = Watch.ClampNumber(key, value or defaults[key])
        end
        db.delay = nil
        db.raidWarningDuration = Watch.ClampNumber("raidWarningDuration",
            tonumber(db.raidWarningDuration) or defaults.raidWarningDuration)
        placeHUD()
        Watch.SetIconSize()
        Watch.CreateOptions()
        self:RegisterEvent("PLAYER_ENTERING_WORLD")
        return
    end
    if event == "SPELL_UPDATE_COOLDOWN" then
        local id = plain(addon)
        if id and professionRecipe[id] then queueCooldownUpdate() end
        return
    end
    if event == "BAG_UPDATE_COOLDOWN" or event == "TRADE_SKILL_LIST_UPDATE"
        or event == "TRADE_SKILL_ITEM_CRAFTED_RESULT" or event == "PLAYER_REGEN_ENABLED" then
        if event == "PLAYER_REGEN_ENABLED" then trackingBeforeCombat = visibleTracking() end
        queueCooldownUpdate()
        return
    end
    if event == "PLAYER_ENTERING_WORLD" then
        if addon or isReloadingUi then
            linkReagentBag()
            announceReadyCooldowns = true
            cooldownLoginDelay = C_Timer.NewTimer(8, function()
                cooldownLoginDelay = nil
                updateCooldowns()
            end)
        end
        for _, trigger in ipairs({"SPELLS_CHANGED", "MINIMAP_UPDATE_TRACKING", "PLAYER_DEAD",
            "PLAYER_ALIVE", "PLAYER_UNGHOST", "SKILL_LINES_CHANGED", "BAG_UPDATE_DELAYED",
            "PLAYER_EQUIPMENT_CHANGED", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA",
            "SPELL_UPDATE_COOLDOWN", "BAG_UPDATE_COOLDOWN", "TRADE_SKILL_LIST_UPDATE",
            "TRADE_SKILL_ITEM_CRAFTED_RESULT", "PLAYER_REGEN_ENABLED"}) do
            self:RegisterEvent(trigger)
        end
    end
    local revived = event == "PLAYER_UNGHOST" or (event == "PLAYER_ALIVE" and not UnitIsDeadOrGhost("player"))
    if event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" then
        if saltTransferDelay then saltTransferDelay:Cancel() end
        saltTransferDelay = C_Timer.NewTimer(2, function()
            saltTransferDelay = nil
            queueCooldownUpdate()
        end)
    end
    if event == "PLAYER_ENTERING_WORLD" then
        delayAlerts(addon and "loginDelay" or "zoneDelay")
    elseif event == "ZONE_CHANGED_NEW_AREA" then
        delayAlerts("zoneDelay")
    elseif revived then
        delayAlerts("reviveDelay")
    end
    update(event)
    if revived then announceReadyCooldowns = true end
    if revived or event == "PLAYER_ENTERING_WORLD" or event == "SKILL_LINES_CHANGED" or event == "SPELLS_CHANGED"
        or event == "BAG_UPDATE_DELAYED" then
        queueCooldownUpdate()
    end
end)
