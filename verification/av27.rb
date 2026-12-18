# Fixture uses the original Sprite_Battler animation and Audio implementations.
module Audio
 class << self
  alias av_se se_play
  def se_play(file,vol=100,pitch=100)
   av_se(file,vol,pitch)
   Edge27.log ["audio",$av_id,$av_frame,file,vol,pitch] if $av_id
  end
 end
end
class Scene_Battle
 def update
  begin
   h=$g_api.hwnd
   pid=[0].pack("L")
   Win32API.new("user32","GetWindowThreadProcessId","lp","l").call(h,pid)
   raise "wrong window" unless pid.unpack("L")[0]==Win32API.new("kernel32","GetCurrentProcessId","","l").call
   Win32API.new("user32","SetWindowPos","lllllll","l").call(h,-1,0,0,0,0,19)
   Graphics.frame_rate=40
   Graphics.transition(0)
   Graphics.full_transition(2)
   $game_system.bgm_stop
   vp=Viewport.new(0,0,640,480)
   vp.z=999999
   back=Sprite.new(vp)
   back.bitmap=Bitmap.new(640,480)
   back.bitmap.fill_rect(0,0,640,480,Color.new(32,40,56))
   back.z=-1000
   actors=$game_party.actors
   enemy=$game_troop.enemies[0]
   Edge27.log ["volume",$game_settings.se_volume]
   [[2,0],[3,0],[4,0],[16,1],[25,1],[39,2],[332,3],[333,3]].each do |number,slot|
    user=slot==3 ? enemy : actors[slot]
    user.current_action.kind=1
    user.current_action.skill_id=number
    user.current_action.target_index=0
    $game_temp.animeuser=user
    skill=$data_skills[number]
    target=slot==3 ? actors[0] : (number==4 ? user : enemy)
    [[skill.animation1_id,user],[skill.animation2_id,target]].each do |id,unit|
     $av_id=id
     $av_frame=0
     a=$data_animations[id]
     sp=Sprite_Battler.new(vp,unit)
     sp.bitmap=Bitmap.new(1,1)
     sp.ox=0
     sp.oy=0
     sp.x=320
     sp.y=240
     sp.opacity=255
     sp.zoom_x=sp.zoom_y=1.0
     sp.visible=false
     sp.tone=Tone.new(0,0,0,0)
     sp.animation(a,true)
     data=sp.instance_variable_get(:@_animation).last
     raise "missing animation" unless data && data[0].id==id
     a.frame_max.times do |frame|
      $av_frame=frame
      if frame>0
       data[2]-=1
       sp.update_animation(data)
      end
      cells=data[3].select{|s|s.visible}.map{|s|[s.x,s.y,s.src_rect.x,s.src_rect.y,s.zoom_x,s.angle,s.mirror,s.opacity,s.blend_type]}
      Edge27.log ["cells",id,frame,cells]
      Graphics.update
      vp.update
      Graphics.update
      2.times {Graphics.update} if frame==0
      Screen.instance_variable_get(:@screen).call(0,0,640,480,"save/av-"+id.to_s+"-"+frame.to_s+".png",h,2)
      vp.update
     end
     data[3].each{|s|s.visible=false}
     $av_id=nil
    end
   end
   Edge27.log "done"
  rescue StandardError => e
   Edge27.log [e.message,e.backtrace[0,5]]
  end
  exit
 end
end
