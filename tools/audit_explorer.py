"""Independent static silhouette sampling and preview, not browser execution."""
from pathlib import Path
from PIL import Image,ImageDraw
import json,math,subprocess
import numpy as np
r=Path(__file__).resolve().parents[1]; ids=['relic','companion','pillar','seal','treasure','explorer','keepsake'];meta={i:json.loads((r/'assets'/f'{i}-atlas.json').read_text()) for i in ids}; tiles={}
for i,m in meta.items():
 im=Image.open(r/'assets'/f'{i}-atlas.png');w,h=m['tileWidth'],m['tileHeight'];tiles[i]=[im.crop((z%m['columns']*w,z//m['columns']*h,z%m['columns']*w+w,z//m['columns']*h+h)) for z in range(m['layers'])]
alpha={i:np.stack([np.asarray(t)[:,:,3] for t in ts]) for i,ts in tiles.items()}
js="""const S=require('./src/room.js'),E=require('./src/explore.js');const reg=Object.fromEntries(['relic','companion','pillar','seal','treasure','explorer','keepsake'].map(id=>[id,{meta:require('./assets/'+id+'-atlas.json')}]));let s=E.reset();function go(x,y){for(const p of E.route(s,{x,y}))s=E.step(s,p);}const cases=[];function add(id){cases.push({id,player:s.player,plans:Array.from({length:360},(_,yaw)=>E.plan(yaw,s,reg).map(p=>({...p,points:p.clue?S.cluePoints(p):[]})))});}add('start');go(-4,0);add('amber');s={...s,rubbings:{amber:true,jade:false}};go(4,0);add('jade');s={...s,rubbings:{amber:true,jade:true}};go(2,-3);s=E.submit(s,S.answers);go(1,-3);add('treasure');s={...s,collected:true};go(-3,4);add('keepsake');console.log(JSON.stringify(cases));"""
cases=json.loads(subprocess.check_output(['node','-e',js],cwd=r))
def opaque(p,x,y):
 m=p['meta'];a=math.radians(p['angle']);c,s=math.cos(a),math.sin(a);scale=p['scale'];z=np.arange(m['layers']);u=(x-p['x'])/scale;v=(y-p['y']+z*m['rise']*scale/m['scale'])/(scale*m['foreshortening']);ix=np.floor(c*u+s*v+m['pivot'][0]).astype(int);iy=np.floor(-s*u+c*v+m['pivot'][1]).astype(int);good=(ix>=0)&(ix<m['tileWidth'])&(iy>=0)&(iy<m['tileHeight']);return bool(np.any(alpha[p['asset']][z[good],iy[good],ix[good]]>=128))

views=[]
for case in cases:
 id=case['id'];clear=[]
 if id=='start': views.append(('Start',125,case['plans'][125]));continue
 for yaw,plan in enumerate(case['plans']):
  i=next((i for i,p in enumerate(plan) if p['id']==id),None)
  if i is None:continue
  p=plan[i];m=p['meta'];angle=(p['angle']-m['clueAngleDeg']+180)%360-180
  if p.get('clue') and abs(angle)>m['inspectHalfAngleDeg']:continue
  pts=p['points'] or [{'x':p['x'],'y':p['y']-(m['layers']-1)*m['rise']*p['scale']/m['scale']*.5}]
  if not any(opaque(q,pt['x'],pt['y']) for q in plan[i+1:] for pt in pts):clear.append(yaw)
 assert clear,(id,'no clear angle');a=clear[len(clear)//2];print(id,'reachable from',case['player'],'with',len(clear),'clear integer angles; example',a);views.append((id,a,case['plans'][a]))
W,H=760,500
sheet=Image.new('RGB',(W*2,(H+26)*2),'#252925');d=ImageDraw.Draw(sheet)
for i,(title,yaw,plan) in enumerate([views[0],views[1],views[2],views[4]]):
 img=Image.new('RGBA',(W,H),'#333a32');dr=ImageDraw.Draw(img);a=math.radians(yaw);c,s=math.cos(a),math.sin(a)
 def project(x,y):return (380+x*c-y*s,318+.53*(x*s+y*c))
 for y in range(-216,216,48):
  for x in range(-216,216,48):dr.polygon([project(x,y),project(x+48,y),project(x+48,y+48),project(x,y+48)],fill=['#8d8065','#97896f','#9b8c71','#91836a','#a09175'][((x+216)//48*7+(y+216)//48*13)%5],outline='#736750')
 for p in plan:
  m=p['meta'];a=math.radians(p['angle']);c,s=math.cos(a),math.sin(a);scale=p['scale'];f=m['foreshortening'];A=c/scale;B=s/(scale*f);D=-s/scale;E=c/(scale*f);x=p['x']
  for z,t in enumerate(tiles[p['asset']]):
   y=p['y']-z*m['rise']*scale/m['scale'];layer=t.transform((W,H),Image.Transform.AFFINE,(A,B,m['pivot'][0]-A*x-B*y,D,E,m['pivot'][1]-D*x-E*y),Image.Resampling.BILINEAR);img.alpha_composite(layer)
 xx=i%2*W;yy=i//2*(H+26);d.text((xx+10,yy+6),f'{title} / {yaw} deg',fill='#f0ce94');sheet.paste(img.convert('RGB'),(xx,yy+26))
sheet.save(r/'assets/static-explorer-preview.png')
