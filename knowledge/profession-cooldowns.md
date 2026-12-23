# Profession cooldowns

Forever's Arcanite, Legionite and elemental transmutes share an Alchemy cooldown ([client data and category](https://wofwforever.com/en/guides/wow-forever-transmute-cooldowns/#elemental-transmutes-legionite-and-arcanite-share-one-cooldown)). Iron to Gold, Mithril to Truesilver, Mooncloth and Salt Shaker are tracked separately. The Salt Shaker uses the item cooldown, keyed by item 15846.

The client supplies the remaining time. Saved deadlines use server time so they survive a reload or logout. The next deadline drives a single timer. Each timer waits at most 24 hours to stay within the client timer limit. When it fires, the addon reads the cooldowns again. A profession or inventory update rechecks eligibility. Combat defers refresh until combat ends. Login and UI reload suppress alerts for eight seconds, then announce all eligible ready cooldowns. Returning to life also requests a ready check. A deadline is cleared after its notification so routine updates do not repeat it.

The account-wide SavedVariables table stores observed cooldowns by character
name and realm, independently of the reminder settings. A value of zero means
the cooldown was ready at the last observation. Other values are server-time
deadlines. Login and cooldown events refresh the current character's data.
The chat command marks other characters' states as last known.

An unreadable or disabled Salt Shaker cooldown is unknown. Shorter cooldown
readings and missing item or profession data cannot erase a future Salt
Shaker deadline. Ready readings are deferred for two seconds after entering
the world or changing areas, then checked again.
