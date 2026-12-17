function expeditionSlots(codec, storage) {
  function key(slot) {
    if (!['1','2','3','auto'].includes(slot)) throw Error('Unknown slot');
    return codec.SAVE_KEY + (slot === '1' ? '' : '-' + slot);
  }
  function read(slot) {
    const raw = storage.getItem(key(slot));
    if (raw !== null) codec.decode(raw);
    return raw;
  }
  function write(slot, state, angle, expected) {
    const raw = codec.encode(state, angle);
    if (storage.getItem(key(slot)) !== expected) throw Error('Save changed. Load it first.');
    storage.setItem(key(slot), raw);
    return raw;
  }
  return {read,write};
}
if(typeof module==='object') module.exports=expeditionSlots;
