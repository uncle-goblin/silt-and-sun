// Included in the dungeon factory. Angles follow the room rotation control.
const dial = Object.freeze({
  room: 'court', prop: 'pillar', tolerance: 9,
  marks: Object.freeze([
    { angle: 0, clue: 'A full turn is 360°. Start at the seam where it ends.' },
    { angle: 90, clue: 'From the seam, turn forward a quarter circle.' },
    { angle: 270, clue: 'Face the mark opposite the second.' }
  ])
});
function dialEntry(s) {
  const n = s.secrets.dial ?? 0, done = n === dial.marks.length;
  return {name:'Amber Court pillar · optional', done,
    detail:done ? 'Scarab brooch recovered' :
      n + '/' + dial.marks.length + ' · Rotate and inspect. ' + dial.marks[n].clue};
}
function readDial(s, yaw) {
  const n = s.secrets.dial ?? 0, mark = dial.marks[n];
  if (!mark || !Number.isFinite(yaw) || Math.abs(R.delta(yaw, mark.angle)) > dial.tolerance)
    return {state:s, result:'dial'};
  return {state:{...s,secrets:{...s.secrets,dial:n+1}}, result:'dial'};
}
