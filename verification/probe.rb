module P0
 MODE=File.read("probe.mode").strip
 LOG="probe-"+MODE+".log"
 File.open(LOG,"w"){|f| f.puts "RGSS "+RUBY_VERSION}
 def self.log(x)
  File.open(LOG,"a"){|f| f.puts [Graphics.frame_count,x].join(" ")}
 end
 def self.step
  @n=(@n||0)+1
  if !@pinned && $g_api && $g_api.hwnd!=0
   # Restrict this display option to the RGSS window owned by this test process.
   h=$g_api.hwnd
   pid=[0].pack("L")
   Win32API.new("user32","GetWindowThreadProcessId","lp","l").call(h,pid)
   if pid.unpack("L")[0]==Win32API.new("kernel32","GetCurrentProcessId","","l").call
    pos=Win32API.new("user32","SetWindowPos","lllllll","l")
    style=Win32API.new("user32","GetWindowLongA","ll","l")
    pos.call(h,-1,0,0,0,0,19)
    @pinned=(style.call(h,-20) & 8)!=0
    log "TOPMOST "+@pinned.to_s
   else
    log "Window ownership mismatch"
   end
  end
  id=$game_map ? $game_map.map_id : 0
  Graphics.frame_rate=100 if Graphics.frame_rate!=100
  now=[$scene.class.to_s,id]
  if now!=@last
   log now.inspect
   @last=now
   @since=0
  end
  @since+=1
  if MODE=="fresh" && id==1 && @since==1
   $game_settings.can_jump=false
   log "TEST initial can_jump=false"
  end
  if $game_switches && $game_variables && $game_party && $game_player
   st=[$game_player.x,$game_player.y,[1,14,678,710,711].map{|i|$game_switches[i] ? 1 : 0},[22,23,25,41].map{|i|$game_variables[i]},$game_party.item_number(46)]
   if st!=@st
    log "STATE "+st.inspect
    @st=st
   end
  end
  if $scene.is_a?(Scene_Battle)
   b=($game_party.actors+$game_troop.enemies).map{|u|[u.hp,u.sp,u.at,u.states]}
   if b!=@battle
    log "BATTLE "+[$game_temp.battle_troop_id,$game_temp.battle_turn,b].inspect
    @battle=b
   end
  end
  if $scene.is_a?(Scene_Map) && $game_variables[25]>=3 && $game_party.item_number(46)>0
   unless @book
    log "BOOK"
    @book=0
   end
   if !$game_system.map_interpreter.running? && $game_temp.common_event_id==0 && !$game_temp.message_window_showing
    if @book==2
     log "BOOK COMPLETE"
     exit
    end
    @book+=1
    $game_temp.common_event_id=435
    log "REQUEST 435 "+@book.to_s
   end
  end
  log "tick "+@n.to_s if @n%400==0
  if File.exist?("probe.stop") || @n>55000
   log "STOP"
   exit
  end
 end
 def self.book; @book; end
 def self.confirm
  return false unless @since && @since%5==0
  if $scene.is_a?(Scene_Title)
   win=$scene.instance_variable_get(:@command_window)
   win.index=0 if win
   return @since>80
  end
  return true if $scene.is_a?(Scene_Mode) || $scene.is_a?(Scene_Battle)
  return $scene.is_a?(Scene_Map) && ($game_temp.message_text!=nil || $game_temp.choice_max>0)
 end
end
module Input
 class << self
  alias p0press press?
  def press?(key)
   return true if key==Input::CTRL && $scene.is_a?(Scene_Map) && [2,3].include?($game_map.map_id) && $game_temp.choice_max==0
   false
  end
  def dir4
   return 0 unless $scene.is_a?(Scene_Map) && $game_map.map_id==2 && $game_variables[25]==1
   return 0 if $game_player.moving? || $game_system.map_interpreter.running?
   pos=[$game_player.x,$game_player.y]
   return 0 if pos==[25,53]
   unless @path && @path[pos]
    q=[[pos,[]]]
    seen={pos=>true}
    @path={}
    until q.empty?
     a,path=q.shift
     x,y=a
     if a==[25,53]
      path.each{|u,d| @path[u]=d}
      break
     end
     [[2,0,1],[6,1,0],[4,-1,0],[8,0,-1]].each do |d,dx,dy|
      nxt=[x+dx,y+dy]
      next if seen[nxt] || !$game_player.passable?(x,y,d)
      seen[nxt]=true
      q<<[nxt,path+[[a,d]]]
     end
    end
   end
   @path.delete(pos) || 0
  end
  alias p0update update
  def update
   p0update
   P0.step
  rescue StandardError => e
   P0.log [e.message,e.backtrace[0,4]].inspect
   raise
  end
  def trigger?(key)
   return key==Input::B if $scene.is_a?(Scene_Task)
   key==Input::C && P0.confirm
  end
 end
end
class Interpreter
 alias p0execute execute_command
 def execute_command
  c=@list[@index]
  if c && @event_id!=41 && [101,102,121,122,126,201,231,241,242,245,301,355].include?(c.code)
   P0.log ["CMD",$game_map.map_id,@event_id,@index,c.code,c.parameters.inspect[0,100]].join(" ")
  end
  p0execute
 end
end
class Game_System
 alias p0bgm bgm_play
 def bgm_play(bgm=@playing_bgm)
  P0.log ["BGM",bgm.name,bgm.volume,bgm.pitch].join(" ") if bgm
  p0bgm(bgm)
 end
end

class Window_FUKI
 alias p0choice update
 def update
  if $game_map && $game_map.map_id==1 && $game_temp.choice_max==2 && self.index>=0
   self.index=P0::MODE!="skip" ? 1 : 0
  end
  self.index=P0.book-1 if P0.book && P0.book>0 && $game_temp.choice_max==2 && self.index>=0
  p0choice
 end
end
