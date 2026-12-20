extends SceneTree
func load_table(path):
 return JSON.parse_string(FileAccess.get_file_as_string("res://"+path+".json"))
func _initialize():
 var layout=load_table("art/field/layout")
 var game=load_table("assets/game")
 var stage=load_table("assets/stage")
 var detail=preload("res://scripts/field_detail.gd").new()
 var hits={}
 var count=0
 for i in stage.size():
  var r=game.route[i]
  var key=str(int(r[0]))
  if not layout.has(key):continue
  detail.prepare(int(r[0]),int(game.maps[key].w),layout[key].layers)
  for line in stage[i][1]:
   var actors=stage[i][1][line][1]
   for id in actors:
    var a=actors[id]
    var p=Vector2(a[0]+.5,39.5-a[1] if i==14 and id in ["18","19"] else a[1]+.5)
    count+=1
    for prop in detail.props:
     if prop[0] not in ["rooms","beds","wares","furnish","edo","market","goods","depths"]:continue
     var d=prop[2]-p
     if absf(d.x)>prop[3]*.395 or d.y<.06 or d.y>prop[4]*.91:continue
     var tag=str([i,r[5],id,a[2],p,prop[0],prop[1],prop[2],prop[5]])
     if not hits.has(tag):hits[tag]=[]
     hits[tag].append(int(line)+1)
 for tag in hits:print(tag," ",hits[tag].min(),"-",hits[tag].max())
 print("Checked ",count," positions, ",hits.size()," candidates")
 quit()
