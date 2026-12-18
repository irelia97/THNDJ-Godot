from pathlib import Path
import sys,zlib,shutil
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"tools"))
from src import game,root,scripts
out=root.parent/'P0-fresh-test'
assert out.resolve()!=game and not (out/'Data').is_symlink()
assert (out/'Data').resolve().parent==out.resolve() and (out/'save').resolve().parent==out.resolve()
def block(x):
    n=len(x).to_bytes((len(x).bit_length()+7)//8,'little')
    return bytes([len(n)])+n+x
data=(game/'Data/Scripts.rxdata').read_bytes()
old=scripts[377][2]
main=zlib.decompress(old).replace(b'$g_api.SetKBDHK',b'# disable hotkey hook')
packed=zlib.compress((root/'verification/edge27.rb').read_bytes()+b'\n'+((root/'verification/av27.rb').read_bytes()+b'\n' if '--av' in sys.argv else b'')+main)
assert data.count(block(old))==1
(out/'Data/Edge27.rxdata').write_bytes(data.replace(block(old),block(packed)))
(out/'Edge27.ini').write_bytes((out/'Game.ini').read_bytes().replace(b'Scripts.rxdata',b'Edge27.rxdata'))
shutil.copy2(out/'Game.exe',out/'Edge27.exe')
shutil.copy2(root/'verification/manual-win/battlesave.rxdata',out/'edge.rxdata')
