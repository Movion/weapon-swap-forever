# UI & Sync Redesign Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the text-heavy menu and the manual sync model with a weapons-first, icon-based UI where macros update automatically with a visible preview and change log.

**Architecture:** Split `WeaponSwapForever.lua` into `Core.lua` (profiles, DB + migration, events, slash, shared widgets), `Macros.lua` (build/find/write/state/apply/repair/preview/describe), `Prompt.lua` (new-weapon dialog), `UI.lua` (main window). Modules share the addon namespace table. Abilities reference a weapon role, never a fixed item.

**Tech Stack:** WoW Lua 5.1, Blizzard frame API (interface 16001), no libraries. Offline logic tests in plain Lua with API stubs (`tests/run.lua`).

**Spec:** `docs/superpowers/specs/2026-12-11-ui-redesign-design.md`

## Global Constraints

- UI strings only in `Localization.lua`; new keys in English `VALUES` first, then `deDE`.
- Managed macro names and slash commands unchanged: `WSF Sinister`, `WSF Ambush`, `WSF Backstab`, `WSF Main Hand`, `WSF Offense`, `WSF Defense`, `WSF <spellID>`; `/wsf [menu|status|sync|main|dagger|offense|defense|shield]`.
- Macro marker `# WeaponSwapForever` on line 2; weapons written as `item:<id>`; max 255 chars.
- Never overwrite a same-named macro without the marker; never auto-create a missing macro; repair once per `VERSION .. ":" .. GetLocale()`.
- Version `2.0.0`; README and release notes in English.

## Review Focus

- Pre-2.0 SavedVariables (`assigned` with item tables, legacy German names) → migrate to `roles` without losing assignments.
- Rogue with dagger but no main hand → Ambush/Backstab still built, no return line.
- Hand-edited managed macro → state `edited`, not touched by repair.
- Macro slots full while creating → reported as failure with reason, other macros still written.
- Same item saved in two roles → no redundant return line (`/equipslot` back to the same item).

---

### Task 1: Macros logic (build, state, roles, migration) with offline tests

**Files:** Create `WeaponSwapForever/Core.lua`, `WeaponSwapForever/Macros.lua`, `tests/run.lua`, `tests/wow_stubs.lua`

**Interfaces (Produces):**
- `addon.profile`, `addon.db`, `addon.roleOf(spec) -> roleKey`, `addon.specs() -> spec[]`, `addon.findRole(key) -> role`, `addon.migrate(db, profile)`
- `Macros.build(spec, weapons) -> body | nil, "setup"|"blocked", detail`
- `Macros.state(spec, weapons?) -> { state = "ready"|"outdated"|"edited"|"missing"|"setup"|"blocked", text, body?, index? }`
- `Macros.usesRole(spec, roleKey) -> bool`, `Macros.specsUsing(roleKey) -> spec[]`
- `Macros.apply(specs, headline?, onlyOutdated?)`, `Macros.repair()`, `Macros.preview(roleKey, itemID, shieldID?) -> lines[], unchangedNames[]`, `Macros.describe(spec) -> string`, `Macros.chain(spec) -> {kind, role|spell}[]`

- [ ] Tests: Ambush body equals `#showtooltip Ambush\n# WeaponSwapForever\n/equipslot 16 item:200\n/cast Ambush\n/equipslot 16 item:100` (main 100, dagger 200); no return line without main; no return line when main == dagger; Sinister has Riposte before Sinister Strike; Warrior Defense casts stance first and equips 17; migration maps `assigned["WSF Hinterhalt"]={id=200}` → `roles["WSF Ambush"]="dagger"`; state `edited` when current ≠ written; repair skips edited and missing.
- [ ] Implement, run `lua tests/run.lua` → all PASS.

### Task 2: Core events, saving, prompt

**Files:** `Core.lua` (events, slash, `addon.saveEquipped(roleKey, sourceSlot)`, `addon.readEquipped`, `addon.itemInfo`, widgets `addon.createIcon/setIcon`), `Prompt.lua` (`Prompt.check(main, off, mainChanged, offChanged)`, `Prompt.close()`, `Prompt.active`)

- [ ] Port detection logic from old `showEquipmentPrompt`; custom dialog with old→new comparison, preview list, immediate-save role buttons, hover switches preview.
- [ ] Repair on login when stamp differs (deferred to combat end if needed).

### Task 3: Main window

**Files:** `UI.lua` (`addon.openMenu()`, `addon.refreshMenu()`)

- [ ] Weapon cards with icon, quality colour, "used by" spell icons, save button with preview tooltip.
- [ ] Macro rows: chain icons, role toggle on weapon icon, status indicator, action button by state, remove for custom, row tooltip; add-ability row; footer with last message.

### Task 4: Packaging & docs

**Files:** `Localization.lua`, `WeaponSwapForever.toc`, delete `WeaponSwapForever.lua`, `README.md`, `.gitignore`

- [ ] All new keys EN + DE; toc lists new files, version 2.0.0; README describes new flow; `.gitignore` has `.superpowers/`.
- [ ] `lua tests/run.lua` PASS; every `L.KEY` used in code exists in `VALUES` (checked by test).
