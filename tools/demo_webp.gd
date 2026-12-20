extends SceneTree
# Prepare candidates from lossless masters only. Never re-encode XOR masks or their bases.
var jobs=[]
var dest
var next=0
var lock=Mutex.new()
func worker():
 while true:
  lock.lock()
  var i=next
  next+=1
  lock.unlock()
  if i>=jobs.size():return
  var job=jobs[i]
  var src=job[0]
  var path=dest.path_join(src+".webp")
  var im=Image.load_from_file("res://"+src)
  if im==null:continue
  if maxi(im.get_width(),im.get_height())>16383:
   job[3]=-1
   continue
  var bytes=im.save_webp_to_buffer(true,job[1])
  assert(not bytes.is_empty(),str(src))
  var check=Image.new()
  assert(check.load_webp_from_buffer(bytes)==OK and check.get_size()==im.get_size(),str(src))
  if bytes.size()>=job[2]:
   job[3]=-1
   continue
  var file=FileAccess.open(path,FileAccess.WRITE)
  assert(file.store_buffer(bytes))
  file.close()
  job[3]=bytes.size()

func queue(src,q):
 var file=FileAccess.open("res://"+src,FileAccess.READ)
 var size=file.get_length()
 if src.ends_with(".webp"):
  file.seek(12)
  if file.get_buffer(4).get_string_from_ascii()!="VP8L":return
 if size<48000:return
 DirAccess.make_dir_recursive_absolute(dest.path_join(src.get_base_dir()))
 jobs.append([src,q,size,0])

func legacy_jobs():
 var hd=JSON.parse_string(FileAccess.get_file_as_string("res://hd_ch1/index.json"))
 var exact={}
 for key in hd:
  var row=hd[key]
  if row[-1] is Dictionary and row[-1].has("xor"):
   exact[key]=true
   exact[row[-1].xor]=true
 for key in hd:
  var row=hd[key]
  if key in exact or row[4]!="neural":continue
  if key.begins_with("award_") or key.begins_with("ui_") or key.begins_with("menu") or key in ["p妖梦独白背景.jpg","earth_boulder.png"]:continue
  queue("hd_ch1/"+row[0],.93 if key.begins_with("a") else .96)
 for dir in ["art/battle","art/field","art/chronicle","art/dining","art"]:
  for f in DirAccess.get_files_at("res://"+dir):
   if f.ends_with(".png"):queue(dir+"/"+f,.96)
func _initialize():
 var args=OS.get_cmdline_user_args()
 dest=args[0]
 assert(not DirAccess.dir_exists_absolute(dest),"Use an empty new output path")
 DirAccess.make_dir_recursive_absolute(dest)
 if args.size()==2:
  var selected=JSON.parse_string(FileAccess.get_file_as_string(args[1]))
  for src in selected:
   if selected[src]>0:queue(src,selected[src])
 else:legacy_jobs()
 var threads=[]
 for i in 6:
  var thread=Thread.new()
  threads.append(thread)
  thread.start(worker)
 for thread in threads:thread.wait_to_finish()
 var manifest={}
 var saved=0
 for job in jobs:
  if job[3]==0:
   push_error("Encoding failed: "+job[0])
   quit(1)
   return
  if job[3]>0:
   manifest[job[0]]=job.slice(1)
   saved+=job[2]-job[3]
 var log_file=FileAccess.open(dest.path_join("manifest.json"),FileAccess.WRITE)
 log_file.store_string(JSON.stringify(manifest))
 log_file.close()
 print("Encoded ",manifest.size()," saved ",saved)
 quit()
