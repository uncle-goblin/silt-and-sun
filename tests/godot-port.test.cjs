const assert = require('node:assert/strict');
const test = require('node:test');
const vm = require('node:vm');
const fs = require('node:fs');
const fixture = require('../fixtures/godot-port-v1.json');
const golden = require('../fixtures/godot-saves-v1.json');
const html = fs.readFileSync(require.resolve('../index.html'), 'utf8');
const sandbox = vm.createContext({});
for (const [,code] of html.matchAll(/<script>([\s\S]*?)<\/script>/g)) {
  if (code.includes('root.Silt')) vm.runInContext(code, sandbox);
  if (sandbox.SiltArchitecture) break;
}
const D = sandbox.SiltDungeon, A = sandbox.SiltArchitecture;
const assets = ['relic','companion','pillar','seal','treasure','explorer','keepsake'];
const registry = Object.fromEntries(assets.map(id=>[id,{meta:require(`../assets/${id}-atlas.json`)}]));
const point = ([x,y]) => ({x,y});
const plain = v => JSON.parse(JSON.stringify(v));
function snapshot(s) {
  const {roomsVisited,treasuresRecovered,mainComplete,collectionComplete} = A.expeditionProgress(s);
  return {room:s.room,position:[s.player.x,s.player.y],opened:s.opened,amber:s.rubbings.amber,
    jade:s.rubbings.jade,dial:s.secrets.dial??0,roomsVisited,treasuresRecovered,mainComplete,collectionComplete};
}
assert.equal(fixture.fixtureVersion,1);
for (const {id,steps} of fixture.scenarios) test(id,()=>{
  let state = D.reset();
  for (const [i,s] of steps.entries()) {
    const label = id + ' step ' + (i+1) + ': ' + s.op;
    const old=state, original=plain(state);
    switch(s.op) {
      case 'route': assert.equal(D.route(state,point(s.at))!==null,s.reachable,label); break;
      case 'walk': {
        const target=point(s.at), route=D.route(state,target);
        assert.notEqual(route,null,label);
        for(const p of route) {
          const next=D.step(state,p);
          assert.notEqual(next,state,label);
          state=next;
        }
        assert.deepEqual(plain(state.player),target,label);
        break;
      }
      case 'step': state=D.step(state,point(s.at)); break;
      case 'enter': {
        const out=D.enter(state,s.door);
        assert.equal(out.result,s.result,label);
        if(out.result!=='entered')assert.equal(out.state,state,label);
        state=out.state;
        break;
      }
      case 'inspect': {
        const out=D.inspect(state,s.prop,s.angle,D.plan(s.angle,state,registry),()=>false);
        assert.equal(out.result,s.result,label);
        if(['unavailable','too-far','wrong-side'].includes(out.result))assert.equal(out.state,state,label);
        state=out.state;
        break;
      }
      case 'submit': state=D.submit(state,{amber:s.amber,jade:s.jade}); break;
      case 'roundtrip': {
        const data=D.encode(state,s.angle), restored=D.decode(data);
        assert.equal(JSON.parse(data).version,fixture.saveVersion,label);
        assert.equal(restored.angle,s.expectedAngle,label);
        const capture=golden.captures.find(c=>c.id===id+'-'+(state.secrets.dial??0));
        assert.ok(capture,label+' has a browser golden file');
        assert.deepEqual(JSON.parse(data),capture.payload,label+' matches the golden payload');
        assert.deepEqual(plain(restored.state),plain(state),label);
        state=restored.state;
        break;
      }
      default: assert.fail('Unknown fixture command: '+s.op);
    }
    assert.deepEqual(plain(old),original,label+' did not mutate previous state');
    if(s.changed!==undefined)assert.equal(state!==old,s.changed,label);
    for(const [key,want] of Object.entries(s.expect??{}))
      assert.deepEqual(snapshot(state)[key],want,label+' '+key);
  }
});

test('fresh golden v1 can be imported and malformed save states reject in browser',()=>{
  const fresh=golden.captures.find(c=>c.id==='fresh-v1').payload;
  assert.deepEqual(JSON.parse(D.encode(D.reset(),125)),fresh);
  assert.deepEqual(plain(D.decode(JSON.stringify(fresh)).state),plain(D.reset()));
  for(const bad of [
    data=>{data.version=2;}, data=>{data.state.collected=true;},
    data=>{data.state.visits.court.push('-0,4');}, data=>{data.state.visits.court.push('0,4');},
    data=>{data.state.visits.gallery.push('-4,0');}, data=>{data.state.secrets.dial=4;}
  ]) {
    const copy=plain(fresh);
    bad(copy);
    assert.throws(()=>D.decode(JSON.stringify(copy)));
  }
  assert.throws(()=>D.decode('{broken'));
  assert.throws(()=>D.decode('x'.repeat(20001)));
});
