-- Offline logic tests. Run from the repository root: lua tests/run.lua
package.path = "tests/?.lua;" .. package.path
local stubs = require("wow_stubs")

local FILES = { "Localization", "Core", "Macros", "Prompt", "UI" }
local MARKER = "# WeaponSwapForever"

local function fresh(class, db)
    stubs.install(class)
    local addon = {}
    for _, file in ipairs(FILES) do
        local chunk = assert(loadfile("WeaponSwapForever/" .. file .. ".lua"))
        chunk("WeaponSwapForever", addon)
    end
    addon.profile = addon.profiles[class]
    addon.db = addon.migrate(db or {}, addon.profile)
    return addon
end

local function spec(addon, name)
    for _, entry in ipairs(addon.specs()) do
        if entry.name == name then
            return entry
        end
    end
    error("no spec " .. name)
end

local function lines(...)
    return table.concat({ ... }, "\n")
end

local function eq(actual, expected, label)
    if actual ~= expected then
        error(("%s\n  expected: %s\n  actual:   %s"):format(label or "values differ", tostring(expected), tostring(actual)), 2)
    end
end

local function contains(text, part, label)
    if not tostring(text):find(part, 1, true) then
        error(("%s\n  %q does not contain %q"):format(label or "missing text", tostring(text), part), 2)
    end
end

local tests = {}
local function test(name, fn) tests[#tests + 1] = { name = name, fn = fn } end

test("Ambush equips dagger, casts, and switches back to the main hand", function()
    local addon = fresh("ROGUE", { weapons = { main = 100, dagger = 200 } })
    eq(addon.Macros.build(spec(addon, "WSF Ambush"), addon.db.weapons), lines(
        "#showtooltip Ambush", MARKER, "/equipslot 16 item:200", "/cast Ambush", "/equipslot 16 item:100"))
end)

test("Ambush without a saved main hand has no return line", function()
    local addon = fresh("ROGUE", { weapons = { dagger = 200 } })
    eq(addon.Macros.build(spec(addon, "WSF Backstab"), addon.db.weapons), lines(
        "#showtooltip Backstab", MARKER, "/equipslot 16 item:200", "/cast Backstab"))
    contains(addon.Macros.describe(spec(addon, "WSF Backstab")), "once you save one")
end)

test("No return line when the same item is main hand and dagger", function()
    local addon = fresh("ROGUE", { weapons = { main = 200, dagger = 200 } })
    eq(addon.Macros.build(spec(addon, "WSF Ambush"), addon.db.weapons), lines(
        "#showtooltip Ambush", MARKER, "/equipslot 16 item:200", "/cast Ambush"))
end)

test("Sinister tries Riposte first and does not switch back", function()
    local addon = fresh("ROGUE", { weapons = { main = 100, dagger = 200 } })
    eq(addon.Macros.build(spec(addon, "WSF Sinister"), addon.db.weapons), lines(
        "#showtooltip Sinister Strike", MARKER, "/equipslot 16 item:100", "/cast Riposte", "/cast Sinister Strike"))
end)

test("Warrior Defense switches stance first and equips weapon and shield", function()
    local addon = fresh("WARRIOR", { weapons = { defense = 101, shield = 300 } })
    eq(addon.Macros.build(spec(addon, "WSF Defense"), addon.db.weapons), lines(
        "#showtooltip Defensive Stance", MARKER, "/cast Defensive Stance",
        "/equipslot 16 item:101", "/equipslot 17 item:300"))
end)

test("Migration turns old item assignments into roles", function()
    local addon = fresh("ROGUE", {
        weapons = { main = 100, dagger = 200 },
        assigned = {
            ["WSF Hinterhalt"] = { id = 200 },
            ["WSF Sinister"] = { id = 101 },
            ["WSF 1776"] = { id = 201 },
        },
        custom = { { name = "WSF 1776", spell = 1776 } },
    })
    eq(addon.db.assigned, nil, "assigned removed")
    eq(addon.db.roles["WSF Ambush"], "dagger", "legacy name mapped by saved item")
    eq(addon.db.roles["WSF Sinister"], "main", "unsaved sword falls back to the spec role")
    eq(addon.db.roles["WSF 1776"], "dagger", "unsaved dagger becomes the dagger role")
end)

test("Saving a weapon creates the macros that use it and reports them", function()
    local addon = fresh("ROGUE", { weapons = { main = 100 } })
    stubs.equipped[16] = 200
    addon.saveEquipped("dagger")
    contains(stubs.lastMessage(), "New dagger saved")
    contains(stubs.lastMessage(), "Ambush and Backstab updated.")
    eq(addon.Macros.state(spec(addon, "WSF Ambush")).state, "ready")
    eq(stubs.macro("WSF Ambush").body, lines(
        "#showtooltip Ambush", MARKER, "/equipslot 16 item:200", "/cast Ambush", "/equipslot 16 item:100"))
    eq(addon.db.changes["WSF Ambush"].text, "New dagger saved")
end)

test("A new main hand updates all three rogue ability macros", function()
    local addon = fresh("ROGUE", { weapons = { main = 100, dagger = 200 } })
    addon.Macros.apply(addon.specs(), nil)
    stubs.equipped[16] = 101
    addon.saveEquipped("main")
    contains(stubs.lastMessage(), "Sinister Strike, Ambush, Backstab and Equip main hand updated.")
    contains(stubs.macro("WSF Backstab").body, "/equipslot 16 item:101")
end)

test("Hand-edited macros are marked and left alone by repair", function()
    local addon = fresh("ROGUE", { weapons = { main = 100, dagger = 200 } })
    addon.Macros.apply(addon.specs(), nil)
    local macro = stubs.macro("WSF Backstab")
    macro.body = macro.body .. "\n/startattack"
    eq(addon.Macros.state(spec(addon, "WSF Backstab")).state, "edited")
    addon.Macros.repair()
    contains(macro.body, "/startattack", "repair must not overwrite")
    addon.Macros.apply({ spec(addon, "WSF Backstab") }, nil)
    eq(macro.body:find("/startattack", 1, true), nil, "explicit update overwrites")
end)

test("Repair updates old addon macros, renames legacy names, never creates", function()
    local addon = fresh("ROGUE", { weapons = { main = 100, dagger = 200 } })
    stubs.macros[1] = { name = "WSF Hinterhalt", body = lines("#showtooltip", MARKER, "/equipslot 16 item:200", "/cast Ambush") }
    addon.Macros.repair()
    eq(stubs.macro("WSF Hinterhalt"), nil, "legacy name gone")
    eq(stubs.macro("WSF Ambush").body, addon.Macros.state(spec(addon, "WSF Ambush")).body)
    eq(stubs.macro("WSF Backstab"), nil, "missing macro not recreated")
    contains(stubs.lastMessage(), "Adjusted for version 2.0.0")
end)

test("Repair is silent when nothing is out of date", function()
    local addon = fresh("ROGUE", { weapons = { main = 100, dagger = 200 } })
    local before = #stubs.messages
    addon.Macros.repair()
    eq(#stubs.messages, before)
end)

test("Own macro with the same name is never overwritten", function()
    local addon = fresh("ROGUE", { weapons = { main = 100, dagger = 200 } })
    stubs.macros[1] = { name = "WSF Ambush", body = "/cast Ambush" }
    addon.Macros.apply({ spec(addon, "WSF Ambush") }, nil)
    eq(stubs.macros[1].body, "/cast Ambush")
    contains(stubs.lastMessage(), "One of your own macros has this name")
end)

test("Full macro slots are reported and the other macros still update", function()
    local addon = fresh("ROGUE", { weapons = { main = 100, dagger = 200 } })
    addon.Macros.apply({ spec(addon, "WSF Ambush") }, nil)
    for index = 2, 18 do
        stubs.macros[index] = { name = "Mine " .. index, body = "" }
    end
    stubs.equipped[16] = 201
    addon.saveEquipped("dagger")
    contains(stubs.lastMessage(), "Ambush updated.")
    contains(stubs.lastMessage(), "Backstab could not be saved (No free macro slot (18/18))")
end)

test("Preview lists what changes and what stays", function()
    local addon = fresh("ROGUE", { weapons = { main = 100, dagger = 200 } })
    addon.Macros.apply({ spec(addon, "WSF Ambush") }, nil)
    local text = addon.Macros.previewText("dagger", 201)
    contains(text, "Ambush: will be updated")
    contains(text, "Backstab: will be created")
    contains(text, "Unchanged: Sinister Strike and Equip main hand")
end)

test("Uses-role covers the switch back to the main hand", function()
    local addon = fresh("ROGUE", {})
    eq(#addon.Macros.specsUsing("main"), 4)
    eq(#addon.Macros.specsUsing("dagger"), 2)
end)

test("Switching a role rewrites the macro with the new weapon", function()
    local addon = fresh("ROGUE", { weapons = { main = 100, dagger = 200 } })
    addon.Macros.switchRole(spec(addon, "WSF Sinister"))
    eq(addon.db.roles["WSF Sinister"], "dagger")
    eq(stubs.macro("WSF Sinister").body, lines(
        "#showtooltip Sinister Strike", MARKER, "/equipslot 16 item:200", "/cast Riposte",
        "/cast Sinister Strike", "/equipslot 16 item:100"))
    contains(stubs.lastMessage(), "Sinister Strike now uses: Dagger")
end)

test("Custom ability is added with the main hand and can be removed", function()
    local addon = fresh("ROGUE", { weapons = { main = 100, dagger = 200 } })
    eq(addon.Macros.addAbility("Gouge"), true)
    eq(stubs.macro("WSF 1776").body, lines("#showtooltip Gouge", MARKER, "/equipslot 16 item:100", "/cast Gouge"))
    addon.Macros.removeCustom(spec(addon, "WSF 1776"))
    eq(stubs.macro("WSF 1776"), nil)
    eq(#addon.db.custom, 0)
end)

test("Changes are refused in combat", function()
    local addon = fresh("ROGUE", { weapons = { main = 100 } })
    stubs.combat = true
    stubs.equipped[16] = 200
    eq(addon.saveEquipped("dagger"), false)
    eq(addon.db.weapons.dagger, nil)
end)

test("Every localization key used in code exists in English", function()
    local addon = fresh("ROGUE", {})
    local base = addon.VALUES
    for _, file in ipairs(FILES) do
        local handle = assert(io.open("WeaponSwapForever/" .. file .. ".lua"))
        local source = handle:read("*a")
        handle:close()
        for key in source:gmatch("L%.([A-Z_]+)") do
            if base[key] == nil then
                error(file .. ".lua uses missing key " .. key)
            end
        end
    end
end)

local passed, failed = 0, 0
for _, entry in ipairs(tests) do
    local ok, err = pcall(entry.fn)
    if ok then
        passed = passed + 1
        io.write("PASS  ", entry.name, "\n")
    else
        failed = failed + 1
        io.write("FAIL  ", entry.name, "\n      ", tostring(err), "\n")
    end
end
io.write(("\n%d passed, %d failed\n"):format(passed, failed))
os.exit(failed == 0 and 0 or 1)
