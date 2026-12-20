"""Trace reads from game scripts in an isolated temporary Godot project."""
import os, sys, shutil, tempfile, subprocess, re, concurrent.futures
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'verification/logs/asset-trace'
ENGINE=os.environ.get('GODOT') or shutil.which('godot') or 'E:/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe'
HOOK="""extends RefCounted
static var seen={}
static func record(path):
 if path is String and path.begins_with("res://") and not seen.has(path):
  seen[path]=true
  print("READ|",path.substr(6))
 return path
"""
LOADERS={'image':'Image.load_from_file','ogg':'AudioStreamOggVorbis.load_from_file','wav':'AudioStreamWAV.load_from_file','mp3':'AudioStreamMP3.load_from_file','data':'FileAccess.get_file_as_string'}
TESTS={'check':'--normal','chapter_two':'--test-transitions --fish','map_projection':'','interlude_save':'','chapter_party_art':'','chapter_two_art':'','heroine_dialogue':'','dialogue_check':'','ring_check':'--ring-test','chapter_staging':'','shop_edges':'','chapter_two_rules':'','chapter_audio':'--test-sound','field_decor':'','all_skills':'','title_ink':'','nao_rooms':''}

def run():
 OUT.mkdir(parents=True,exist_ok=True)
 (ROOT.parent/'outputs').mkdir(exist_ok=True)
 with tempfile.TemporaryDirectory(dir=ROOT.parent/'outputs',prefix='resource-check-') as tmp:
  d=Path(tmp)
  for folder in ['scripts','tests','art','assets','config','dialogue_font','hd_ch1','fx3','shaders','text','verification/saves']:
   shutil.copytree(ROOT/folder,d/folder)
  for folder in ['logs','reports','traces']:(d/'verification'/folder).mkdir()
  for name in ['main.tscn','default_bus_layout.tres']:shutil.copyfile(ROOT/name,d/name)
  config=(ROOT/'project.godot').read_text('utf8')
  (d/'project.godot').write_text(re.sub('config/custom_user_dir_name=.*','config/custom_user_dir_name="TH813-Audit-'+d.name+'"',config),'utf8')
  for path in (d/'scripts').rglob('*.gd'):
   data=path.read_text('utf8')
   for key,call in LOADERS.items():
    data=data.replace(call+'(','preload("res://trace.gd").'+key+'(')
   data=data.replace('image.load(path)','image.load(preload("res://trace.gd").record(path))')
   path.write_text(data,'utf8')
  (d/'trace.gd').write_text(HOOK+''.join(f'static func {k}(path):\n var value={fn}(path)\n if value!=null:record(path)\n return value\n' for k,fn in LOADERS.items()),'utf8')
  # Run the real pack filters against the copy. Replace only the binary writer.
  gd=(ROOT/'tools/chapter_pack.gd').read_text('utf8').replace('var pack=PCKPacker.new()','''class ListOnly:
 func pck_start(_target):return OK
 func add_file(path,_source):
  print("PACK|",path.substr(6))
  return OK
 func flush():return OK
var pack=ListOnly.new()''')
  (d/'tools').mkdir()
  shutil.copyfile(ROOT/'tools/lossless.json',d/'tools/lossless.json')
  (d/'pack.gd').write_text(gd,'utf8')
  def execute(name):
   display=['--position','9000,9000'] if name=='party_review' else ['--headless']
   args=[ENGINE,*display,'--audio-driver','Dummy','--path',str(d),'--script','pack.gd' if name=='pack' else f'tests/{name}.gd','--quit-after','3500','--']
   args+= [d.as_posix()] if name=='pack' else TESTS.get(name,'').split()
   log=OUT/(name+'.log')
   with log.open('wb') as f:
    try:subprocess.run(args,stdout=f,stderr=subprocess.STDOUT,timeout=220,creationflags=getattr(subprocess,'CREATE_NO_WINDOW',0))
    except subprocess.TimeoutExpired:f.write(b'\nTIMEOUT\n')
   lines=log.read_text('utf8',errors='replace').splitlines()
   print(name,sum(x.startswith('READ|') for x in lines),[x for x in lines if 'ERROR' in x or 'TIMEOUT' in x][:2],lines[-1:] ,flush=True)
  execute('pack')
  if '--preview' in sys.argv:execute('party_review')
  execute('heroine_dialogue')
  if 'Heroine dialogue OK' not in (OUT/'heroine_dialogue.log').read_text('utf8'):raise RuntimeError('see heroine_dialogue.log')
  selected=set(sys.argv[1:])-{'--preview'}
  with concurrent.futures.ThreadPoolExecutor(2) as pool:
   list(pool.map(execute,[t for t in TESTS if t!='heroine_dialogue' and (not selected or t in selected)]))
if __name__=='__main__':run()
