extends RefCounted
# Facing right in the sheet. Each pair keeps the same scale and rear toe
# offset while the front foot steps forward. Third point is the guard.
const BLUE=[
 [Rect2(99,11,432,609),Vector2(316,614),Vector2(386,313),618.],
 [Rect2(663,57,484,563),Vector2(881,614),Vector2(978,324),618.]]
const WHITE=[
 [Rect2(91,626,444,618),Vector2(314,1238),Vector2(386,938),625.],
 [Rect2(657,672,502,573),Vector2(880,1239),Vector2(987,943),625.]]
static var atlas
static func texture():
 if atlas==null:
  var image=preload("res://scripts/hd_image.gd").art("res://art/battle/sword_ready.png")
  image.fix_alpha_edges()
  image.generate_mipmaps()
  atlas=ImageTexture.create_from_image(image)
 return atlas
