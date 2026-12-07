-- Colony Control v1.4 - read-only server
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
  orders[#orders+1]={id=o.id,name=o.displayName or "Unbekannt",builder=o.isClaimed and (b and b.name or "Unbekannt") or "Nicht zugewiesen",claimed=o.isClaimed==true,level=o.level,target=o.targetLevel,stage=o.stage,kind=o.type,priority=o.priority,position=pos(o.pos),material=(o.stage and o.stage~="") and material(o) or nil,home=o.builderHome and pos(o.builderHome.pos)}
 end
 table.sort(orders,function(a,b)
  if a.claimed~=b.claimed then return a.claimed end
  return (a.id or 0)<(b.id or 0)
 end)
 local overview,waiting={},{}
 local groups={}
 for _,o in ipairs(orders) do
  if o.claimed and o.home then
   groups[o.home]=groups[o.home] or {}
   table.insert(groups[o.home],o)
  else waiting[#waiting+1]=o end
 end
 local activeCount=0
 for key,b in pairs(builders) do
  local list=groups[key] or {}
  local running={}
  for _,o in ipairs(list) do
   if type(o.stage)=="string" and o.stage~="" then running[#running+1]=o end
  end
  local row={builder=b.name,queue=#list,free=true,name="Kein Bauauftrag"}
  if #running==1 then
   row=running[1]
   row.queue=#list-1
   activeCount=activeCount+1
  elseif #running>1 then
   row.name="Aktiver Auftrag unklar"
   row.queue=nil
  elseif #list>0 then
   row.name="Wartet auf Baubeginn"
  end
  overview[#overview+1]=row
  groups[key]=nil
 end
 for _,list in pairs(groups) do
  for _,o in ipairs(list) do waiting[#waiting+1]=o end
 end
 table.sort(overview,function(a,b)return a.builder<b.builder end)
 local free={}
 for _,b in pairs(builders) do if b.orders==0 then free[#free+1]=b.name end end
 table.sort(free)
 return {name=c.getColonyName(),orders=orders,free=free,overview=overview,waiting=waiting,activeCount=activeCount}
end
term.clear();term.setCursorPos(1,1)
print("COLONY CONTROL v1.4")
print("Server ID: "..os.getComputerID())
print("Online | U: Update")
local function serve()
while true do
 local id,msg=rednet.receive("colony-control-v1")
 if type(msg)=="table" and msg.action=="orders" then
  local ok,data=pcall(snapshot)
  rednet.send(id,{ok=ok,data=ok and data or tostring(data),nonce=msg.nonce},"colony-control-v1-reply")
 end
end
end
local function keyboard()
 while true do
  local _,k=os.pullEvent("key")
  if k==keys.u then return end
 end
end
parallel.waitForAny(serve,keyboard)
return "update"
