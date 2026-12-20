"""Render 014-Inn01 and 006-Defeat02 with the Windows GM bank used by the original MIDI player."""
import io,wave,mido
import numpy as np
import os,struct
from pathlib import Path
def chunks(d):
    off=0
    while off+8<=len(d):
        tag,size=struct.unpack_from('<4sI',d,off)
        data=d[off+8:off+8+size]
        yield (data[:4],data[4:]) if tag==b'LIST' else (tag,data)
        off+=8+size+(size&1)
def bank():
    root=dict(chunks((Path(os.environ['WINDIR'])/'System32/drivers/gm.dls').read_bytes()[12:]))
    waves=[dict(chunks(w)) for key,w in chunks(root[b'wvpl']) if key==b'wave']
    for key,ins in chunks(root[b'lins']):
        info=dict(chunks(ins))
        n,b,p=struct.unpack('<III',info[b'insh'])
        if b or p not in (8,45,46,48,73):continue
        for _,r in chunks(info[b'lrgn']):
            row=dict(chunks(r))
            ix=struct.unpack_from('<I',row[b'wlnk'],8)[0]
            w=waves[ix]
            low,high=struct.unpack_from('<HH',row[b'rgnh'])
            meta=row.get(b'wsmp',w.get(b'wsmp'))
            _,key,tune,gain,_,loops=struct.unpack_from('<IHhiII',meta)
            assert loops==1 and struct.unpack_from('<H',w[b'fmt '])[0]==1
            start,length=struct.unpack_from('<II',meta,28)
            freq=struct.unpack_from('<I',w[b'fmt '],4)[0]
            yield p,low,high,key,tune,gain,start,length,freq,np.frombuffer(w[b'data'],dtype='<i2')

def render(blob):
    rate=44100
    seq=mido.MidiFile(file=io.BytesIO(blob))
    mix=np.zeros(round(rate*(seq.length+.6)))
    instruments=list(bank())
    program,volume,expression=[0]*16,[100]*16,[127]*16
    notes={}
    t=0
    for msg in seq:
        t+=msg.time
        if msg.is_meta:continue
        c=msg.channel
        if msg.type=='program_change':program[c]=msg.program
        if msg.type=='control_change':
            if msg.control==7:volume[c]=msg.value
            if msg.control==11:expression[c]=msg.value
        if msg.type not in ('note_on','note_off'):continue
        if msg.type=='note_on' and msg.velocity:
            notes[c,msg.note]=(t,(msg.velocity*volume[c]*expression[c]/127**3)**2)
            continue
        if (c,msg.note) not in notes:continue
        at,level=notes.pop((c,msg.note))
        p,_,_,key,tune,gain,start,length,freq,data=next(r for r in instruments if r[0]==program[c] and r[1]<=msg.note<=r[2])
        x=np.arange(round((t-at+.45)*rate))/rate
        pos=x*freq*2**((msg.note-key+tune/100)/12)
        pos=np.where(pos<start,pos,start+(pos-start)%length)
        sig=np.interp(pos,np.arange(len(data)),data)
        envelope=np.exp(-x*(2.2 if p==8 else 4.8)-np.maximum(0,x-(t-at))*16)
        # The defeat cue sustains flute and strings, with short harp accents.
        if p in (46,48,73):
            attack={46:.004,48:.085,73:.028}[p]
            decay=1.7 if p==46 else .12
            envelope=np.minimum(x/attack,1)*np.exp(-decay*x-np.maximum(0,x-(t-at))*12)
        offset=round(at*rate)
        mix[offset:offset+len(x)]+=sig*level*10**(gain/65536/200)*envelope
    # The sequence sends all three channels to the GM reverb bus.
    for delay in (.037,.053,.079,.103):
        n=round(rate*delay)
        mix[n:]+=.115*mix[:-n]
    out=io.BytesIO()
    with wave.open(out,'wb') as file:
        file.setparams((1,2,rate,0,'NONE',''))
        file.writeframes((mix*(27000/np.max(np.abs(mix)))).astype('<i2').tobytes())
    return out.getvalue()
