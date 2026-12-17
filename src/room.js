/* Pure scene and puzzle logic; no DOM, storage or network. */
(function(root,factory){const api=factory(typeof module==='object'&&module.exports?require('./renderer.js'):root.SiltRelic);if(typeof module==='object'&&module.exports)module.exports=api;else root.SiltRoom=api;})(globalThis,function(R){
'use strict';
const W=760,H=500,ORIGIN=[380,318],FORESHORTEN=.53;
const props=Object.freeze([
 {id:'amber',asset:'relic',name:'Amber reliquary',x:-75,y:0,orientation:0,scale:1.30,clue:true},
 {id:'jade',asset:'companion',name:'Jade vessel',x:75,y:0,orientation:180,scale:1.30,clue:true},
 {id:'pillar',asset:'pillar',name:'Stone pillar',x:0,y:88,orientation:0,scale:1.30},
 {id:'seal',asset:'seal',name:'Stone seal',x:0,y:-140,orientation:0,scale:1.35},
 {id:'treasure',asset:'treasure',name:'Sunstone',x:0,y:-140,orientation:0,scale:1.35}
].map(Object.freeze));
const answers=Object.freeze({amber:Object.freeze(['diamond','peak','ring']),jade:Object.freeze(['ring','diamond','peak'])});
function reset(){return {rubbings:{amber:false,jade:false},opened:false,collected:false};}
function ground(x,y,yaw){const a=R.norm(yaw)*Math.PI/180,c=Math.cos(a),s=Math.sin(a),depth=x*s+y*c;return {x:ORIGIN[0]+x*c-y*s,y:ORIGIN[1]+FORESHORTEN*depth,depth};}
function plan(yaw,state,registry){if(!Number.isFinite(yaw))throw Error('Invalid yaw');return props.filter(p=>p.id==='seal'?!state.opened:p.id==='treasure'?state.opened&&!state.collected:true).map(p=>{const entry=registry[p.asset];if(!entry)throw Error('Missing atlas: '+p.asset);return {...p,...ground(p.x,p.y,yaw),angle:R.norm(yaw+p.orientation),meta:entry.meta};}).sort((a,b)=>a.depth-b.depth||a.id.localeCompare(b.id));}
function bounds(m,scale){const r=Math.hypot(Math.max(m.pivot[0],m.tileWidth-m.pivot[0]),Math.max(m.pivot[1],m.tileHeight-m.pivot[1]))*scale;const h=r*m.foreshortening;return {left:-Math.ceil(r)-2,right:Math.ceil(r)+2,top:-Math.ceil(h+(m.layers-1)*m.rise*scale/m.scale)-2,bottom:Math.ceil(h)+2};}
// Conservative AABB first, then actual alpha of the already composited stack.
function contains(b,x,y){return x>=b.left&&x<b.right&&y>=b.top&&y<b.bottom;}
function pick(drawList,x,y,opaque){for(let i=drawList.length-1;i>=0;i--){const p=drawList[i];if(contains(bounds(p.meta,p.scale),x-p.x,y-p.y)&&opaque(p,x,y))return p;}return null;}
function cluePoints(p){const a=p.angle*Math.PI/180,c=Math.cos(a),s=Math.sin(a);const rise=p.meta.rise*p.scale/p.meta.scale;return [-22,0,22].map((x,i)=>{const y=(i===1?31:27);return {x:p.x+p.scale*(x*c-y*s),y:p.y+p.scale*p.meta.foreshortening*(x*s+y*c)-35*rise};});}
function readable(drawList,id,opaque){const i=drawList.findIndex(p=>p.id===id);if(i<0||!drawList[i].clue)return 'not-clue';const p=drawList[i];if(!R.canInspect(p.angle,p.meta))return 'wrong-side';const front=drawList.slice(i+1);if(cluePoints(p).some(pt=>pick(front,pt.x,pt.y,opaque)))return 'occluded';return 'readable';}
function inspect(state,id,drawList,opaque){const result=readable(drawList,id,opaque);return {result,state:result==='readable'?{...state,rubbings:{...state.rubbings,[id]:true}}:state};}
function submit(state,choices){const valid=Object.keys(answers).every(id=>state.rubbings[id]&&Array.isArray(choices?.[id])&&choices[id].length===3&&answers[id].every((v,i)=>v===choices[id][i]));return valid?{...state,opened:true}:state;}
function collect(state,drawList,opaque){const p=drawList.find(p=>p.id==='treasure');if(!state.opened||state.collected||!p)return state;const i=drawList.indexOf(p);const center={x:p.x,y:p.y-12*p.meta.rise*p.scale/p.meta.scale};return pick(drawList.slice(i+1),center.x,center.y,opaque)?state:{...state,collected:true};}
function register(entries){const registry=Object.create(null);for(const e of entries){if(!e.id||Object.hasOwn(registry,e.id))throw Error('Duplicate or missing atlas ID');R.validate(e.meta,e.width,e.height);registry[e.id]=Object.freeze({...e});}return Object.freeze(registry);}
return {W,H,ORIGIN,FORESHORTEN,props,answers,reset,ground,plan,bounds,contains,pick,cluePoints,readable,inspect,submit,collect,register};
});
