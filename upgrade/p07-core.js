/* Silt & Sun P07: pure navigation survey and atlas alpha/trim preparation. */
(function(root,factory){const api=factory();if(typeof module==='object'&&module.exports)module.exports=api;else root.SiltP07=api;})(globalThis,function(){'use strict';
const key=p=>`${p.x},${p.y}`;
function survey(engine,state){
  const queue=[{...state.player}],seen=new Set([key(state.player)]);
  for(let i=0;i<queue.length;i++){
    const a=queue[i];
    for(const [dx,dy] of [[0,-1],[1,0],[0,1],[-1,0]]){
      const b={x:a.x+dx,y:a.y+dy},k=key(b);
      if(!seen.has(k)&&engine.legal(a,b,state)){seen.add(k);queue.push(b);}
    }
  }
  const visited=new Set(state.visits[state.room]);
  return {reachable:seen,explored:queue.filter(p=>visited.has(key(p))).length,total:queue.length};
}
function prepareAtlas(meta,width,height,rgba){
  if(width!==meta.columns*meta.tileWidth||height!==meta.rows*meta.tileHeight||rgba.length!==width*height*4)throw Error('Invalid atlas pixels');
  const alpha=new Uint8Array(width*height);
  for(let i=0;i<alpha.length;i++)alpha[i]=rgba[4*i+3];
  const trims=[];
  for(let z=0;z<meta.layers;z++){
    const ox=z%meta.columns*meta.tileWidth,oy=Math.floor(z/meta.columns)*meta.tileHeight;
    let minX=meta.tileWidth,minY=meta.tileHeight,maxX=-1,maxY=-1;
    for(let y=0;y<meta.tileHeight;y++)for(let x=0;x<meta.tileWidth;x++){
      if(alpha[(oy+y)*width+ox+x]){minX=Math.min(minX,x);minY=Math.min(minY,y);maxX=Math.max(maxX,x);maxY=Math.max(maxY,y);}
    }
    if(maxX<0){trims.push(null);continue;}
    // Keep one transparent pixel around opaque content for interpolation.
    minX=Math.max(0,minX-1);minY=Math.max(0,minY-1);
    maxX=Math.min(meta.tileWidth-1,maxX+1);maxY=Math.min(meta.tileHeight-1,maxY+1);
    const w=maxX-minX+1,h=maxY-minY+1;
    trims.push({source:[ox+minX,oy+minY,w,h],dest:[minX-meta.pivot[0],minY-meta.pivot[1],w,h]});
  }
  return {width,height,alpha,trims};
}
function alphaAt(atlas,x,y){return Number.isInteger(x)&&Number.isInteger(y)&&x>=0&&y>=0&&x<atlas.width&&y<atlas.height?atlas.alpha[y*atlas.width+x]:0;}
function projection(p){const a=p.angle*Math.PI/180,c=Math.cos(a),s=Math.sin(a),sx=p.scale,sy=sx*p.meta.foreshortening;return {a:sx*c,b:sy*s,c:-sx*s,d:sy*c,invX:1/sx,invY:1/sy,cos:c,sin:s};}
function quality(name){return ({economy:{dpr:1,detail:false},balanced:{dpr:1.5,detail:true},high:{dpr:2,detail:true}})[name]||{dpr:1.5,detail:true};}
return {survey,prepareAtlas,alphaAt,projection,quality};});
