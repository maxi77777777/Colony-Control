-- Colony Control v1.1 - compact mobile client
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
  if y<1 or y>h then return end
  term.setCursorPos(1,y);term.setTextColor(col or colors.white)
  term.write(tostring(s):sub(1,w))
 end
 local active,waiting={},{}
 local claimed=0
 if data then
  for _,o in ipairs(data.orders) do
   if o.claimed then active[#active+1]=o;claimed=claimed+1
   else waiting[#waiting+1]=o end
  end
  for _,n in ipairs(data.free) do
   active[#active+1]={builder=n,name="Kein Bauauftrag",free=true}
  end
 end
 local per=math.max(1,math.floor((h-3)/3))
 local pages={}
 local function paginate(entries,kind)
  for i=1,#entries,per do pages[#pages+1]={items=entries,start=i,kind=kind} end
 end
 paginate(active,"Baumeister")
 paginate(waiting,"Warteschlange")
 if #pages==0 then pages[1]={items={},start=1,kind="Baumeister"} end
 page=math.max(1,math.min(page,#pages))
 local p=pages[page]
 line(1,"Aktiv: "..claimed.."/"..(data and #data.orders or 0),colors.cyan)
 if err then line(2,err..(data and " (alt)" or ""),colors.red)
 else line(2,p.kind,colors.lightGray) end
 local stages={BUILD_SOLID="Bauen",BUILD_NON_SOLID="Ausbau",CLEAR="Raeumen",DECORATE="Dekoration",SPAWN="Einrichten"}
 for i=0,per-1 do
  local o=p.items[p.start+i]
  if not o then break end
  local y=3+i*3
  line(y,o.builder,o.free and colors.gray or o.claimed and colors.lime or colors.orange)
  line(y+1,o.name)
  if not o.free then
   local stage=stages[o.stage] or o.stage or "?"
   line(y+2,stage.." | Prio:"..tostring(o.priority or "?"),colors.lightGray)
  end
 end
 line(h,page.."/"..#pages.." <- -> R Q",colors.cyan)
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
