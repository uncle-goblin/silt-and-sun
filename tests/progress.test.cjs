const assert = require('node:assert/strict');
const test = require('node:test');
const vm = require('node:vm');
const fs = require('node:fs');
const html = fs.readFileSync(require.resolve('../index.html'), 'utf8');
const sandbox = vm.createContext({});
for (const [,code] of html.matchAll(/<script>([\s\S]*?)<\/script>/g)) {
  if (code.includes('root.Silt')) vm.runInContext(code, sandbox);
  if (sandbox.SiltArchitecture) break;
}
const D = sandbox.SiltDungeon, report = sandbox.SiltArchitecture.expeditionProgress;
const set = (s, values) => ({...s,...values});
test('summary marks the start and reveals no exact secret location', () => {
  const p = report(D.reset());
  assert.equal(p.roomsVisited, 1);
  assert.equal(p.totals.rooms, 3);
  assert.equal(p.treasuresRecovered, 0);
  assert.equal(p.totals.treasures, 4);
  assert.equal(p.mainComplete, false);
  assert.equal(p.collectionComplete, false);
  assert.equal(p.objective, 'Record the two rubbings.');
});
test('rubbing order and vault location update the next objective', () => {
  const s = D.reset();
  assert.equal(report(set(s,{rubbings:{amber:false,jade:true}})).objective,'Record the Amber rubbing.');
  assert.equal(report(set(s,{rubbings:{amber:true,jade:false}})).objective,'Record the Jade rubbing.');
  assert.match(report(set(s,{rubbings:{amber:true,jade:true}})).objective,/linked seal/);
  assert.equal(report(set(s,{opened:true})).objective,'Enter the Sunstone vault.');
  assert.equal(report(set(s,{opened:true,room:'vault'})).objective,'Find and inspect the Sunstone.');
});
test('all optional rewards alone do not finish the main objective', () => {
  const s = set(D.reset(), {opened:true,secrets:{dial:3,gallery:true,vault:true}});
  assert.equal(report(s).treasuresRecovered, 3);
  assert.equal(report(s).mainComplete, false);
  assert.equal(report(s).collectionComplete, false);
});
test('the ending does not require optional treasures; full collection is independent of camera', () => {
  const s = set(D.reset(), {opened:true,collected:true});
  const main = report(s);
  assert.equal(main.mainComplete,true);
  assert.equal(main.collectionComplete,false);
  assert.match(main.objective,/remaining optional treasures/);
  const finished = set(s,{secrets:{dial:3,gallery:true,vault:true},facing:90});
  const all = report(finished);
  assert.equal(all.collectionComplete,true);
  assert.equal(all.treasuresRecovered,4);
  assert.equal(all.objective,'All expedition treasures recovered.');
  assert.equal(report(set(finished,{facing:180})).objective,all.objective);
});
test('both status fields are wired at the offline player entry point', () => {
  assert.match(html, /id="expedition-title"/);
  assert.match(html, /id="expedition-summary" role="status"/);
  assert.match(html, /A\.expeditionProgress\(state\)/);
});
