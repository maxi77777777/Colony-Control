-- Colony-Control diagnostic v2: compact paged schema inspection
local c = peripheral.find("colony_integrator") or peripheral.find("colonyIntegrator")
if not c then error("Colony Integrator not found") end
local lines = {}
local function add(s) lines[#lines+1] = tostring(s) end
local function inspect(v, prefix, depth, seen)
  if type(v) ~= "table" then add(prefix..tostring(v)); return end
  if seen[v] then add(prefix.."<shared table>"); return end
  if depth <= 0 then add(prefix.."<table>"); return end
  seen[v] = true
  local keys = {}
  for k in pairs(v) do keys[#keys+1] = k end
  table.sort(keys,function(a,b) return tostring(a)<tostring(b) end)
  for _,k in ipairs(keys) do
    if tostring(k) ~= "skills" then inspect(v[k],prefix..tostring(k)..": ",depth-1,seen) end
  end
  seen[v] = nil
end
add("COLONY DIAGNOSTIC v2")
add("Computer ID: "..os.getComputerID())
for _,name in ipairs({"getColonyName","getWorkOrders","getCitizens","getBuildings"}) do
  add("=== "..name.." ===")
  if type(c[name]) ~= "function" then add("Unavailable")
  else
    local ok,v=pcall(c[name])
    if not ok then add(v)
    elseif type(v) ~= "table" then add(v)
    else
      local n=0
      for _ in pairs(v) do n=n+1 end
      add("Entries: "..n)
      local sample
      for _,entry in pairs(v) do
        if not sample then sample=entry end
        if name=="getCitizens" and type(entry)=="table" then
          local job=entry.job or entry.jobName or entry.work
          if tostring(job):lower():find("builder",1,true) then sample=entry; break end
        end
      end
      if sample then inspect(sample,"",3,{}) end
    end
  end
end
local f=fs.open("colony-diagnostic.txt","w")
for _,s in ipairs(lines) do f.writeLine(s) end
f.close()
local w,h=term.getSize()
local rows={}
for _,s in ipairs(lines) do
  if #s==0 then rows[#rows+1]="" end
  for i=1,#s,w do rows[#rows+1]=s:sub(i,i+w-1) end
end
local size=math.max(1,h-2)
local pages=math.max(1,math.ceil(#rows/size))
local p=1
while true do
  term.clear(); term.setCursorPos(1,1)
  for i=1,size do
    term.setCursorPos(1,i)
    term.write(rows[(p-1)*size+i] or "")
  end
  term.setCursorPos(1,h-1); term.write("Page "..p.."/"..pages)
  term.setCursorPos(1,h); term.write("Left/Right | Q quit")
  local _,k=os.pullEvent("key")
  if k==keys.q then break
  elseif k==keys.right then p=math.min(pages,p+1)
  elseif k==keys.left then p=math.max(1,p-1) end
end
term.clear(); term.setCursorPos(1,1)
