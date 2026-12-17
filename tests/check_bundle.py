from pathlib import Path
from PIL import Image
from html.parser import HTMLParser
import base64,json,re
r=Path(__file__).resolve().parents[1]; html=(r/'index.html').read_text(); data=json.loads(re.search(r'window.ATLASES=(\{.*?\});</script>',html).group(1));n=0
for id,a in data.items():
 p=r/'assets'/f'{id}-atlas.png';m=a['meta'];assert m==json.loads((r/'assets'/f'{id}-atlas.json').read_text());assert base64.b64decode(a['png'].split(',')[1])==p.read_bytes();img=Image.open(p);assert img.mode=='RGBA';w,h=m['tileWidth'],m['tileHeight'];assert img.size==(w*m['columns'],h*m['rows'])
 for z in range(m['layers']):
  x=z%m['columns']*w;y=z//m['columns']*h;b=img.crop((x,y,x+w,y+h)).getchannel('A').getbbox();assert b and min(b[:2])>0 and b[2]<w and b[3]<h,(id,z,b);n+=1
class Check(HTMLParser):
 def __init__(self):super().__init__();self.ids=set()
 def handle_starttag(self,tag,attrs):
  a=dict(attrs);assert not any(k in a for k in ['src','href','srcset','action']);
  if 'id' in a:assert a['id'] not in self.ids;self.ids.add(a['id'])
p=Check();p.feed(html);s=(r/'src/scene.js').read_text();assert set(re.findall(r"by\('([^']+)'\)",s))<=p.ids
assert {f'{id}-{i}' for id in ['amber','jade'] for i in range(3)}<=p.ids
assert {f'pick-{id}' for id in ['amber','jade','pillar','seal','treasure','keepsake']}<=p.ids
assert {f'move-{i}' for i in range(4)}<=p.ids
for f in ['renderer.js','room.js','explore.js','dungeon.js','architecture.js','scene.js']:
 s=(r/'src'/f).read_text();assert s in html;assert not re.search(r'\b(fetch|XMLHttpRequest|WebSocket|EventSource)\s*\(',s)
print(f'Bundle audit passed: {len(data)} atlases, {n} bounded nonempty RGBA tiles, embedded bytes/metadata, DOM IDs and offline markup.')
