const test=require('node:test'), assert=require('node:assert/strict');
const E=require('../src/dungeon.js'), slots=require('../src/slots.js');
test('legacy key, independent copies and conflict protection',()=>{
 const data=new Map(), bank=slots(E,{getItem:k=>data.get(k)??null,setItem:(k,v)=>data.set(k,v)});
 data.set(E.SAVE_KEY,E.encode(E.reset(),42));
 assert.equal(E.decode(bank.read('1')).angle,42);
 for(const id of ['2','3','auto']){
   assert.equal(bank.read(id),null);
   bank.write(id,E.reset(),90,null);
   assert.throws(()=>bank.write(id,E.reset(),0,null));
   assert.equal(E.decode(bank.read(id)).angle,90);
 }
 assert.equal(data.size,4);
 assert.throws(()=>bank.read('4'));
 data.set(E.SAVE_KEY,'broken');
 assert.throws(()=>bank.read('1'));
 assert.equal(data.get(E.SAVE_KEY),'broken');
});
