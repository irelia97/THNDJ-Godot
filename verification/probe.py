from pathlib import Path
import sys,zlib
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"tools"))
from src import root,scripts,game
out=root.parent/'P0-client'
assert out.resolve()!=game and (out/'Data').resolve()!=(game/'Data').resolve()
def size(n):
 b=n.to_bytes((n.bit_length()+7)//8,'little')
 return bytes([len(b)])+b
data=(game/'Data/Scripts.rxdata').read_bytes()
assert data==(out/'Data/Scripts.rxdata').read_bytes()
src=scripts[377][2]
body=zlib.decompress(src)
probe=(root/'verification/probe.rb').read_text('utf8').encode()
body=body.replace(b'$g_api.SetKBDHK',b'# omit desktop hotkey hook in test')
new=zlib.compress(probe+b'\n'+body)
assert data.count(size(len(src))+src)==1
(out/'Data/P0Probe.rxdata').write_bytes(data.replace(size(len(src))+src,size(len(new))+new))
(out/'P0Probe.ini').write_bytes((out/'Game.ini').read_bytes().replace(b'Scripts.rxdata',b'P0Probe.rxdata'))
(out/'P0Probe.exe').write_bytes((out/'Game.exe').read_bytes())
(out/'probe.mode').write_text(sys.argv[1])
