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

test('portable save UI only commits a decoded replacement and never writes manual paste to disk',()=>{
  const script=text('sunstone_greybox.gd');
  const imported=script.slice(script.indexOf('func _import_portable'),script.indexOf('func _reset_marks'));
  const exported=script.slice(script.indexOf('func _export_portable'),script.indexOf('func _import_portable'));
  assert.match(imported,/_save\.decode\(_save_code\.text\)[\s\S]*?if not decoded\.ok:[\s\S]*?return[\s\S]*?_state = decoded\.state[\s\S]*?_view = decoded\.angle/);
  assert.match(exported,/_save\.encode\(_state, _view\)[\s\S]*?if not encoded\.ok:[\s\S]*?return[\s\S]*?_save_code\.text = str\(encoded\.data\)/);
  assert.doesNotMatch(script,/FileAccess\.open|store_string|user:\/\//);
  assert.match(text('tests/portable_save_runner.gd'),/MAIN_SCENE\.instantiate\(\)/);
});

test('solid prop tiles approach the selected object instead of walking into it',()=>{
  const script=text('sunstone_greybox.gd');
  assert.match(script,/_activate_tile\.bind\(tile\)/);
  assert.match(script,/cell\.disabled = id\.is_empty\(\) and not floor_clear/);
  const click=script.slice(script.indexOf('func _activate_tile'),script.indexOf('func _on_prop_selected'));
  assert.match(click,/_prop_tiles\.get\(tile[\s\S]*?_prop_picker\.select\(selected\)[\s\S]*?_approach_prop\(\)/);
  assert.doesNotMatch(click,/_inspect_prop\(/);
  assert.match(text('tests/target_focus_runner.gd'),/MAIN_SCENE\.instantiate\(\)/);
});

test('compass reads the view and picker changes only the view angle',()=>{
  const script=text('sunstone_greybox.gd');
  assert.match(script,/const Compass = preload\("res:\/\/view_compass\.gd"\)/);
  const sync=script.slice(script.indexOf('func _sync_view_controls'),script.indexOf('func _use_selected_door'));
  assert.match(sync,/_compass\.show_view\(_view\)/);
  assert.match(sync,/_view_picker\.select\(index if exact else Compass\.HEADINGS\.size\(\)\)/);
  assert.doesNotMatch(sync,/_view\s*=|_state\s*=/);
  const pick=script.slice(script.indexOf('func _on_view_selected'),script.indexOf('func _sync_view_controls'));
  assert.match(pick,/_view = float\(index\) \* ROTATION_STEP/);
  assert.doesNotMatch(pick,/_state\s*=/);
  assert.match(text('tests/view_compass_runner.gd'),/MAIN_SCENE\.instantiate\(\)/);
});

test('selected-object art uses tracked atlases and stays behind the rubbing gate',()=>{
  const script=text('sunstone_greybox.gd'), artwork=text('relic_art_preview.gd');
  const sync=script.slice(script.indexOf('func _sync_art'),script.indexOf('func _unhandled_key_input'));
  assert.match(sync,/revealed = bool\(_state\.rubbings\[selected_prop\]\)/);
  assert.match(sync,/_art_preview\.show_prop\(selected_prop, str\(_state\.room\), _view, revealed\)/);
  assert.doesNotMatch(sync,/_state\s*=|_puzzles\./);
  const map=artwork.slice(artwork.indexOf('const ATLAS'),artwork.indexOf('const BACK'));
  const names=[...map.matchAll(/"[^"]+": "([^"]+)"/g)].map(m=>m[1]);
  assert.equal(names.length,6);
  for(const name of names){
    const metadata=JSON.parse(text('../assets/'+name+'-atlas.json'));
    const png=fs.readFileSync(path.join(root,'../assets/'+name+'-atlas.png'));
    assert.equal(png.toString('hex',0,8),'89504e470d0a1a0a');
    assert.equal(png.readUInt32BE(16),metadata.tileWidth*metadata.columns);
    assert.equal(png.readUInt32BE(20),metadata.tileHeight*metadata.rows);
    assert.equal(metadata.order,'bottom-to-top,row-major');
    assert.ok(metadata.layers>0 && metadata.layers<=metadata.rows*metadata.columns);
  }
  assert.match(text('tests/relic_art_runner.gd'),/MAIN_SCENE\.instantiate\(\)/);
});

test('controller bindings cover a complete tomb path without engine default UI focus',()=>{
  const project=text('project.godot'), script=text('sunstone_greybox.gd');
  const actions={tomb_accept:0,tomb_door:1,tomb_target_next:2,tomb_door_next:3,tomb_journal:6,tomb_view_left:9,tomb_view_right:10,tomb_up:11,tomb_down:12,tomb_left:13,tomb_right:14};
  for(const [name,id] of Object.entries(actions)){
    const section=project.slice(project.indexOf(name+'={'));
    assert.ok(section.startsWith(name+'={'),name);
    assert.match(section.split('}')[0],new RegExp('button_index":'+id+'\\)'));
    assert.ok(script.includes('event.is_action_pressed("'+name+'")'),name);
  }
  const dispatch=script.slice(script.indexOf('func _input(event'),script.indexOf('func _unhandled_key_input'));
  assert.match(dispatch,/InputEventJoypadButton/);
  assert.match(dispatch,/set_input_as_handled\(\)/);
  assert.match(dispatch,/_pad_edit\(event as InputEventJoypadButton\)/);
  assert.doesNotMatch(dispatch,/_state\s*=/);
  const seal=script.slice(script.indexOf('func _pad_edit'),script.indexOf('func _input(event'));
  assert.match(seal,/_submit_seal\(\)/);
  assert.match(text('tests/controller_tomb_runner.gd'),/root\.push_input\(event\)[\s\S]*?root\.push_input\(released\)/);
});

test('checkpoint stages and validates before replacing a current slot',()=>{
  const slot=text('native_checkpoint.gd'), script=text('sunstone_greybox.gd');
  assert.match(slot,/user:\/\//);
  const stage=slot.indexOf('var staged: Dictionary = _read(PENDING)');
  const rotate=slot.indexOf('rename_absolute(primary_path, backup_path)');
  const checked=slot.indexOf('var backup: Dictionary = _read(BACKUP)',rotate);
  const install=slot.indexOf('rename_absolute(pending_path, primary_path)');
  assert.ok(stage>=0 && stage<rotate && rotate<checked && checked<install);
  assert.match(slot,/var fallback: Dictionary = _read\(BACKUP\)/);
  const confirm=script.slice(script.indexOf('func _confirm_checkpoint'),script.indexOf('func _reset_marks'));
  assert.match(confirm,/_checkpoint\.write_checkpoint\(_state, _view\)/);
  assert.match(confirm,/if resume\.ok:[\s\S]*?_install_loaded\(resume\)/);
  assert.equal((script.match(/_checkpoint\.write_checkpoint\(/g)||[]).length,1);
  assert.match(text('tests/native_checkpoint_runner.gd'),/OS\.get_cache_dir\(\)/);
});

test('720p safe frame pins action and status below the scrollable play area',()=>{
  const project=text('project.godot'), script=text('sunstone_greybox.gd');
  assert.match(project,/viewport_width=1280/);
  assert.match(project,/viewport_height=720/);
  assert.match(script,/const SAFE_X: int = 64/);
  assert.match(script,/const SAFE_Y: int = 36/);
  assert.match(script,/safe_frame\.add_child\(_play_scroll\)/);
  assert.match(script,/frame\.add_child\(strip\)/);
  assert.match(script,/_play_scroll\.visible = not _pad_journal/);
  assert.match(script,/_pinned_status\.text = [^\n]*_checkpoint_status\.text/);
  assert.match(text('tests/tv_layout_runner.gd'),/SAFE\.encloses\(strip\.get_global_rect\(\)\)/);
});

test('native completion preserves exploration and confirms replay without a checkpoint write',()=>{
  const script=text('sunstone_greybox.gd');
  const replay=script.slice(script.indexOf('func _request_replay'),script.indexOf('func _reset_marks'));
  assert.match(replay,/not _state\.collected[\s\S]*?_replay_pending = true/);
  assert.match(replay,/if _replay_pending and _state\.collected:\s*_reset\(\)/);
  assert.doesNotMatch(replay,/_checkpoint\.write_checkpoint|_state\s*=/);
  const input=script.slice(script.indexOf('func _input(event'),script.indexOf('func _unhandled_key_input'));
  assert.match(input,/if _replay_pending:[\s\S]*?_confirm_replay\(\)[\s\S]*?_cancel_replay\(\)[\s\S]*?return/);
  assert.match(input,/_pad_journal[\s\S]*?tomb_view_left[\s\S]*?_request_replay\(\)/);
  assert.match(script,/Sunstone recovered · Menu: results and replay/);
  const harness=text('tests/controller_tomb_runner.gd');
  assert.match(harness,/canceling replay keeps the completed expedition/);
  assert.match(harness,/confirmed replay starts a fresh expedition/);
});

test('standalone Godot atlases are opt-in and preserve the source fallback',()=>{
  const preview=text('relic_art_preview.gd');
  const readme=text('README.md');
  assert.match(text('sunstone_greybox.gd'),/_art_preview\.configure_asset_root\(\)/);
  assert.match(preview,/const PACKAGED_ROOT: String = "res:\/\/tomb_assets"/);
  assert.match(preview,/get_setting\(PACKAGED_SETTING, false\) == true/);
  assert.match(preview,/source_root\.path_join\("assets"\)/);
  assert.match(preview,/JSON\.parse_string\(FileAccess\.get_file_as_string\(meta_path\)\)/);
  assert.match(preview,/if _root == PACKAGED_ROOT:[\s\S]*?ResourceLoader\.load\(png_path, "Texture2D"\)[\s\S]*?Vector2i\(texture\.get_size\(\)\) != expected_size[\s\S]*?\belse:[\s\S]*?image\.load\(png_path\)/);
  assert.match(readme,/packaged_atlases=true/);
  assert.match(readme,/\x60\*\.json\x60 to the \*\*non-resource export include filter/);
  assert.match(readme,/for atlas in companion keepsake pillar relic seal treasure; do/);
  assert.match(text('tests/relic_art_runner.gd'),/for prop: String in ArtPreview\.ATLAS/);
});
