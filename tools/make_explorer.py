from pathlib import Path
import json
import numpy as np
from PIL import Image
r=Path(__file__).resolve().parents[1]/'assets'
for name,n in [('explorer',44),('keepsake',16)]:
 S=48; cols=8; rows=(n+cols-1)//cols; atlas=Image.new('RGBA',(cols*S,rows*S)); Y,X=np.mgrid[:S,:S].astype(float); X-=24;Y-=24; rng=np.random.default_rng(42); noise=rng.normal(0,2,(S,S))
 for z in range(n):
  if name=='explorer':
   if z<5: d=np.minimum(np.hypot((X-5)*1.1,Y*.8),np.hypot((X+5)*1.1,Y*.8))-4.5; base=[64,49,36]
   elif z<15: d=np.minimum(np.hypot((X-4)*1.25,Y),np.hypot((X+4)*1.25,Y))-4.7; base=[89,83,63]
   elif z<29:
    d=np.hypot(X*.8,Y*1.25)-8; base=[67,112,104] if z not in [16,17,18] else [111,76,43]; d=np.minimum(d,np.hypot(X*.95,(Y+7)*1.15)-5.8)
   elif z<37: d=np.hypot(X,Y)-6; base=[177,133,89];
   elif z<40: d=np.hypot(X*.78,Y*.85)-8; base=[152,116,72]
   else: d=np.hypot(X,Y)-6.5; base=[162,126,79]
  else:
   d=np.hypot(X,Y)/(1+.12*np.cos(5*np.arctan2(Y,X)))-(5+7*np.sin(np.pi*(z+1)/(n+1)));base=[76,159,144] if 3<z<13 else [195,147,74]
  shade=noise-0.8*X+3*np.sin(Y*.5+z*.3);rgb=np.clip(np.array(base)+shade[:,:,None],0,255); a=np.dstack((rgb,np.clip(.5-d,0,1)*255)).astype('uint8');a[a[:,:,3]==0,:3]=0;atlas.paste(Image.fromarray(a),(z%cols*S,z//cols*S))
 atlas.save(r/f'{name}-atlas.png',optimize=True);meta=dict(schema='silt-sun.horizontal-rgba.v1',name=name,tileWidth=S,tileHeight=S,columns=cols,rows=rows,layers=n,order='bottom-to-top,row-major',pivot=[24,24],rise=1.65,scale=1,foreshortening=.53,coarseStride=4,clueAngleDeg=270 if name=='keepsake' else 0,inspectHalfAngleDeg=35 if name=='keepsake' else 0);(r/f'{name}-atlas.json').write_text(json.dumps(meta,indent=2)+'\n')
