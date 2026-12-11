# Weapon Swap Forever

A lightweight addon for World of Warcraft: Forever 1.60.1 (interface 16001). Save each weapon once and every weapon swap macro that uses it follows. It is built for rogues switching between a sword and a dagger and for warriors switching between offense and defense. It uses Blizzard windows and character macros and runs without external libraries or background polling.

This addon was developed with AI assistance.

## Installation

Download the installation ZIP from [GitHub Releases](https://github.com/Movion/weapon-swap-forever/releases/latest) and extract it into `World of Warcraft\_forever_\Interface\AddOns`. The resulting folder should contain `WeaponSwapForever\WeaponSwapForever.toc`. Restart WoW and enable **Weapon Swap Forever** in the AddOns list.

When you log in after an update or after switching the client language, the addon adjusts the macros it manages once and tells you which ones changed. Your saved weapons carry over.

## How it works

1. **Save your weapons.** Equip a new weapon and a window asks whether your macros should use it. It shows the old and the new weapon side by side and lists exactly which macros will be updated or created. Choose a role (for example **As dagger** or **As main hand**) or **Not now**.
2. **Your macros follow.** Every macro that uses that weapon is rewritten right away. The window's footer and the chat say what changed and why, for example *New dagger saved: Ambush and Backstab updated.*
3. **Put the macros on your bars.** Open the window and click **Place on bar** next to a macro.

Switching between saved weapons does not prompt you. If you equip something in combat, the question appears after combat if the item is still equipped. Macros can only be changed out of combat.

## The window

Open it with `/wsf`, the sword-and-dagger icon in the minimap's AddOn Compartment, or **Open window** in the equipment question.

- **Your weapons** shows one card per role with the item icon, its name, and which macros use it. **Use equipped** saves what you are holding; hover the button to preview what will change.
- **Your macros** shows each macro as a chain of icons: what it equips, what it casts, and what it switches back to. A dot shows the status: green is up to date, yellow is out of date or edited by hand, red needs your attention, grey still needs setup or has not been created. Hover a row for a plain-language description, the status, and when and why it last changed.
- Click the weapon icon in a macro row to switch which saved weapon that ability uses (for example main hand or dagger).
- **Add ability** creates a macro for any learned active ability. Custom abilities can be removed with the close button in their row.

## Rogue

Save your sword with **As main hand** and your dagger with **As dagger** (or `/wsf main` and `/wsf dagger`).

- **WSF Sinister** equips your main hand and attempts Riposte, then Sinister Strike.
- **WSF Ambush** and **WSF Backstab** equip your dagger, attempt the ability, and switch back to your main hand.
- **WSF Main Hand** equips your main hand.

A new dagger updates Ambush and Backstab. A new main hand updates all four macros. If the swap triggers the global cooldown, press the macro again once it ends.

## Warrior

Save your offensive weapon with **Offense** and your defensive weapon plus shield with **Defense + shield** (or `/wsf offense`, `/wsf defense`, `/wsf shield`).

- **WSF Offense** attempts Battle Stance and equips the offensive weapon.
- **WSF Defense** attempts Defensive Stance and equips the defensive weapon and shield.

## Macro management

- The addon only changes macros with its managed name and the `# WeaponSwapForever` marker. If one of your own macros uses the same name, rename it.
- Macros you edit by hand are marked and left alone until you click **Update** or save a weapon they use.
- A managed macro you deleted is only recreated when you save a weapon it uses or click **Create**.
- `/wsf status` lists your saved weapons. `/wsf sync` restores all managed macros.
- The macros identify items by item ID, so two copies with the same ID are treated as the same item.

## Languages

English is the default. German clients use German texts. Spell names in macros come from WoW in the client language, while managed macro names and slash commands stay the same. Addon text lives in [`Localization.lua`](WeaponSwapForever/Localization.lua).

## Development

Logic tests run outside the game with a Lua interpreter: `lua tests/run.lua` from the repository root.
