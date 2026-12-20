"""Run from TH813HD. Godot assertion failures can exit with status zero."""
import subprocess, sys, json, itertools
from pathlib import Path

def main(engine):
    import os
    os.chdir(Path(__file__).resolve().parents[1])
    for folder in ("logs","reports","traces"):
        (Path("verification")/folder).mkdir(exist_ok=True)
    for audit in ("original_events","mod_ch2_compare","ch2_deferred","reconcile_events"):
        subprocess.run([sys.executable, "-X", "utf8", "verification/"+audit+".py"], check=True)
    events_only = "--events" in sys.argv
    if not events_only:
        subprocess.run([sys.executable, "-X", "utf8", "verification/menu_audit.py"], check=True)
        subprocess.run([sys.executable, "-X", "utf8", "verification/audit.py"], check=True)
        subprocess.run([sys.executable, "-X", "utf8", "verification/passages_audit.py"], check=True)
        subprocess.run([sys.executable, "-X", "utf8", "verification/lesson_audit.py"], check=True)
        subprocess.run([sys.executable, "-X", "utf8", "verification/scene_audit.py"], check=True)
        subprocess.run([sys.executable, "-X", "utf8", "verification/town_order.py"], check=True)
        subprocess.run([sys.executable, "-X", "utf8", "verification/map_show_audit.py"], check=True)
        subprocess.run([sys.executable, "-X", "utf8", "verification/story_entry_audit.py"], check=True)
        subprocess.run([sys.executable, "-X", "utf8", "verification/field_audit.py"], check=True)
        subprocess.run([sys.executable, "-X", "utf8", "verification/reference.py"], check=True)
        subprocess.run([sys.executable, "-X", "utf8", "verification/win_trace.py"], check=True)
        subprocess.run([sys.executable, "-X", "utf8", "verification/book_routes.py"], check=True)
        subprocess.run([sys.executable, "-X", "utf8", "verification/tutorial_trace.py"], check=True)
        subprocess.run([sys.executable, "-X", "utf8", "verification/tutorial_trace.py","client-skip-battle"],check=True)
        subprocess.run([sys.executable, "-X", "utf8", "verification/tutorial_trace.py","client-fresh-battle"],check=True)
        subprocess.run([sys.executable, "-X", "utf8", "verification/p0_audit.py"],check=True)
        subprocess.run([sys.executable, "-X", "utf8", "tools/check_resources.py"], check=True)
        subprocess.run([sys.executable, "-X", "utf8", "verification/check_hd_effects.py"], check=True)
        subprocess.run([sys.executable, "-X", "utf8", "verification/check_effect_audio.py"], check=True)
    suites = [
        ("glass-shard","glass_shard",["Glass shard OK"]),
        ("reward-sound","reward_sound",["PCM event_loss","PCM event_gain","Reward sounds OK"]),
        ("desert-steps","desert_steps",["Desert encounters OK"]),
        ("quantity-gear","quantity_gear",["Equipment triggers OK 13","Quantity and weapons OK"]),
        ("visitors","visitor_check",["Visitors OK"]),
        ("forest-portal","forest_portal",["FOREST PORTAL OK"]),
        ("threshold-audio","threshold_audio",["Threshold sounds OK 8","Original reactions and facing OK"]),
        ("all-skills","all_skills",["All skills OK 138 effects 160"]),
        ("frontier-walk","frontier_walk",["Walk sheets OK"]),
        ("saloon","saloon",["Suite 0 field 27","Contest V25=29 OK"]),
        ("desert","desert",["Desert movement and settle OK","HD townspeople 9","Desert and town V25=26 OK"]),
        ("interlude","interlude_save",["Mirror hall roundtrip and nine equipment formulas OK","Chapter 2 opening both choices and reload OK"]),
        ("map-roundtrip","map_roundtrip",["Roundtrip counts 48 62 46","Map roundtrip OK"]),
        ("retry","retry_check",["Retry limits and restore OK","Hero and story exclusions OK"]),
        ("chests","chest_check",["Gold chest OK 011/22/1","Gold chest OK 026/5/1","Facing chest OK"]),
        ("cinema","cine_check",["Youmu tone and reset OK","Cinema checks OK"]),
        ("forest","forest_check",["Four steps OK","Signs and fish OK","Fade OK","Dinner seats OK","Stable conversation camera OK"]),
        ("test-transitions","scene_cut_check",["Transfer OK 7 -> 10","Transfer OK 10 -> 3","Transfer OK 3 -> 10","Transfer OK 10 -> 11","Door pairs OK","Meals OK","Recovery OK","Room transfer OK"]),
        ("street","street_check",["Chest OK 84","Street extras removed","Foliage OK","Exit OK 6 field","Exit OK 7 field","Exit OK 8 field","Auto story OK false","Auto story OK true"]),
        ("ui_layout","contact_capture_check",["Dialogue layout OK 5487","Contact display OK","Chapter timing OK","Map timing OK","Pose contacts OK"]),
        ("map_show","map_show_check",["Train OK","Movement OK","Blocked and through OK","Fog OK","Camera OK"]),
        ("field","field_check",["Gate order OK 13","Gate order OK 14","Honey branch OK -1","Honey branch OK 0","Honey branch OK 1","Eight independent side combinations OK","Permanent OK Map026/31/1","Permanent OK Map168/7/1","Bee escape wait and reentry OK","Temporary erase, escape, respawn and rewards OK","Recovery OK 7 devices 17 uses"]),
        ("resources","resources_check",["Resource overrides OK"]),
        ("platform","platform_check",["Platform extensions OK","Localized rows OK"]),
        ("passages","passages_check",["Passages OK 392728 directions 2514 pages","Page refresh and retry OK","Touch pages and crossing OK","Touch transfer OK"]),
        ("migration","save_check",["Save migration OK"]),
        ("score","score_check",["Score audio OK"]),
        ("dialogue","dialogue_check",["Dialogue reveal and skip OK"]),
        ("p1_menus","p1_menus",["P1 menus OK","Systems OK","Task thresholds OK","Bestiary OK","Boss title thresholds OK","Store stock isolation OK"]),
        ("speed","speed_check",["Independent speeds OK"]),
        ("client-fresh-battle","tutorial_check",["Tutorial replay OK 2 choices 37 hits"]),
        ("p0_choices","p0_choices",["P0 choice routes OK 24"]),
        ("client-skip-battle","tutorial_check",["Tutorial replay OK 2 choices 32 hits"]),
        ("tutorial","tutorial_check",["End tutorial 1 actions 7 total hits 17","End tutorial 2 actions 7 total hits 34","Tutorial replay OK 2 choices 34 hits"]),
        ("replay27","replay27",["Burn HP verified 467824","Burn HP verified 472272","Burn HP verified 475980","Troop 27 continuous replay OK 29 commands 76 boss hits 41 party hits","Continuous chapter OK 261 confirmations V25=22","Gallery, title, assist and chapter autosave OK"]),
        ("win", "win_check", ["Manual opening 72 casts 14 OK","Manual settlement OK score=15 timer=10","Unspent points and optional support OK","Troop 28 OK 104 lines skill 48 talents assists V25=24 restore OK","Room OK 79 lines 14 stock changes V25=23","Save6 chapter OK","Chapter restore and 8 score thresholds OK"]),
        ("rgss","rgss_check",["RGSS first command clocks matched 704", "fresh troop=2", "full troop=1"]),
        ("formula", "formula_check", ["HP/SP limits 256", "Special damage 300", "Counter and AT 256 AI choices 768", "Remedies 300 food 120", "Soul link 256 recovery 128", "Replays 1024 ", "3072 values + 99 levels, differences=0"]),
        ("town_order","town_order",["Town shop, two scores and story saves OK","Footprints save OK","Dojo first visit OK"]),
        ("p0", "p0", ["Auto checkpoint and manual restore OK true","Auto checkpoint and manual restore OK false","Book snapshot 3 skip=false", "Book snapshot 3 skip=true", "One-shot intro skip and dialogue reveal OK", "P0 OK skip=false", "P0 OK skip=true", "Map026 self A OK"]),
        ("hero", "hero_check", ["RGSS edge early OK","RGSS edge cross OK","RGSS edge alive OK","Troop 27 turn boundary model OK","Event 10 dispatch 32 combinations OK", "Advanced skills, ally scopes, limits and common commands OK", "AI target correction and polarity overload OK", "Skill 22 survival, event 10 follow-up, dragon stacks and bowl chain OK", "Forced order, cast resume, reflection and target revival OK", "Revival, counter queue, food, inventory and level recovery OK", "S711=0 rewards=0", "S711=1 rewards=4", "Timeout and defeat OK"]),
    ]
    suites.append(("master-audio","master_audio",["Master audio OK"]))
    suites.append(("ink-test","ink_check",["Icons: 187 distinct: 187","Original HD sprites: 95","Recovery atlas OK"]))
    suites.append(("scale66","scale66",["Journal OK 464","Enemy proportions OK"]))
    suites.append(("polish65","polish65",["Hold Ctrl OK","HD enemy attacks OK","Far patrol true","Focus and profiles OK","Punch ticks 0","Punch ticks 7"]))
    suites.append(("punch-check","punch_capture",["Three punches OK 0","Miss and fallen OK 7"]))
    suites.append(("water-check","water_check",["Side event party OK","Sewer switches, bridge, bat and recovery OK"]))
    suites.append(("river-fish","nature_check",["Nature OK 10"]))
    suites.append(("gait32","gait_32",["Gait and party HUD OK"]))
    suites.append(("menu-polish","menu_polish",["Shop floor and map OK","Shop hold OK","Stat confirmation OK","Menu icons and teaching OK"]))
    suites.append(("entrances","entrances",["Entrance sounds OK","Merchant name OK"]))
    suites.append(("contacts84","contacts84",["Dojo contacts and doors OK"]))
    suites.append(("ignite83","ignite83",["Burn timing OK"]))
    suites.append(("scene38","scene38",["Meal and gallery OK","NPC hold OK","Flight OK"]))
    suites.append(("autorun37","autorun37",["No transfer OK","Transfers OK","Resume and confirm OK"]))
    suites.append(("journal36","journal36",["Journal layout OK","Portrait lines OK","Travel and transfers OK"]))
    suites.append(("dining34","dining34",["Meals OK","Craft and status OK","Rescue slime hues OK","Dining and field OK"]))
    suites.append(("slime83","slime83",["Slime variants OK"]))
    suites.append(("dojo-check","dojo_check",["Dojo restore and recruitment OK skip=false","Dojo restore and recruitment OK skip=true"]))
    suites.append(("vendor-check","vendor_check",["Vendor pages and confirmation OK","Chase pose","Field spells OK","Ability hold and Tab OK","Footprints and cutaway OK"]))
    suites.append(("story-gestures","story_gestures",["Opening log OK","Forest return OK","Merchant transitions OK","Equipment, stats and discovery OK","Level sound OK","Shatter music OK","Foe scale and field targeting OK"]))
    suites.append(("ring-test","ring_check",["Wheel OK","Collapse sync OK","Combo sequence OK","Early costumes OK","Cast victory OK","Target confirmation OK","Pause and tabs OK","Attack OK","Subframes OK","Item targets OK","Results OK","Backlog OK","Quick victory OK","Quick defeat OK"]))
    for route in (("normal", "alternate", "hero_route", "natural", "lean") if "--full-routes" in sys.argv else ()) :
        suites.append((route, "check", (["Pharmacy visit OK","Hero route recovery OK","Hero route S711=1","Outcome 17 victory"] if route=="hero_route" else [])+["Recruitment boundary OK","Talent switch 217 OK", "Honey reminder and second confirmation OK","30 field 10 ", "Continuous route 11 battles V25=24 OK", "V25=22", "Troops [1, 2, 8, 15, 13, 16, 17, 19, 18, 27]", "Battle restore OK", "buffs, timeout OK"]))
    suites.extend([
        ("chapter-audio","chapter_audio",["Chapter audio PCM OK 72","Battle audio routing OK 24"]),
        ("chapter-revisit","chapter_two",["Revisit balloon OK"]),
    ])
    if events_only:
        selected={"glass-shard","quantity-gear","desert-steps","chapter-audio","chapter-revisit","reward-sound","visitors","threshold-audio","street","map-roundtrip","platform","ui_layout","story-gestures","journal36","replay27"}
        if "--full-routes" in sys.argv:selected.update(("normal","alternate","hero_route","natural","lean"))
        suites=[s for s in suites if s[0] in selected]
        assert len(suites)==len(selected),selected-{s[0] for s in suites}
    for name, script, checks in suites:
        cmd = [engine, "--headless", "--path", ".", "--script", "tests/"+script+".gd", "--quit-after", "6000" if name in ("chapter-audio","chapter-revisit") else "1300", "--", "--"+name]
        if name=="threshold-audio":cmd.extend(["--test-doors","--test-sound"])
        if name in ("reward-sound","chapter-audio"):cmd.append("--test-sound")
        if name=="chapter-revisit":cmd.extend(["--revisit","--test-sound"])
        if name in ("natural","lean"):
            checks=[m for m in checks if m not in ("Battle restore OK","buffs, timeout OK")]+["No injected supplies"]
            if name=="natural":checks+=["Natural route recovery OK","Merchant receipt 8","Merchant receipt 7"]
        if name=="story-gestures":cmd.extend(["--test-transitions","--test-sound"])
        if name in ("punch-check","polish65"):cmd.append("--test-sound")
        if name in ("saloon","water-check","dojo-check","cinema","dining34","journal36"):cmd.append("--test-transitions")
        if name in ("test-transitions","map-roundtrip","entrances"):cmd.append("--test-doors")
        if name.startswith("client-"):cmd.append("--sample="+name)
        proc = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=90)
        log = proc.stdout.decode("utf8", errors="replace")
        Path("verification/logs",name+".log").write_bytes(proc.stdout)
        missing = [m for m in checks if m not in log]
        if proc.returncode or missing or any(m in log for m in ("ERROR", "BLOCKED", "Stopped ", "WARNING:")):
            raise SystemExit(f"{name} failed, missing {missing}\n{log[-1200:]}")
        if script=="check":
            path=Path("verification/traces",name+".jsonl")
            expected=path.read_bytes().splitlines()
            if {json.loads(row)[0] for row in expected}!={1,2,8,12,15,13,16,17,19,18,27,28}:
                raise SystemExit(f"{name} missing encounters")
            path.replace(path.with_suffix(".reference.jsonl"))
            replay=subprocess.run(cmd,stdout=subprocess.PIPE, stderr=subprocess.STDOUT,timeout=90)
            output=replay.stdout.decode("utf8",errors="replace")
            Path("verification/logs",name+".replay.log").write_bytes(replay.stdout)
            if replay.returncode or any(m not in output for m in checks) or any(m in output for m in ("ERROR","BLOCKED","Stopped ","WARNING:")):
                raise SystemExit(output[-1200:])
            for i,(a,b) in enumerate(itertools.zip_longest(expected,path.read_bytes().splitlines()),1):
                if a!=b:raise SystemExit(f"{name} replay diverged at snapshot {i}")
            print(name,len(expected),"battle snapshots matched")
        print(name, "OK", flush=True)

if __name__ == "__main__":
    main(sys.argv[1])
