"""Run selected, unmodified calculation blocks from the pinned MOD in CRuby/WASI."""
import sys,subprocess,json,zlib,random,hashlib
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"tools"))
from src import scripts,root,db
state_data=[[row["hit_rate"],row["cant_evade"]] if row else None for row in db("States")]
def lines(i,a,b):
 return '\n'.join(zlib.decompress(scripts[i][2]).decode().splitlines()[a-1:b])+'\n'
rng=random.Random(813)
cases=[]
for n in range(512):
 cases.append([rng.randrange(1,100),rng.randrange(-100,401),rng.randrange(0,501),rng.randrange(1,2001),rng.randrange(1,500),rng.randrange(1,700),rng.randrange(500),rng.randrange(500),rng.randrange(-200,800),rng.choice([0,50,100,200]),rng.choice([-100,0,50,100,150]),rng.randrange(0,100),rng.randrange(1,25),rng.randrange(4),rng.randrange(4),rng.choice([0,154]),rng.randrange(100),rng.choice([0,50,100]),rng.randrange(3)])
for n,x in enumerate(cases):
 x.extend([[[],[29,286],[135,293],[307,392,321],[29,318,321],[338,296],[383,384,386],[406,173]][n%8],[[],[1],[10,1],[1,2],[1,9],[6,1],[9],[8]][n%8]])
for x in cases:
 x.extend([rng.choice([[],[21],[28],[196,306],[390,312],[425]]),rng.choice([[],[69],[113],[472]]),rng.choice([[],[122],[168],[122,168]]),rng.choice([[],[20],[37],[43],[20,37],[37,43]]),rng.choice([1,199,200,201,760,1000]),rng.randrange(2),rng.randrange(20,101),rng.choice([0,10,35]),rng.choice([1,5,13,20,30])])
for x in cases:
 x.extend([rng.choice([2,12,20,47]),rng.randrange(3),rng.randrange(4),rng.randrange(4),rng.choice([[],[90],[91],[92],[173],[230]]),rng.randrange(1,5)])
items=db("Items")
item_rows=[[items[i][k] for k in "id recover_hp recover_sp recover_hp_rate recover_sp_rate variance element_set".split()] for i in [*range(1,9),*range(103,110)]]
# Select actual action records by enemy ID. Ruby reads its own skill values.
combat=json.loads(Path('assets/combat.json').read_text('utf8'))
enemies=db("Enemies")
skills=db("Skills")
ids=sorted({e['id'] for group in combat['groups'].values() for e in group})
action_fields='kind basic skill_id condition_turn_a condition_turn_b condition_hp condition_level condition_switch_id rating'.split()
ai_cases={i:[[a[k] for k in action_fields] for a in enemies[i]['actions']] for i in ids}
skill_ids={a[2] for actions in ai_cases.values() for a in actions if a[2]}
ai_skills={i:[skills[i][k] for k in ['sp_cost','atk_f','occasion','element_set']] for i in skill_ids}
ruby="""require 'json'
"""+lines(101,112,148)+"""
"""+lines(101,23,23)+lines(101,46,59)+lines(101,93,107)+lines(132,126,132)+"""
class Display
 def get_battler_sprite(u);self;end
 def damage(*args);end
end
Scene_Battle=Display
Action=Struct.new(:kind,:skill_id)
$scene=Display.new
$幻月符文状态编号=99
State=Struct.new(:hit_rate,:cant_evade,:options)
$data_states=JSON.parse('"""+json.dumps(state_data)+"""').map{|x| x && State.new(*x,{})}
srand(813)
class Unit
 attr_accessor :critical,:critical_bonus,:hp,:maxhp,:guard,:draws
 def maxsp;500;end
"""+lines(11,310,316)+"""
 def sp;@sp;end
 def guarding?;guard;end
 def cant_evade?;states.any?{|k| $data_states[k].cant_evade};end
 def rand(bound)
  v=Kernel.rand(bound.to_i)
  draws.push([bound.to_i,v])
  v
 end
"""+lines(101,34,35)+lines(101,240,258)+lines(101,263,293)+lines(101,328,348)+lines(101,365,367)+lines(101,404,428)+"""
 def settle(battler,weight)
  self.damage[battler]=self.damage[battler]*weight/20
"""+lines(120,590,608)+lines(101,1241,1253)+"""
  [damage[battler],sp]
 end
 attr_accessor :current_action,:states_turn
 def trial(attacker,user,skill,base,weight)
  user.current_action=Action.new(skill ? 1 : 0,skill&.id)
  $data_skills={skill&.id=>skill}
  $replay_target=self
  self.draws=[]
  self.critical={};self.critical_bonus={};self.sp=290
  self.damage[user]=base
  effective=false
  if skill.nil?
"""+lines(101,482,585)+"""
   end
  else
"""+lines(101,763,891)+"""
   end
  end
  hit_ok=hit_result || user.state?(ABSOLUTE_HIT_STATE)
  [draws,hit_ok,critical[user]||false,damage[user],hit_ok ? settle(user,weight) : [0,sp]]
 end
 attr_accessor :level,:atk,:str,:dex,:agi,:int,:pdef,:mdef,:weapon_id,:id,:weapon_type,:damage,:talents,:inherent_eva,:factor
 def can_use_talent?; is_a?(Game_Actor); end
 def is_talent_actor?; false; end
 def talent_lv(n); (@talents||{}).fetch(n,0); end
 attr_accessor :states
 def state?(id); (@states||[]).include?(id); end
 def element_rate(id); [9,11,13].include?(id) ? 150 : 100; end
 def elements_correct(elements); @factor; end
 def element_set; []; end
 def new_final_level; 99; end
 def curve; @actor_id=1; make_exp_list; @exp_list[1..99]; end
"""+lines(101,27,30)+lines(101,68,90)+lines(101,298,323)+lines(101,373,399)+lines(143,52,65)+lines(132,164,172)+"""
 def basic(attacker)
"""+lines(101,446,474)+"""
  self.damage[attacker]
 end
 def cast(user,skill)
"""+lines(101,673,753)+"""
  self.damage[user]
 end
end
class Game_Actor<Unit;end
class Game_Enemy<Unit;end
module Talent
 extend self
 def 天赋基础属性变更时效果(u,k,v);v;end
 def rand(n);$replay_target.rand(n);end
"""+lines(253,328,398)+lines(253,173,195)+lines(253,206,229)+lines(253,272,294)+lines(253,305,318)+lines(255,90,99)+lines(257,36,43)+lines(259,155,162)+lines(261,64,70)+lines(254,126,139)+lines(254,216,229)+lines(257,228,242)+lines(258,28,34)+lines(259,88,97)+lines(261,106,112)+lines(258,160,168)+lines(257,152,168)+lines(253,237,260)+lines(254,12,18)+lines(259,37,43)+lines(261,24,30)+"""
end
SPEND_ALL_SP_SKILL={47=>1.0}
class Skill
 attr_accessor :options,:id,:hit,:variance,:eva_f
 def initialize(power,f)
  @power=power;@sp_cost=100;@f=f;@id=47
 end
 attr_accessor :element_set
"""+lines(103,1089,1100)+"""
 def atk_f;@f;end
 def pdef_f;100;end
 def mdef_f;50;end
 def str_f;40;end
 def dex_f;10;end
 def agi_f;35;end
 def int_f;75;end
"""+lines(134,65,107)+"""
end
$data_actors=[nil,Struct.new(:exp_basis,:exp_inflation).new(50,50)]
$游戏流程变量编号=25
cases="""+json.dumps(cases)+"""
rows=cases.each_with_index.map do |x,n|
 lv,atk,str,dex,agi,int,pdef,mdef,power,f,factor,progress,enemy_level,fire,melt,w,eva,eva_f,kind=x
 a=n.even? ? Game_Actor.new : Game_Enemy.new
 e=n.even? ? Game_Enemy.new : Game_Actor.new
 a.level=lv;a.atk=atk;a.str=str;a.dex=dex;a.agi=agi;a.int=int;a.id=n%5+1
 a.talents={"炽热御制"=>fire,"护体溶解"=>melt}
 a.sp=progress*3;a.weapon_id=w;a.weapon_type=[2.8];a.inherent_eva=eva
 e.factor=factor;e.pdef=pdef;e.mdef=mdef;e.damage={}
 $game_variables={25=>progress}
 s=Skill.new(power,f)
 a.states=x[19];s.element_set=x[20]
 s.options={"u"=>([nil,[53,80,50],[-15,35,25]][kind])}
 values=[e.basic(a),e.cast(a,s),s.sp_cost(a),a.base_critical_rate,a.eva(eva_f),a.exp_deteriorated(a,enemy_level,133).round]
 s.id=x[30]
 a.talents.merge!({"熔岩之怒"=>x[31],"愤怒爆焰"=>x[31],"不朽灭罪"=>x[31],"潮汐法力"=>x[32],"星辰坠落"=>x[33],"星空专注"=>x[32],"幻想光波"=>x[33]})
 a.states_turn=Hash.new(x[35])
 a.states=x[21]+x[23]+x[34];a.maxhp=1000;a.hp=x[25]
 e.states=x[22]+x[24];e.guard=x[26]==1;e.agi=agi;e.inherent_eva=eva;e.level=enemy_level;e.weapon_id=0
 s.hit=x[27];s.variance=x[28];s.eva_f=eva_f
 [x,values,[e.trial(a,a,nil,values[0],x[29]),e.trial(a,a,s,values[1],x[29])]]
end
class Unit
 def exist?;hp>0;end
 def dead?;hp<=0;end
 def is_soul_link_state?;state?(19);end
 def hp=(hp)
"""+lines(125,49,50)+"""
 end
"""+lines(101,177,237)+"""
end
links=256.times.map do |n|
 group=Array.new(2+rand(3)) do
  u=Game_Actor.new
  u.maxhp=100+rand(5000)
  u.hp=n%11==0 ? u.maxhp : 1+rand(u.maxhp)
  u.damage={};u.states=[19];u.draws=[]
  u
 end
 amount=[0,1,-1,rand(8000),-rand(8000),group.sum(&:hp),rand(16000)+0.75,-rand(8000)-0.5][n%8]
 target=group.last
 $soul_link_mates=group[0...-1]
 target.damage[:source]=amount
 target.soul_link_damage_effect(:source)
 [group.map{|u|[u.hp,u.maxhp]},amount,target.draws,group.map{|u|u.damage.fetch(:source,0)}]
end
rest=128.times.map do |n|
 battler=Game_Actor.new
 battler.maxhp=500+rand(5000);battler.level=1+rand(99)
 battler.hp=n%13==0 ? 0 : 1+rand(battler.maxhp)
 battler.sp=rand(501)
 before=[battler.hp,battler.sp,battler.maxhp,battler.maxsp,battler.level]
"""+lines(132,350,359)+"""
 [before,[battler.hp,battler.sp]]
end
"""+lines(306,8,8)+"""
$道具专精状态ID=[195]
$game_party=Struct.new(:game_round).new(0)
Thing=Struct.new(:id,:recover_hp,:recover_sp,:recover_hp_rate,:recover_sp_rate,:variance,:element_set)
class Unit
 attr_accessor :recover_hp,:recover_sp
"""+lines(306,17,37)+lines(101,1209,1213)+"""
 def item_result(user,item)
  self.recover_hp={};self.recover_sp={}
"""+lines(101,1026,1086)+"""
  [recover_hp[user],recover_sp[user]]
 end
end
items="""+json.dumps(item_rows)+""".map{|row|Thing.new(*row)}
meds=300.times.map do |n|
 u=Game_Actor.new;t=Game_Actor.new
 u.states=[[],[195],[195,200],[201]][rand(4)]
 t.states=[[],[199],[199,201],[199,200]][rand(4)]
 u.level=1+rand(99);u.atk=rand(500);t.maxhp=300+rand(5000)
 t.factor=[-100,0,50,100,150][rand(5)];t.guard=rand(2)==1
 item=items[n%items.length]
 [[item.id,u.states,t.states,u.level,u.atk,t.maxhp,t.factor,t.guard],t.item_result(u,item)]
end
food=120.times.map do |n|
 actor=Game_Actor.new
 $game_party.game_round=n/30
 count=1+n%30
 actor.drug_resistance(110)
 actor.setResistance(110,count)
 origin=[9,25,150,500][n%4]
 [origin,count,n/30,actor.get_percent(origin,actor.getActualEffect(110))]
end
class Unit
 attr_accessor :at
 def clear_counter(flag);@did=false;end
 def make_counter_attack(*args);@did=true;end
 def try_counter(rate)
  @counter_flag=true;@counter_target=[nil,nil];@counter_rate=rate
  counter_attack
  @did
 end
"""+lines(194,199,216)+"""
end
def refresh_at(battler,maximum)
 @max=maximum
"""+lines(99,1999,2001)+"""
 battler.at
end
counter_cases=256.times.map do |n|
 u=n%3==0 ? Game_Enemy.new : Game_Actor.new
 u.id=n.even? ? 5 : 3;u.dex=rand(2100);u.maxhp=1;u.hp=n%17==0 ? 0 : 1
 u.draws=[];rate=[0,50,100][n%3];ok=u.try_counter(rate)
 at=rand(24001);u.at=at
 [u.is_a?(Game_Actor),u.id,u.dex,u.hp,rate,u.draws[0][1],ok,at,refresh_at(u,8000)]
end
module XRXS
"""+lines(117,30,40)+"""
end
module Talent
 def 天赋技能消耗修正(user,skill);skill.cost;end
end
DataSkill=Struct.new(:cost,:atk_f,:occasion,:element_set)
$data_skills=JSON.parse('"""+json.dumps(ai_skills)+"""').map{|k,v|[k.to_i,DataSkill.new(*v)]}.to_h
$data_system=Struct.new(:elements).new(Array.new(5000,""))
"""+json.dumps([[i,n] for i,n in enumerate(db('System')['elements']) if n.startswith("AIST")])+""".each{|i,n|$data_system.elements[i]=n}
$game_temp=Struct.new(:in_battle,:battle_turn).new(true,1)
$game_party=Struct.new(:max_level).new(1)
Candidate=Struct.new(:kind,:basic,:skill_id,:condition_turn_a,:condition_turn_b,:condition_hp,:condition_level,:condition_switch_id,:rating,:idx)
class Selection
 attr_accessor :kind,:basic,:skill_id
 def clear;@kind=nil;@basic=nil;@skill_id=nil;end
 def decide_random_target_for_enemy;end
end
class Game_Enemy
 attr_accessor :actions,:restriction,:actions_performed
 def inputable?;restriction<=1;end
"""+lines(13,13,40)+lines(99,3007,3113)+"""
end
templates=JSON.parse('"""+json.dumps(ai_cases)+"""').to_a
choices=256.times.map do |n|
 id,options=templates[n%templates.size]
 mob=Game_Enemy.new;mob.current_action=Selection.new;mob.actions_performed={}
 mob.actions=options.each_with_index.map{|row,i|Candidate.new(*row,i)}
 mob.maxhp=100;mob.hp=1+rand(100);mob.sp=rand(501);mob.states=[];mob.draws=[]
 mob.restriction=[0,0,0,1,4][n%5]
 $game_switches=Hash.new(n.even?);$game_party.max_level=1+rand(20)
 $game_temp.battle_turn=1+rand(12)
 trials=3.times.map do
  mob.draws=[];mob.make_action
  a=mob.current_action
  [mob.draws,a.kind.nil? ? [] : [a.kind,a.basic,a.skill_id],mob.actions_performed.map{|k,v|[k.idx,v]}.select{|k,v|v>0}]
 end
 [id,mob.hp,mob.sp,mob.restriction,n.even?,$game_party.max_level,$game_temp.battle_turn,trials]
end
module XRXS19
"""+lines(120,136,141)+"""
end
module XRXS
"""+lines(117,11,26)+lines(117,47,49)+"""
end
$data_system.elements="""+json.dumps(db('System')['elements'][:31],ensure_ascii=False)+"""
Effect=Struct.new(:id,:str_f,:dex_f,:agi_f,:int_f,:atk_f,:pdef_f,:mdef_f,:base,:element_set) do
 def power(actor);base;end
end
effects="""+json.dumps([[skills[i][k] for k in "id str_f dex_f agi_f int_f atk_f pdef_f mdef_f power element_set".split()] for i in (2,22,35)])+""".map{|v|Effect.new(*v)}
class Game_Enemy
 attr_accessor :damage_sp
 def special(battler,skill,value,has_special_hp_state)
  self.damage={battler=>value};self.damage_sp={}
"""+lines(120,501,514)+"""
  case skill.id
  when 2
"""+lines(120,652,663)+"""
  when 35
"""+lines(120,693,698)+"""
  end
"""+lines(120,715,734)+"""
  [damage[battler].to_i,sp]
 end
end
DamageFlags=Struct.new(:hp_damage,:sp_damage)
extra=300.times.map do |n|
 user=Game_Actor.new;target=Game_Enemy.new;skill=effects[n%3]
 user.atk=rand(500);user.maxhp=5000;user.hp=1+rand(5000);user.str=rand(600);user.int=rand(600);user.agi=rand(600);user.dex=rand(600)
 target.pdef=rand(300);target.mdef=rand(300);target.sp=rand(501)
 user.current_action=DamageFlags.new(XRXS.element_percent(skill.element_set,"HP伤害"),XRXS.element_percent(skill.element_set,"SP伤害"))
 value=rand(8000)-3000+(n%4)*0.25
 inputs=[skill.id,user.atk,user.hp,user.str,user.int,user.agi,user.dex,target.pdef,target.mdef,target.sp,value,n.even?]
 [inputs,target.special(user,skill,value,n.even?)]
end
module Talent
 extend self
"""+lines(253,328,398)+lines(256,253,259)+lines(258,56,62)+"""
end
LimitState=Struct.new(:maxhp_rate,:maxsp_rate,:options)
$data_states=JSON.parse('"""+json.dumps({k:[v['maxhp_rate'],v['maxsp_rate'],v['options']] for k,v in combat['states'].items() if int(k) in (24,25,168,169)})+"""').transform_keys(&:to_i).transform_values{|r| LimitState.new(*r)}
class LimitProbe
 MAXHP_LIMIT=999999
 MAXSP_LIMIT=999999
 attr_reader :hp,:sp,:base_maxhp,:base_maxsp,:current_action
 def can_use_talent?;true;end
 def talent_lv(name);name=="生存法则" ? @life : @mana;end
"""+lines(143,264,311)+"""
 def run(h,s,x,y,k,l,m)
  @base_maxhp=h;@base_maxsp=s;@hp=x;@sp=y;@life=l;@mana=m
  @maxhp_plus=@maxsp_plus=0;@states=[k];@states_turn={k=>1}
  old_maxhp=h;old_maxsp=s
"""+lines(133,401,410)+"""
  [maxhp,maxsp,hp,sp]
 end
end
limits=256.times.map do |i|
 h=1+rand(5000);s=1+rand(3000)
 args=[h,s,i%8==0 ? 0 : rand(h),rand(s),[24,25,168,169][i%4],rand(4),rand(4)]
 [args,LimitProbe.new.run(*args)]
end
JSON.generate([Game_Actor.new.curve,rows,links,rest,meds,food,counter_cases,choices,extra,limits])

"""
subprocess.run(['node','verification/reference.cjs'],input=ruby.encode(),check=True)
print('Ruby cases:',len(cases),'source SHA256:',hashlib.sha256(ruby.encode()).hexdigest())
