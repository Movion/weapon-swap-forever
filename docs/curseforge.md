# CurseForge project page

Copy the sections below into the matching CurseForge fields. The description field accepts Markdown.

## Project name

Weapon Swap Forever

## Summary

Save a new weapon once and the addon rewrites every rogue or warrior weapon-swap macro that uses it.

## Description

A rogue who switches between a sword and a dagger usually types the weapon names into several macros. A new dagger means editing two of them, a new main hand three or four, and a macro you forget still equips the old weapon. Weapon Swap Forever writes these macros for you. You save a weapon once, and every macro that uses it is updated.

The addon is made for World of Warcraft: Forever 1.60.1 (interface 16001). It uses only Blizzard's own interface and needs no other addons.

### How it works

When you equip a weapon you have not saved yet, a window shows your old and your new weapon side by side. It lists the macros that would be updated or created and asks how to use the new weapon, for example **As dagger** or **As main hand**. You can also pick **Not now**.

Once you choose, the addon rewrites the affected macros right away and reports the result in chat, for example *New dagger saved: Ambush and Backstab updated.* To put a macro on your action bar, open the window with `/wsf` and click **Place on bar**.

Swapping between weapons you have already saved does not open the window. If you equip a new weapon in combat, the question appears after combat. Macros are only changed out of combat.

### The window

Open it with `/wsf` or with the addon's icon in the AddOn Compartment on the minimap.

The upper part shows your saved weapons, one card per role, with the item icon and the macros that use it. **Use equipped** saves the weapon you are holding. Hover over the button to see which macros it will change.

Below that, each macro appears as a row of icons: the weapon it equips, the ability it casts, and the weapon it switches back to. A colored dot shows the status. Green means up to date, yellow means out of date or edited by hand, red needs your attention, and grey means not set up or not created yet. Hover over a row to see what the macro does and when and why it last changed. Click the weapon icon in a row to choose which saved weapon the ability uses.

**Add ability** creates a swap macro for any other active ability you have learned.

### Rogue

Save your sword with **As main hand** and your dagger with **As dagger**.

- **WSF Sinister** equips the main hand and tries Riposte first, then Sinister Strike.
- **WSF Ambush** and **WSF Backstab** equip the dagger, use the ability, and switch back to the main hand.
- **WSF Main Hand** equips the main hand.

A new dagger updates Ambush and Backstab. A new main hand updates all four macros.

### Warrior

Save your offensive weapon with **Offense** and your defensive weapon and shield with **Defense + shield**.

- **WSF Offense** switches to Battle Stance and equips the offensive weapon.
- **WSF Defense** switches to Defensive Stance and equips the defensive weapon and the shield.

### Your own macros

The addon only changes macros that have one of its macro names and the line `# WeaponSwapForever`. If you edit one of them by hand, it is marked and stays as you wrote it until you click **Update** or save a weapon it uses. A macro you deleted comes back only when you click **Create** or save a weapon it uses.

`/wsf status` lists your saved weapons. `/wsf sync` rewrites all of the addon's macros.

### Good to know

- If the weapon swap triggers the global cooldown, press the macro again once the cooldown ends.
- The macros identify weapons by item ID, so two copies of the same item count as one weapon.
- The addon is available in English and German. Ability names in the macros come from your game client and match its language.
- This addon was developed with AI assistance.

Source code, bug reports and feature requests: [GitHub](https://github.com/Movion/weapon-swap-forever)
