# GatherWatch

GatherWatch 1.0.38 provides gathering reminders in World of Warcraft: Forever (Interface 16001).

- Get an animated icon when Find Minerals or Find Herbs is inactive.
- Accept either skill or require a specific one per character.
- Check gathering tools and training limits for gathering and crafting professions.
- Check Engineering bags for the Arclight Spanner from skill 50 and Gyromatic Micro-Adjustor from skill 175.
- Check for the runed rod matching the current Enchanting skill.
- Optionally open the reagent bag alongside Blizzard's backpack on click and close it with the last regular bag outside combat.
- Get automatic reminders for Alchemy transmutes, Mooncloth and the Salt Shaker.
- Configure warnings by area and set separate delays for login, zone changes and revival.
- Right-click the locked icon to dismiss the current warnings. Left-click a tracking alert to enable Find Minerals or Find Herbs. In combat, the displayed tracking mode must match the one shown before combat.
- Use `/gw status` for profession readiness and `/gw cooldowns` for account-wide profession cooldowns.
- Search Gathering, Professions and Notifications settings. Choose cooldown reminders, preview alerts and configure the warning icon, raid warnings, sound and chat.

## Installation

Copy the GatherWatch folder into `_forever_/Interface/AddOns/` or run `.\Update-GatherWatch.ps1` from the repository root. Start the game and enter `/gw` to open settings. The update verifies installed files with SHA-256.

Run **Check-GatherWatch.ps1** from the project root to verify Lua 5.1 syntax, the 200-local limit per Lua function or file, and version consistency. The check needs Node.js on PATH and uses the bundled luaparse 0.3.1 parser offline.

See the [user guide](GatherWatch/README.txt) for commands and defaults.
