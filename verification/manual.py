from pathlib import Path
import sys,zlib,shutil,hashlib
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"tools"))
from src import root,game,scripts
out=root.parent/'P0-client'
assert out.resolve()!=game and (out/'Data').resolve()!=(game/'Data').resolve()
assert (out/'save').resolve()!=(game/'save').resolve()
backup=root/'verification'/'save5-backup'
backup.mkdir(exist_ok=True)
for f in ('Save5.rxdata','Save5.jpg'):
 if not (backup/f).exists():shutil.copy2(out/'save'/f,backup/f)
def size(n):
 b=n.to_bytes((n.bit_length()+7)//8,'little')
 return bytes([len(b)])+b
data=(game/'Data/Scripts.rxdata').read_bytes()
assert data==(out/'Data/Scripts.rxdata').read_bytes()
old=scripts[377][2]
body=zlib.decompress(old).replace(b'$g_api.SetKBDHK',b'# skip global keyboard hook')
raw=(root/'verification/manual.rb').read_bytes()+b'\n'+body
new=zlib.compress(raw)
assert data.count(size(len(old))+old)==1
packed=data.replace(size(len(old))+old,size(len(new))+new)
dest=out/'Data/Manual.rxdata'
dest.write_bytes(packed)
ini=(out/'Game.ini').read_bytes().replace(b'Scripts.rxdata',b'Manual.rxdata')
assert b'Scripts=Data\\Manual.rxdata' in ini
(out/'Manual.ini').write_bytes(ini)
shutil.copy2(out/'Game.exe',out/'Manual.exe')
sys.path.insert(0,str(root.parent))
from ndj_reader import Reader
assert len(Reader(dest).roots()[0])==len(scripts)
assert new in dest.read_bytes() and zlib.decompress(new)==raw
a=Reader(backup/'Save5.rxdata').roots()
assert a[10]['@map_id']==27 and a[3]['@data'][711] and a[4]['@data'][25]==20
print('Manual OK',hashlib.sha256((backup/'Save5.rxdata').read_bytes()).hexdigest())
