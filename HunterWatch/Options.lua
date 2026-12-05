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

local function createSettingsPage(definition)
    local db = Watch.db
    local canvas, page = createPage(definition.title, true)
    local y = -58
    local labelX, controlX, rightEdge = 19, 300, 444
    local labelWidth = 270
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
            local width = math.floor((rightEdge - labelX - (#row.actions - 1) * gap) / #row.actions)
            for column, action in ipairs(row.actions) do
                button(page, action.label, width, labelX + (column - 1) * (width + gap), y, action.action)
            end
            y = y - 32
        elseif row.action then
            button(page, row.label, 144, controlX, y, row.action)
            y = y - 32
        else
            local key = row.key
            local apply = row.apply or Watch.Apply
            keys[#keys + 1] = key
            local caption = label(page, row.label, "GameFontHighlight", labelX, y - 5, labelWidth)
            local control
            if row.choices then
                control = CreateFrame("DropdownButton", nil, page, "WowStyle1DropdownTemplate")
                control:SetSize(rightEdge - controlX, 24)
                control:SetPoint("TOPLEFT", controlX, y)
                control:SetupMenu(function(_, menu)
                    for _, choice in ipairs(row.choices()) do
                        local value, caption = choice[1], choice[2]
                        menu:CreateRadio(caption, function() return db[key] == value end, function()
                            db[key] = value
                            apply()
                        end)
                    end
                end)
                updates[#updates + 1] = function() control:GenerateMenu() end
            elseif row.numeric then
                control = CreateFrame("EditBox", nil, page, "InputBoxTemplate")
                control:SetSize(70, 23)
                control:SetPoint("TOPLEFT", controlX + 7, y)
                control:SetAutoFocus(false)
                control:SetNumeric(true)
                control:SetMaxLetters(5)
                local function sync() control:SetText(tostring(db[key])) end
                control:SetScript("OnEditFocusLost", function(self)
                    local value = tonumber(self:GetText()) or db[key]
                    db[key] = Watch.ClampNumber(key, value)
                    sync()
                    apply()
                end)
                control:SetScript("OnEnterPressed", control.ClearFocus)
                control:SetScript("OnEscapePressed", function(self)
                    sync()
                    self:ClearFocus()
                end)
                updates[#updates + 1] = sync
            else
                control = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
                control:SetSize(25, 25)
                control:SetPoint("TOPLEFT", controlX + 2, y)
                control:SetScript("OnClick", function(self)
                    db[key] = self:GetChecked() and true or false
                    apply()
                end)
                updates[#updates + 1] = function() control:SetChecked(db[key]) end
            end
            if row.hint then
                attachTooltip(control, row.label, row.hint)
            end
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

function Watch.CreateOptions()
    local db = Watch.db
    local aspects = {
        title = "Aspects",
        note = "WoW can hide buff data in PvP. Casting Cheetah in a battleground can still show a Hawk reminder.",
        restore = function()
            Watch.SetIconSize()
            Watch.UpdateAspect()
        end,
        {heading = "Aspect by content"},
    }
    for _, context in ipairs(Watch.contexts) do
        local key = context[1]
        if key ~= "pvp" then
            aspects[#aspects + 1] = {key = key, label = context[2], choices = function()
                local choices = {{"any", "Any aspect"}, {"off", "No reminder"}}
                for _, aspect in ipairs(Watch.aspects) do
                    if aspect[3] or db[key] == aspect[1] then
                        choices[#choices + 1] = {aspect[1], (aspect[2]:gsub("^Aspect of the ", ""))}
                    end
                end
                return choices
            end}
        end
    end
    aspects[#aspects + 1] = {heading = "Warnings"}
    aspects[#aspects + 1] = setting("combatOnly", "In combat only", nil,
        "Starts aspect reminders only in combat. Trueshot Aura uses its own rules.")
    aspects[#aspects + 1] = setting("hideMounted", "Ignore while mounted", nil,
        "Hides active reminders while mounted. HunterWatch rechecks after you dismount.")
    aspects[#aspects + 1] = setting("trueshotReminder", "Trueshot Aura reminder", nil,
        "Warns when Trueshot Aura is missing if you have learned the spell.")
    aspects[#aspects + 1] = setting("aspectSound", "Play a warning sound")
    aspects[#aspects + 1] = {heading = "PvP"}
    aspects[#aspects + 1] = setting("battlegroundHawkReminder", "Hawk reminder in battlegrounds", Watch.UpdateAspect,
        "Reminds you to use Hawk. If WoW hides buff data, the reminder starts when you cast Cheetah.")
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
        test("aspect"),
        {label = "Move icon", action = function(self)
            self:SetText(Watch.ToggleMove() and "Lock icon" or "Move icon")
        end},
        {label = "Reset icon position", action = Watch.ResetPosition},
    }}

    local pages = {
        aspects,
        {title = "Auto Tracking", restore = Watch.UpdateTracking, note = "WoW can hide enemy creature types in PvP, so HunterWatch uses the selected PvP tracking mode. WoW can also block tracking changes during combat.",
            {heading = "Target matching"},
            setting("autoTrack", "Match tracking to my current target", Watch.UpdateTracking),
            setting("trackNPCs", "Include non-attackable NPCs", Watch.UpdateTracking,
                "Also matches friendly NPCs such as vendors and trainers when target matching is enabled."),
            {key = "trackingDelayMs", label = "Tracking switch delay", apply = Watch.UpdateTracking,
                hint = ("Delays tracking changes after you select a target. Does not apply in battlegrounds. Default: %g sec."):format(Watch.DefaultValue("trackingDelayMs") / 1000),
                choices = function()
                    local choices = {}
                    for _, delay in ipairs(Watch.trackingDelays) do
                        choices[#choices + 1] = {delay, ("%g sec"):format(delay / 1000)}
                    end
                    return choices
                end},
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
                "Enable this if you normally play with a pet. An intentional Dismiss Pet cast suppresses the missing-pet warning."),
            setting("petHappinessAlert", "Warn if my pet is below Happy", Watch.UpdatePet,
                "Warns at Content or Unhappy. Feed your pet to reach Happy (125% damage)."),
            setting("petGrowlAlert", "Warn if Growl autocast is on", Watch.UpdatePet,
                "Warns outside combat in dungeons or raids when another group member is assigned as tank."),
            setting("petSound", "Play a warning sound", Watch.UpdatePet),
            test("pet"),
        },
        {title = "Ammunition", restore = Watch.UpdateAmmo, note = "Only counts the selected ammo in your quiver or ammo pouch.",
            {heading = "Warnings"},
            setting("ammoAlert", "Warn about low, missing or wrong ammo"),
            setting("ammoOutOfCombatOnly", "Warn out of combat only", Watch.UpdateAmmo,
                "Checks ammunition again when combat ends and warns if the problem still exists."),
            {key = "ammoThreshold", label = "Low ammo threshold", numeric = true,
                hint = ("Default: %d shots. A second warning is set at %d shots. Each warning can repeat after you refill above its threshold.")
                    :format(Watch.DefaultValue("ammoThreshold"), Watch.criticalAmmoThreshold)},
            setting("ammoSound", "Play a warning sound"),
            test("ammo"),
        },
    }

    local overview, page, overviewScroll = createPage("HunterWatch", false, Watch.icon)
    label(page, "Configure aspect reminders, target tracking, pet, Feign Death and ammunition warnings.", "GameFontHighlight", 19, -58, 420)
    divider(page, -101)
    label(page, "Chat commands", "GameFontNormal", 19, -119, 420)
    local commandY = -137
    local commands = {
        "/hw — open options",
        "/hw check — show the current status in chat",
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

    SLASH_HUNTERWATCH1 = "/hw"
    SlashCmdList.HUNTERWATCH = function(message)
        if message:match("^%s*check%s*$") then
            Watch.Check()
        else
            Settings.OpenToCategory(category:GetID())
        end
    end
end