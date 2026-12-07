-- Colony Control v1.0 - mobile client
local SERVER=9
rednet.open("back")
local page=1
local data,err
local function refresh()
 local nonce=os.epoch("utc")
 rednet.send(SERVER,{action="orders",nonce=nonce},"colony-control-v1")
 local deadline=os.clock()+4
 repeat
  local id,r=rednet.receive("colony-control-v1-reply",math.max(0,deadline-os.clock()))
  if not id then break end
  if id==SERVER and type(r)=="table" and r.nonce==nonce then
   if r.ok then data=r.data;err=nil else err=tostring(r.data) end
   return
  end
 until os.clock()>=deadline
 err="Keine Antwort"
end
local function draw()
 local w,h=term.getSize()
 term.setBackgroundColor(colors.black);term.clear()
 local function line(y,s,col)
  if y>h or y<1 then return end
  term.setCursorPos(1,y);term.setTextColor(col or colors.white);term.write(tostring(s):sub(1,w))
 end
 line(1,data and data.name or "COLONY CONTROL",colors.yellow)
 if err then line(2,err,colors.red) else line(2,"Bauauftraege: "..#data.orders,colors.cyan) end
 local entries={}
 if data then
  for _,o in ipairs(data.orders) do entries[#entries+1]=o end
  for _,n in ipairs(data.free) do entries[#entries+1]={builder=n,name="Kein Bauauftrag",free=true} end
 end
 page=math.max(1,math.min(page,math.max(1,#entries)))
 local o=entries[page]
 if o then
  line(4,o.builder,o.free and colors.gray or o.claimed and colors.lime or colors.orange)
  line(5,o.name)
  if not o.free then
   line(7,tostring(o.kind or "?").." L"..tostring(o.level or "?")..">"..tostring(o.target or "?"))
   line(8,"Phase: "..tostring(o.stage or "?"))
   line(9,"Prio: "..tostring(o.priority or "?"))
   line(10,o.position or "")
   line(11,"Auftrag #"..tostring(o.id or "?"))
  end
 elseif data then line(4,"Keine Bauauftraege") end
 line(h-2,page.."/"..math.max(1,#entries),colors.cyan)
 line(h-1,"Links/Rechts: Seite",colors.lightGray)
 line(h,"R: Neu  Q: Ende",colors.lightGray)
end
refresh();draw()
local timer=os.startTimer(10)
while true do
 local ev,k=os.pullEvent()
 if ev=="key" then
  if k==keys.q then break
  elseif k==keys.right then page=page+1;draw()
  elseif k==keys.left then page=page-1;draw()
  elseif k==keys.r then refresh();draw() end
 elseif ev=="timer" and k==timer then refresh();draw();timer=os.startTimer(10)
 end
end
term.setTextColor(colors.white);term.clear();term.setCursorPos(1,1)
