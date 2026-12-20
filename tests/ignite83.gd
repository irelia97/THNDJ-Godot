extends "res://tests/ring_check.gd"

func run():
 seed(813)
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://fx_test_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 cfg.save(g.SAVE+".device")
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 b=g.combat
 g.muted=true
 g.set_process(false)
 g.set_process_unhandled_input(false)
 g.title.hide()
 setup(15,13)
 g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
 g.fight()
 g.events.scene=""
 b.state.who=0
 b.ring.reset(g)
 b.tracks.clear()
 b.pending_views.clear()
 b.pending_turns.clear()
 b.events.clear()
 b.elapsed=0.
 var foe=b.state.foes[0]
 foe.hp=99999
 foe.maxhp=99999
 foe.ranks[22]=1
 var hero=b.state.team[0]
 var skill=b.db.skills["3"]
 b.sequence(hero,[foe],skill,true)
 print("Burn state ",foe.effects," tracks ",b.tracks.size())
 for tr in b.tracks:print("Track ",tr.id," ",tr.at," - ",tr.end_tick)
 assert(foe.effects.has("22") and foe.has("curse_damage"))
 var end=b.next_tick()
 assert(end>0)
 var active=foe.duplicate(true)
 var fire=g.artwork(g.media.battle_fx[str(int(b.db.burn_fx))].texture)
 for tick in end:
  b.elapsed=tick/40.
  assert(not b.burn_visible(foe) and b.burn_visible(active))
  b.update_fx(g.hud)
  assert(not b.slots.any(func(s):return s.visible and s.texture==fire))
 b.elapsed=end/40.
 b.update_fx(g.hud)
 assert(b.slots.any(func(s):return s.visible and s.texture==fire))
 assert(b.burn_visible(foe))
 b.sequence(hero,[foe],skill,true)
 assert(b.burn_visible(foe))
 # The second hit still has a scheduled pre-impact view. Dispel after it lands.
 b.elapsed=b.next_tick()/40.
 assert(b.burn_visible(foe))
 b.ai.remove_state(foe,"22")
 assert(not b.burn_visible(foe))
 print("Burn timing OK ",end)
 g.queue_free()
 await process_frame
 quit()
