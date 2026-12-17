from pathlib import Path
import json
import numpy as np
from PIL import Image
root=Path(__file__).resolve().parents[1]/'assets'
S=128; Y,X=np.mgrid[:S,:S].astype(float); X-=64;Y-=64
for name,n,cols in [('pillar',64,8),('seal',64,8),('treasure',24,6)]:
 rows=(n+cols-1)//cols; atlas=Image.new('RGBA',(cols*S,rows*S));rng=np.random.default_rng(502);noise=rng.normal(0,2.4,(S,S))
 for z in range(n):
  if name=='pillar':
   rad=28 if z<5 or z>=59 else 22+1.2*np.cos(z*.15); ang=np.arctan2(Y,X); d=np.hypot(X,Y)/(1+.045*np.cos(8*ang))-rad; base=np.array([144,135,113]);shade=-11*np.cos(ang)+7*np.cos(8*ang)+5*np.sin(z*.27)
  elif name=='seal':
   # Rounded rectangular sandstone slab. No opening represented until seal state changes.
   rx=49 if z<5 or z>=59 else 46;ry=14 if z<5 or z>=59 else 11;d=np.hypot(np.maximum(np.abs(X)-rx+5,0),np.maximum(np.abs(Y)-ry+5,0))-5;base=np.array([158,124,82]);shade=8*np.cos(X*.2)+np.zeros_like(Y)
   if z in (5,6,57,58): shade-=22
   if 16<z<48: shade-=26*((np.abs(np.abs(X)-25)<1.2)|(np.abs(X)<1.0))*(Y>0)
  else:
   rad=6+21*np.sin(np.pi*(z+2)/(n+3));ang=np.arctan2(Y,X);d=np.hypot(X,Y)/(1+.12*np.cos(6*ang))-rad;base=np.array([226,172,64]);shade=23*np.cos(6*ang)-16*np.cos(ang)+6*np.sin(z*.4)
  alpha=np.clip(.5-d,0,1);shade=shade+noise+5*np.sin(X*.23+Y*.13+z*.18)+4*np.cos(Y*.27-z*.11)
  rgb=np.clip(base+shade[:,:,None]*np.array([1,.9,.7]),0,255);a=np.dstack((rgb,alpha*255)).astype('uint8');a[a[:,:,3]==0,:3]=0;atlas.paste(Image.fromarray(a),(z%cols*S,z//cols*S))
 atlas.save(root/f'{name}-atlas.png',optimize=True)
 meta=dict(schema='silt-sun.horizontal-rgba.v1',name=name,tileWidth=S,tileHeight=S,columns=cols,rows=rows,layers=n,order='bottom-to-top,row-major',pivot=[64,64],rise=2,scale=1.15,foreshortening=.53,coarseStride=4,clueAngleDeg=0,inspectHalfAngleDeg=0)
 (root/f'{name}-atlas.json').write_text(json.dumps(meta,indent=2)+'\n')
