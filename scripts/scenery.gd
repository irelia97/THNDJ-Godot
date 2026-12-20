extends RefCounted
# Map-space feet. Optional solids share the same anchor as their collision.
const GARDEN=[
 [12,39.35,60.88,1.57],[13,38.69,60.95,1.07],[13,43.84,60.83,1.4],
 [12,44.28,61.13,1.58],[13,45.01,61.13,.86],[13,38.18,65.41,1.27],
 [12,39.5,67.94,1.47],[13,39.06,67.06,.97],[13,45.94,67.58,1.14],
 [12,51.17,64.91,1.43],[13,50.66,65.03,1.14],
 [12,45.49,14.7,1.67],[12,51.46,14.7,1.67],[13,44.83,14.8,1.22],
 [13,52.14,14.81,1.29],[13,49.99,16.59,1.12],
 [13,17.39,39.36,1.37],[13,14.91,39.05,.84],[12,17.57,37.25,1.57],
 [12,22.26,43.66,1.61],[13,21.69,43.73,.98],[13,26.99,44.92,1.25],
 [12,22.18,63.77,1.54],[13,21.57,63.84,1.22],[13,25.65,63.75,1.3]]
const HOME=[
 [14,7.5,12.94,1.35],[14,18.5,12.94,1.35],[15,19.03,15.43,1.54]]
const HALL=[
 [11,8.5,15.94,2.08],[11,22.5,15.94,2.08],
 [9,10.5,26.94,1.26],[9,20.5,26.94,1.26],
 [8,12.5,29.94,1.77],[8,18.5,29.94,1.77]]
const HEIGHT=[.92,1.,.98,.77,1.16,.85,1.07,.78,1.21,.94,.92,1.26,1.19,.87,1.15,.95]

func prop(art,id,x,y,size,anchored=false):
 var pt=Vector2(x,y)
 # Dry grass, low agave, paving, flowers and the tea tray on furniture.
 if not anchored and id not in [1,2,7,13,15]:
  pt=art.decor_base(x,y,size*.75)
  if not pt.is_finite():return
 var h=size*HEIGHT[id]
 var bias=.18 if id<8 else (.87 if id==15 else .5)
 var shade=.48+.41*sin(x*1.77+y)
 art.quad("shadow",0,pt+Vector2(size*.065,.055),size*.87,size*.32,.5,.0,shade)
 art.quad("chapter_scenery",id,pt+Vector2(0,h*.089),size,h,1.,bias,shade)

func draw(art,g):
 var items=[]
 match g.map_id:
  29:items=GARDEN
  30:
   items=HOME
   art.quad("inlay",1,Vector2(18.88,16.95),4.78,3.63,.1,0.,.5)
  32:
   items=HALL
   art.quad("inlay",0,Vector2(15.5,18.33),4.66,4.34,.1,0.,.5)
   art.quad("inlay",0,Vector2(15.5,30.85),3.32,3.06,.1,0.,.5)
  36:
   # Optional details must never block the original desert paths.
   items=g.interlude.db.oasis.filter(func(row):return int(row[0]) in [1,2,7])
 for item in items:prop(art,int(item[0]),item[1],item[2],item[3])
