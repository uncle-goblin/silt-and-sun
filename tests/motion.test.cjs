const test=require('node:test'),assert=require('node:assert/strict');
const {explorerMotion,animateSlice}=require('../src/motion.js');
const E=require('../src/dungeon.js');
test('visual midpoint preserves a legal save and settles at target',()=>{
 const m=explorerMotion(),a=E.reset(),b=E.step(a,{x:0,y:3});
 m.begin(a,b,10);
 const pose=m.pose(b,10+m.duration/2);
 assert.deepEqual(pose.player,{x:0,y:3.5});
 assert.deepEqual(E.decode(E.encode(b,90)).state.player,{x:0,y:3});
 assert.equal(m.pose(b,10+m.duration).player,b.player);
 assert.equal(m.active(),false);
});
test('cancel, restore, room changes and reduced motion discard strides',()=>{
 const m=explorerMotion(),a=E.reset(),b=E.step(a,{x:0,y:3});
 for(const state of [a,{...b,room:'gallery'},E.decode(E.encode(b,0)).state]){
   m.begin(a,b,0);
   assert.equal(m.pose(state,50).walking,false);
 }
 m.begin(a,b,0);
 assert.equal(m.pose(b,50,true).lift,0);
 m.begin(a,b,0);m.finish();
 assert.equal(m.pose(b,10).player,b.player);
 assert.throws(()=>m.begin(a,a,0));
});
test('slice motion anchors feet and leaves other props untouched',()=>{
 const pose={swing:1,lift:2},p={id:'player',x:4,y:6},prop={p:{id:'seal'},z:30};
 assert.deepEqual(animateSlice({p,z:0},pose).p,p);
 assert.equal(animateSlice(prop,pose),prop);
 assert.equal(animateSlice({p,z:30},pose).p.y,4);
 assert.equal(p.y,6);
});
