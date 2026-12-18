extends RefCounted
const MODES=["window","borderless","exclusive"]
const SIZES=[Vector2i.ZERO,Vector2i(1280,720),Vector2i(1366,768),Vector2i(1600,900),Vector2i(1920,1080),Vector2i(2560,1440),Vector2i(3440,1440),Vector2i(3840,2160)]
const DEFAULT_DISPLAY=1 # Window.MODE_FULLSCREEN, non-exclusive
var display=DEFAULT_DISPLAY
var resolution=0
var fullscreen=1
var skill_details=0
var voice=100
var locale="zh_CN"
var path=""
var dirty=true

func open(filename):
 path=filename
 skill_details=0
 display=DEFAULT_DISPLAY
 dirty=true
 var cfg=ConfigFile.new()
 if cfg.load(path)!=OK:return
 for item in [["display",2],["resolution",SIZES.size()-1],["fullscreen",2],["voice",100],["skill_details",1]]:
  var n=cfg.get_value("platform",item[0],get(item[0]))
  if n is int:set(item[0],clampi(n,0,item[1]))
 fullscreen=maxi(1,fullscreen)
 var language=cfg.get_value("platform","locale","zh_CN")
 if language is String:locale=language

func persist():
 var cfg=ConfigFile.new()
 for k in ["display","resolution","fullscreen","voice","locale","skill_details"]:
  cfg.set_value("platform",k,get(k))
 return cfg.save(path)==OK

func dimensions(canvas,limit):
 var requested=canvas if resolution==0 else SIZES[resolution]
 var ratio=minf(1.,minf(float(limit.x)/requested.x,float(limit.y)/requested.y))
 return Vector2i(Vector2(requested)*ratio)

func apply(window,canvas):
 var changed=window.content_scale_size!=canvas
 if changed:window.content_scale_size=canvas
 if not dirty and not (changed and display==0 and resolution==0):return
 dirty=false
 if DisplayServer.get_name()=="headless" or OS.has_feature("mobile"):return
 var target=[Window.MODE_WINDOWED,Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN][display]
 if window.mode!=target:window.mode=target
 if display==0:
  window.borderless=false
  var area=DisplayServer.screen_get_usable_rect(window.current_screen)
  var margin=(window.get_size_with_decorations()-window.size).max(Vector2i(12,40))
  window.size=dimensions(canvas,area.size-margin)
  window.move_to_center()

func options(t):
 var size=SIZES[resolution]
 return [t.ui("display",{"mode":t.ui(MODES[display])}),t.ui("window_size",{"size":t.ui("auto") if not resolution else "%d × %d"%[size.x,size.y]}),t.ui("language",{"locale":locale}),t.ui("volume",{"level":voice}),t.ui("skill_detail_on" if skill_details else "skill_detail_off")]

func change(g,index,step):
 match index:
  6:
   display=posmod(display+step,3)
   if display:fullscreen=display
   dirty=true
  7:
   resolution=posmod(resolution+step,SIZES.size())
   dirty=true
  8:
   var languages=g.texts.languages()
   locale=languages[posmod(languages.find(locale)+step,languages.size())]
   g.content.select(locale)
   g.dialogue.token=""
  9:voice=clampi(voice+step*10,0,100)
  10:skill_details=1-skill_details
  11:
   display=0 if display else fullscreen
   dirty=true
 if not persist():
  g.notice=g.texts.ui("device_error")
  g.until=g.clock+2
