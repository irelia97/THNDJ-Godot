extends RefCounted
# Lossless expression residuals are RGBA bytes, never alpha-blended.
static func read(root,rows,key):
 var row=rows[key]
 var im=Image.load_from_file(root+row[0])
 if im==null or not row[-1] is Dictionary or not row[-1].has("xor"):return im
 var base_key=row[-1]["xor"]
 if not rows.has(base_key):return null
 var base=Image.load_from_file(root+rows[base_key][0])
 if base==null or base.get_size()!=im.get_size() or im.get_width()%2:return null
 base.convert(Image.FORMAT_RGBA8)
 im.convert(Image.FORMAT_RGBA8)
 var result=base.get_data().to_int64_array()
 var diff=im.get_data().to_int64_array()
 for i in result.size():result[i]=result[i]^diff[i]
 return Image.create_from_data(im.get_width(),im.get_height(),false,Image.FORMAT_RGBA8,result.to_byte_array())

# Atlas keys keep their logical PNG name in the original tables.
static func art(path:String)->Image:
 if path.ends_with(".png") and not FileAccess.file_exists(path):
  path=path.get_basename()+".webp"
 return Image.load_from_file(path)
