/* P05: pure connected-room exploration and versioned save codec. */
(function(root,factory){const api=factory(typeof module==='object'&&module.exports?require('./room.js'):root.SiltRoom,typeof module==='object'&&module.exports?require('./renderer.js'):root.SiltRelic,typeof module==='object'&&module.exports?require('./explore.js'):root.SiltExplore);if(typeof module==='object'&&module.exports)module.exports=api;else root.SiltDungeon=api;})(globalThis,function(S,R,E){'use strict';
const STEP=E.STEP,LIMIT=E.LIMIT,REACH=E.REACH,VERSION=1,SAVE_KEY='silt-sun-p05-v1',ids=['amber','jade'];
const props=Object.fromEntries(E.layout.map(p=>[p.id,p]));
const make=(id,x,y,extra={})=>Object.freeze({...props[id],x:x*STEP,y:y*STEP,...extra});
const door=(id,name,x,y,to,arrival,locked=false)=>Object.freeze({id,name,x,y,to,arrival:Object.freeze(arrival),locked});
const rooms=Object.freeze({
 court:Object.freeze({name:'Amber court',props:Object.freeze([make('amber',-2,0),make('pillar',0,2)]),doors:Object.freeze([door('to-gallery','Jade gallery',0,-4,'gallery',{x:0,y:4})])}),
 gallery:Object.freeze({name:'Jade gallery',props:Object.freeze([make('jade',2,0),make('seal',0,-3),make('keepsake',-3,3)]),doors:Object.freeze([door('to-court','Amber court',0,4,'court',{x:0,y:-4}),door('to-vault','Sunstone vault',0,-4,'vault',{x:0,y:4},true)])}),
 vault:Object.freeze({name:'Sunstone vault',props:Object.freeze([make('treasure',0,-2),make('pillar',2,1),make('keepsake',-3,-2,{orientation:90,name:'Vault keepsake'})]),doors:Object.freeze([door('to-gallery','Jade gallery',0,4,'gallery',{x:0,y:-4})])})
});
const roomIds=Object.keys(rooms),key=p=>`${p.x},${p.y}`,same=(a,b)=>a.x===b.x&&a.y===b.y,dirs=[[0,-1],[1,0],[0,1],[-1,0]],has=(o,k)=>Object.hasOwn(o,k);
function reset(){return {room:'court',player:{x:0,y:4},facing:180,rubbings:{amber:false,jade:false},opened:false,collected:false,secrets:{gallery:false,vault:false},visits:{court:['0,4'],gallery:[],vault:[]}};}
function current(s){return rooms[s.room];}
function visible(p,s,yaw){return p.id==='seal'?!s.opened:p.id==='treasure'?!s.collected:p.id==='keepsake'?!s.secrets[s.room]&&Math.abs(R.delta(yaw,s.room==='vault'?180:270))<=35:true;}
function clear(a,b,s){const A=E.world(a),B=E.world(b),dx=B.x-A.x,dy=B.y-A.y,d2=dx*dx+dy*dy;return current(s).props.filter(p=>p.radius>0&&(p.id!=='seal'||!s.opened)).every(p=>{const t=d2?Math.max(0,Math.min(1,((p.x-A.x)*dx+(p.y-A.y)*dy)/d2)):0;return Math.hypot(A.x+t*dx-p.x,A.y+t*dy-p.y)>=p.radius+10;});}
function legal(a,b,s){return E.inGrid(a)&&E.inGrid(b)&&Math.abs(a.x-b.x)+Math.abs(a.y-b.y)===1&&clear(a,b,s);}
function visit(s,p){const v=s.visits[s.room];return v.includes(key(p))?s.visits:{...s.visits,[s.room]:[...v,key(p)]};}
function step(s,p){if(!legal(s.player,p,s))return s;const dx=p.x-s.player.x,dy=p.y-s.player.y;return {...s,player:{x:p.x,y:p.y},facing:R.norm(Math.atan2(-dx,dy)*180/Math.PI),visits:visit(s,p)};}
function relative(s,dir,yaw){if(!Number.isInteger(dir)||dir<0||dir>3||!Number.isFinite(yaw))return s;const [dx,dy]=dirs[(dir-Math.round(R.norm(yaw)/90)+4)%4];return step(s,{x:s.player.x+dx,y:s.player.y+dy});}
function route(s,target){if(!target||!E.inGrid(target))return null;const queue=[s.player],prev=new Map([[key(s.player),null]]);for(let i=0;i<queue.length;i++){const a=queue[i];if(same(a,target)){const path=[];let p=a;while(prev.get(key(p))!==null){path.push(p);p=prev.get(key(p));}return path.reverse();}for(const [dx,dy] of dirs){const b={x:a.x+dx,y:a.y+dy};if(!prev.has(key(b))&&legal(a,b,s)){prev.set(key(b),a);queue.push(b);}}}return null;}
function enter(s,id){const d=current(s).doors.find(d=>d.id===id);if(!d)return {state:s,result:'unknown-door'};if(d.locked&&!s.opened)return {state:s,result:'locked-door'};if(!same(s.player,d))return {state:s,result:'door-distance'};const next={...s,room:d.to,player:{...d.arrival}};if(!clear(next.player,next.player,next))return {state:s,result:'blocked-arrival'};return {state:{...next,visits:visit(next,next.player)},result:'entered'};}
function near(s,id){const p=current(s).props.find(p=>p.id===id);if(!p)return false;const w=E.world(s.player);return Math.hypot(w.x-p.x,w.y-p.y)<=REACH;}
function plan(yaw,s,registry){if(!Number.isFinite(yaw))throw Error('Invalid yaw');return current(s).props.filter(p=>visible(p,s,yaw)).concat({id:'player',asset:'explorer',name:'Explorer',...E.world(s.player),orientation:s.facing,scale:1}).map(p=>({...p,...S.ground(p.x,p.y,yaw),angle:R.norm(yaw+p.orientation),meta:registry[p.asset].meta})).sort((a,b)=>a.depth-b.depth||a.id.localeCompare(b.id));}
function inspect(s,id,yaw,list,opaque){if(!current(s).props.some(p=>p.id===id&&visible(p,s,yaw)))return {state:s,result:'unavailable'};if(!near(s,id))return {state:s,result:'too-far'};if(ids.includes(id))return S.inspect(s,id,list,opaque);if(id==='treasure'||id==='keepsake'){if(!E.clearCenter(list,id,opaque))return {state:s,result:'occluded'};return {state:id==='treasure'?{...s,collected:true}:{...s,secrets:{...s.secrets,[s.room]:true}},result:id==='treasure'?'collected':'keepsake'};}return {state:s,result:id==='seal'?'seal':'pillar'};}
function submit(s,choices){return s.room==='gallery'&&!s.opened&&near(s,'seal')?S.submit(s,choices):s;}
// Store only explicit fields. Reject contradictory flags, invalid coordinates and non-walkable visits.
function validate(s){const fail=()=>{throw Error('Invalid or inconsistent dungeon save.');};if(!s||typeof s!=='object'||!has(rooms,s.room)||!s.player||!E.inGrid(s.player)||!Number.isFinite(s.facing)||s.facing<0||s.facing>=360||!s.rubbings||!s.secrets||!s.visits)fail();
 for(const v of [s.rubbings.amber,s.rubbings.jade,s.opened,s.collected,s.secrets.gallery,s.secrets.vault])if(typeof v!=='boolean')fail();
 if(s.opened&&!(s.rubbings.amber&&s.rubbings.jade)||!s.opened&&(s.collected||s.room==='vault'||s.secrets.vault))fail();
 const visits={};for(const id of roomIds){const v=s.visits[id];if(!Array.isArray(v)||v.length>81||new Set(v).size!==v.length)fail();const local={...s,room:id};for(const k of v){if(typeof k!=='string'||!/^(-?[0-4]),(-?[0-4])$/.test(k))fail();const [x,y]=k.split(',').map(Number),p={x,y};if(key(p)!==k||!clear(p,p,local))fail();}visits[id]=[...v];}
 if(!visits.court.includes('0,4')||!visits[s.room].includes(key(s.player))||!clear(s.player,s.player,s))fail();
 if(visits.gallery.length&&(!visits.court.includes('0,-4')||!visits.gallery.includes('0,4')))fail();
 if(visits.vault.length&&(!s.opened||!visits.gallery.includes('0,-4')||!visits.vault.includes('0,4')))fail();
 const witnessed=(room,id)=>visits[room].some(k=>{const [x,y]=k.split(',').map(Number);return near({...s,room,player:{x,y}},id);});
 if(s.rubbings.amber&&!witnessed('court','amber')||s.rubbings.jade&&!witnessed('gallery','jade')||s.opened&&!witnessed('gallery','seal')||s.collected&&!witnessed('vault','treasure')||s.secrets.gallery&&!witnessed('gallery','keepsake')||s.secrets.vault&&!witnessed('vault','keepsake'))fail();
 return {room:s.room,player:{x:s.player.x,y:s.player.y},facing:s.facing,rubbings:{amber:s.rubbings.amber,jade:s.rubbings.jade},opened:s.opened,collected:s.collected,secrets:{gallery:s.secrets.gallery,vault:s.secrets.vault},visits};}
function encode(s,angle){if(!Number.isFinite(angle))throw Error('Invalid view angle.');return JSON.stringify({version:VERSION,state:validate(s),angle:R.norm(angle)});}
function decode(raw){if(typeof raw!=='string'||raw.length>20000)throw Error('Missing or oversized save.');let v;try{v=JSON.parse(raw);}catch{throw Error('Save is not valid JSON.');}if(!v||v.version!==VERSION)throw Error('Unsupported save version.');if(!Number.isFinite(v.angle)||v.angle<0||v.angle>=360)throw Error('Invalid saved view angle.');return {state:validate(v.state),angle:v.angle};}
return {STEP,LIMIT,REACH,SAVE_KEY,rooms,reset,current,visible,clear,legal,step,relative,route,enter,near,plan,inspect,submit,validate,encode,decode,unproject:E.unproject};});
