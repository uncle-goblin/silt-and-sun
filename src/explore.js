/* P04 deterministic exploration wrapper. P03 room/renderer remain unchanged. */
(function(root,factory){const api=factory(typeof module==='object'&&module.exports?require('./room.js'):root.SiltRoom,typeof module==='object'&&module.exports?require('./renderer.js'):root.SiltRelic);if(typeof module==='object'&&module.exports)module.exports=api;else root.SiltExplore=api;})(globalThis,function(S,R){'use strict';
const STEP=48,LIMIT=4,REACH=103,PLAYER_RADIUS=10;
const dirs=[[0,-1],[1,0],[0,1],[-1,0]];
const layout=Object.freeze(S.props.map(p=>Object.freeze({...p,x:p.id==='amber'?-96:p.id==='jade'?96:0,y:p.id==='pillar'?96:['seal','treasure'].includes(p.id)?-144:0,radius:p.id==='seal'?61:p.id==='pillar'?38:p.id==='treasure'?0:55})).concat(Object.freeze({id:'keepsake',asset:'keepsake',name:'Hidden keepsake',x:-144,y:144,orientation:0,scale:1,radius:0})));
const same=(a,b)=>a.x===b.x&&a.y===b.y, key=p=>`${p.x},${p.y}`, world=p=>({x:p.x*STEP,y:p.y*STEP});
function reset(){return {...S.reset(),player:{x:0,y:4},facing:180,keepsake:false,visited:['0,4']};}
function visible(p,s,yaw){return p.id==='seal'?!s.opened:p.id==='treasure'?s.opened&&!s.collected:p.id==='keepsake'?!s.keepsake&&Math.abs(R.delta(yaw,270))<=35:true;}
function blockers(s){return layout.filter(p=>p.radius>0&&(p.id!=='seal'||!s.opened));}
function inGrid(p){return Number.isInteger(p.x)&&Number.isInteger(p.y)&&Math.abs(p.x)<=LIMIT&&Math.abs(p.y)<=LIMIT;}
function clear(a,b,s){const A=world(a),B=world(b),dx=B.x-A.x,dy=B.y-A.y,d2=dx*dx+dy*dy;return blockers(s).every(p=>{const t=d2?Math.max(0,Math.min(1,((p.x-A.x)*dx+(p.y-A.y)*dy)/d2)):0;return Math.hypot(A.x+t*dx-p.x,A.y+t*dy-p.y)>=p.radius+PLAYER_RADIUS;});}
function legal(a,b,s){return inGrid(a)&&inGrid(b)&&Math.abs(a.x-b.x)+Math.abs(a.y-b.y)===1&&clear(a,b,s);}
function step(s,p){if(!legal(s.player,p,s))return s;const dx=p.x-s.player.x,dy=p.y-s.player.y;return {...s,player:{...p},facing:R.norm(Math.atan2(-dx,dy)*180/Math.PI),visited:s.visited.includes(key(p))?s.visited:[...s.visited,key(p)]};}
function relative(s,dir,yaw){if(!Number.isInteger(dir)||dir<0||dir>3||!Number.isFinite(yaw))return s;const i=(dir-Math.round(R.norm(yaw)/90)+4)%4,[dx,dy]=dirs[i];return step(s,{x:s.player.x+dx,y:s.player.y+dy});}
function route(s,target){if(!inGrid(target))return null;const queue=[s.player],prev=new Map([[key(s.player),null]]);for(let i=0;i<queue.length;i++){const a=queue[i];if(same(a,target)){const path=[];let p=a;while(prev.get(key(p))!==null){path.push(p);p=prev.get(key(p));}return path.reverse();}for(const [dx,dy] of dirs){const b={x:a.x+dx,y:a.y+dy};if(!prev.has(key(b))&&legal(a,b,s)){prev.set(key(b),a);queue.push(b);}}}return null;}
function unproject(x,y,yaw){const a=R.norm(yaw)*Math.PI/180,c=Math.cos(a),s=Math.sin(a),u=x-S.ORIGIN[0],v=(y-S.ORIGIN[1])/S.FORESHORTEN;return {x:Math.round((u*c+v*s)/STEP)||0,y:Math.round((-u*s+v*c)/STEP)||0};}
function near(s,id){const p=layout.find(p=>p.id===id);if(!p)return false;const w=world(s.player);return Math.hypot(w.x-p.x,w.y-p.y)<=REACH;}
function plan(yaw,s,registry){if(!Number.isFinite(yaw))throw Error('Invalid yaw');const list=layout.filter(p=>visible(p,s,yaw)).concat({id:'player',asset:'explorer',name:'Explorer',...world(s.player),orientation:s.facing,scale:1});return list.map(p=>({...p,...S.ground(p.x,p.y,yaw),angle:R.norm(yaw+p.orientation),meta:registry[p.asset].meta})).sort((a,b)=>a.depth-b.depth||a.id.localeCompare(b.id));}
function clearCenter(list,id,opaque){const i=list.findIndex(p=>p.id===id);if(i<0)return false;const p=list[i];const y=p.y-(p.meta.layers-1)*p.meta.rise*p.scale/p.meta.scale*.5;return !S.pick(list.slice(i+1),p.x,y,opaque);}
function inspect(s,id,yaw,list,opaque){if(!layout.some(p=>p.id===id&&visible(p,s,yaw)))return {state:s,result:'unavailable'};if(!near(s,id))return {state:s,result:'too-far'};if(id==='amber'||id==='jade')return S.inspect(s,id,list,opaque);if(id==='treasure'||id==='keepsake'){if(!clearCenter(list,id,opaque))return {state:s,result:'occluded'};return {state:{...s,[id==='treasure'?'collected':'keepsake']:true},result:id==='treasure'?'collected':'keepsake'};}return {state:s,result:id==='seal'?'seal':'pillar'};}
function submit(s,choices){return near(s,'seal')?S.submit(s,choices):s;}
return {STEP,LIMIT,REACH,layout,reset,world,inGrid,clear,legal,step,relative,route,unproject,near,plan,visible,inspect,submit,clearCenter};});
