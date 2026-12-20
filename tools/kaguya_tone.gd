extends SceneTree
# Run against the lossless dialogue export, never the runtime textures.
func _initialize():
 var args=OS.get_cmdline_user_args()
 var source=args[0]
 var dest=args[1]
 var files=DirAccess.get_files_at(source)
 DirAccess.make_dir_recursive_absolute(dest)
 var count=0
 for name in files:
  if not name.begins_with("hK2") or not name.ends_with(".png"):continue
  var im=Image.load_from_file(source.path_join(name))
  im.convert(Image.FORMAT_RGBA8)
  grade(im)
  assert(im.save_png(dest.path_join(name))==OK)
  count+=1
 print("Kaguya ",count)
 quit()

func grade(im):
 var width=im.get_width()
 var height=im.get_height()
 var data=im.get_data()
 for y in height:
  var v=float(y)/height
  var below=smoothstep(.615,.682,v)
  for x in width:
   var p=4*(y*width+x)
   if not data[p+3]:continue
   var u=absf((x-width*.5)/height)
   var r=float(data[p])
   var g=float(data[p+1])
   var b=float(data[p+2])
   var l=.2126*r+.7152*g+.0722*b
   # Isolate neutral violet strands. Exclude warm skin, red ribbons and blue drops.
   var hair=(1.-smoothstep(3.,17.,r-b))*(1.-smoothstep(18.,39.,b-r))*(1.-smoothstep(24.,44.,r-g))
   if hair<=0.:continue
   var face=smoothstep(.354,.421,v)*(1.-smoothstep(.126,.206,u))
   var clothes=below*(1.-smoothstep(.345,.397,u))
   var mask=hair*(1.-face)*(1.-clothes*smoothstep(82.,151.,l))
   if mask<=0.:continue
   var target=l*(.47+.30*smoothstep(25.,194.,l))
   var chroma=.42
   data[p]=roundi(lerpf(r,target+chroma*(r-l),mask))
   data[p+1]=roundi(lerpf(g,target+chroma*(g-l),mask))
   data[p+2]=roundi(lerpf(b,target+chroma*(b-l),mask))
 im.set_data(width,height,false,Image.FORMAT_RGBA8,data)
