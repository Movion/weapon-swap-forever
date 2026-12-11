# Changelog

## 2.0.0 (2026-12-12)

This version reworks how weapons are saved and how the addon shows what it changes. Saved weapons carry over from earlier versions.

### Added

- When you equip a weapon you have not saved, a window shows the old and the new weapon side by side, lists the macros that will be updated or created, and asks how to use the weapon. Hovering a choice shows what that choice would change.
- The main window is rebuilt with Blizzard's own frames. Saved weapons appear as cards with their item icon and the macros that use them. Each macro appears as a row of icons: the weapon it equips, the ability it casts, and the weapon it switches back to.
- Each macro row shows a colored status dot: up to date, out of date or edited by hand, needs attention, or not set up yet. The row's tooltip says when and why the macro last changed.
- After saving a weapon, chat and the window footer report which macros changed, for example *New dagger saved: Ambush and Backstab updated.*
- Logic tests that run outside the game with `lua tests/run.lua`.

### Changed

- Macros now refer to a weapon role, such as main hand or dagger, instead of a single item. Saving a new weapon for a role updates every macro that uses that role.
- WSF Ambush and WSF Backstab switch back to your main hand after the ability.
- Click the weapon icon in a macro row to choose which saved weapon that ability uses.
- After an update or a change of client language, the addon adjusts its out-of-date macros once on login and tells you which ones changed. You no longer need to run `/wsf sync` after upgrading.
- Macros you edited by hand are marked and stay as you wrote them until you click **Update** or save a weapon they use.
- A managed macro you deleted comes back only when you click **Create** or save a weapon it uses.
- The addon code is split into several files.

## 1.3.1

- The window shows each ability macro with its status: ready, needs sync, needs setup, or blocked.
- **Use Equipped** in a macro row sets a weapon for that ability only. **Use Default** returns it to the saved weapon.
- **Add Ability** creates a swap macro for another learned ability. **Place on Bar** picks up a macro so you can drop it on an action bar.
- The question about new gear previews which macros it affects.

## 1.2.1

- The sword-and-dagger icon appears in the AddOns list and in the AddOn Compartment on the minimap. Clicking the compartment entry opens the window.
- English is the default language. German clients use German texts, and spell names follow the client language.
- The installation ZIP includes the MIT license.
- After upgrading from 1.1.2 or earlier, run `/wsf sync` once out of combat to update existing macros and keep saved weapons.

## 1.1.2

- The question about a newly equipped weapon also appears while the addon window is open.
- Rogues can use a new dagger from the off hand in the dagger macros if it fits in the main hand.
- A weapon swap made in combat is checked after combat ends. Macros are only updated after you confirm.

## 1.1.1

- The window can be moved by its title bar.
- The list shows a scrollbar when it is longer than the window.
