# Isolated RGSS test. Only changes fixture inputs, not the outcome handlers.
module Edge27
 def self.log(value)
  File.open("edge-"+File.read("edge.mode").strip+".log","a"){|f| f.puts [Graphics.frame_count,value].inspect}
 end
 def self.start
  $game_temp=Game_Temp.new
  File.open("edge.rxdata","rb"){|f| Scene_Retry.new.read_save_data(f)}
  CheckCheat.initData
  $game_map=Game_Map.new
  $game_player=Game_Player.new
  $game_map.setup(28)
  $game_player.moveto(9,16)
  $game_temp.battle_troop_id=27
  $game_temp.battle_can_escape=false
  $game_temp.battle_can_lose=true
  $game_temp.map_bgm=$game_system.playing_bgm
  $game_temp_data.preload_load
  $scene=Scene_Battle.new
  log ["start",$game_variables[41],$game_party.item_number(372)]
 end
end
module Input
 class << self
  alias edge_update update
  def update
   edge_update
   @steps=(@steps||0)+1
   Graphics.frame_rate=100
   if @steps%200==1
    Edge27.log [$scene.class.to_s,@steps]
   end
   if @steps>3000
    Edge27.log "timeout"
    exit
   end
  end
  def trigger?(key)
   key==Input::C && (@steps||0)%5==0
  end
  def press?(key); false; end
  def repeat?(key); trigger?(key); end
 end
end
class Scene_Title
 def update
  Edge27.start
 rescue StandardError => e
  Edge27.log [e.message,e.backtrace[0,5]]
  exit
 end
end
class Interpreter
 alias edge_exec execute_command
 def execute_command
  c=@list[@index]
  if c && [126,340,122].include?(c.code) && $game_temp.battle_turn>=19
   Edge27.log ["command",c.code,c.parameters,$game_temp.battle_turn,$game_troop.enemies[0].hp]
  end
  edge_exec
 end
end
class Scene_Battle
 alias edge_run main
 def main
  edge_run
 rescue StandardError => e
  Edge27.log [e.message,e.backtrace[0,5]]
  exit
 end
 alias edge_start action_start
 def action_start(u)
  unless @edge
   @edge=true
   mode=File.read("edge.mode").strip
   $game_troop.enemies[0].hp=1 unless mode=="alive"
   $game_temp.battle_turn=19
   $game_variables[30]=1
   @turn_cnt={"early"=>0,"cross"=>2,"alive"=>3}[mode]
   Edge27.log ["armed",u.id,@turn_cnt]
  end
  edge_start(u)
 end
 alias edge_refresh refresh_phase
 def refresh_phase(u)
  Edge27.log ["before",$game_temp.battle_turn,@turn_cnt,$game_troop.enemies[0].hp]
  edge_refresh(u)
  Edge27.log ["after",$game_temp.battle_turn,@turn_cnt,$game_troop.enemies[0].hp]
 end
 alias edge_end battle_end
 def battle_end(result)
  Edge27.log ["result",result,$game_temp.battle_turn,$game_variables[30],$game_variables[41],$game_party.item_number(372),$game_switches[18]]
  exit
 end
end



