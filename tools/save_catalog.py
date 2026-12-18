"""Keep database IDs independent of displayed names. Never regenerate save_v0.json."""
from src import db, root, json
catalog={}
for table in ("Items","Weapons","Armors"):
    for i,row in enumerate(db(table)):
        if row and row.get("name"):
            catalog[f"{table}/{i}"]=row["name"]
(root/"scripts/save_catalog.json").write_text(json.dumps(catalog,ensure_ascii=False,indent=1),"utf8")
