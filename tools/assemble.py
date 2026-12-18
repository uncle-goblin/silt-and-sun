from pathlib import Path
import sys, subprocess, hashlib
root=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(root/'upgrade'))
from apply_p07 import upgrade
subprocess.run([sys.executable,str(root/'tools/build.py')],check=True)
p06=(root/'index-p06.html').read_text(encoding='utf8')
s,changes=upgrade(p06)
assert len(changes)==23
(root/'index-p07.html').write_bytes(s.encode())
def edit(old,new):
    global s
    assert s.count(old)==1, old
    s=s.replace(old,new)
edit('Prototype 07 · Expedition refinement','Expedition 08 · Field records')
edit('<h2>Expedition save</h2>','''<h2>Expedition saves</h2>
<label>Record <select id="slot"><option value="1">Slot 1 · Original</option>
<option value="2">Slot 2</option><option value="3">Slot 3</option>
<option value="auto">Autosave</option></select></label>
<label><input type="checkbox" id="autosave" autocomplete="off" disabled> Autosave progress this session</label>
<span role="status" id="auto-note"></span>''')
start=s.index("by('save').onclick=")
end=s.index("by('export').onclick=",start)
edit(s[start:end], ''.join((root/'src'/f).read_text(encoding='utf8')+'\n' for f in ['slots.js','save-controls.js']))
edit('function sync(){','function sync(){observeProgress();')
edit('ready=true;',"""ready=true;by('autosave').checked=false;by('autosave').disabled=false;""")
edit('Your manually saved copy is retained.', 'Manual saves remain. Active autosave will record the reset.')
edit('Expedition 08 · Field records','Expedition 09 · On foot')
for name in ['move','walk','frame']:
    line=next(line for line in s.splitlines() if line.startswith('function '+name+'('))
    edit(line,'')
edit('function stop(){path=[];dirty=true;}','\n'.join((root/'src'/f).read_text(encoding='utf8') for f in ['motion.js','walking.js']))
edit('move(moves[k]);walkAt=performance.now()+145;', 'move(moves[k]);')
edit('drawList=E.plan(angle,state,registry);layers=layered?A.layerPlan(drawList):[];',"""
 const pose=motion.pose(state,performance.now(),reduced.matches);
 if(!pose.walking&&renderQuality==='economy')pose.lift=0;
 drawList=E.plan(angle,{...state,player:pose.player},registry);
 layers=layered?A.layerPlan(drawList).map(l=>animateSlice(l,pose)):[];
 """)
edit("function inspect(){if(!ready||!selected)return;", "function inspect(){if(!ready||!selected)return;settle();")
edit('function submit(){const choices=', 'function submit(){settle();const choices=')
edit('const result=E.enter(state,d.id);','settle();const result=E.enter(state,d.id);')
edit("stop();choose(hit.id);inspect();","settle();choose(hit.id);inspect();")
edit("by('stop').onclick=stop;", "by('stop').onclick=()=>{keys.clear();stop();};")
edit("by('order').textContent=path.length?", "by('order').textContent=pose.walking&&!path.length?'Stepping':path.length?")
# Evaluate sight lines from a stationary pose regardless of idle phase.
edit('A.inspect(state,selected,angle,drawList,layers,alpha)','A.inspect(state,selected,angle,drawList,A.layerPlan(drawList),alpha)')
# Expedition 10 keeps the P06 and P07 outputs unchanged.
edit("Expedition 09 · On foot","Expedition 10 · The turning scarab")
edit("const props=Object.fromEntries(E.layout",(root/'src/dial.js').read_text(encoding='utf8')+"const props=Object.fromEntries(E.layout")
edit("if(ids.includes(id))return S.inspect","if(s.room===dial.room&&id===dial.prop)return readDial(s,yaw);if(ids.includes(id))return S.inspect")
edit("return {STEP,LIMIT,REACH,SAVE_KEY,rooms","return {dialEntry,STEP,LIMIT,REACH,SAVE_KEY,rooms")
edit("return {room:s.room,player:{x:s.player.x","const marks=has(s.secrets,'dial')?s.secrets.dial:0;\n if(!Number.isInteger(marks)||marks<0||marks>dial.marks.length||(marks&&!witnessed(dial.room,dial.prop)))fail();\n return {room:s.room,player:{x:s.player.x")
edit("vault:s.secrets.vault},visits","vault:s.secrets.vault,...(marks?{dial:marks}:{})},visits")
edit("function journal(s){return [","function journal(s){return [D.dialEntry(s),")
edit("message(({readable:","if(result.result==='dial'){message(E.dialEntry(state).detail);return;}message(({readable:")
edit(" by('degrees').textContent="," if(state.room==='court'&&selected==='pillar'){\n   const p=drawList.find(item=>item.id==='pillar');\n   if(p){\n     ctx.save();ctx.translate(p.x,p.y);ctx.scale(1,.5);\n     for(let i=0;i<3;i++){\n       ctx.beginPath();ctx.arc(0,0,50,Math.PI*(1.2+i*.22),Math.PI*(1.36+i*.22));\n       ctx.lineWidth=5;ctx.strokeStyle=i<(state.secrets.dial||0)?'#ffdf89':'#493728';ctx.stroke();\n     }\n     ctx.restore();\n   }\n }\n by('degrees').textContent=")
# Expedition 11: reveal a reciprocal shortcut using existing door systems.
for old,new in [["Expedition 10 · The turning scarab","Expedition 11 · Hidden passage"],["function current(s){return rooms[s.room];}","const shortcuts=Object.freeze({court:door('secret-gallery','Hidden passage to Jade gallery',4,0,'gallery',{x:-4,y:0}),gallery:door('secret-court','Hidden passage to Amber court',-4,0,'court',{x:4,y:0})});\nfunction current(s){const room=rooms[s.room],shortcut=shortcuts[s.room];return shortcut&&s.secrets.dial===3?{...room,doors:[...room.doors,shortcut]}:room;}"],["if(visits.gallery.length&&(!visits.court.includes('0,-4')||!visits.gallery.includes('0,4')))fail();","if(visits.gallery.length&&!((visits.court.includes('0,-4')&&visits.gallery.includes('0,4'))||(s.secrets.dial===3&&visits.court.includes('4,0')&&visits.gallery.includes('-4,0'))))fail();"],["if(doorRoom!==state.room){doorRoom=state.room;","const doorKey=state.room+':'+room.doors.map(d=>d.id).join(',');if(doorRoom!==doorKey){doorRoom=doorKey;"],["Scarab brooch recovered","Scarab brooch recovered · hidden east passage revealed"]]:
    edit(old,new)
# Expedition 12: explicit discovery and accessible doorway names.
for old,new in [["Expedition 11 · Hidden passage","Expedition 12 · Passage discovery"],["Scarab brooch recovered · hidden east passage revealed","Scarab brooch recovered · east wall passage revealed. Follow the doorway marker on the map."],["t.door?', doorway':''","t.door?', '+(E.current(state).doors.find(d=>d.x===t.x&&d.y===t.y)?.name||'doorway'):''"]]:
    edit(old,new)
# Expedition 13: derive treasure inventory from existing save flags.
for old,new in [["Expedition 12 · Passage discovery","Expedition 13 · Treasure inventory"],["function journal(s){return [D.dialEntry(s),{name:'Amber rubbing',done:s.rubbings.amber,detail:s.rubbings.amber?S.answers.amber.join(' / '):'Unrecorded'},{name:'Jade rubbing',done:s.rubbings.jade,detail:s.rubbings.jade?S.answers.jade.join(' / '):'Unrecorded'},{name:'Linked seal',done:s.opened,detail:s.opened?'Open':'Locked'},{name:'Sunstone',done:s.collected,detail:s.collected?'Recovered':'Not recovered'},{name:'Optional keepsakes',done:s.secrets.gallery&&s.secrets.vault,detail:`${Number(s.secrets.gallery)+Number(s.secrets.vault)} / 2 recovered`}];}","function inventory(s){return [{name:'Sunstone',category:'Main treasure',done:s.collected},{name:'Scarab brooch',category:'Optional treasure',done:s.secrets.dial===3},{name:'Gallery keepsake',category:'Optional treasure',done:s.secrets.gallery},{name:'Vault keepsake',category:'Optional treasure',done:s.secrets.vault}];}\nfunction journal(s){const items=inventory(s),count=items.filter(i=>i.done).length;return [{name:'Amber rubbing',done:s.rubbings.amber,detail:s.rubbings.amber?S.answers.amber.join(' / '):'Unrecorded'},{name:'Jade rubbing',done:s.rubbings.jade,detail:s.rubbings.jade?S.answers.jade.join(' / '):'Unrecorded'},{name:'Linked seal',done:s.opened,detail:s.opened?'Open':'Locked'},D.dialEntry(s),{name:'Treasure inventory',done:count===items.length,detail:count+' / '+items.length+' recovered'},...items.map(i=>({...i,detail:i.category+' · '+(i.done?'Recovered':'Not recovered')})),{name:'Optional keepsakes',done:s.secrets.gallery&&s.secrets.vault,detail:`${Number(s.secrets.gallery)+Number(s.secrets.vault)} / 2 recovered`}];}"],["Sunstone collected! Explore for the optional keepsakes.","Sunstone collected! Check the journal for remaining treasures."]]:
    edit(old,new)
# Expedition 14: summarize completion without changing the save schema.
edit("function inventory(s)", (root/'src/progress.js').read_text(encoding='utf8')+"function inventory(s)")
edit("Expedition 13 · Treasure inventory", "Expedition 14 · Expedition summary")
edit("<h2>Puzzle journal</h2><ul id=\"journal\"", "<h2>Puzzle journal</h2><h3 id=\"expedition-title\">Expedition in progress</h3><p id=\"expedition-summary\" role=\"status\"></p><ul id=\"journal\"")
edit("inspect,journal,map,tiles};});", "inspect,journal,map,tiles,expeditionProgress};});")
edit("const journal=by('journal');journal.replaceChildren();", "const p=A.expeditionProgress(state),title=by('expedition-title'),summary=by('expedition-summary');const heading=p.mainComplete?'Expedition complete':'Expedition in progress',details=p.roomsVisited+' / '+p.totals.rooms+' chambers visited · '+p.treasuresRecovered+' / '+p.totals.treasures+' treasures recovered. '+p.objective;if(title.textContent!==heading)title.textContent=heading;if(summary.textContent!==details)summary.textContent=details;const journal=by('journal');journal.replaceChildren();")
(root/'index.html').write_bytes(s.encode())
