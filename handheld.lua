-- Colony Control v1.4 - compact mobile client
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
  active=data.overview or {}
  waiting=data.waiting or {}
  claimed=data.activeCount or 0
  if not data.overview then err="Server-Update noetig" end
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
 elseif p.kind=="Warteschlange" then line(2,p.kind,colors.lightGray) end
 local stages={BUILD_SOLID="Bauen",BUILD_NON_SOLID="Ausbau",CLEAR="Raeumen",DECORATE="Dekoration",SPAWN="Einrichten"}
 for i=0,per-1 do
  local o=p.items[p.start+i]
  if not o then break end
  local y=2+i*3
  if err or p.kind=="Warteschlange" then y=y+1 end
  if p.kind=="Baumeister" then
   local q=tostring(o.queue or "?")
   line(y,tostring(o.builder):sub(1,math.max(1,w-#q-1)),o.free and colors.gray or colors.lime)
   term.setCursorPos(w-#q+1,y)
   term.setTextColor(o.queue==0 and colors.gray or colors.cyan)
   term.write(q)
  else line(y,o.builder,colors.orange) end
  line(y+1,o.name)
  if not o.free then
   local pct=o.material
   if type(pct)=="number" then
    local label=string.format("%d%%",pct)
    local n=math.max(1,w-#label-1)
    local filled=math.floor(n*pct/100)
    if filled==n and pct<100 then filled=n-1 end
    term.setCursorPos(1,y+2)
    term.setBackgroundColor(colors.gray);term.write(string.rep(" ",n))
    term.setCursorPos(1,y+2);term.setBackgroundColor(pct==100 and colors.green or colors.orange);term.write(string.rep(" ",filled))
    term.setBackgroundColor(colors.black);term.setTextColor(colors.white);term.setCursorPos(n+1,y+2);term.write(" "..label)
   elseif o.claimed then line(y+2,"Material: --",colors.gray) end
  end
 end
 line(h,page.."/"..#pages.." <- -> R U Q",colors.cyan)
end
refresh();draw()
local timer=os.startTimer(10)
while true do
 local ev,k=os.pullEvent()
 if ev=="key" then
  if k==keys.q then break
  elseif k==keys.u then return "update"
  elseif k==keys.right then page=page+1;draw()
  elseif k==keys.left then page=page-1;draw()
  elseif k==keys.r then refresh();draw() end
 elseif ev=="timer" and k==timer then refresh();draw();timer=os.startTimer(10)
 end
end
term.setTextColor(colors.white);term.clear();term.setCursorPos(1,1)
