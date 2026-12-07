-- Read-only queue diagnostic
local c=peripheral.find("colony_integrator") or peripheral.find("colonyIntegrator")
assert(c,"Integrator fehlt")
local lines={"QUEUE DIAG v1"}
local function add(s) lines[#lines+1]=s end
local function walk(t,p,d,seen)
 if type(t)~="table" then add(p..tostring(t));return end
 if d==0 or seen[t] then return end
 seen[t]=true
 local ks={}
 for k in pairs(t) do ks[#ks+1]=k end
 table.sort(ks,function(a,b)return tostring(a)<tostring(b) end)
 for _,k in ipairs(ks) do walk(t[k],p..tostring(k)..": ",d-1,seen) end
 seen[t]=nil
end
for _,o in pairs(c.getWorkOrders()) do
 add("=== #"..tostring(o.id).." "..tostring(o.displayName).." ===")
 walk(o,"",4,{})
end
local w,h=term.getSize()
local rows={}
for _,s in ipairs(lines) do for i=1,math.max(1,#s),w do rows[#rows+1]=s:sub(i,i+w-1) end end
local n=math.max(1,h-2)
local pages=math.max(1,math.ceil(#rows/n))
local p=1
while true do
 term.clear()
 for i=1,n do term.setCursorPos(1,i);term.write(rows[(p-1)*n+i] or "") end
 term.setCursorPos(1,h-1);term.write("Page "..p.."/"..pages)
 term.setCursorPos(1,h);term.write("Left/Right | Q quit")
 local _,k=os.pullEvent("key")
 if k==keys.q then break elseif k==keys.right then p=math.min(pages,p+1) elseif k==keys.left then p=math.max(1,p-1) end
end
term.clear();term.setCursorPos(1,1)
