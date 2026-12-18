extends SceneTree
func _initialize():
 var town=preload("res://scripts/field_town.gd").new()
 var data=JSON.parse_string(FileAccess.get_file_as_string("res://art/field/layout.json"))["3"].layers
 town.prepare(3,73,data)
 for k in [7*73+44,8*73+52,9*73+52,7*73+58]:
  print(data[k]," => ",town.cleared.get(k))
 for x in range(43,63):
  if x not in [52,53]:assert(town.cleared[7*73+x]==1)
 for x in [51,54]:assert(town.cleared[8*73+x]==71)
 assert(town.cleared[8*73+52]==3)
 assert(town.cleared[9*73+52]==13)
 print("Town surfaces OK")
 quit()

