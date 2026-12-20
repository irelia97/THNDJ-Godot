"""Run the historical high-risk checks with isolated Godot user data."""
import hashlib
import os
from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
logs = root / "verification/logs/port_gate"
logs.mkdir(exist_ok=True, parents=True)
cases = {
    "archive_slots": "Archive slots OK 380/75",
    "home_entry": "Home entry OK",
    "win_check": "Chapter restore and 8 score thresholds OK",
    "interlude_save": "Chapter 2 opening both choices and reload OK",
    "room_visits": "Room visits OK",
    "nao_rooms": "Nao rooms OK",
    "save_check": "Save migration OK",
    "arrival_speed": "Landing speed OK",
    "party_spacing": "restored trail and scripted step OK",
    "closing_review": "Seal and parry OK",
    "dojo_check": "recruitment OK skip=true",
    "defeat_check": "Defeat music and retry OK",
    "battle_hints": "Battle hints and shortcuts OK",
    "score_check": "Score audio OK",
    "awakening_check": "Awakening OK",
    "hd_smoke": "HD smoke OK original=false",
    "all_skills": "All skills OK",
    "check": "Continuous route 11 battles V25=24 OK",
}

extended = {
    "craft_groups": "Craft categories and island stairs OK",
    "chapter_audio": "Chapter audio PCM OK",
    "return_visits": "Return visits OK",
    "island_review": "Island review OK",
    "map_projection": "Map projection OK",
    "home_art": "Home art OK",
    "prop_review": "Review done",
    "field_decor": "Decorations OK",
    "shop_edges": "Shop boundaries OK",
    "ruin_traps": "Castle traps OK 52",
    "ruin_roaming": "Roaming verified 65",
    "old_city_visit": "Old city visit OK",
    "chapter_journey": "END 1 30 38",
    "chapter_positions": "END 1 30 38",
    "chapter_early_positions": "Early positions OK",
    "chapter_two_rules": "Chapter two grade and boss rules OK",
    "chapter_two_art": "Chapter two art OK",
    "chapter_party_art": "Chapter two party art OK",
    "driver": "Driver, party skills and potential menu OK",
    "chapter_staging": "Chapter staging OK",
    "title_ink": "Title ink OK 7",
    "chapter_walk": "Cast walk OK",
    "renko_aid": "Renko aid OK",
    "desert": "Desert and town V25=26 OK",
    "desert_collision": "Desert collision OK",
    "saloon": "Contest V25=29 OK",
    "nao_meal": "Nao meal and fish OK",
    "nao_errands": "Nao errands OK",
    "nao_balloon": "Nao balloon OK",
    "network_shop": "Network shop and T211 OK",
    "map_roundtrip": "Map roundtrip OK",
    "battle_music_check": "Battle music OK",
    "battle_idle_check": "Idle checks OK",
    "chapter_music": "Chapter measured peak",
}

def fixtures():
    return {p.name: hashlib.sha256(p.read_bytes()).hexdigest()
            for p in (root / "verification/saves").glob("*.json")}

before = fixtures()
assert set(before) >= {f"v0-{k}.json" for k in ("pick","after","field","auto","late","end")} | {"v1-battle.json","v2-interlude.json"}
failed = []
requested = sys.argv[2:] or list(cases)
if requested == ["--extended"]:
    requested = list(extended)
cases.update(extended)
for name in requested:
    marker = cases[name]
    with tempfile.TemporaryDirectory(prefix="TH813-gate-") as tmp:
        env = dict(os.environ, APPDATA=tmp, XDG_DATA_HOME=tmp, HOME=tmp)
        cmd = [sys.argv[1], "--headless", "--path", str(root), "--script",
               f"tests/{name}.gd", "--quit-after", "9000" if name in ("chapter_music","chapter_audio") else "600"]
        if name in ("check","closing_review","home_entry","win_check","room_visits","nao_rooms"):
            cmd += ["--", "--test-transitions"]
        if name in extended:
            cmd += ["--", "--test-doors" if name=="map_roundtrip" else "--test-transitions"]
            if name in ("chapter_music","chapter_audio","ruin_traps","return_visits"):
                cmd += ["--test-sound"]
            if name=="chapter_journey":
                cmd += ["--commands"]
            if name=="chapter_positions":
                cmd += ["--lines","--inspect-dialogue"]
        if name == "defeat_check":
            cmd += ["--", "--test-sound"]
        with (logs / (name + ".log")).open("wb") as log:
            try:
                result = subprocess.run(cmd, cwd=root, env=env, stdout=log,
                    stderr=subprocess.STDOUT, timeout=600 if name=="chapter_journey" else 240, creationflags=getattr(subprocess,"CREATE_NO_WINDOW",0))
                code = result.returncode
            except subprocess.TimeoutExpired:
                code = -1
        content = (logs / (name + ".log")).read_text("utf8",errors="replace")
        ok = code == 0 and marker in content and "ERROR:" not in content
        if name == "chapter_journey":
            ok = ok and "END 0 30 38" in content and "Ghost outcome" in content
        if name == "chapter_positions":
            ok = ok and "END 0 30 38" in content and content.count("Bridge reload OK") == 3
        if not ok:
            failed.append(name)
        print(name, "PASS" if ok else "FAIL", flush=True)
        assert before == fixtures(), "Save fixtures changed"
if failed:
    raise SystemExit("Failed: " + ", ".join(failed))
