extends Node2D
# Device events share the same command and hold path as keyboard input.
const ACTIONS={"confirm":KEY_ENTER,"cancel":KEY_ESCAPE,"guide":KEY_T,"skip":KEY_X,"previous":KEY_Q,"next":KEY_R,"menu":KEY_C,"bag":KEY_F,"left":KEY_LEFT,"right":KEY_RIGHT,"up":KEY_UP,"down":KEY_DOWN,"slower":KEY_MINUS,"faster":KEY_EQUAL}
const PAD={JOY_BUTTON_A:"confirm",JOY_BUTTON_B:"cancel",JOY_BUTTON_X:"skip",JOY_BUTTON_Y:"guide",JOY_BUTTON_START:"menu",JOY_BUTTON_BACK:"bag",JOY_BUTTON_LEFT_SHOULDER:"slower",JOY_BUTTON_RIGHT_SHOULDER:"faster",JOY_BUTTON_DPAD_LEFT:"left",JOY_BUTTON_DPAD_RIGHT:"right",JOY_BUTTON_DPAD_UP:"up",JOY_BUTTON_DPAD_DOWN:"down"}
var g
var active={}
var pad=false
var touch=false
func device(is_touch,is_pad):
 if touch==is_touch and pad==is_pad:return
 touch=is_touch
 pad=is_pad
 last_mode=""
 update_layout()
 queue_redraw()
 g.hud.queue_redraw()
var zones=[]
var last_canvas=Vector2i.ZERO
var last_mode=""

func clear():
 active.clear()
 g.stop_repeat()
func connection(_device,connected):
 if not connected:
  clear()
  if pad:device(false,false)
func dispatch(source,action):
 var old=active.get(source,"")
 if old==action:return
 if old!="":
  active.erase(source)
  if not old in active.values():g.command(ACTIONS[old],false)
 if action!="":
  active[source]=action
  g.command(KEY_I if action=="bag" and g.mode=="battle" else ACTIONS[action],true)
func direction():
 var dir=Input.get_vector("ui_left","ui_right","ui_up","ui_down",.45)
 if Input.is_key_pressed(KEY_A):dir.x=-1
 if Input.is_key_pressed(KEY_D):dir.x=1
 if Input.is_key_pressed(KEY_W):dir.y=-1
 if Input.is_key_pressed(KEY_S):dir.y=1
 for action in active.values():
  match action:
   "left":dir.x=-1
   "right":dir.x=1
   "up":dir.y=-1
   "down":dir.y=1
 if abs(dir.y)>abs(dir.x):dir.x=0
 return dir
func cancel_down():
 return Input.is_key_pressed(KEY_ESCAPE) or "cancel" in active.values()

func update_layout():
 if not touch:return
 var size=g.get_window().content_scale_size
 var current="achievement" if g.hud.achievement_visible() else g.mode+g.dialogue_scene()
 if size==last_canvas and last_mode==current:return
 last_canvas=size
 last_mode=current
 zones=[]
 var x=size.x
 var y=size.y
 if current=="achievement" or g.mode in ["files","difficulty"]:
  queue_redraw()
  return
 if g.mode=="intro":
  zones.append([Rect2(x-222,6,216,84),"cancel","长按跳过"])
 elif g.mode=="talk" or (g.mode in ["battle","win","lost"] and g.events.scene!="" and g.dialogue_scene()!=""):
  zones.append([Rect2(88,y-90,148,52),"confirm","长按推进"])
 else:
  var bottom=y-88
  for i in 4:
   zones.append([Rect2(12+74*i,bottom,70,68),["left","up","down","right"][i],["←","↑","↓","→"][i]])
  zones.append([Rect2(x-104,bottom,94,68),"confirm","确认"])
  zones.append([Rect2(x-208,bottom,94,68),"cancel","返回"])
  if g.mode in ["battle","systems","bag","shop","talents"]:
   zones.append([Rect2(326,bottom,74,68),"previous","上一"])
   zones.append([Rect2(406,bottom,74,68),"next","下一"])
  if g.mode=="battle":zones.append([Rect2(x-312,bottom,94,68),"bag","物品"])
  if g.mode=="field":zones.append([Rect2(x-312,bottom,94,68),"menu","队伍"])
 queue_redraw()
func _draw():
 if not touch:return
 for z in zones:
  var rect=z[0]
  draw_rect(rect,Color("102032db"))
  draw_rect(rect,Color("f2cd8588"),false,1.)
  draw_string(g.hud.font,rect.position+Vector2(0,rect.size.y*.6),z[2],HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,20,g.hud.GOLD)
func handle(e):
 if (e is InputEventKey or e is InputEventMouseButton) and e.pressed and e.device!=InputEvent.DEVICE_ID_EMULATION:
  device(false,false)
 if e is InputEventJoypadButton and PAD.has(e.button_index):
  device(false,true)
  dispatch("pad%d/%d"%[e.device,e.button_index],PAD[e.button_index] if e.pressed else "")
  return true
 if e is InputEventJoypadMotion and e.axis in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT]:
  var trigger="trigger%d/%d"%[e.device,e.axis]
  if e.axis_value>.65:
   device(false,true)
   dispatch(trigger,"previous" if e.axis==JOY_AXIS_TRIGGER_LEFT else "next")
  elif e.axis_value<.35:dispatch(trigger,"")
  return true
 if e is InputEventJoypadMotion and e.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:
  var slot="stick%d/%d"%[e.device,e.axis]
  var dirs=["left","right"] if e.axis==JOY_AXIS_LEFT_X else ["up","down"]
  if abs(e.axis_value)>.55:
   device(false,true)
   dispatch(slot,dirs[int(e.axis_value>0)])
  elif abs(e.axis_value)<.35:dispatch(slot,"")
  return true
 if e is InputEventScreenTouch or e is InputEventScreenDrag:
  if not touch:
   device(true,false)
   if e is InputEventScreenTouch and e.pressed:return true
  update_layout()
  var slot="finger"+str(e.index)
  if e is InputEventScreenTouch and (not e.pressed or e.canceled):
   dispatch(slot,"")
   return true
  if g.mode=="difficulty":
   if e is InputEventScreenTouch:g.difficulty.pointer(g,e.position)
   return
  if g.mode=="files":
   if e is InputEventScreenTouch:g.slots.pointer(g,e.position)
   return true
  if g.mode=="mirror_confirm" and e is InputEventScreenTouch and g.hud.skin.choice_at(e.position,2,g.sel)>=0:
   return g.story_choice_click(e.position)
  if e is InputEventScreenTouch and g.lessons.awakening.active(g) and e.position.y<g.get_window().content_scale_size.y-88:
   if not g.field_menu.pointer(g,e.position):g.lessons.awakening.pointer(g,e.position)
   return true
  var action=""
  for z in zones:
   if z[0].has_point(e.position):action=z[1]
  if e is InputEventScreenDrag and action not in ["left","right","up","down"]:
   if active.get(slot,"") in ["left","right","up","down"]:dispatch(slot,"")
   return true
  dispatch(slot,action)
  return true
 return false
