-- Colony-Control: read-only API diagnostic
local c = peripheral.find("colony_integrator") or peripheral.find("colonyIntegrator")
if not c then error("Colony Integrator not found") end
local f = fs.open("colony-diagnostic.txt", "w")
local function report(s) print(s) f.writeLine(s) end
report("COLONY CONTROL - DIAGNOSTIC")
report("Computer ID: "..os.getComputerID())
report("Peripherals: "..textutils.serialize(peripheral.getNames()))
report("Methods: "..textutils.serialize(peripheral.getMethods(peripheral.getName(c))))
for _, name in ipairs({"isInColony","getColonyName","getWorkOrders","getCitizens","getBuildings"}) do
  report("\n"..name)
  if type(c[name]) == "function" then
    local ok, value = pcall(c[name])
    report(ok and textutils.serialize(value) or tostring(value))
  else report("Unavailable") end
end
f.close()
print("Saved: colony-diagnostic.txt")
