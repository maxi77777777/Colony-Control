-- Inspect material API for one claimed order, compact output
local c=peripheral.find("colony_integrator") or peripheral.find("colonyIntegrator")
assert(c,"Integrator fehlt")
local lines={}
local function add(s) lines[#lines+1]=s end
for _,o in pairs(c.getWorkOrders()) do
 if o.isClaimed and o.builderHome then
  add(o.displayName or "?")
  for _,method in ipairs({"getBuilderResources","getWorkOrderResources"}) do
   add(method)
   local ok,r=pcall(function() return c[method](method=="getBuilderResources" and o.builderHome.pos or o.id) end)
   if ok and type(r)=="table" then
    local n=0
    for k,v in pairs(r) do
     n=n+1
     if n<=2 then
      add("Entry "..tostring(k))
      if type(v)=="table" then for key,val in pairs(v) do
       if type(val)~="table" then add(tostring(key)..": "..tostring(val)) end
      end else add(tostring(v)) end
     end
    end
    add("Entries: "..n)
   else add(tostring(r)) end
  end
  break
 end
end
textutils.pagedPrint(table.concat(lines,"\n"))
