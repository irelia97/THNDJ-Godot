"""Check source pack references without modifying existing authored records."""
import json,sys
from text_catalog import ROOT,read,sync
cfg=ROOT/"config"
assets=ROOT/"assets"

def check(ok,msg):
    if not ok:raise ValueError(msg)
def file(name):
    check(isinstance(name,str) and (assets/name).is_file() and (assets/name).resolve().parent==assets,name)

def verify(add=False):
    sync(add)
    combat=read(assets/"combat.json")
    target=cfg/"battle_fx.json"
    effects=read(target)
    missing=combat["fx"].keys()-effects.keys()
    if add and missing:
        for key in sorted(missing):
            tex,frames,position,sounds=combat["fx"][key]
            effects[key]=dict(texture=tex,frames=frames,position=position,sounds=sounds,flashes=combat["flashes"][key],hue=combat["hues"][key],cell_size=192,columns=5,scale=1,opacity=1,offset=[0,0],pitch=1,volume=1)
        target.write_text(json.dumps(effects,ensure_ascii=False,indent=1)+"\n","utf8")
    check(combat["fx"].keys()<=effects.keys(),str(missing))
    for key,v in effects.items():
        file(v["texture"])
        check(v["columns"]>=1 and v["cell_size"]>=1 and len(v["offset"])==2,key)
        check(0<=v["opacity"]<=1 and v["pitch"]>0 and v["volume"]>=0,key)
        for frame in v["frames"]:
            for cell in frame:check(len(cell)==8 and cell[7] in (0,1,2),key)
        for cue in v["sounds"]:
            check(len(cue)==5 and cue[2]>0,key)
            file(cue[1])
        for flash in v["flashes"]:check(len(flash)==8 and flash[2]>=0,key)
    a=read(cfg/"audio.json")
    for cue in [*a["tracks"].values(),*a["effects"].values()]:
        file(cue["file"])
        check(cue["pitch"]>0 and isinstance(cue["loop"],bool),cue)
    for track in [a["title"],a["map_default"],a["opening_map"],a["forest_ambient"],*a["intro"].values(),*a["map_bgs"].values(),*a["battle_bgs"].values()]:
        check(str(track) in a["tracks"],track)
    # Game.audio(-1) stops music for silent maps and BGS-only battles.
    for track in [*a["battle"].values(),*a["maps"].values()]:
        check(track==-1 or str(track) in a["tracks"],track)
    if (assets/"chapter_audio.json").exists():
        chapter=read(assets/"chapter_audio.json")
        for name in [*chapter["fx"].values(),*chapter["moves"].values()]:file(name)
        for groups in chapter["extra"].values():
            for group in groups.values():
                for _,code,args,_ in group:
                    if code in (249,250):check(args[0] in chapter["fx"] or args[0] in a["effects"],args)
    for key in [*a["title_sounds"],*a["hero_cues"].values()]:check(key in a["effects"],key)
    for prop in ("title_timeline","scene_timeline","chapter_wipe"):file(read(cfg/"animation.json")[prop])
    title=read(cfg/"title.json")
    for name in [*title["images"].values(),*title["videos"].values(),title["button_on"],title["button_off"]]:file(name)
    for btn in title["buttons"]:
        for name in btn.values():file(name)
    motion=read(cfg/"motion.json")
    for k in ["overlay_fps","title_fps","text_fade","chapter_wipe_seconds"]:check(motion[k]>0,k)
    score=read(cfg/"score.json")
    check(score["counts"] and score["notes"] and score["release"]>0 and score["attack"]>0,"score")
    for name in score["files"].values():file(name)
    check(read(cfg/"visual.json")["wipe_softness"]>0,"wipe")
    print("Presentation OK",len(effects),"effects",sum(len(v["frames"]) for v in effects.values()),"frames",sum(len(v["sounds"]) for v in effects.values()),"audio cues")

if __name__=="__main__":verify("--sync" in sys.argv)
