const assert = require('node:assert/strict');
const test = require('node:test');
const vm = require('node:vm');
const fs = require('node:fs');
const manifest = require('../godot_port/dungeon_geometry.json');
const html = fs.readFileSync(require.resolve('../index.html'), 'utf8');
const sandbox = vm.createContext({});
for (const [,code] of html.matchAll(/<script>([\s\S]*?)<\/script>/g)) {
  if (code.includes('root.Silt')) vm.runInContext(code, sandbox);
  if (sandbox.SiltDungeon) break;
}
const D=sandbox.SiltDungeon, json=v=>JSON.parse(JSON.stringify(v));
const door=d=>[d.id,d.x,d.y,d.to,d.arrival.x,d.arrival.y,d.locked];
function walk(s,x,y) {
  const route=D.route(s,{x,y}); assert.notEqual(route,null);
  return route.reduce((state,tile)=>D.step(state,tile),s);
}
test('Godot geometry manifest matches the browser room, collision and door data',()=>{
  const rooms=Object.fromEntries(Object.entries(D.rooms).map(([id,r])=>[
    id,{props:r.props.map(p=>[p.id,p.x/D.STEP,p.y/D.STEP,p.radius]),doors:r.doors.map(door),
      shortcuts:D.current({...D.reset(),room:id,secrets:{dial:3}}).doors.slice(r.doors.length).map(door)}
  ]));
  assert.deepEqual(manifest,{schema:1,step:D.STEP,limit:D.LIMIT,reach:D.REACH,padding:10,rooms:json(rooms)});
});
test('browser reference satisfies navigation-runner expectations',()=>{
  const start=D.reset(), original=json(start);
  assert.equal(D.route(start,{x:5,y:0}),null);
  assert.equal(D.route(start,{x:0,y:2}),null);
  assert.equal(D.step(start,{x:0,y:2}),start);
  assert.deepEqual(json(D.route(start,start.player)),[]);
  assert.deepEqual(json(D.route(start,{x:1,y:3})),[{x:0,y:3},{x:1,y:3}]);
  assert.deepEqual(json(D.relative(start,0,90).player),{x:-1,y:4});
  assert.equal(sandbox.SiltRelic.norm(-1),359);
  assert.equal(D.enter(start,'to-gallery').result,'door-distance');
  assert.equal(D.enter(start,'secret-gallery').result,'unknown-door');
  assert.equal(D.near(start,'amber'),false);
  assert.equal(D.near(walk(start,-4,0),'amber'),true);
  assert.deepEqual(json(start),original);
  const gallery=D.enter(walk(start,0,-4),'to-gallery');
  assert.equal(gallery.result,'entered');
  assert.deepEqual(json(gallery.state.player),{x:0,y:4});
  assert.deepEqual(json(gallery.state.visits.gallery),['0,4']);
  assert.equal(D.enter(gallery.state,'to-vault').result,'locked-door');
  const keepsake=walk(gallery.state,-3,4), prop=D.current(keepsake).props.find(p=>p.id==='keepsake');
  assert.equal(D.visible(prop,keepsake,0),false);
  assert.equal(D.visible(prop,keepsake,-90)&&D.near(keepsake,'keepsake'),true);
  const secret=D.enter(walk({...start,secrets:{...start.secrets,dial:3}},4,0),'secret-gallery');
  assert.equal(secret.result,'entered');
  assert.deepEqual(json(secret.state.player),{x:-4,y:0});
  const back=D.enter(secret.state,'secret-court');
  assert.equal(back.result,'entered');
  assert.deepEqual(json(back.state.player),{x:4,y:0});
});
