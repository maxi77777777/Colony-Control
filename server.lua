-- Colony Control v1.2 - read-only server
local c=peripheral.find("colony_integrator") or peripheral.find("colonyIntegrator")
assert(c,"Colony Integrator fehlt")
for _,s in ipairs(peripheral.getNames()) do
 if peripheral.hasType(s,"modem") then rednet.open(s) end
end
assert(rednet.isOpen(),"Modem fehlt")
local function pos(p)
 if type(p)=="table" and p.x and p.y and p.z then return p.x..","..p.y..","..p.z end
end
local function material(o)
 if not o.isClaimed or not o.builderHome then return nil end
 local ok,r=pcall(function() return c.getBuilderResources(o.builderHome.pos) end)
 if not ok or type(r)~="table" then return nil end
 local total,have=0,0
 for _,v in pairs(r) do
  if type(v)~="table" or type(v.needs)~="number" or type(v.available)~="number" or v.needs<0 or v.available<0 then return nil end
  total=total+v.needs
  have=have+math.min(v.needs,v.available)
 end
 if total==0 then return nil end
 return math.floor(100*have/total)
end
local function snapshot()
 local builders,orders={},{}
 for _,v in pairs(c.getCitizens()) do
  local w=v.workBuilding
  if w and w.type=="builder" and pos(w.pos) then
   builders[pos(w.pos)]={name=v.name,state=v.state,status=v.jobStatus,level=w.level,orders=0}
  end
 end
 for _,o in pairs(c.getWorkOrders()) do
  local b=o.builderHome and builders[pos(o.builderHome.pos)]
  if b and o.isClaimed then b.orders=b.orders+1 end
  orders[#orders+1]={id=o.id,name=o.displayName or "Unbekannt",builder=o.isClaimed and (b and b.name or "Unbekannt") or "Nicht zugewiesen",claimed=o.isClaimed==true,level=o.level,target=o.targetLevel,stage=o.stage,kind=o.type,priority=o.priority,position=pos(o.pos),material=material(o)}
 end
 table.sort(orders,function(a,b)
  if a.claimed~=b.claimed then return a.claimed end
  return (a.id or 0)<(b.id or 0)
 end)
 local free={}
 for _,b in pairs(builders) do if b.orders==0 then free[#free+1]=b.name end end
 table.sort(free)
 return {name=c.getColonyName(),orders=orders,free=free}
end
term.clear();term.setCursorPos(1,1)
print("COLONY CONTROL v1.0")
print("Server ID: "..os.getComputerID())
print("Online")
while true do
 local id,msg=rednet.receive("colony-control-v1")
 if type(msg)=="table" and msg.action=="orders" then
  local ok,data=pcall(snapshot)
  rednet.send(id,{ok=ok,data=ok and data or tostring(data),nonce=msg.nonce},"colony-control-v1-reply")
 end
end
