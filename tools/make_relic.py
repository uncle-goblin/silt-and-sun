"""Generate original painted-style RGBA horizontal slices; offline authoring only."""
from pathlib import Path
import json, math
import numpy as np
from PIL import Image, ImageDraw
ROOT=Path(__file__).resolve().parents[1]
N=72; S=128; COLS=12; ROWS=6
# z, center x, center y, radius x, radius y. Bottom to top.
keys=np.array([(0,0,0,42,30),(2,0,0,46,33),(5,0,0,47,34),(9,0,0,43,30),(12,-1,0,37,26),(17,-2,0,43,29),(23,-3,1,46,31),(32,-3,1,47,32),(44,-2,0,45,31),(49,0,-1,42,28),(53,3,-2,35,24),(58,7,-3,27,20),(61,8,-4,28,20),(65,10,-4,24,17),(69,13,-5,17,13),(71,14,-5,9,7)],float)
keys[:,1]*=-.6; keys[:,2]*=-1; keys[:,3]*=1.10; keys[:,4]*=1.08
Y,X=np.mgrid[:S,:S].astype(float); X-=S/2; Y-=S/2
atlas=Image.new('RGBA',(COLS*S,ROWS*S))
# Glyphs occupy a 66x22 engraving band; black is transparent. 4x supersampling.
g=Image.new('L',(66*4,22*4)); d=ImageDraw.Draw(g)
def line(points,w=2.2): d.line([(round(x*4),round(y*4)) for x,y in points],fill=255,width=round(w*4),joint='curve')
d.ellipse((3*4,4*4,17*4,18*4),outline=255,width=9)
line([(33,3),(40,11),(33,19),(26,11),(33,3)])
line([(49,16),(56,5),(63,16)])
glyph=np.asarray(g.resize((66,22),Image.Resampling.LANCZOS))/255
rng=np.random.default_rng(1217)
# Consistent stone pores and broad mottling across slices.
noise=rng.normal(0,2.1,(S,S))
for z in range(N):
    cx,cy,rx,ry=[np.interp(z,keys[:,0],keys[:,i]) for i in range(1,5)]
    dx=(X-cx)/rx; dy=(Y-cy)/ry; a=np.arctan2(dy,dx)
    r=np.hypot(dx,dy)/(1+.085*np.cos(3*a+.55)+.043*np.sin(5*a+.06*z)+.07*np.sin(a+.3))
    alpha=np.clip((1-r)*min(rx,ry)+.5,0,1)
    # Bronze foot, ochre sandstone body, teal collar and bronze cap.
    if z<=9 or 49<=z<=52 or 60<=z<=63: base=np.array([101,122,112.]); metal=True
    elif 53<=z<=59: base=np.array([171,120,63.]); metal=False
    elif z>=64: base=np.array([152,177,144.]); metal=True
    else: base=np.array([89,137,128.]); metal=False
    broad=9*np.sin(X*.17+Y*.08+z*.09)+7*np.cos(Y*.28-X*.06+z*.12)+4*np.sin(X*.53+Y*.18+z*.27)
    shade=15*(-np.cos(a)*.75-np.sin(a)*.35)*np.minimum(r,1)+broad+noise
    rim=np.exp(-((r-.92)/.045)**2)*(9 if metal else 4)-np.exp(-((r-.99)/.027)**2)*5
    # Incised decorative bands, never carrying the solution.
    if 13<=z<=16 or 46<=z<=48: shade+=-23+8*np.sin(14*a)
    if z in (3,6,50,61): shade+=16
    # Broad oxidized brush marks around metal edges.
    if metal: shade+=9*np.sin(a*8+z*.23)*np.clip((r-.55)*2,0,1)
    rgb=base[None,None,:]+(shade+rim)[:,:,None]*np.array([1,.86,.65])
    # Fine crack-like veins, continuous through the body.
    vein=np.abs(np.sin(X*.115+Y*.065+z*.04+.18*np.sin(Y*.4)))
    if not metal: rgb-=np.maximum(0,.065-vein)[:,:,None]*140
    # The actual side engraving is painted into the front rim of the PNG slices.
    # World +Y only; no screen-space label or overlay.
    if 24<=z<=45:
        row=45-z
        for ix in range(S):
            gx=ix-int(S/2+cx)-(-33)
            if not 0<=gx<66: continue
            ys=np.flatnonzero(alpha[:,ix]>.65)
            if not len(ys): continue
            edge=ys[-1]
            if edge<=S/2+cy: continue
            # Dark recess with a narrow pale lip, textured and embedded in rim.
            v=glyph[row,gx]
            if v>0:
                for k in range(4):
                    yy=edge-k
                    if yy<0: continue
                    target=np.array([31,54,48]) if k<3 else np.array([190,225,181])
                    weight=v*(.93 if k<3 else .65)
                    rgb[yy,ix]=rgb[yy,ix]*(1-weight)+target*weight
    rgba=np.dstack((np.clip(rgb,0,255),alpha*255)).astype('uint8')
    rgba[rgba[:,:,3]==0,:3]=0
    atlas.paste(Image.fromarray(rgba),(z%COLS*S,z//COLS*S))
atlas.save(ROOT/'assets/companion-atlas.png',optimize=True)
meta={'schema':'silt-sun.horizontal-rgba.v1','name':'Jade Compass Vessel','tileWidth':S,'tileHeight':S,'columns':COLS,'rows':ROWS,'layers':N,'order':'bottom-to-top,row-major','pivot':[64,64],'worldSide':'+Y','clueAngleDeg':0,'inspectHalfAngleDeg':42,'coarseStride':6,'rise':1.25,'foreshortening':.53,'scale':1.42,'glyphBand':[24,45]}
(ROOT/'assets/companion-atlas.json').write_text(json.dumps(meta,indent=2)+'\n')
print('Wrote',atlas.size,N,'slices')
