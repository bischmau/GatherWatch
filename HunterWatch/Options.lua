local _, Watch = ...
if not Watch.enabled then return end

local function label(parent, caption, font, x, y, width)
    local text = parent:CreateFontString(nil, "OVERLAY", font)
    text:SetPoint("TOPLEFT", x, y)
    text:SetWidth(width)
    text:SetJustifyH("LEFT")
    text:SetText(caption)
    return text
end

local function button(parent, caption, width, x, y, action)
    local control = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    control:SetSize(width, 24)
    control:SetPoint("TOPLEFT", x, y)
    control:SetText(caption)
    control:SetScript("OnClick", action)
    return control
end

local function divider(parent, y)
    local line = parent:CreateTexture(nil, "ARTWORK")
    line:SetSize(420, 1)
    line:SetPoint("TOPLEFT", 19, y)
    line:SetColorTexture(0.52, 0.46, 0.34, 0.35)
end

local function createPage(title, footer, iconTexture)
    local canvas = CreateFrame("Frame")
    local scroll = CreateFrame("ScrollFrame", nil, canvas, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT")
    scroll:SetPoint("BOTTOMRIGHT", -26, footer and 46 or 0)
    local page = CreateFrame("Frame", nil, scroll)
    page:SetWidth(465)
    scroll:SetScrollChild(page)
    local heading = label(page, title, "GameFontNormalLarge", 19, -20, 420)
    if iconTexture then
        local icon = page:CreateTexture(nil, "ARTWORK")
        icon:SetSize(28, 28)
        icon:SetPoint("TOPLEFT", 19, -15)
        icon:SetTexture(iconTexture)
        heading:ClearAllPoints()
        heading:SetPoint("LEFT", icon, "RIGHT", 9, 0)
        heading:SetWidth(383)
    end
    return canvas, page, scroll
end

local function setting(key, text, action, hint)
    return {key = key, label = text, apply = action, hint = hint}
end

local function attachTooltip(control, title, hint)
    local function hideTooltip(self)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end

    control:HookScript("OnEnter", function(self)
        if self.IsMenuOpen and self:IsMenuOpen() then return end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:AddLine(title)
        GameTooltip:AddLine(hint, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    control:HookScript("OnLeave", hideTooltip)
    if control.IsMenuOpen then
        control:HookScript("OnMouseDown", hideTooltip)
        if control.OnMenuOpened then hooksecurefunc(control, "OnMenuOpened", hideTooltip) end
    end
end

local function test(kind)
    return {label = "Test alert", action = function() Watch.Test(kind) end}
end

local function numericInput(page, row, x, y, apply)
    local db, key = Watch.db, row.key
    local control = CreateFrame("EditBox", nil, page, "InputBoxTemplate")
    control:SetSize(row.itemID and 115 or 70, 23)
    control:SetPoint("TOPLEFT", x, y)
    control:SetAutoFocus(false)
    control:SetNumeric(not row.itemID)
    control:SetMaxLetters(row.itemID and 255 or 5)
    control:SetFontObject(GameFontHighlight)
    control:SetTextInsets(8, 8, 0, 0)
    local valueLabel = control:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    valueLabel:SetPoint("LEFT", control, "LEFT", 8, 0)
    valueLabel:SetPoint("RIGHT", control, "RIGHT", -8, 0)
    valueLabel:SetJustifyH("LEFT")
    valueLabel:SetWordWrap(false)
    local function sync()
        local value = db[key]
        if value == nil then value = Watch.DefaultValue(key) end
        local text = row.itemID and value == 0 and "" or tostring(value)
        local editing = control:HasFocus()
        valueLabel:SetText(text)
        valueLabel:SetShown(not editing)
        control:SetText(editing and text or "")
    end
    control:SetScript("OnEditFocusGained", sync)
    control:SetScript("OnEditFocusLost", function(self)
        local input = self:GetText()
        local value = tonumber(input)
        if row.itemID and not value then value = input == "" and 0 or tonumber(input:match("item:(%d+)")) end
        value = value or db[key]
        db[key] = Watch.ClampNumber(key, value)
        sync()
        if apply then apply() end
    end)
    control:SetScript("OnEnterPressed", control.ClearFocus)
    control:SetScript("OnEscapePressed", function(self)
        sync()
        self:ClearFocus()
    end)
    return control, sync
end

local function createSettingRow(page, row, y)
    local db = Watch.db
    local key = row.key
    local apply = row.apply or Watch.Apply
    local sync
    local caption = label(page, row.label, "GameFontHighlight", 19, y - 5, 270)
    local control
    if row.choices then
        control = CreateFrame("DropdownButton", nil, page, "WowStyle1DropdownTemplate")
        control:SetSize(144, 24)
        control:SetPoint("TOPLEFT", 300, y)
        control:SetupMenu(function(_, menu)
            for _, choice in ipairs(row.choices()) do
                local value, caption = choice[1], choice[2]
                menu:CreateRadio(caption, function() return db[key] == value end, function()
                    db[key] = value
                    apply()
                end)
            end
        end)
        sync = function() control:GenerateMenu() end
    elseif row.numeric then
        control, sync = numericInput(page, row, 307, y, row.apply)
    else
        control = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
        control:SetSize(25, 25)
        control:SetPoint("TOPLEFT", 302, y)
        control:SetScript("OnClick", function(self)
            db[key] = self:GetChecked() and true or false
            apply()
        end)
        sync = function() control:SetChecked(db[key]) end
    end
    if row.hint then
        attachTooltip(control, row.label, row.hint)
    end
    return sync, caption
end

local function createSettingsPage(definition)
    local canvas, page = createPage(definition.title, true)
    local y = -58
    local controlX = 300
    local updates, keys = {}, {}
    if definition.note then
        local note = label(page, definition.note, "GameFontHighlightSmall", 19, y, 420)
        y = y - note:GetStringHeight() - 13
        divider(page, y)
        y = y - 16
    end

    for index, row in ipairs(definition) do
        if row.heading then
            if index > 1 then y = y - 16 end
            label(page, row.heading, "GameFontNormal", 19, y, 420)
            y = y - 26
        elseif row.actions then
            y = y - 12
            local gap = 8
            local width = 86
            local startX = 464 - #row.actions * width - (#row.actions - 1) * gap
            for column, action in ipairs(row.actions) do
                local control = button(page, action.label, width, startX + (column - 1) * (width + gap), y, action.action)
                if action.hint then attachTooltip(control, action.label, action.hint) end
            end
            y = y - 32
        elseif row.action then
            button(page, row.label, 144, controlX, y, row.action)
            y = y - 32
        else
            local sync, caption = createSettingRow(page, row, y)
            keys[#keys + 1] = row.key
            updates[#updates + 1] = sync
            y = y - math.max(32, math.ceil(caption:GetStringHeight()) + 15)
        end
    end

    local function refresh()
        for _, update in ipairs(updates) do update() end
    end

    local restore = button(canvas, "Restore", 105, 0, 0, function()
        Watch.RestoreOptions(keys)
        definition.restore()
        refresh()
    end)
    restore:ClearAllPoints()
    restore:SetPoint("BOTTOMLEFT", canvas, "BOTTOMLEFT", 19, 12)
    canvas:SetScript("OnShow", refresh)
    page:SetHeight(-y + 22)
    refresh()
    return canvas
end

local function createSearchPage(pages)
    local canvas = CreateFrame("Frame")
    label(canvas, "Search", "GameFontNormalLarge", 19, -20, 420)
    local note = label(canvas, "Enter a setting or category.", "GameFontHighlightSmall", 19, -58, 420)
    local dividerY = -58 - note:GetStringHeight() - 13
    divider(canvas, dividerY)
    local searchY = dividerY - 16
    local search = CreateFrame("EditBox", nil, canvas, "SearchBoxTemplate")
    search:SetPoint("TOPLEFT", 19, searchY)
    search:SetSize(275, 24)
    search:SetAutoFocus(false)
    search:SetMaxLetters(80)

    local scroll = CreateFrame("ScrollFrame", nil, canvas, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 0, searchY - 35)
    scroll:SetPoint("BOTTOMRIGHT", -26, 0)
    local panel = CreateFrame("Frame", nil, scroll)
    panel:SetWidth(465)
    scroll:SetScrollChild(panel)

    local status = label(panel, "No matching settings.", "GameFontHighlight", 19, -4, 420)
    local results = {}
    for _, page in ipairs(pages) do
        local heading
        for _, spec in ipairs(page) do
            if spec.heading then
                heading = spec.heading
            elseif spec.key or spec.action then
                local row = CreateFrame("Frame", nil, panel)
                row:SetWidth(465)
                local path = heading and (page.title .. " / " .. heading) or page.title
                label(row, path, "GameFontNormalSmall", 19, -2, 420)
                local sync, caption
                if spec.action then
                    button(row, spec.label, 144, 19, -18, spec.action)
                else
                    sync, caption = createSettingRow(row, spec, -18)
                end
                row:SetHeight(caption and math.max(49, 33 + math.ceil(caption:GetStringHeight())) or 49)
                results[#results + 1] = {
                    row = row, sync = sync, choices = spec.choices,
                    keywords = (path .. " " .. spec.label):lower(),
                }
            end
        end
    end

    local function refresh()
        local query = strtrim(search:GetText():lower())
        local height = 0
        for _, result in ipairs(results) do
            local matches = query ~= ""
            for word in query:gmatch("%S+") do
                if not result.searchText:find(word, 1, true) then
                    matches = false
                    break
                end
            end
            if matches then
                result.row:ClearAllPoints()
                result.row:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, -height)
                if result.sync then result.sync() end
                height = height + result.row:GetHeight()
            end
            result.row:SetShown(matches)
        end
        status:SetShown(query ~= "" and height == 0)
        panel:SetHeight(math.max(height + 8, 30))
        scroll:SetVerticalScroll(0)
    end

    local function refreshIndex()
        for _, result in ipairs(results) do
            local keywords = result.keywords
            if result.choices then
                for _, choice in ipairs(result.choices()) do
                    keywords = keywords .. " " .. choice[2]:lower()
                end
            end
            result.searchText = keywords
        end
        refresh()
    end
    search:HookScript("OnTextChanged", refresh)
    canvas:SetScript("OnShow", refreshIndex)
    refreshIndex()
    return canvas
end

function Watch.CreateOptions()
    local db = Watch.db
    local aspects = {
        title = "Aspects",
        note = "WoW can hide buff data in PvP. Battleground reminders depend on which buff changes WoW reports.",
        restore = function()
            Watch.SetIconSize()
            Watch.UpdateAspect()
        end,
        {heading = "Aspect by content"},
    }
    local function aspectChoices(key, choices)
        for _, aspect in ipairs(Watch.aspects) do
            if aspect[3] or db[key] == aspect[1] then
                choices[#choices + 1] = {aspect[1], (aspect[2]:gsub("^Aspect of the ", ""))}
            end
        end
        return choices
    end
    for _, context in ipairs(Watch.contexts) do
        local key = context[1]
        if key ~= "pvp" then
            aspects[#aspects + 1] = {key = key, label = context[2], choices = function()
                return aspectChoices(key, {{"any", "Any aspect"}, {"off", "No reminder"}})
            end}
        end
    end
    aspects[#aspects + 1] = {key = "combatAspect", label = "Combat aspect", apply = Watch.UpdateAspect,
        hint = "Use a different aspect reminder during combat. Your area setting applies again when combat ends.",
        choices = function() return aspectChoices("combatAspect", {{"off", "Use area setting"}}) end,
    }
    aspects[#aspects + 1] = {heading = "Warnings"}
    aspects[#aspects + 1] = setting("combatOnly", "In combat only", nil,
        "Starts aspect reminders only in combat. Trueshot Aura uses its own rules.")
    aspects[#aspects + 1] = setting("hideMounted", "Ignore while mounted", nil,
        "Hides active reminders while mounted. HunterWatch rechecks after you dismount.")
    aspects[#aspects + 1] = setting("trueshotReminder", "Trueshot Aura reminder", Watch.UpdateAspect,
        "Warns when Trueshot Aura is missing if you have learned the spell.")
    aspects[#aspects + 1] = setting("aspectSound", "Play a warning sound")
    aspects[#aspects + 1] = setting("muteCheetahWarning", "Mute Cheetah warning", Watch.UpdateAspect,
        "Shows the warning icon without a sound when Aspect of the Cheetah is missing.")
    aspects[#aspects + 1] = {heading = "PvP"}
    aspects[#aspects + 1] = setting("battlegroundHawkReminder", "Hawk reminder in battlegrounds", Watch.UpdateAspect,
        "Reminds you to use Hawk. If WoW hides buff data, the reminder starts when you cast Cheetah.")
    aspects[#aspects + 1] = setting("battlegroundTrueshotReminder", "Trueshot Aura reminder in battlegrounds", Watch.UpdateAspect,
        "Requires a learned Trueshot Aura and the main Trueshot Aura reminder. Warns when HunterWatch can confirm the aura is missing or was removed.")
    aspects[#aspects + 1] = {heading = "Icon"}
    aspects[#aspects + 1] = {key = "iconSize", label = "Icon size", apply = Watch.SetIconSize,
        hint = "Changes the reminder icon and its animated highlight.",
        choices = function()
            local choices = {}
            for _, size in ipairs(Watch.iconSizes) do
                choices[#choices + 1] = {size, ("%d px"):format(size)}
            end
            return choices
        end}
    aspects[#aspects + 1] = {actions = {
        {label = "Move icon", action = function(self)
            self:SetText(Watch.ToggleMove() and "Lock icon" or "Move icon")
        end},
        {label = "Reset icon", action = Watch.ResetPosition, hint = "Resets the aspect icon position."},
    }}

    local function saveRaidSettings() end
    local pages = {
        aspects,
        {title = "Auto Tracking", restore = Watch.UpdateTracking, note = "WoW can hide enemy creature types in PvP, so HunterWatch uses the selected PvP tracking mode. WoW can also block tracking changes during combat.",
            {heading = "Target matching"},
            setting("autoTrack", "Match tracking to my current target", Watch.UpdateTracking,
                "Matches living, attackable creatures, including neutral ones."),
            setting("trackNonAttackable", "Include non-attackable targets", Watch.UpdateTracking,
                "Also matches friendly players, NPCs, and other non-attackable units with a readable tracking type."),
            {key = "trackingDelayMs", label = "Tracking switch delay", apply = Watch.UpdateTracking,
                hint = ("Delays tracking changes after you select a target. Does not apply in battlegrounds. Default: %g sec."):format(Watch.DefaultValue("trackingDelayMs") / 1000),
                choices = function()
                    local choices = {}
                    for _, delay in ipairs(Watch.trackingDelays) do
                        choices[#choices + 1] = {delay, ("%g sec"):format(delay / 1000)}
                    end
                    return choices
                end},
            setting("trackOnInstanceEntry", "Set tracking on instance entry", Watch.UpdateTracking,
                "Chooses a tracking type once when you enter a supported dungeon or raid. You can change it afterward."),
            setting("combatTrack", "Allow switching in combat", Watch.UpdateTracking,
                "Applies to creature tracking. Combat switches can be blocked by the game."),
            setting("trackingLocked", "Lock creature tracking", Watch.UpdateTracking,
                "Keeps your current tracking when you select a creature."),
            {heading = "PvP"},
            {key = "pvpTracking", label = "PvP tracking", apply = Watch.UpdateTracking,
                hint = "Applies in battlegrounds and when you target an attackable player in the open world. Track Hidden improves stealth detection. Disabled stops automatic PvP switching. Current tracking can stay active.",
                choices = function()
                    return {{"humanoids", "Track Humanoids"}, {"hidden", "Track Hidden"}, {"off", "Disabled"}}
                end},
        },
        {title = "Feign Death", restore = Watch.CancelFeignCheck,
            note = "Checks hostile PvE creatures. Enemy nameplates help detect nearby attackers.",
            {heading = "Warnings"},
            setting("feignAlert", "Warn if a creature still targets me", Watch.CancelFeignCheck,
                "Warns if the same hostile creature still targets you at both checks after Feign Death."),
            setting("feignSound", "Play a warning sound"),
            test("feign"),
        },
        {title = "Pet", restore = Watch.UpdatePet,
            {heading = "Warnings"},
            setting("petPresenceAlert", "Warn if my pet is missing or dead", Watch.UpdatePet,
                "Warns when your pet dies. Also warns Beast Mastery hunters if their pet is missing. Dismissing your pet suppresses this reminder."),
            setting("petHealthAlert", "Show low pet health icon", Watch.UpdatePet,
                "Shows a glowing Mend Pet icon over the happiness indicator below the health threshold. Left-click the indicator to cast Mend Pet if learned."),
            {key = "petHealthThreshold", label = "Low pet health threshold (%)", numeric = true, apply = Watch.UpdatePet,
                hint = ("Shows the Mend Pet icon below this percentage of pet health. Default: %d%%.")
                    :format(Watch.DefaultValue("petHealthThreshold"))},
            setting("petHappinessAlert", "Warn if my pet is below Happy", Watch.UpdatePet,
                "Checks happiness one minute after Call Pet or Revive Pet and warns if your pet is below Happy. Further warnings appear after combat, at most once every five minutes."),
            setting("petGrowlAlert", "Warn if Growl autocast is on", Watch.UpdatePet,
                "Warns outside combat in dungeons or raids when another group member is assigned as tank."),
            setting("petSound", "Play a warning sound", Watch.UpdatePet),
        },
        {title = "Ammunition", restore = Watch.UpdateAmmo, note = "Only counts the selected ammo in your quiver or ammo pouch.",
            {heading = "Warnings"},
            setting("ammoAlert", "Warn about low, missing or wrong ammo", Watch.UpdateAmmo,
                "The first low-ammo warning appears in chat. Joining a party or raid outside PvP uses a raid warning if ammo is low, missing or wrong."),
            setting("ammoOutOfCombatOnly", "Warn out of combat only", Watch.UpdateAmmo,
                "Checks ammunition only out of combat, including when combat ends."),
            {key = "ammoThreshold", label = "Low ammo threshold", numeric = true, apply = Watch.UpdateAmmo,
                hint = ("Default: 0 (automatic). Uses half your quiver or ammo pouch capacity, up to %d shots. Enter %d or more for a fixed threshold. Low ammo appears in chat. At %d shots or fewer, a raid warning also appears.")
                    :format(Watch.maxAutomaticAmmoThreshold, Watch.criticalAmmoThreshold + 1, Watch.criticalAmmoThreshold)},
            setting("ammoSound", "Play a warning sound"),
            test("ammo"),
        },
        {title = "Raid Check", restore = saveRaidSettings,
            note = "Reports your readiness in chat when you join a raid or your party converts to a raid. Personal bank stock is shown separately when available.",
            {heading = "Supplies"},
            setting("raidCheck", "Check supplies when joining a raid", saveRaidSettings,
                "Checks once when you join a raid or your party converts to a raid. Enabled by default."),
            {key = "raidFoodID", label = "Buff food item ID", numeric = true, itemID = true, apply = saveRaidSettings,
                hint = ("Default: Swiftstrike Steak (item %d). Enter an item ID or paste a link. Leave empty to skip.")
                    :format(Watch.DefaultValue("raidFoodID"))},
            {key = "raidFoodMinimum", label = "Minimum buff food", numeric = true, apply = saveRaidSettings,
                hint = ("Default: %d. Set to 0 to skip."):format(Watch.DefaultValue("raidFoodMinimum"))},
            {key = "raidWaterMinimum", label = "Minimum water", numeric = true, apply = saveRaidSettings,
                hint = ("Counts Morning Glory Dew and comparable or stronger drinks. Default: %d. Set to 0 to skip.")
                    :format(Watch.DefaultValue("raidWaterMinimum"))},
            {key = "raidFlaskID", label = "Flask item ID", numeric = true, itemID = true, apply = saveRaidSettings,
                hint = ("Default: Flask of Distilled Wisdom (item %d). Enter an item ID or paste a link. Leave empty to skip.")
                    :format(Watch.DefaultValue("raidFlaskID"))},
            {key = "raidFlaskMinimum", label = "Minimum flasks", numeric = true, apply = saveRaidSettings,
                hint = ("Default: %d. Set to 0 to skip."):format(Watch.DefaultValue("raidFlaskMinimum"))},
            {key = "raidElixirID", label = "Elixir item ID", numeric = true, itemID = true, apply = saveRaidSettings,
                hint = ("Enter an item ID or paste an item link. Default: Elixir of the Mongoose (%d).")
                    :format(Watch.DefaultValue("raidElixirID"))},
            {key = "raidElixirMinimum", label = "Minimum elixirs", numeric = true, apply = saveRaidSettings,
                hint = ("Default: %d. Set to 0 to skip."):format(Watch.DefaultValue("raidElixirMinimum"))},
            {key = "raidHealingPotionMinimum", label = "Minimum healing potions", numeric = true, apply = saveRaidSettings,
                hint = ("Counts Major Healing Potions and Restored Healing Potions if they heal at least as much as the lowest Major roll. Default: %d. Set to 0 to skip.")
                    :format(Watch.DefaultValue("raidHealingPotionMinimum"))},
            {key = "raidManaPotionMinimum", label = "Minimum mana potions", numeric = true, apply = saveRaidSettings,
                hint = ("Counts Major Mana Potions and Restored Mana Potions if they restore at least as much as the lowest Major roll. Default: %d. Set to 0 to skip.")
                    :format(Watch.DefaultValue("raidManaPotionMinimum"))},
            {key = "raidAmmoMinimum", label = "Minimum ammunition", numeric = true, apply = saveRaidSettings,
                hint = ("Default: %d shots. Counts Thorium Headed Arrows, Thorium Shells, or stronger ammo that matches your weapon in all carried bags. Set to 0 to skip.")
                    :format(Watch.DefaultValue("raidAmmoMinimum"))},
            {heading = "Equipment"},
            {key = "raidDurabilityMinimum", label = "Minimum durability (%)", numeric = true, apply = saveRaidSettings,
                hint = ("Default: %d%%. Warns if any equipped item with durability is below this percentage. Set to 0 to skip.")
                    :format(Watch.DefaultValue("raidDurabilityMinimum"))},
            {key = "raidEquipmentSet", label = "Required equipment set", apply = saveRaidSettings,
                hint = "Checks whether the selected saved equipment set is fully equipped. Default: No set check.",
                choices = Watch.RaidEquipmentSetChoices},
            {label = "Test check", action = Watch.TestRaidCheck},
        },
    }

    local overview, page, overviewScroll = createPage("HunterWatch", false, Watch.icon)
    label(page, "Hunter alerts and tracking for World of Warcraft: Forever. Manage aspects, pets, ammunition, and raid readiness.", "GameFontHighlight", 19, -58, 420)
    divider(page, -101)
    label(page, "Raid warnings", "GameFontNormal", 19, -119, 420)
    local durationRange = Watch.numericRanges.raidWarningDuration
    local duration = {key = "raidWarningDuration", label = "Raid warning duration (s)", numeric = true,
        hint = ("Sets how long HunterWatch raid warnings stay on screen. Enter %d to %d seconds. Default: %d seconds.")
            :format(durationRange[1], durationRange[2], Watch.DefaultValue("raidWarningDuration"))}
    local syncDuration = createSettingRow(page, duration, -145)
    overview:HookScript("OnShow", syncDuration)
    syncDuration()

    divider(page, -184)
    label(page, "Chat commands", "GameFontNormal", 19, -202, 420)
    local commandY = -220
    local commands = {
        "/hw — open options",
        "/hw check — show the current status in chat",
        "/hw aspects — check your aspect",
        "/hw trueshot — check Trueshot Aura",
        "/hw tracking — check target tracking",
        "/hw pet — check pet status and happiness",
        "/hw feign — check for hostile creatures targeting you",
        "/hw ammo — check ammunition",
        "/hw raid — check raid supplies and durability",
    }
    for _, command in ipairs(commands) do
        label(page, "•", "GameFontHighlightSmall", 21, commandY, 12)
        local line = label(page, command, "GameFontHighlight", 35, commandY, 404)
        commandY = commandY - line:GetStringHeight() - 4
    end
    page:SetHeight(-commandY + 10)

    local footer = CreateFrame("Frame", nil, overview)
    footer:SetPoint("BOTTOMLEFT")
    footer:SetPoint("BOTTOMRIGHT")
    local disclaimer = label(footer,
        "HunterWatch was developed with AI assistance from OpenAI Codex. Alerts and tracking are offered without a guarantee of accuracy.",
        "GameFontHighlightSmall", 19, 0, 420)
    disclaimer:ClearAllPoints()
    disclaimer:SetPoint("BOTTOMLEFT", footer, "BOTTOMLEFT", 19, 12)
    disclaimer:SetTextColor(0.73, 0.73, 0.73)
    local disclaimerTitle = label(footer, "Disclaimer", "GameFontNormal", 19, 0, 420)
    disclaimerTitle:ClearAllPoints()
    disclaimerTitle:SetPoint("BOTTOMLEFT", disclaimer, "TOPLEFT", 0, 6)
    footer:SetHeight(28 + disclaimer:GetStringHeight() + disclaimerTitle:GetStringHeight())
    divider(footer, 0)
    overviewScroll:SetPoint("BOTTOMRIGHT", footer, "TOPRIGHT", -26, 8)

    local category = Settings.RegisterCanvasLayoutCategory(overview, "HunterWatch")
    Settings.RegisterAddOnCategory(category)
    for _, definition in ipairs(pages) do
        local child = Settings.RegisterCanvasLayoutSubcategory(category, createSettingsPage(definition), definition.title)
        Settings.RegisterAddOnCategory(child)
    end
    local searchPages = {{title = "HunterWatch", {heading = "Raid warnings"}, duration}}
    for _, definition in ipairs(pages) do searchPages[#searchPages + 1] = definition end
    local searchCategory = Settings.RegisterCanvasLayoutSubcategory(category, createSearchPage(searchPages), "Search")
    Settings.RegisterAddOnCategory(searchCategory)

    SLASH_HUNTERWATCH1 = "/hw"
    SlashCmdList.HUNTERWATCH = function(message)
        local command, kind = message:lower():match("^%s*(%S+)%s*(.-)%s*$")
        if command == "check" then
            if not Watch.Check(kind) then
                DEFAULT_CHAT_FRAME:AddMessage("HW - Usage: /hw [check|aspects|trueshot|tracking|pet|feign|ammo|raid]", 1, 1, 1)
            end
            return
        end
        if command and kind == "" and Watch.Check(command) then return end
        Settings.OpenToCategory(category:GetID())
    end
end
