# HunterWatch

<img src="hunterwatch-logo.png" alt="HunterWatch logo with a bow and arrow on a green shield" width="96">

**Hunter Alerts & Tracking**

Keep the right aspect up, track your target, and check your pet, ammunition, and raid supplies. HunterWatch is a standalone add-on for World of Warcraft: Forever with English settings and notifications.

## Installation

1. Copy the `HunterWatch` folder into `_forever_/Interface/AddOns/`.
2. Restart WoW for a new installation. For an update, use `/reload`.
3. Open **Esc → Options → AddOns → HunterWatch**, or type `/hw`.

On Windows, run `.\Update-HunterWatch.ps1` in PowerShell from the checkout to copy changed or missing add-on files into WoW. Use `-WhatIf` to preview the update. If WoW is installed elsewhere, pass `-AddOnsPath` with the path to its `_forever_\Interface\AddOns` directory.

## Features

- **Aspects & Trueshot Aura** show a glowing icon when a required buff is missing. Set aspects by area or combat state, with separate battleground reminders where WoW makes detection possible.
- **Auto Tracking** matches readable creature types to your target and sets an initial tracking type in supported dungeons and raids. Choose **Track Humanoids**, **Track Hidden**, or **Disabled** for battlegrounds and hostile players in the open world.
- **Pet** shows feeding reminders and can warn about a missing or dead pet or Growl autocast. Enable the low-health icon to highlight the happiness indicator. Left-click that indicator to cast Mend Pet once learned.
- **Feign Death** warns if the same hostile PvE creature still targets you after you feign.
- **Ammunition** counts the selected ammo in your quiver or ammo pouch. The standard low-ammo threshold adapts to capacity, with a critical warning at 400 shots. Joining a party or raid can show a separate ammo warning.
- **Raid Check** reports food, water, flasks, elixirs, healing and mana potions, ammunition, durability, and an optional equipment set in chat when you join a raid or your party converts to a raid. Joining a party can also show a chat warning when water is below your minimum.

Type `/hw check` for current status. Use **Search** in the HunterWatch settings to find and edit options. See the [add-on guide](HunterWatch/README.txt) for defaults and commands.

## Screenshots

### Aspects

![Aspect reminder settings for open world, resting areas, dungeons, and raids](screenshots/aspect-settings.png)

![Glowing Aspect of the Hawk reminder icon](screenshots/hawk-reminder.png)

### Ammunition

![HunterWatch low ammunition warning in the WoW chat window](screenshots/ammunition-warning.png)

## Development

Run `.\Push-HunterWatch.ps1 -Message 'Describe your changes'` in PowerShell to stage all changes in the checkout, commit any staged changes, and push the current branch to its configured upstream. Use `-WhatIf` to preview the operation. The local branch needs an existing commit and a configured remote upstream.

HunterWatch was developed with assistance from OpenAI Codex.
