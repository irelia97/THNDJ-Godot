"""Render a double fracture and a sustained glass crash from the MOD glass sample."""
import math, io, wave, struct, random
from pathlib import Path

def render(folder, source):
    with wave.open(io.BytesIO(source),"rb") as wav:
        assert (wav.getnchannels(),wav.getsampwidth())==(1,2)
        rate=wav.getframerate()
        samples=[v[0]/32768 for v in struct.iter_unpack("<h",wav.readframes(wav.getnframes()))]
    def save(path,data):
        with wave.open(str(path),"wb") as wav:
            wav.setparams((1,2,rate,0,"NONE",""))
            wav.writeframes(b"".join(struct.pack("<h",int(max(-1,min(1,v))*31000)) for v in data))
    rng=random.Random(813)
    fracture=round(.52*rate)
    duration=round(1.2*rate)
    clicks=[0.]*(fracture-round(.004*rate))
    burst=[0.]*(duration-fracture)

    # Cut small, irregular slices of the glass recording. High-pass twice
    # before the break so neither crack has a kick or a pitched drum body.
    def chips(out,at,gain,life):
        start=round(rate*at)
        src=rng.randrange(int(rate*.86))
        speed=rng.uniform(.76,1.36)
        freq=rng.uniform(1900,5300)
        for j in range(min(len(out)-start,round(rate*life*5))):
            t=j/rate
            v=samples[int(src+j*speed)%len(samples)]
            ring=math.sin(math.tau*freq*t)+.45*math.sin(math.tau*freq*1.57*t)
            out[start+j]+=gain*(v+.13*ring)*math.exp(-t/life)*min(1,t*3400)
    for onset,level in [(0,.94),(.227,1.13)]:
        for offset,gain in [(0,1.),(.008,.73),(.021,.49),(.041,.29)]:
            chips(clicks,onset+offset,level*gain,.014)
    for j in range(46):
        t=.515*(1-rng.random()**1.6)
        chips(clicks,t,rng.uniform(.09,.42)*(.5+t),rng.uniform(.006,.025))
    a=b=0.
    for i,v in enumerate(clicks):
        a+=.24*(v-a)
        b+=.24*(v-a-b)
        clicks[i]=.88*math.tanh(2.2*(v-a-b))*min(1,(len(clicks)-i)/(.008*rate))

    # A single broad glass crash followed by scattered falling fragments.
    for j in range(82):
        t=.62*rng.random()**2
        chips(burst,t,rng.uniform(.24,.75),rng.uniform(.008,.041))
    pressure=0.
    for i,v in enumerate(burst):
        t=i/rate
        pressure=.94*pressure+.06*rng.uniform(-1,1)
        glass=samples[i]+.64*samples[int(i*.67)]+.42*samples[int(i*1.27)]
        impact=pressure*2.9*math.exp(-11*t)
        wavefront=.44*rng.uniform(-1,1)*math.exp(-51*t)
        body=(glass+.78*v)*math.exp(-2.7*t)+impact+wavefront
        burst[i]=math.tanh(1.67*body)*min(1,t*3900)*min(1,(.68-t)/.15)**2
    save(folder/"mirror_cracks.wav",clicks)
    save(folder/"mirror_burst.wav",burst)
    preview=[v*10**(-4/20) for v in clicks]+[0.]*(fracture-len(clicks))
    return preview+[v*10**(-2/20) for v in burst],save

if __name__=="__main__":
    folder=Path("assets")
    preview,save=render(folder,(folder/"mirror_break.wav").read_bytes())
    save("verification/reports/mirror-short.wav",preview)
