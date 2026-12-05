# HunterWatch

**Hunter Reminders for World of Warcraft: Forever**

Track the creatures you are fighting, keep your pet happy, and get a warning before your ammunition runs out. HunterWatch is a standalone add-on for hunters with English options and notifications.

## Installation

1. Copy the `HunterWatch` folder into `_forever_/Interface/AddOns/`.
2. Restart WoW for a new installation. For an update, use `/reload`.
3. Open **Esc → Options → AddOns → HunterWatch**, or type `/hw`.

## Features

- **Aspects** shows the selected aspect's icon when the buff is missing. Choose reminders by content type. Battlegrounds have a separate Hawk option that can remind you after you cast Cheetah.
- **Trueshot Aura** warns when the learned buff is missing in a battleground, dungeon, or during combat outside arenas, when WoW makes the buff data available.
- **Auto Tracking** matches supported creature types to your target, with an option to include friendly NPCs. Pick **Track Humanoids**, **Track Hidden**, or **Disabled** for battlegrounds and attackable player targets in the open world.
- **Pet** warns when your pet falls below **Happy (125% damage)**. You can also enable missing or dead pet warnings. The **Growl** warning checks autocast outside combat in dungeons and raids when another player is assigned as tank.
- **Feign Death** warns if the same hostile PvE creature is still targeting you after the cast.
- **Ammunition** counts the selected ammo in your quiver or ammo pouch. The default low warning is at 1,000 shots, with a second warning at 400. By default, warnings are deferred until combat ends.

Type `/hw check` to see the current aspect, pet, tracking, and ammo status. See the [add-on guide](HunterWatch/README.txt) for more details.

## Screenshots

### Aspects

![Aspect reminder settings for open world, resting areas, dungeons, and raids](screenshots/aspect-settings.png)

![Glowing Aspect of the Hawk reminder icon](screenshots/hawk-reminder.png)

### Auto Tracking

*Screenshot coming soon.*

### Pet

*Screenshot coming soon.*

### Ammunition

![HunterWatch low ammunition warning in the WoW chat window](screenshots/ammunition-warning.png)

## Development

HunterWatch was developed with assistance from OpenAI Codex.
