extends SceneTree
func _initialize():
 var tile=Image.load_from_file("res://verification/phoenix_source.png")
 # The red channel holds the coverage of the luminous flame.
 tile.convert(Image.FORMAT_RGBA8)
 var pixels=tile.get_data()
 for j in range(0,pixels.size(),4):
  var r=pixels[j]
  pixels[j+3]=clampi(r-6,0,249)
  if r>6:
   pixels[j]=255
   pixels[j+1]=mini(255,pixels[j+1]*255/r)
   pixels[j+2]=mini(255,pixels[j+2]*255/r)
 tile=Image.create_from_data(tile.get_width(),tile.get_height(),false,Image.FORMAT_RGBA8,pixels)
 assert(tile.save_png("res://art/battle/phoenix_fire.png")==OK)
 quit()
