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
test('shortcut discovery, reciprocal traversal and seal isolation',()=>{
 let s=D.reset();
 assert.equal(D.enter(s,'secret-gallery').result,'unknown-door');
 for(const angle of [0,90]) s=look(s,angle);
 assert.equal(D.current(s).doors.length,1);
 s=look(s,270);
 assert.equal(D.enter(s,'secret-gallery').result,'door-distance');
 const walk=(state,target)=>{const route=D.route(state,target);assert.ok(route);for(const p of route)state=D.step(state,p);return state;};
 s=walk(s,{x:4,y:0});
 assert.ok(A.tiles(s).some(t=>t.x===4&&t.y===0&&t.door));
 let result=D.enter(s,'secret-gallery');assert.equal(result.result,'entered');s=result.state;
 assert.equal(s.room,'gallery');assert.equal(s.player.x,-4);
 assert.equal(D.decode(D.encode(s,0)).state.room,'gallery');
 assert.equal(D.enter(s,'to-vault').result,'locked-door');
 assert.equal(s.opened,false);
 result=D.enter(s,'secret-court');assert.equal(result.result,'entered');
 assert.equal(result.state.room,'court');
 assert.equal(result.state.player.x,4);
 assert.throws(()=>D.validate({...s,secrets:{...s.secrets,dial:2}}));
});

test('discovery journal directs the player to the passage',()=>{
 let s=D.reset();for(const angle of [0,90,270])s=look(s,angle);
 assert.ok(A.journal(s).some(j=>j.done&&j.detail.includes('east wall passage')&&j.detail.includes('map')));
 assert.equal(D.current(s).doors.find(d=>d.id==='secret-gallery').name,'Hidden passage to Jade gallery');
});
