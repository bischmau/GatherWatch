HunterWatch 1.4.222
World of Warcraft: Forever 1.60.1

INSTALLATION
Extract the HunterWatch folder into _forever_/Interface/AddOns/.
Restart WoW for a new installation. Use /reload for an existing installation.

OPTIONS
Esc > Options > AddOns > HunterWatch
Set separate raid warning durations under Ammunition, Feign Death, and Pet.
Each accepts 4 to 15 seconds (default: 6).
Use Search to find and edit settings by name, category, or dropdown value.
/hw opens the options. Set Main spec under Raid Check for a one-time chat warning
when entering a dungeon, battleground, or raid on a different spec.
Automatic PvE tracking is limited to Marksmanship by default. When enabled for
your build, instance entry tracking selects a type once in supported dungeons
and raids. Inside, tracking can be changed manually.
/hw status shows your aspect, Trueshot Aura, pet, tracking, and ammo status.
Use /hw aspects, /hw trueshot, /hw tracking, /hw pet, /hw feign, /hw ammo,
or /hw raid to run one check. The feign check reports whether a hostile creature targets you
right now. The raid check can be run outside a raid.

ASPECTS
Each content type can require a learned aspect, accept any aspect, or disable
the reminder. Defaults are No reminder in the open world and capital cities,
and Hawk in dungeons and raids. Other towns use Open world. Rest areas outside
capital cities disable aspect reminders, including the combat override.
Inns within capitals use the Capital city setting when WoW reports the same
map and resting state as the rest of the city.
Cheetah reminders are paused indoors in capital cities, for four seconds
after stepping outside, and while casting a mount in the city.
Cheetah reminders also pause while NPC dialogs or service windows such as
mail, the bank, or the auction house are open, and for four seconds afterward.
An active reminder stays visible until the required aspect is
detected. Hover over the aspect icon to see which setting triggered it and why. Left-click the icon
to dismiss the current reminder. It can return in a new
fight, in another content type, or after the correct aspect has been active.
Combat aspect can override the area reminder during combat outside battlegrounds
and arenas. It uses the area setting by default. After revival, the reminder
checks again with your current combat and mount settings.
If WoW hides aura data during combat outside PvP instances, aspect reminders
can use the last readable status, including a confirmed absence. /hw status
reports when the data is unavailable. Checks run on game events, with a short
indoor-state poll for Cheetah in capital cities. Aspect reminders
wait four seconds after login and two seconds after changing zones. Cheetah also
waits four seconds after dismounting and two seconds after leaving combat.

Hawk reminder in battlegrounds is on by default and can be turned off under
Aspects. Casting Cheetah yourself can show the Hawk icon
when WoW hides aspect data. Cast Hawk or click the icon to clear it.
Aspect reminders are disabled in arenas.
The usual combat and mount settings apply.

TRUESHOT AURA
If learned, Trueshot Aura warns when missing in a dungeon or during combat
outside arenas. It follows the shared mount and sound settings. An active
Trueshot Aura from another hunter also counts. The required aspect has
priority on the HUD.
In open-world combat, the reminder can use the last confirmed absence when aura
data is hidden. A readable aura removal can also trigger the warning. Casting
Trueshot Aura yourself clears the fallback.
The battleground reminder is enabled by default and can also warn out of combat.
It requires the main Trueshot Aura reminder and a confirmed absence or removal.

AUTO TRACKING
Outside dungeons and raids, target matching can switch tracking for attackable
creatures, including neutral ones after a configurable target switch delay (default: 1 second). Enable
Include non-attackable targets to match friendly players, NPCs, and other
units when WoW provides a supported tracking type.
Choose Track Humanoids (default), Track Hidden, or Disabled under PvP tracking.
Track Hidden improves stealth detection. HunterWatch clears creature tracking
after you leave a dungeon, raid, or battleground and waits for a new eligible
target in the open world. Marksmanship warns during combat if no tracking is
active. Automatic tracking is disabled in arenas.

PET
With Show low pet health icon enabled, left-click the default pet frame's
happiness indicator to cast Mend Pet once the spell is learned. Changes to
the click action take effect outside combat.
The Pet page can warn if your pet is still dead four seconds after combat ends.
Deaths detected outside combat normally warn after four seconds.
The warning only appears if the pet is still dead.
The optional low-health reminder overlays the default pet frame's happiness
indicator with a glowing Mend Pet icon below 25% health by default. It is off
by default. Set the threshold from 1% to 100% on the Pet page.
A missing pet only triggers a warning
when Beast Mastery has more talent points than either other tree and the pet was
not intentionally dismissed. The happiness warning is enabled by default and
alerts in chat one minute after Call Pet or Revive Pet if your active pet is
Content or Unhappy. Further warnings appear four seconds after combat ends,
at most once every five minutes.
In dungeons and raids, the Growl warning checks the active
pet's autocast outside combat if another
group member is assigned as tank. /hw status shows the current pet status.

RAID CHECK
Raid Check is enabled by default and reports shortages and unavailable checks
when joining a raid or when a party converts to a raid. If all checks pass,
it stays silent.
The join report follows the ammunition alert check, including when that check
waits for combat to end.
Durability is shown when the lowest item is below the minimum.
Available personal bank stock is shown separately for supplies. Only carried
items count toward the minimums.
Battleground and arena groups are excluded.
Defaults are 20 Swiftstrike Steaks, 20 drinks at Morning Glory Dew tier or
better, 2 Flasks of Distilled Wisdom, 5 Elixirs of the Mongoose, 5 Major
Healing Potions, 5 Major Mana Potions, 1,600 compatible
shots of Thorium ammo or better in carried bags, and at least 75% durability on each equipped item with
durability. Set a threshold to zero to skip it. Optionally select a saved
equipment set to check whether it is fully equipped. Test check reports shortages and unavailable checks in chat.
If the raid check is enabled, joining a party also prints a chat warning when
your carried water is below the water minimum.

Restored potions count when their percentage-based effect reaches the minimum
restore amount of the matching Major potion.

FEIGN DEATH AND AMMUNITION
Feign Death checks whether the same hostile PvE creature still targets you.
Ammo warnings cover missing, incompatible and low ammunition. The default
threshold is automatic (0 in settings). Chat warns at 50% of quiver or ammo
pouch capacity and the raid warning always appears at 25%. A fixed threshold
changes only when chat warns. Empty, missing and incompatible ammunition also
use the local raid warning display. Joining a party or raid outside PvP rechecks
ammo. By default, ammo warnings wait until
combat ends and use the current ammunition state. Feign Death warnings use both
the local raid warning display and chat.
