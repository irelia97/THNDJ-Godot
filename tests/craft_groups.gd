extends "res://tests/island_review.gd"

func menu_shot(label):
 if DisplayServer.get_name()=="headless":return
 g.title.hide()
 g.hud.show()
 g.hud.queue_redraw()
 await process_frame
 await process_frame
 await RenderingServer.frame_post_draw
 assert(root.get_texture().get_image().save_webp("res://verification/reports/review-"+label+".webp",true,.98)==OK)

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://craft-groups.json"
 root.add_child(g)
 g.set_process(false)
 var f=FileAccess.open(g.SAVE,FileAccess.WRITE)
 f.store_string(FileAccess.get_file_as_string("res://verification/saves/v2-interlude.json"))
 f.close()
 g.restore()
 g.muted=true
 g.town.place(29,6,49,8)
 await shot("stairs")
 for x in [9,10]:
  for y in range(44,48):
   var k=x+y*60
   var occ=g.passages.occupancy(g)
   assert(g.passages.can_walk(g,k,k+60,occ) and g.passages.can_walk(g,k+60,k,occ),str([x,y]))
 var s=g.combat.state
 var sys=g.sys
 s.recipes=[0]
 sys.open("物品制作")
 g.field_menu.focus=g.field_menu.CONTENT
 g.player_key(KEY_TAB)
 g.player_key(KEY_TAB)
 assert(sys.craft_group==2 and sys.rows().is_empty())
 await menu_shot("craft-empty")
 s.recipes=range(sys.db.recipes.size())
 sys.open("物品制作")
 var total=sys.recipe_ids().size()
 var sizes=[]
 for group in 4:
  assert(sys.craft_group==group)
  sizes.append(sys.rows().size())
  await menu_shot("craft-%d"%group)
  g.player_key(KEY_TAB)
 print("Craft groups ",sizes)
 assert(sizes==[total,total-11,5,6] and sys.craft_group==0)
 g.kit.pointer(sys.craft_group_rect(2).get_center())
 assert(sys.rows().has("鲁米拉斯盾") and sys.rows().has("墨镜"))
 g.kit.pointer(Vector2(170,173+46+12))
 assert(sys.index==1)
 g.player_key(KEY_TAB)
 assert(sys.index==0 and sys.rows().size()==6 and sys.recipe_ids().size()==total)
 var recipe=sys.db.recipes[sys.craft_ids()[0]]
 for need in recipe.needs:s.loot[need[0]]=need[1]*3
 var old=g.kit.count(recipe.name)
 g.player_key(KEY_RIGHT)
 assert(sys.quantity==2)
 g.player_key(KEY_ENTER)
 assert(sys.confirming)
 g.player_key(KEY_ENTER)
 assert(g.kit.count(recipe.name)==old+2)
 var prior_note=sys.note
 g.player_key(KEY_C)
 assert(g.kit.count(recipe.name)==old+2 and sys.note==prior_note)
 for need in recipe.needs:assert(s.loot[need[0]]==need[1])
 g.player_key(KEY_ESCAPE)
 assert(g.field_menu.focus==g.field_menu.GROUPS)
 g.player_key(KEY_LEFT)
 assert(sys.craft_group==2 and sys.quantity==1)
 g.player_key(KEY_ENTER)
 assert(g.field_menu.focus==g.field_menu.CONTENT)
 g.player_key(KEY_ESCAPE)
 g.player_key(KEY_ESCAPE)
 assert(g.field_menu.focus==g.field_menu.TABS)
 print("Craft categories and island stairs OK")
 g.queue_free()
 await process_frame
 quit()
