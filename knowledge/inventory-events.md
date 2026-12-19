# Inventory events

`BAG_UPDATE_DELAYED` refreshes tool checks after inventory changes. Skill updates refresh crafting tool eligibility using the current skill. Thresholds use the Forever crafting unlocks for the [Arclight Spanner](https://www.wowhead.com/forever/spell%3D7430/arclight-spanner), [Gyromatic Micro-Adjustor](https://www.wowhead.com/forever/item%3D10498/gyromatic-micro-adjustor) and [runed rods](https://sktools.gg/forever/professions/enchanting).

Crafting tool checks scan carried bag slots. This excludes the bank and an equipped Arclight Spanner. The Enchanting reminder targets the latest rod unlocked by skill, independent of which enchant recipes the character knows.
