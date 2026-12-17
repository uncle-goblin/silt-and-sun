const motion=explorerMotion(), reduced=matchMedia('(prefers-reduced-motion: reduce)');
let queued=null, idleAt=0;
function stop(){
  queued=null;
  motion.finish();
  path=[];
  walkAt=0;
  dirty=true;
}
function settle(){
  if(motion.active()||path.length||queued!==null){
    keys.clear();
    stop();
    render();
  }
}
function advance(next,t){
  if(!reduced.matches)motion.begin(state,next,t);
  state=next;
  walkAt=t+motion.duration;
  dirty=true;
}
function move(dir,t=performance.now()){
  path=[];
  if(motion.active()&&t<walkAt){queued=dir;return;}
  queued=null;
  const next=E.relative(state,dir,angle);
  if(next===state){
    walkAt=t+motion.duration;
    message('Blocked by stone or chamber edge.');
    return;
  }
  advance(next,t);
}
function walk(target){
  const next=E.route(state,target);
  if(next===null){message('That tile is blocked or outside the chamber.');return;}
  queued=null;
  path=next;
  if(!motion.active())walkAt=0;
  dirty=true;
}
function frame(t){
  const dt=last===null?0:Math.min(.05,(t-last)/1000);
  last=t;
  const dir=Number(keys.has('e'))-Number(keys.has('q'));
  if(dir)setAngle(angle+dir*90*dt);
  const k=[...keys].reverse().find(k=>Object.hasOwn(moves,k));
  if(t>=walkAt){
    if(queued!==null||k)move(queued??moves[k],t);
    else if(path.length){
      const next=E.step(state,path[0]);
      if(next===state){stop();message('Route blocked.');}
      else{advance(next,t);path.shift();}
    }
  }
  const idle=layered&&!reduced.matches&&renderQuality!=='economy';
  if(dirty||motion.active()||(idle&&t>=idleAt)){
    render();
    idleAt=t+100;
  }
  requestAnimationFrame(frame);
}
reduced.addEventListener('change',()=>{motion.finish();dirty=true;});
