"""Run pure JS P06 inspection against actual atlas alpha, not a browser."""
from pathlib import Path
from PIL import Image
import tempfile,subprocess
r=Path(__file__).resolve().parents[1]
with tempfile.TemporaryDirectory() as tmp:
 for p in (r/'assets').glob('*-atlas.png'):
  (Path(tmp)/(p.stem+'.raw')).write_bytes(Image.open(p).getchannel('A').tobytes())
 subprocess.run(['node',str(r/'tools/audit_p06.cjs'),tmp],cwd=r,check=True)
