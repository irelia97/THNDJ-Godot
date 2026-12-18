from pathlib import Path
import sys,zlib,subprocess
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"tools"))
from src import game,root,scripts
d=root.parent/"P0-client"
for name in ("Data","save","sysdata"):
 assert (d/name).resolve().parent==d.resolve() and d.resolve()!=game.resolve()
raw=(game/'Data/Scripts.rxdata').read_bytes()
assert raw==(d/'Data/Scripts.rxdata').read_bytes()
def block(x):
 n=len(x).to_bytes((len(x).bit_length()+7)//8,"little")
 return bytes([len(n)])+n+x
probe=(root/'verification/probe.rb').read_bytes().replace(b'File.read("probe.mode").strip',b'"skip"').replace(b'"probe-"+MODE',b'"tutorial-"+MODE')
label='fresh' if '--fresh' in sys.argv else 'skip'
if label=='fresh':probe=probe.replace(b'MODE="skip"',b'MODE="fresh"')
if label=='fresh':
 probe=probe.replace(b'\r\n',b'\n')
 probe=probe.replace(b'  p0choice\n',b'  self.index=1 if $scene.is_a?(Scene_Battle) && $game_temp.battle_troop_id==1 && $game_temp.choice_max==2 && self.index>=0\n  p0choice\n')
probe=probe.replace(b'     log "BOOK COMPLETE"',b'''     log "FINAL "+[$game_party.gold,$game_party.actors.map{|a|[a.id,a.level,a.exp,a.hp,a.sp]},[1,4,7,46,102].map{|id|$game_party.item_number(id)},$game_switches[26],$game_self_switches[[2,22,"A"]],$game_system.save_disabled].inspect
     h=$g_api.hwnd
     pid=[0].pack("L")
     Win32API.new("user32","GetWindowThreadProcessId","lp","l").call(h,pid)
     if pid.unpack("L")[0]==Win32API.new("kernel32","GetCurrentProcessId","","l").call
      4.times {Graphics.update}
      Screen.instance_variable_get(:@screen).call(0,0,640,480,"save/p0-"+MODE+".png",h,2)
     end
     log "BOOK COMPLETE"''')
trace=(root/'verification/manual.rb').read_bytes()
trace=trace.replace(b'    write("BEGIN"',b'    write("PARTY",[$game_party.gold,[1,4,7,46,102].map{|id|$game_party.item_number(id)}])\n    write("BEGIN"')
old=scripts[377][2]
new=zlib.compress(probe+b'\n'+trace+b'\n'+zlib.decompress(old).replace(b'$g_api.SetKBDHK',b'# disable desktop hook'))
assert raw.count(block(old))==1
(d/'Data/Tutorial.rxdata').write_bytes(raw.replace(block(old),block(new)))
(d/'Tutorial.ini').write_bytes((d/'P0Probe.ini').read_bytes().replace(b'P0Probe.rxdata',b'Tutorial.rxdata'))
(d/'Tutorial.exe').write_bytes((d/'Game.exe').read_bytes())
logs=d/'BattleLogs'
before=set(logs.glob('*.log'))
p=subprocess.Popen([str(d/'Tutorial.exe')],cwd=d)
print(p.pid,flush=True)
assert p.wait(timeout=900)==0
log=d/f'tutorial-{label}.log'
assert log.read_text('utf8').strip().endswith('BOOK COMPLETE')
trace,=set(logs.glob('*.log'))-before
for path,suffix in [(trace,'battle.log'),(log,'route.log'),(d/f'save/p0-{label}.png','book.png')]:
 (root/f'verification/client-{label}-{suffix}').write_bytes(path.read_bytes())
