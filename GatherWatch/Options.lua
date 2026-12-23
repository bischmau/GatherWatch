local _, Watch = ...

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

local function numericInput(page, row, x, y, apply)
    local db, key = Watch.db, row.key
    local control = CreateFrame("EditBox", nil, page, "InputBoxTemplate")
    control:SetSize(row.itemID and 115 or 70, 23)
    control:SetPoint("TOPLEFT", x, y)
    control:SetAutoFocus(false)
    control:SetNumeric(not row.itemID and not row.decimal)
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
        if row.decimal then input = input:gsub(",", ".") end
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
            local width = 102
            local startX = 464 - #row.actions * width - (#row.actions - 1) * gap
            for column, action in ipairs(row.actions) do
                local control = button(page, action.label, width, startX + (column - 1) * (width + gap), y, action.action)
                if action.hint then attachTooltip(control, action.label, action.hint) end
            end
            y = y - 32
        elseif row.action then
            local width = row.width or 144
            button(page, row.label, width, row.width and 464 - width or controlX, y, row.action)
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
local function attachSettingsSearch(canvas, helpScroll, footer, pages)
    local search = CreateFrame("EditBox", nil, canvas, "SearchBoxTemplate")
    search:SetPoint("TOPLEFT", 225, -16)
    search:SetSize(214, 24)
    search:SetAutoFocus(false)
    search:SetMaxLetters(80)

    local scroll = CreateFrame("ScrollFrame", nil, canvas, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 0, -49)
    scroll:SetPoint("BOTTOMRIGHT", footer, "TOPRIGHT", -26, 8)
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
        helpScroll:SetShown(query == "")
        scroll:SetShown(query ~= "")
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
    canvas:HookScript("OnShow", refreshIndex)
    refreshIndex()
end

function Watch.CreateOptions()
    local pages = {{
        title = "Gathering",
        note = "Automatic accepts either gathering skill. A specific skill is checked only when available.",
        restore = Watch.Apply,
        {heading = "Gathering skills"},
        {key = "tracking", label = "Required tracking", choices = function()
            return {{"auto", "Automatic"}, {2580, "Find Minerals"}, {2383, "Find Herbs"}, {"off", "Off"}}
        end},
        {heading = "Gathering tools"},
        setting("pick", "Check Mining Pick"),
        setting("knife", "Check Skinning Knife"),
        {heading = "Bags"},
        setting("linkReagentBag", "Link Reagent Bag", nil,
            "Opens the reagent bag with the backpack and closes it with the last regular bag outside combat."),
    }, {
        title = "Crafting Tools", restore = Watch.Apply,
        {heading = "Enchanting"},
        setting("runedRod", "Check Runed Rod", nil, "Checks your bags for the runed rod at your Enchanting skill."),
        {heading = "Engineering"},
        setting("spanner", "Check Arclight Spanner", nil, "Checks your bags from Engineering skill 50."),
        setting("microAdjustor", "Check Gyromatic Micro-Adjustor", nil, "Checks your bags from Engineering skill 175."),
    }, {
        title = "Profession Reminders", restore = Watch.Apply,
        {heading = "Training"},
        setting("trainer", "Warn at training limit"),
        {heading = "Cooldowns"},
        setting("alchemyCooldowns", "Alchemy transmutations", nil, "Includes Arcanite, Legionite and elemental transmutes."),
        setting("moonclothCooldown", "Mooncloth"),
        setting("saltCooldown", "Salt Shaker (Refined Deeprock Salt)"),
    }, {
        title = "Notifications", restore = Watch.Apply,
        {heading = "Areas"},
        setting("world", "Open world"),
        setting("capital", "Capital cities"),
        setting("party", "Dungeons"),
        setting("raid", "Raids"),
        setting("pvp", "Battlegrounds and arenas"),
        {heading = "Timing"},
        {key = "loginDelay", label = "Login delay (seconds)", numeric = true, apply = Watch.Apply,
            hint = "After logging in. Default: 4 seconds (0–60)."},
        {key = "zoneDelay", label = "Zone change delay (seconds)", numeric = true, apply = Watch.Apply,
            hint = "After changing zones or reloading the UI. Default: 2 seconds (0–60)."},
        {key = "reviveDelay", label = "Revival delay (seconds)", numeric = true, decimal = true, apply = Watch.Apply,
            hint = "After reviving. Default: 0.55 seconds (0–60)."},
        {heading = "Alert channels"},
        setting("sound", "Play warning sound"),
        setting("raidWarning", "Show raid warning"),
        {key = "raidWarningDuration", label = "Raid warning duration (4–15 seconds)", numeric = true},
        setting("chat", "Show tracking, tool and trainer alerts in chat"),
        setting("cooldownChat", "Show cooldown alerts in chat"),
        {heading = "Warning icon"},
        {key = "iconSize", label = "Icon size (20–128)", numeric = true, apply = Watch.SetIconSize},
        {actions = {
            {label = "Move", action = function(self)
                self:SetText(Watch.ToggleMove() and "Lock" or "Move")
            end},
            {label = "Reset", action = Watch.ResetPosition, hint = "Resets the reminder icon position."},
        }},
        {label = "Test alert", width = 212, action = Watch.Test},
    }}
    local overview, page, overviewScroll = createPage("GatherWatch", false, Watch.icon)
    label(page, "Commands", "GameFontNormal", 19, -65, 420)
    label(page, "/gw — open options", "GameFontHighlight", 19, -92, 420)
    label(page, "/gw status — show profession readiness", "GameFontHighlight", 19, -115, 420)
    label(page, "/gw cooldowns — show account cooldowns", "GameFontHighlight", 19, -138, 420)
    page:SetHeight(175)

    local footer = CreateFrame("Frame", nil, overview)
    footer:SetPoint("BOTTOMLEFT")
    footer:SetPoint("BOTTOMRIGHT")
    local disclaimer = label(footer,
        "GatherWatch was developed with AI assistance from OpenAI Codex. Alerts and tracking are offered without a guarantee of accuracy.",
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

    local category = Settings.RegisterCanvasLayoutCategory(overview, "GatherWatch")
    Settings.RegisterAddOnCategory(category)
    for _, definition in ipairs(pages) do
        local child = Settings.RegisterCanvasLayoutSubcategory(category, createSettingsPage(definition), definition.title)
        Settings.RegisterAddOnCategory(child)
    end
    attachSettingsSearch(overview, overviewScroll, footer, pages)

    SLASH_GATHERWATCH1 = "/gw"
    SLASH_GATHERWATCH2 = "/gatherwatch"
    SlashCmdList.GATHERWATCH = function(message)
        local command = strtrim(message):lower()
        if command == "status" then return Watch.Check() end
        if command == "cooldowns" or command == "cooldown" then return Watch.CheckCooldowns() end
        Settings.OpenToCategory(category:GetID())
    end
end
