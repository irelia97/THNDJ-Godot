"""Retain MOD tile addressing for the two desert ground materials."""
from src import root, mapdata, json, db
from passages import table, export

layout = {}
for mid in (35, 36, 37, 67, 68, 71):
    m = mapdata(mid)
    w, h = m['width'], m['height']
    tiles = table(m['data'])
    surface, plants, clear = [], [], []
    obstacles = {}
    masks = json.loads(export({mid:m},db("Tilesets")))[str(mid)]["masks"]
    for k in range(w*h):
        a,b,c = tiles[k::w*h]
        x,y = k%w,k//w
        if mid==37:
            kind = 2 if 288<=a<336 or a==425 or b==425 else 1
            if b in (390,397,399,405,407,422,423,430,431) and (y>=34 or x in (0,44)):
                kind = 3
            clear.append(k)
        else:
            palm = 480<=c<=515 and (c-480)%8<4
            if palm or b in (411,419,424,425,426) or c in (411,419,410,418,424,425,426):
                clear.append(k)
            plain = a==385 or 96<=a<144
            kind = 1 if plain and b in (0,411,419) and (not c or palm) else 0
            if palm and c>=504 or c in (411,419,410,418):kind=1
            if 336<=b<384:kind=4
            # Map-Desert01 also paints cliffs in the bottom layer. Retain
            # their silhouettes, including the two cave-mouth tiles.
            elif 427<=a<=474 and a not in (443,444,464,472):kind=5
            elif a==385 and (b==392 or 544<=b<=559):kind=6
            # Never put the old palm, cactus, cliff corners or shadows back over HD terrain.
            if k not in clear:clear.append(k)
            if kind==0:
                if a in (443,444,464,472):kind=5
                elif 192<=a<240:kind=7
                elif 48<=a<96:kind=8
                else:kind=1
            # Keep both halves of broad objects. Do not relocate props to free sand.
            if masks[k]==15 and kind not in (4,5):
                if 48<=b<96:kind=8
                else:obstacles[k]=c or b or a
            elif masks[k]==0 and 240<=a<336 and (x+3*y)%7==0:
                plants.append([3,x+.5,y+.9,1.05])
        surface.append(kind)
    layout[str(mid)] = dict(surface=surface,plants=plants,clear=clear,obstacles=obstacles)
(root/'art/field/frontier.json').write_text(json.dumps(layout,separators=(',',':')),encoding='utf8')
