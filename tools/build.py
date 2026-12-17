from pathlib import Path
import json,base64
r=Path(__file__).resolve().parents[1]; data={}
for id in ['relic','companion','pillar','seal','treasure','explorer','keepsake']:
 data[id]={'meta':json.loads((r/'assets'/f'{id}-atlas.json').read_text()),'png':'data:image/png;base64,'+base64.b64encode((r/'assets'/f'{id}-atlas.png').read_bytes()).decode()}
script='<script>window.ATLASES='+json.dumps(data,separators=(',',':'))+';</script>\n'
for f in ['renderer.js','room.js','explore.js','dungeon.js','architecture.js','scene.js']:script+='<script>\n'+(r/'src'/f).read_text()+'\n</script>\n'
p=(r/'src/page.html').read_text();assert p.count('<!-- EMBEDDED_SCRIPTS -->')==1
(r/'index-p06.html').write_text(p.replace('<!-- EMBEDDED_SCRIPTS -->',script))
