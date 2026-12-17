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
(root/'index.html').write_bytes(s.encode())
