// Rendering-independent expedition summary. This reads existing flags; nothing is stored.
function expeditionProgress(s) {
  const totals = {rooms: Object.keys(D.rooms).length, treasures: 0};
  const roomsVisited = Object.keys(D.rooms).filter(id => s.visits[id].length > 0).length;
  const items = inventory(s);
  totals.treasures = items.length;
  const treasuresRecovered = items.filter(item => item.done).length;
  const mainComplete = s.collected;
  const collectionComplete = treasuresRecovered === totals.treasures;
  const objective = mainComplete
    ? (collectionComplete ? 'All expedition treasures recovered.' : 'Recover the remaining optional treasures.')
    : s.opened
    ? (s.room === 'vault' ? 'Find and inspect the Sunstone.' : 'Enter the Sunstone vault.')
    : s.rubbings.amber && s.rubbings.jade
    ? 'Use both rubbings to solve the linked seal.'
    : s.rubbings.amber
    ? 'Record the Jade rubbing.'
    : s.rubbings.jade
    ? 'Record the Amber rubbing.'
    : 'Record the two rubbings.';
  return {mainComplete,collectionComplete,roomsVisited,treasuresRecovered,totals,objective};
}
