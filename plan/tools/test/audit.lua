-- Every class through login, a fight (form and target changes, aura events with hidden details), the fight's end,
-- a rebuild with new settings, spells changing and the options window, under the stubs' rules (the game's anchoring
-- rule included). Prints the steps and how many Procable errors were printed: 0 expected.
local P = NS
local function fire(event, ...) for _, f in ipairs(REGISTERED) do if rawget(f, "events")[event] then FIRE(f, "OnEvent", event, ...) end end end
fire("ADDON_LOADED", "Procable"); fire("PLAYER_LOGIN"); fire("PLAYER_ENTERING_WORLD")
local steps = {}
local function step(name, fn) local ok, err = pcall(fn); steps[#steps + 1] = name .. (ok and "" or (": FAILED " .. tostring(err))) end
step("login", function() end)
step("out of combat update", function() P.Reminders.Update() end)
step("fight starts", function() INCOMBAT = true; fire("PLAYER_REGEN_DISABLED") end)
step("form/target changes in combat", function() fire("UPDATE_SHAPESHIFT_FORM"); fire("PLAYER_TARGET_CHANGED") end)
step("aura events in combat", function() fire("UNIT_AURA", "player", { isFullUpdate = true }) end)
step("absorb and health events in combat", function()
  fire("UNIT_ABSORB_AMOUNT_CHANGED", "player"); fire("UNIT_HEALTH", "player"); ADVANCE(NOW + 0.5)
end)
step("fight ends", function() INCOMBAT = false; fire("PLAYER_REGEN_ENABLED"); ADVANCE(NOW + 15) end)
step("rebuild with new settings", function() P:Set("iconSize", 36); P:BuildClass(); P:Set("iconSize", nil); P:BuildClass() end)
step("spells changed", function() fire("SPELLS_CHANGED") end)
step("options window", function() SlashCmdList.PROCABLE("options") end)
local errors = 0
for _, line in ipairs(OUT) do if line:find("error|r in") or line:find("disallowed") then errors = errors + 1 end end
print(CLASS, "steps:", table.concat(steps, ", "), "| Procable errors:", errors)
for _, line in ipairs(OUT) do if line:find("error|r in") or line:find("disallowed") then print("   ", line) end end
-- Writes the game would refuse: to its aura buttons or anything in them, in combat (even when caught by pcall).
print(CLASS, "writes into aura buttons in combat:", #(DENIEDCALLS or {}))
for i, line in ipairs(DENIEDCALLS or {}) do if i <= 5 then print("   ", line) end end
