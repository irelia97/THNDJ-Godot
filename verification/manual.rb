# RGSS 1.8.1. Observe only. No input replacement or clock changes.
module ManualTrace
 def self.write(tag,data)
  return if @failed
  unless @file
   Dir.mkdir("BattleLogs") unless File.directory?("BattleLogs")
   name="BattleLogs/"+Time.now.strftime("%Y%m%d-%H%M%S")
   @file=File.open(name+".log","ab")
  end
  @file.puts [Graphics.frame_count,tag,data.inspect].join(" ")
 rescue StandardError
  @failed=true
 end
 def self.active
  $scene.is_a?(Scene_Battle) && !@failed
 end
 def self.action(u)
  a=u.current_action
  [u.is_a?(Game_Actor),u.id,u.index,a.kind,a.basic,a.skill_id,a.item_id,a.target_index,a.forcing]
 rescue StandardError
  nil
 end
 def self.snapshot
  if active
   unless @inbattle
    @inbattle=true
    write("BEGIN",[$game_temp.battle_troop_id,$game_switches[711],$game_variables[25]])
   end
   units=($game_party.actors+$game_troop.enemies).map do |u|
    [u.id,u.hp,u.sp,u.at,u.rt,u.rtp,u.states.dup,u.instance_variable_get(:@states_turn).dup,u.phase]
   end
   row=[$game_temp.battle_turn,units]
   if row!=@last
    write("FRAME",row)
    @last=row
   end
  elsif @inbattle
   write("END",$scene.class.to_s)
   @inbattle=false
   @last=nil
  end
  @file.flush if @file
 rescue StandardError => ex
  write("ERROR",ex.message)
 end
end
module Kernel
 alias manual_trace_rand rand
 def rand(*args)
  n=manual_trace_rand(*args)
  ManualTrace.write("RAND",[args,n]) if ManualTrace.active
  n
 end
 private :rand,:manual_trace_rand
 module_function :rand
end
module Input
 class << self
  alias manual_trace_update update
  def update
   value=manual_trace_update
   ManualTrace.snapshot
   value
  end
 end
end
class Scene_Battle
 alias manual_trace_start action_start
 def action_start(u)
  ManualTrace.write("ACTION",ManualTrace.action(u))
  manual_trace_start(u)
 end
end
