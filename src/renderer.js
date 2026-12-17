/* Canvas 2D horizontal PNG sprite stacking. No dependencies or DOM at import. */
(function(root,factory){const api=factory();if(typeof module==='object'&&module.exports)module.exports=api;else root.SiltRelic=api;})(typeof globalThis!=='undefined'?globalThis:this,function(){
'use strict';
const norm=a=>((a%360)+360)%360;
const delta=(a,b)=>((norm(a-b)+180)%360)-180;
function canInspect(angle,m){return Number.isFinite(angle)&&Math.abs(delta(angle,m.clueAngleDeg))<=m.inspectHalfAngleDeg;}
function validate(m,w,h){
 if(m.schema!=='silt-sun.horizontal-rgba.v1'||m.order!=='bottom-to-top,row-major')throw Error('Unsupported atlas format');
 for(const key of ['tileWidth','tileHeight','columns','rows','layers','coarseStride'])if(!Number.isInteger(m[key])||m[key]<1)throw Error('Invalid '+key);
 if(m.layers>m.columns*m.rows||w!==m.columns*m.tileWidth||h!==m.rows*m.tileHeight)throw Error('Atlas dimensions mismatch');
 if(!Array.isArray(m.pivot)||m.pivot.length!==2||!m.pivot.every(Number.isFinite)||m.pivot[0]<0||m.pivot[1]<0||m.pivot[0]>m.tileWidth||m.pivot[1]>m.tileHeight)throw Error('Invalid pivot');
 if(![m.rise,m.scale,m.foreshortening].every(v=>Number.isFinite(v)&&v>0)||!Number.isFinite(m.clueAngleDeg)||!Number.isFinite(m.inspectHalfAngleDeg)||m.inspectHalfAngleDeg<0||m.inspectHalfAngleDeg>90)throw Error('Invalid projection');
 return m;
}
function layerPlan(m,mode){if(!['fine','coarse'].includes(mode))throw Error('Invalid stack mode');return Array.from({length:m.layers},(_,z)=>({z,tile:mode==='fine'?z:Math.min(m.layers-1,Math.floor(z/m.coarseStride)*m.coarseStride)}));}
function tileRect(m,tile){return [tile%m.columns*m.tileWidth,Math.floor(tile/m.columns)*m.tileHeight,m.tileWidth,m.tileHeight];}
function draw(ctx,image,m,{x,y,angle=0,mode='fine',scale=m.scale}={}){
 if(![x,y,angle,scale].every(Number.isFinite)||scale<=0)throw Error('Invalid draw coordinates');
 const rise=m.rise*scale/m.scale;
 ctx.save();ctx.imageSmoothingEnabled=true;
 for(const {z,tile} of layerPlan(m,mode)){
  ctx.save();ctx.translate(x,y-z*rise);ctx.scale(scale,scale*m.foreshortening);ctx.rotate(norm(angle)*Math.PI/180);
  ctx.drawImage(image,...tileRect(m,tile),-m.pivot[0],-m.pivot[1],m.tileWidth,m.tileHeight);ctx.restore();
 }
 ctx.restore();
}
const answer=Object.freeze(['diamond','peak','ring']);
function inspect(state,angle,m){return canInspect(angle,m)?{...state,recorded:true}:state;}
function submit(state,choice){return {...state,solved:state.solved||Boolean(state.recorded&&Array.isArray(choice)&&choice.length===answer.length&&answer.every((v,i)=>v===choice[i]))};}
function reset(){return {recorded:false,solved:false};}
return {norm,delta,canInspect,validate,layerPlan,tileRect,draw,inspect,submit,reset};
});
