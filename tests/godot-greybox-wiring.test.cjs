const test=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const path=require('node:path');
const root=path.resolve(__dirname,'../godot_port');
function text(rel){return fs.readFileSync(path.join(root,rel),'utf8');}
test('Godot main scene resolves its script and all entry resources',()=>{
  const scene=text('project.godot').match(/run\/main_scene="res:\/\/(.*?)"/)?.[1];
  assert.ok(scene);
  const source=text(scene).match(/type="Script" path="res:\/\/(.*?)"/)?.[1];
  assert.ok(source);
  assert.match(text(scene),/script = ExtResource\("1"\)/);
  const script=text(source);
  for(const [,rel] of script.matchAll(/res:\/\/([^"]+)"/g)) assert.ok(fs.existsSync(path.join(root,rel)),rel);
});
test('greybox wires the native navigation and puzzle domain, not separate progression',()=>{
  const script=text('sunstone_greybox.gd');
  for(const command of ['_navigation.route','_navigation.step','_navigation.enter','_puzzles.inspect','_puzzles.submit','_puzzles.progress'])
    assert.ok(script.includes(command),command);
  assert.doesNotMatch(script,/_state\.(?:collected|opened)\s*=/);
  assert.match(script,/Expedition complete: you recovered the Sunstone/);
});
