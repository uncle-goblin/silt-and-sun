"""Independent static silhouette sampling and preview, not browser execution."""
from pathlib import Path
from PIL import Image,ImageDraw
import json,math,subprocess
import numpy as np
r=Path(__file__).resolve().parents[1]; ids=['relic','companion','pillar','seal','treasure'];meta={i:json.loads((r/'assets'/f'{i}-atlas.json').read_text()) for i in ids}; tiles={}
for i,m in meta.items():
 im=Image.open(r/'assets'/f'{i}-atlas.png');w,h=m['tileWidth'],m['tileHeight'];tiles[i]=[im.crop((z%m['columns']*w,z//m['columns']*h,z%m['columns']*w+w,z//m['columns']*h+h)) for z in range(m['layers'])]
alpha={i:np.stack([np.asarray(t)[:,:,3] for t in ts]) for i,ts in tiles.items()}
js="""const S=require('./src/room.js');const reg=Object.fromEntries(['relic','companion','pillar','seal','treasure'].map(id=>[id,{meta:require('./assets/'+id+'-atlas.json')}]));console.log(JSON.stringify([false,true].map(opened=>Array.from({length:360},(_,yaw)=>S.plan(yaw,{...S.reset(),opened},reg).map(p=>({...p,points:p.clue?S.cluePoints(p):[]}))))));"""
closed,opened=json.loads(subprocess.check_output(['node','-e',js],cwd=r));
def opaque(p,x,y):
 m=p['meta'];a=math.radians(p['angle']);c,s=math.cos(a),math.sin(a);scale=p['scale'];z=np.arange(m['layers']);u=(x-p['x'])/scale;v=(y-p['y']+z*m['rise']*scale/m['scale'])/(scale*m['foreshortening']);ix=np.floor(c*u+s*v+m['pivot'][0]).astype(int);iy=np.floor(-s*u+c*v+m['pivot'][1]).astype(int);good=(ix>=0)&(ix<m['tileWidth'])&(iy>=0)&(iy<m['tileHeight']);return bool(np.any(alpha[p['asset']][z[good],iy[good],ix[good]]>=128))
results={}
for id in ['amber','jade']:
 seen=[];blocked=[]
 for yaw,plan in enumerate(closed):
  i=next(i for i,p in enumerate(plan) if p['id']==id);p=plan[i];a=(p['angle']+180)%360-180
  if abs(a)>p['meta']['inspectHalfAngleDeg']:continue
  if any(opaque(q,pt['x'],pt['y']) for pt in p['points'] for q in plan[i+1:]):blocked.append(yaw)
  else:seen.append(yaw)
 assert seen,(id,'unreachable');results[id]=(seen,blocked);print(id,'clear:',len(seen),'angles; blocked:',len(blocked),'angles; example clear:',seen[len(seen)//2])
assert any(blocked for seen,blocked in results.values()),'no actual occlusion challenge'
clear=[]
for yaw,plan in enumerate(opened):
 i=next(i for i,p in enumerate(plan) if p['id']=='treasure');p=plan[i];y=p['y']-12*p['meta']['rise']*p['scale']/p['meta']['scale'];
 if not any(opaque(q,p['x'],y) for q in plan[i+1:]):clear.append(yaw)
assert clear;print('Treasure clear:',len(clear),'angles')
# Render four reduced static views with the same transform; no browser screenshot.
W,H=760,500
sheet=Image.new('RGB',(W*2,(H+26)*2),'#252925');d=ImageDraw.Draw(sheet)
for i,(title,yaw,plan) in enumerate([('Amber readable',results['amber'][0][len(results['amber'][0])//2],closed),('Jade readable',results['jade'][0][len(results['jade'][0])//2],closed),('Foreground obstruction',next(v[1][0] for v in results.values() if v[1]),closed),('Seal open',clear[len(clear)//2],opened)]):
 img=Image.new('RGBA',(W,H),'#333a32');dr=ImageDraw.Draw(img);a=math.radians(yaw);c,s=math.cos(a),math.sin(a)
 def project(x,y):return (380+x*c-y*s,318+.53*(x*s+y*c))
 for y in range(-192,192,48):
  for x in range(-192,192,48):dr.polygon([project(x,y),project(x+48,y),project(x+48,y+48),project(x,y+48)],fill=['#8d8065','#97896f','#9b8c71','#91836a','#a09175'][((x+192)//48*7+(y+192)//48*13)%5],outline='#736750')
 for p in plan[yaw]:
  m=p['meta'];a=math.radians(p['angle']);c,s=math.cos(a),math.sin(a);scale=p['scale'];f=m['foreshortening'];A=c/scale;B=s/(scale*f);D=-s/scale;E=c/(scale*f);x=p['x'];
  for z,t in enumerate(tiles[p['asset']]):
   y=p['y']-z*m['rise']*scale/m['scale'];layer=t.transform((W,H),Image.Transform.AFFINE,(A,B,m['pivot'][0]-A*x-B*y,D,E,m['pivot'][1]-D*x-E*y),Image.Resampling.BILINEAR);img.alpha_composite(layer)
 xx=i%2*W;yy=i//2*(H+26);d.text((xx+10,yy+6),f'{title} / {yaw} deg',fill='#f0ce94');sheet.paste(img.convert('RGB'),(xx,yy+26))
sheet.save(r/'assets/static-room-preview.png')
