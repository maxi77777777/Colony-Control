-- Colony-Control launcher v1
local role=...
if role~="server" and role~="handheld" then
 print("Usage: colony server | colony handheld"); return
end
local base="https://raw.githubusercontent.com/maxi77777777/Colony-Control/"
local path="/colony-"..role..".lua"
local backup=path..".bak"
local temp=path..".new"
local function download(url)
 local r,e=http.get(url,{["Cache-Control"]="no-cache"})
 if not r then error(e or "HTTP error") end
 local body=r.readAll();r.close()
 if not body or #body==0 then error("Empty download") end
 return body
end
local function read(p)
 local f=assert(fs.open(p,"r"));local s=f.readAll();f.close();return s
end
local function update()
 print("Suche Update...")
 local rev=download(base.."main/release.txt?t="..os.epoch("utc")):match("^%s*([0-9a-f]+)%s*$")
 assert(rev and #rev==40,"Release ungueltig")
 local body=download(base..rev.."/"..role..".lua")
 local fn,e=load(body,"@download","t",_ENV)
 assert(fn,e)
 if fs.exists(path) and read(path)==body then print("Bereits aktuell");return end
 local f=assert(fs.open(temp,"w"));f.write(body);f.close()
 if fs.exists(path) then
  if fs.exists(backup) then fs.delete(backup) end
  fs.copy(path,backup)
  fs.delete(path)
 end
 local ok,err=pcall(fs.move,temp,path)
 if not ok then
  if fs.exists(backup) and not fs.exists(path) then fs.copy(backup,path) end
  error(err)
 end
 print("Update installiert")
end
local function tryUpdate()
 term.setBackgroundColor(colors.black);term.setTextColor(colors.white)
 term.clear();term.setCursorPos(1,1)
 local ok,e=pcall(update)
 if not ok then print("Update fehlgeschlagen:");print(tostring(e)) end
 sleep(2)
end
if not fs.exists(path) and fs.exists(backup) then fs.copy(backup,path) end
if not fs.exists(path) then tryUpdate() end
while fs.exists(path) do
 local fn,e=loadfile(path,"t",_ENV)
 if not fn then print(e);break end
 local ok,result=pcall(fn)
 if not ok then
  if tostring(result)~="Terminated" then printError(tostring(result)) end
  break
 end
 if result~="update" then break end
 tryUpdate()
end
