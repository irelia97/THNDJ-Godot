"""Run RGSS sprite timing in a separate test directory. No desktop input."""
from pathlib import Path
import sys,zlib,shutil,json,subprocess
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'tools'))
from src import game,root,scripts
out=root/'verification'/'rgss-064'
out.mkdir(exist_ok=True)
assert out.resolve().parent==root/'verification'
for folder in ('Data','sysdata','save'):
    assert not (out/folder).is_symlink() and (out/folder).resolve().parent==out.resolve()
for folder in ('Data','sysdata','Graphics','Audio','Extra','txt','Scripts'):
    if (game/folder).is_dir() and not (out/folder).exists():
        shutil.copytree((root.parent/'P0-fresh-test' if folder=='sysdata' else game)/folder,out/folder)
(out/'save').mkdir(exist_ok=True)
for file in game.iterdir():
    if file.suffix.lower() in ('.dll','.ttf','.ocx'):shutil.copy2(file,out/file.name)
shutil.copy2(game/'Game.exe',out/'Review.exe')
(out/'Review.ini').write_bytes((game/'Game.ini').read_bytes().replace(b'Scripts.rxdata',b'Review.rxdata'))
shutil.copy2(root/'verification/manual-win/battlesave.rxdata',out/'edge.rxdata')
(out/'edge.mode').write_text('review')
shutil.copy2(game/'Game.ini',out/'Game.ini')
log=out/'edge-review.log'
log.write_bytes(b'')
av=Path('verification/av27.rb').read_text('utf8')
intro=Path('verification/edge27.rb').read_text('utf8').split('class Interpreter')[0]
av=av.replace('  alias av_se se_play','  def bgm_play(*a);end\n  def bgs_play(*a);end\n  def me_play(*a);end\n  alias av_se se_play')
av=av[:av.index('   h=$g_api.hwnd')]+av[av.index('   Graphics.frame_rate'):]
av=av.replace('   av_se(file,vol,pitch)','   # Record cue without sending audio to the desktop.')
av=av[:av.index('   [[2,0]')]+'''   ids=File.read("ids.txt").split(",").map{|x|x.to_i}
   ids.each do |id|
    unit=actors[0]
    $game_temp.animeuser=unit
'''+av[av.index('     $av_id=id'):]
av=av[:av.index('      Graphics.update')]+'''      Graphics.update if frame%20==0
     end
     data[3].each{|s|s.visible=false}
     $av_id=nil
   end
'''+av[av.index('   Edge27.log "done"'):]
(out/'ids.txt').write_text(','.join(json.load(open('assets/combat.json',encoding='utf8'))['fx']))
if '--enemy' in sys.argv:av=av.replace('unit=actors[0]','unit=enemy')
def block(x):
    n=len(x).to_bytes((len(x).bit_length()+7)//8,'little')
    return bytes([len(n)])+n+x
data=(game/'Data/Scripts.rxdata').read_bytes()
old=scripts[377][2]
main=zlib.decompress(old).replace(b'$g_api.SetKBDHK',b'# no desktop hotkey')
packed=zlib.compress((intro+'\n'+av+'\n').encode()+main)
assert data.count(block(old))==1
(out/'Data/Review.rxdata').write_bytes(data.replace(block(old),block(packed)))
startup=subprocess.STARTUPINFO()
startup.dwFlags|=subprocess.STARTF_USESHOWWINDOW
startup.wShowWindow=1
subprocess.run([str(out/'Review.exe')],cwd=out,startupinfo=startup,timeout=65,check=True)
lines=log.read_bytes().splitlines()
print(len(lines),lines[-1][:250] if lines else 'empty')
assert lines and b'"done"' in lines[-1]
shutil.copyfile(log,'verification/traces/rgss-064'+('-enemy' if '--enemy' in sys.argv else '')+'.log')
