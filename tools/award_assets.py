"""Export the MOD UI sources before running sync_hd.py."""
from pathlib import Path
import json, re

def export(graphics, definitions, out):
    def copy(src, key):
        (out / (key + ".png")).write_bytes((graphics / (src + ".png")).read_bytes())
    icons = list((graphics / "Talents").glob("*.png"))
    for i, t in enumerate(json.loads((out / "systems.json").read_bytes())["talents"]):
        icon, = [x for x in icons if x.stem.endswith("-" + t[1])]
        (out / f"talent_{i}.png").write_bytes(icon.read_bytes())
    (out / "earth_boulder.png").write_bytes(Path("art/earth_boulder.png").read_bytes())
    copy("Windowskins/Scene_TitleReward", "award_scene")
    copy("Windowskins/Title_Reward_Window_ItemList", "award_focus")
    for i in range(4):
        copy(f"Windowskins/Title_Reward_Window_ItemCommand~{i}", f"award_tab{i}")
    for name in ("GET_TITLE_REWARD", "UP", "BOTTOM", "SHOW_TITLE_REWARD", "UP_S", "BOTTOM_S"):
        copy("Titles/" + name, "award_" + name)
    types = re.findall(r'TitleReward_Type.new\((\d+),\s*"[^"]+",\s*\[([^\]]+)\]', definitions.split("=end")[-1])
    groups = [[str(int(n)) for n in ids.split(",") if n.strip()] for _, ids in types]
    assert len(groups) == 4
    cards = json.loads((out / "titles.json").read_bytes())
    for key, *_ in cards:
        name = "tr_clear" if key == "211" else "tr" + key
        copy("Pictures/TitleRewards/" + name, "award_card" + key)
    (out / "award_types.json").write_text(json.dumps(groups), encoding="utf8")

if __name__ == "__main__":
    export(next(Path("..").glob("*8.13fix/Graphics")), Path("../MOD_8.13fix研究/脚本文本/291.txt").read_text("utf8"), Path("assets"))
