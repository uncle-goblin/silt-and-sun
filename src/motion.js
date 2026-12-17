// Only the presentation receives fractional coordinates.
function explorerMotion(){
  const duration=145;
  let stride=null, side=1;
  function begin(from,to,time){
    if(from.room!==to.room || Math.abs(from.player.x-to.player.x)+Math.abs(from.player.y-to.player.y)!==1)
      throw Error('Expected one grid step');
    side=-side;
    stride={from:from.player,to:to.player,time,room:to.room};
  }
  function pose(state,time,reduced=false){
    const s=stride;
    if(reduced || !s || s.room!==state.room || s.to!==state.player || time>=s.time+duration){
      stride=null;
      return {player:state.player,walking:false,swing:0,lift:reduced?0:0.45*(1-Math.cos(time*Math.PI/1700))};
    }
    const t=Math.max(0,(time-s.time)/duration), wave=Math.sin(Math.PI*t);
    const mix=k=>s.from[k]+(s.to[k]-s.from[k])*t;
    return {player:{x:mix('x'),y:mix('y')},walking:true,swing:side*wave,lift:2*wave};
  }
  return {begin,pose,duration,finish(){stride=null;},active(){return !!stride;}};
}
function animateSlice(layer,pose){
  const {p,z}=layer;
  if(p.id!=='player')return layer;
  const weight=Math.min(1,z/25);
  return {...layer,p:{...p,x:p.x+weight*pose.swing,y:p.y-weight*pose.lift}};
}
if(typeof module==='object')module.exports={explorerMotion,animateSlice};
