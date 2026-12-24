-- Malha de corredores. Toda decisão de rota e progresso é tomada no servidor.
local M={}
local rows={".........",".##.###..","....#....",".###.##.#",".........","#.#.###..","....#....",".##...##.","........."}
local edges={}
M.cells={}
function M.index(x,z)
 if x>=0 and x<9 and z>=0 and z<9 and rows[z+1]:sub(x+1,x+1)=="." then return z*9+x+1 end
end
function M.coords(n) return (n-1)%9,math.floor((n-1)/9) end
function M.at(x,z)
 return M.index(math.floor((x+10)/20),math.floor((z+10)/20))
end
for z=0,8 do
 for x=0,8 do
  local n=M.index(x,z)
  if n then
   table.insert(M.cells,n)
   edges[n]={}
   for _,d in ipairs({{0,1},{1,0},{-1,0},{0,-1}}) do
    local k=M.index(x+d[1],z+d[2])
    if k then table.insert(edges[n],k) end
   end
  end
 end
end
local routes={}
for _,goal in ipairs(M.cells) do
 local t={[goal]={goal,0}}
 local queue={goal}
 local i=1
 while queue[i] do
  local current=queue[i]
  for _,k in ipairs(edges[current]) do
   if not t[k] then
    t[k]={current,t[current][2]+1}
    table.insert(queue,k)
   end
  end
  i=i+1
 end
 assert(#queue==#M.cells,"Corredor isolado")
 routes[goal]=t
end
function M.route(n,goal)
 local entry=routes[goal] and routes[goal][n]
 if entry then return entry[1],entry[2] end
 return nil,999
end
function M.roll(random)
 local f,code={},''
 for i=1,3 do
  f[i]=(i-1)*3+random(1,3)
  code=code..random(1,9)
 end
 return f,code
end
function M.advance(hits)
 if hits==3 then return "painel" end
 return "busca"
end
function M.unlock(phase,code,attempt,dist)
 return phase=="painel" and dist<=11 and type(attempt)=="string" and attempt==code
end
return M
