#!/usr/bin/env python3
"""Guarded P06 -> P07 upgrade. Never edits input; refuses missing/ambiguous anchors."""
from pathlib import Path
import argparse
import re

HERE = Path(__file__).resolve().parent

def upgrade(source):
    if 'Prototype 06 · Architectural chambers' not in source or 'P06 offline browser presentation' not in source or 'window.ATLASES' not in source:
        raise ValueError('Expected the original Prototype 06 architectural chambers HTML, not an older or already upgraded build.')
    changes = []
    def replace(old, new):
        nonlocal source
        count = source.count(old)
        if count != 1:
            raise ValueError(f'Expected exactly one anchor, found {count}: {old[:105]}')
        source = source.replace(old, new, 1)
        changes.append(old[:70])
    replace('Prototype 06 · Architectural chambers','Prototype 07 · Expedition refinement')
    replace('<title>Silt &amp; Sun · The architectural chambers</title>','<title>Silt &amp; Sun · Expedition refinement</title>')
    replace('<h1>The architectural chambers</h1>','<h1>Expedition refinement</h1>')
    replace('Tap a visible object or select it below; approach before inspecting.', 'Tap a visible object or select it below; approach before inspecting. Enter uses the current doorway or inspects the selected relic; Space inspects, Escape stops walking. The north-up map can also route you to a tile.')
    replace('<div class="view-options"><label>Occlusion','<div class="view-options"><label>Render quality<select id="render-quality"><option value="economy">Economy</option><option value="balanced" selected>Balanced</option><option value="high">High</option></select></label><label>Occlusion')
    replace('<div id="tile-map" class="tile-map" role="img" aria-label="Current chamber map"></div><small>Gold: explored · mint: player · outlined: doorway</small>', '<div id="tile-map" class="tile-map" role="group" aria-label="Current chamber map"></div><small>Gold: explored · mint: player · outlined: doorway · dark: unreachable. Select a tile to walk.</small><p class="muted" id="survey-status" role="status"></p>')
    replace('</style></head><body><main>', '.tile-map button.map-tile{font:inherit;font-size:12px;min-height:0;padding:0;border:1px solid transparent;border-radius:3px;aspect-ratio:1;color:var(--ink)}.tile-map button.map-tile.door{border-color:#86b5a5;color:#c0e6d2}.tile-map button.map-tile.locked{border-color:#b68e7d;color:#e5a38d}.tile-map button.map-tile.player{color:#233a31}.tile-map button.map-tile.unreachable{background:#252b28;opacity:.6}.tile-map button.map-tile:focus-visible{outline-offset:1px}.tile-map{max-width:320px} @media(pointer:coarse){.tile-map{max-width:396px;aspect-ratio:auto}.tile-map button.map-tile{min-height:32px}} </style></head><body><main>')
    replace('<script>\n/* P06 offline browser presentation. Pure movement/interaction in dungeon.js. */','<script>\n'+(HERE/'p07-core.js').read_text(encoding='utf-8')+'\n</script>\n<script>\n/* P07 offline browser presentation. Pure movement/interaction in dungeon.js. */')
    replace('A=window.SiltArchitecture,by=id=>','A=window.SiltArchitecture,P=window.SiltP07,by=id=>')
    replace("wallMode='cutaway',journalKey='';", "wallMode='cutaway',journalKey='',renderQuality='balanced',surveyKey='',surveyCache=null;")
    replace("function alpha(asset,x,y){const a=alphaMaps[asset];return a.data[(y*a.width+x)*4+3];}", "function alpha(asset,x,y){return P.alphaAt(alphaMaps[asset],x,y);}")
    replace("function drawLayer(l){const {p,z}=l,m=p.meta;ctx.save();ctx.translate(p.x,p.y-l.h);ctx.scale(p.scale,p.scale*m.foreshortening);ctx.rotate(p.angle*Math.PI/180);ctx.drawImage(registry[p.asset].image,...R.tileRect(m,z),-m.pivot[0],-m.pivot[1],m.tileWidth,m.tileHeight);ctx.restore();}", "function drawLayer(l){const {p,z}=l,t=l.transform,trim=alphaMaps[p.asset].trims[z];if(!trim)return;ctx.save();ctx.transform(t.a,t.b,t.c,t.d,p.x,p.y-l.h);ctx.drawImage(registry[p.asset].image,...trim.source,...trim.dest);ctx.restore();}")
    replace("function layerPlan(list){return list.flatMap(p=>Array.from({length:p.meta.layers},(_,z)=>({p,z,h:z*rise(p)}))).sort((a,b)=>a.h-b.h||a.p.depth-b.p.depth||a.p.id.localeCompare(b.p.id)||a.z-b.z);}", "function layerPlan(list){return list.flatMap(p=>{const transform=globalThis.SiltP07.projection(p),step=rise(p);return Array.from({length:p.meta.layers},(_,z)=>({p,z,h:z*step,transform}));}).sort((a,b)=>a.h-b.h||a.p.depth-b.p.depth||a.p.id.localeCompare(b.p.id)||a.z-b.z);}")
    replace("function sampleCoordinates(layer,x,y){const {p,z}=layer,m=p.meta,a=p.angle*Math.PI/180,c=Math.cos(a),s=Math.sin(a),u=(x-p.x)/p.scale,v=(y-p.y+z*rise(p))/(p.scale*m.foreshortening);const ix=Math.floor(c*u+s*v+m.pivot[0]),iy=Math.floor(-s*u+c*v+m.pivot[1]);", "function sampleCoordinates(layer,x,y){const {p,z}=layer,m=p.meta,t=layer.transform||globalThis.SiltP07.projection(p),u=(x-p.x)*t.invX,v=(y-p.y+(layer.h??z*rise(p)))*t.invY;const ix=Math.floor(t.cos*u+t.sin*v+m.pivot[0]),iy=Math.floor(-t.sin*u+t.cos*v+m.pivot[1]);")
    replace("alphaMaps[e.id]={width:e.width,data:ac.getImageData(0,0,e.width,e.height).data};", "alphaMaps[e.id]=P.prepareAtlas(e.meta,e.width,e.height,ac.getImageData(0,0,e.width,e.height).data);")
    replace("const dpr=Math.min(devicePixelRatio||1,2),w=", "const quality=P.quality(renderQuality),dpr=Math.min(devicePixelRatio||1,quality.dpr),w=")
    replace("function syncJournal(){", "function currentSurvey(){const k=JSON.stringify([state.room,state.player,state.opened,state.visits[state.room]]);if(k!==surveyKey){surveyKey=k;surveyCache=P.survey(E,state);}return surveyCache;}\nfunction syncJournal(){")
    replace("const tiles=by('tile-map');tiles.replaceChildren();for(const t of A.tiles(state)){const cell=document.createElement('span');cell.className='map-tile'+(t.visited?' visited':'')+(t.door?' door':'')+(t.locked?' locked':'')+(t.player?' player':'');cell.textContent=t.player?'●':t.door?(t.locked?'×':'↔'):'';tiles.append(cell);}tiles.setAttribute('aria-label','North-up map, player at '+state.player.x+', '+state.player.y+'; '+state.visits[state.room].length+' tiles visited.');", """const tiles=by('tile-map'),survey=currentSurvey(),focusKey=tiles.contains(document.activeElement)?document.activeElement.dataset.tile:null;tiles.replaceChildren();for(const t of A.tiles(state)){const cell=document.createElement('button'),k=`${t.x},${t.y}`,reachable=survey.reachable.has(k);cell.type='button';cell.dataset.tile=k;cell.className='map-tile'+(t.visited?' visited':'')+(t.door?' door':'')+(t.locked?' locked':'')+(t.player?' player':'')+(reachable?'':' unreachable');cell.textContent=t.player?'●':t.door?(t.locked?'×':'↔'):'';cell.setAttribute('aria-label',`Tile ${t.x}, ${t.y}${t.player?', current position':''}${t.door?', doorway':''}${t.locked?', locked':''}${t.visited?', explored':''}${reachable?'':', unreachable'}`);cell.disabled=!reachable||!ready;cell.onclick=()=>{const d=E.current(state).doors.find(d=>d.x===t.x&&d.y===t.y);if(d){if(d.locked&&!state.opened){walk(t);message('The seal must be solved before entering this doorway.');}else doorAction(d);}else walk(t);};tiles.append(cell);if(focusKey===k&&!cell.disabled)cell.focus({preventScroll:true});}tiles.setAttribute('aria-label','North-up map, player at '+state.player.x+', '+state.player.y);by('survey-status').textContent=`Survey: ${survey.explored}/${survey.total} currently reachable tiles explored.`;""")
    replace("poly(points,queued?'#a69a6c':visited?theme.visited[n]:theme.floor[n],theme.line);if(E.current(state)", """poly(points,queued?'#a69a6c':visited?theme.visited[n]:theme.floor[n],theme.line);if(quality.detail){const inset=h-3,ip=[[x-inset,y-inset],[x+inset,y-inset],[x+inset,y+inset],[x-inset,y+inset]].map(p=>project(...p));ctx.save();ctx.globalAlpha=.24;poly(ip,null,theme.top);if((Math.abs(t.x)===3&&Math.abs(t.y)===3)||((t.x===0||t.y===0)&&n===2)){const r=8;poly([[x-r,y],[x,y-r],[x+r,y],[x,y+r]].map(p=>project(...p)),null,theme.accent);}ctx.restore();}if(E.current(state)""")
    replace("`Visited ${state.visits[state.room].length}/81 tiles · Keepsakes", "`Explored ${currentSurvey().explored}/${currentSurvey().total} reachable tiles · Keepsakes")
    replace("window.addEventListener('keydown',e=>{const k=e.key.toLowerCase();if(!ready||(!['q','e'].includes(k)&&!Object.hasOwn(moves,k))||e.ctrlKey||e.metaKey||e.altKey||['INPUT','SELECT','TEXTAREA'].includes(e.target.tagName))return;e.preventDefault();", """window.addEventListener('keydown',e=>{const k=e.key.toLowerCase(),tag=e.target?.tagName;if(!ready||e.ctrlKey||e.metaKey||e.altKey||['INPUT','SELECT','TEXTAREA'].includes(tag)||e.target?.isContentEditable)return;if(['enter',' ','escape'].includes(k)){if(tag==='BUTTON'&&k!=='escape')return;e.preventDefault();if(e.repeat)return;if(k==='escape'){keys.clear();stop();message('Walking stopped.');return;}if(k==='enter'){const d=E.current(state).doors.find(d=>d.x===state.player.x&&d.y===state.player.y);if(d){doorAction(d);return;}}inspect();return;}if(!['q','e'].includes(k)&&!Object.hasOwn(moves,k))return;e.preventDefault();""")
    replace("by('layer-mode').onchange=e=>", "by('render-quality').onchange=e=>{renderQuality=e.target.value;dirty=true;};\nby('layer-mode').onchange=e=>")
    replace("Earlier explorer, chamber and comparison lab are included separately in the ZIP.", "Prototype 07 upgrade · original atlas payload and save schema retained.")
    return source, changes

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source',type=Path,help='Original P06 index.html')
    parser.add_argument('-o','--output',type=Path,help='New HTML (defaults to index-p07.html beside source)')
    args=parser.parse_args(); src=args.source.resolve(); dst=(args.output or src.with_name('index-p07.html')).resolve()
    if src==dst or dst.exists(): parser.error('Output must be a new file, separate from the original.')
    try:
        text=src.read_text(encoding='utf-8'); updated,changes=upgrade(text)
        # Every change is checked in memory before any output is opened. Exclusive creation protects existing files.
        with dst.open('x',encoding='utf-8',newline='') as f: f.write(updated)
    except (OSError,ValueError) as exc: parser.exit(1,f'Upgrade refused: {exc}\n')
    print(f'Created {dst} ({len(changes)} guarded edits). Original unchanged.')
if __name__=='__main__':main()
