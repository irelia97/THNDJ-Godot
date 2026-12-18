"""Compare normalized, successful-hit battle sprite tracks from the two engines."""
from pathlib import Path
import sys
suffix="-enemy" if "--enemy" in sys.argv else ""
import json,numpy as np
from collections import Counter
traces=Path(__file__).resolve().parent/'traces'
source=[json.loads(line)[1] for line in (traces/('rgss-064'+suffix+'.log')).read_bytes().splitlines()]
assert source[-1]=='done'
source=[row for row in source if row[0] in ('cells','audio')]
port=[json.loads(line) for line in (traces/('port-064'+suffix+'.log')).read_bytes().splitlines()]
errors=Counter()
counts=Counter()
for a,b in zip(source,port,strict=True):
    assert a[:3]==b[:3],(a,b)
    counts[a[0]]+=1
    if a[0]=='cells':
        ok=len(a[3])==len(b[3]) and np.allclose(a[3],b[3],rtol=0,atol=.0001)
    else:
        ok=b[6]==(a[4]>0) and a[3].split('/')[-1]==Path(b[3]).stem[3:] and np.allclose(a[4:],b[4:6],atol=.001)
    if not ok:
        if not errors[a[0]]:print('First mismatch',str(a)[:180],str(b)[:180])
        errors[a[0]]+=1
print('Animations',len(set(a[1] for a in source)),counts,'differences',errors)
assert not errors and counts=={'cells':4222,'audio':399}
