const assert = require('node:assert/strict');
const test = require('node:test');
const vm = require('node:vm');
const fs = require('node:fs');
const html = fs.readFileSync(require.resolve('../index.html'),'utf8');
const sandbox = vm.createContext({});
for (const [,code] of html.matchAll(/<script>([\s\S]*?)<\/script>/g)) {
  if (code.includes('root.Silt')) vm.runInContext(code, sandbox);
  if (sandbox.SiltArchitecture) break;
}
const D = sandbox.SiltDungeon, A = sandbox.SiltArchitecture;
const look = (s, angle) => D.inspect(s,'pillar',angle,[],()=>false).state;
test('inventory is derived from existing save flags',()=>{let s=D.reset();const entry=(name)=>A.journal(s).find(j=>j.name===name);assert.equal(entry('Treasure inventory').detail,'0 / 4 recovered');for(const angle of [0,90,270])s=look(s,angle);assert.equal(entry('Scarab brooch').done,true);assert.equal(entry('Treasure inventory').detail,'1 / 4 recovered');assert.equal(entry('Sunstone').done,false);s=D.decode(D.encode(s,0)).state;assert.equal(entry('Treasure inventory').detail,'1 / 4 recovered');s={...s,collected:true,secrets:{...s.secrets,gallery:true,vault:true}};assert.equal(entry('Treasure inventory').done,true);assert.equal(entry('Treasure inventory').detail,'4 / 4 recovered');});
