HunterWatch 1.4.73
World of Warcraft: Forever 1.60.1

INSTALLATION
Extract the HunterWatch folder into _forever_/Interface/AddOns/.
Restart WoW for a new installation. Use /reload for an existing installation.

OPTIONS
Esc > Options > AddOns > HunterWatch
/hw opens the options.
/hw check shows the current aspect, tracking and ammo diagnostics.

ASPECTS
Each content type can require a learned aspect, accept any aspect, or disable
the reminder. Defaults are No reminder in the open world and resting areas, and
Hawk in dungeons and raids. An active reminder stays visible until the required aspect is
detected. Left-click the icon to dismiss the current reminder. It can return in a new
fight, in another content type, or after the correct aspect has been active.
After revival, the reminder checks again with your current combat and mount settings.
If WoW hides aura data, the affected reminder is suppressed and /hw check
reports the restriction. Checks run on game events. After dismounting, a Cheetah reminder waits two seconds.

Hawk reminder in battlegrounds is on by default and can be turned off under
Aspects. Casting Cheetah yourself can show the Hawk icon
when WoW hides aspect data. Cast Hawk or click the icon to clear it.
Aspect reminders are disabled in arenas.
The usual combat and mount settings apply.

TRUESHOT AURA
If learned, Trueshot Aura warns when missing in a battleground, a dungeon,
or during combat outside arenas. It follows the shared mount and sound settings. An active
Trueshot Aura from another hunter also counts. The required aspect has
priority on the HUD.

AUTO TRACKING
Target matching can switch tracking for attackable creatures, including neutral
ones after a configurable target switch delay (default: 1 second). Enable
Include non-attackable NPCs to match targets such as vendors and trainers.
Choose Track Humanoids (default), Track Hidden, or Disabled under PvP tracking.
Track Hidden improves stealth detection. When leaving a battleground, HunterWatch
clears the tracking it managed there after the zone loads, then waits for a new
eligible target. Automatic tracking is disabled in arenas.

PET
The Pet page can warn when your pet is missing or dead. Enable that warning if
you normally play with a pet. The happiness warning is enabled by default and
alerts at Content or Unhappy. Feeding your pet to Happy (125% damage) resets it.
In dungeons and raids, the Growl warning checks autocast outside combat if another
group member is assigned as tank. /hw check shows the current pet status.

FEIGN DEATH AND AMMUNITION
Feign Death checks whether the same hostile PvE creature still targets you.
Ammo warnings cover missing, incompatible and low ammunition. The default
threshold is 1,000 shots in the matching quiver or ammo pouch, with a second
warning at 400 shots. Each warning can repeat after you refill above its
threshold. By default,
ammo warnings wait until combat ends and use the current ammunition state. Both use the local raid warning display for six seconds and appear in chat.
