"""Compare both completed RGSS routes at the two task windows and book toggles."""
import ast
import hashlib
import json
from pathlib import Path

here = Path(__file__).resolve().parent

def observe(label):
    path = here / ("book-" + label + ".log")
    raw = path.read_bytes()
    lines = raw.decode("utf8").splitlines()
    assert lines[-1].endswith(" BOOK COMPLETE")
    tasks = [int(l.split()[0]) for l in lines if '["Scene_Task", 2]' in l]
    assert len(tasks) == 2
    book = next(int(l.split()[0]) for l in lines if l.endswith(" BOOK"))
    assert tasks[0] < tasks[1] < book
    assert [l.split(" REQUEST 435 ")[1] for l in lines if " REQUEST 435 " in l] == ["1", "2"]
    states = [ast.literal_eval(l.split(" STATE ")[1]) for l in lines if " STATE " in l]
    states = [s for s in states if s[3][2] == 3 and s[4] == 1]
    assert [s[2][-2:] for s in states] == [[0,0],[1,0],[1,1],[1,0]]
    assert all(s[2][2] == int(label=="skip") for s in states)
    monologue = [k for k in (9,19,28) if any(f" CMD 9 1 {k} " in l for l in lines)]
    assert monologue == ([28] if label=="skip" else [9,19,28])
    songs = [l.split(" BGM ")[1] for l in lines if " BGM " in l]
    assert songs[-1] == "PI10紫陌桑田 100 100"
    print(label, tasks, book, states[0], songs[-1])
    return dict(states=states, tasks=tasks, songs=songs, sha256=hashlib.sha256(raw).hexdigest())

if __name__ == "__main__":
    observations = {k:observe(k) for k in ("fresh","skip")}
    (here/"book_routes.json").write_text(json.dumps(observations, ensure_ascii=False, indent=2),"utf8")
