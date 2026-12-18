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
test('seam, order, proximity and optional reward', () => {
  const s = D.reset();
  assert.equal(look(s,90),s);
  assert.equal(look(s,350),s);
  const far = {...s,player:{x:4,y:4}};
  assert.equal(look(far,0),far);
  const first = look(s,359);
  assert.equal(first.secrets.dial,1);
  assert.equal(look(first,0),first);
  assert.equal(look(first,270),first);
  const second = look(first,99);
  const done = look(second,270);
  assert.equal(done.secrets.dial,3);
  assert.equal(look(done,270),done);
  assert.equal(done.opened,false);
  assert.equal(done.collected,false);
  assert.ok(A.journal(done).some(j=>j.done && j.detail.includes('Scarab')));
  assert.equal(look({...s,room:'vault',player:{x:2,y:3}},0).secrets.dial,undefined);
});
test('legacy v1, partial progress, completion and invalid marks', () => {
  let s = D.reset();
  const old = JSON.stringify({version:1,state:s,angle:125});
  assert.equal(D.encode(D.decode(old).state,125),old);
  for (const angle of [0,90,270]) {
    s = look(s,angle);
    const raw = D.encode(s,angle);
    assert.equal(D.encode(D.decode(raw).state,angle),raw);
  }
  for (const dial of [-1,4,1.5,null,'1',true])
    assert.throws(()=>D.validate({...s,secrets:{...s.secrets,dial}}));
});
