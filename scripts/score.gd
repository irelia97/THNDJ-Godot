extends RefCounted
# Seconds, motif, tint, angle in degrees and weight per skill.
const CUES={
 1:[7.1,"wing","ff8239",24,1.2],
 2:[5.6,"cinder","ff6541",-30,1],
 3:[4.7,"seal","e36552",45,.8],
 4:[6.6,"orbit","ffb254",15,.65],
 5:[7.4,"rain","ff562d",75,1.2],
 6:[3.4,"cinder","ff9438",15,1.3],
 7:[3.3,"wing","ffb44b",55,.75],
 8:[6.5,"quake","ec7540",-15,1.4],
 9:[3.5,"mist","99dbff",0,.55],
 10:[3.6,"wing","ffc74a",12,1],
 11:[9.6,"wing","ff7038",38,1.35],
 12:[8.3,"fan","ff9565",-17,.9],
 13:[3.4,"bloom","ffa981",17,.7],
 15:[3.6,"orbit","83efff",30,.85],
 16:[4.3,"mist","b8cdff",-8,.6],
 17:[4.5,"moon","ffe9ba",35,.8],
 22:[3.4,"seal","dcb8fc",0,.6],
 23:[4.1,"fan","ffd694",22,.85],
 25:[3.25,"shard","d7b68a",-12,1.25],
 27:[4,"wing","ffa45a",30,.65],
 29:[4.5,"orbit","7fefcf",55,.7],
 31:[5.3,"rain","cbbaff",65,.9],
 33:[5.1,"tide","91ceff",6,.8],
 35:[3.25,"cinder","ffb548",55,.68],
 37:[4.05,"slash","a1edff",-23,1.2],
 38:[4.3,"slash","bfb5ff",56,.93],
 39:[4.55,"quake","99e9ff",0,1.1],
 40:[3.3,"seal","b4fff4",35,.5],
 41:[5.75,"bloom","caffef",0,.8],
 42:[4.95,"moon","beddff",-38,1.1],
 48:[6.1,"wing","ffb283",8,1.15],
 57:[3.3,"spark","97bcff",-25,.85],
 58:[3.65,"spark","b49dff",14,.9],
 59:[8.2,"tide","86ceff",-15,.88],
 60:[3.45,"focus","ffda8b",0,.57],
 61:[3.7,"orbit","85d9ff",72,.74],
 62:[4.15,"mist","d9cbff",17,.65],
 63:[7.9,"spark","9d93ff",48,1.17],
 70:[3.9,"rain","ffd08a",88,.97],
 71:[4.15,"slash","ff8944",-38,1.15],
 72:[5.35,"slash","ffa25a",28,1.3],
 73:[3.5,"seal","ffc88a",45,.75],
 75:[5.4,"quake","e2a560",5,1.38],
 76:[9.1,"shard","ff8558",32,1.22],
 82:[3.85,"bloom","78f8c2",45,.7],
 83:[3.25,"gear","ffd57a",0,.8],
 84:[5.65,"focus","7ae3ff",30,.78],
 85:[4.35,"dust","ffc477",-10,1.2],
 89:[4.85,"gate","c0afff",18,.66],
 91:[3.65,"focus","ffc679",-12,.95],
 92:[4.45,"fan","ffad64",6,1.15],
 93:[6.15,"seal","98eaff",-35,.77],
 94:[8.25,"rain","ffe6ab",78,.85],
 95:[7.55,"gate","c3afff",-26,1.18],
 96:[7.35,"orbit","a8cffc",20,.63],
 97:[4.4,"seal","d8baff",15,.7],
 98:[4.8,"gate","c496fc",-48,.9],
 99:[8.65,"slash","df97ff",13,1.24],
 100:[9.2,"gate","f4cbff",45,1],
 294:[3.8,"gate","b19eff",0,.84],
 300:[3.2,"orbit","94ffe4",25,.5],
 301:[3.3,"cinder","ff9b49",-14,.84],
 302:[3.15,"shard","ffd36b",42,1.08],
 303:[3.2,"pollen","dfed67",22,.74],
 304:[3.25,"dust","d5b180",9,.93],
 305:[3.3,"tide","b3ffed",-35,.92],
 306:[3.1,"bubble","89edff",12,.6],
 307:[3.25,"bubble","b9a181",26,.82],
 308:[3.45,"mist","a28bdc",-14,.72],
 309:[4.15,"slash","bce7ff",25,1.07],
 310:[4.45,"slash","c5c2ff",-52,.97],
 311:[4.55,"quake","99e9ff",0,1.1],
 312:[4.4,"rain","acdcff",61,1.07],
 313:[3.1,"moon","e8fbff",-56,1.25],
 314:[4.25,"petal","ff98ca",-28,1],
 315:[4.65,"petal","ffb2dc",52,.85],
 316:[4.4,"wing","e2abff",32,.65],
 317:[7.5,"petal","ffaac9",0,.55],
 318:[8.75,"gate","b786e8",35,.92],
 319:[9.25,"petal","ff88b8",-65,1.15],
 320:[3.4,"pollen","bce471",0,.7],
 321:[3.55,"bloom","83edb3",30,.63],
 322:[3.35,"fan","ffe18a",15,.88],
 323:[3.25,"tide","7cd9ff",-9,1.18],
 324:[3.35,"bubble","83ffea",42,.68],
 325:[3.4,"moon","ac9af7",5,.91],
 326:[4.25,"rain","9adfff",-62,.94],
 327:[3.6,"quake","dea975",-8,1.28],
 328:[4.2,"rain","b2cdfa",88,.92],
 329:[4.1,"slash","c6aeff",-31,1.21],
 330:[3.6,"focus","a79aec",45,.75],
 331:[5.35,"bloom","fff0bf",8,.7],
 332:[7.55,"gate","b0a8fd",-23,.8],
 333:[7.15,"mist","ffffff",0,.7],
 334:[3.3,"fang","d3e679",24,.95],
 335:[3.45,"fang","f46974",-30,1.16],
 336:[3.3,"bubble","a3de4e",-6,.83],
 337:[3.2,"spark","a9d0ff",36,.85],
 338:[3.6,"spark","bf9fff",-45,1],
 339:[8.25,"spark","d0bdff",7,1.32],
 340:[3.65,"dust","e0b788",5,1.24],
 341:[4.15,"slash","e75b7b",-9,1.18],
 342:[3.15,"shard","f2c289",26,1.35],
 343:[4.35,"slash","d6acff",44,.96],
 344:[3.25,"orbit","edabff",8,.55],
 345:[3.95,"wing","9684e1",45,.85],
 346:[3.3,"quake","b387ec",19,1.4],
 347:[7.5,"cinder","c96194",-12,.84],
 348:[3.8,"quake","ffa365",8,1.36],
 349:[4,"tide","ffbd79",22,1.14],
 350:[3.35,"chain","eeb984",-34,.79],
 351:[3.6,"focus","e394ff",45,.91],
 352:[3.8,"shard","de9e71",-30,1.29],
 353:[3.65,"mist","c39cf3",12,1],
 354:[6.3,"shard","ffb965",8,1.45],
 355:[4.55,"cinder","ff6557",20,1.16],
 356:[4.8,"moon","ffe3b6",24,.74],
 357:[7.8,"mist","b4a4e9",-22,.8],
 358:[4.65,"quake","ff9155",-4,1.38],
 359:[9.35,"cinder","ff6c4c",-35,1.25],
 390:[3.1,"cinder","f5596d",13,1.05],
 392:[3.2,"bubble","d0eb65",3,.8],
 393:[3.2,"slash","9bf7d8",-54,.84],
 430:[3.35,"tide","71caff",12,1.19],
 431:[3.85,"chain","99e9ff",31,.84],
 432:[3.4,"shard","bdf6ff",63,1.04],
 433:[3.6,"dust","e2bf94",-14,1.36],
 478:[4.35,"focus","ffda75",30,.82],
 616:[3.35,"pollen","b693df",15,.65],
 617:[3.25,"pollen","fde18d",-20,.73],
 925:[3.1,"orbit","94d8ff",20,.6],
 926:[3.15,"orbit","c297ff",-32,.74],
 927:[4.85,"spark","ffce7e",25,1.23],
 964:[4.05,"focus","a3deff",0,.93],
 1048:[3.8,"slash","ffeaaa",49,1.15],
 1065:[3.45,"gate","c996ff",22,.98],
 1310:[5.35,"dust","ffe29a",39,1.29],
 1385:[3.3,"cinder","ff995b",-28,1]}

# Cumulative presentation ticks. Bias short moves toward anticipation and
# recovery. Keep a readable contact window when compressing long chants.
static func prepare(track,original=null):
 var f=track.light if original==null else original
 var cue=CUES.get(f.id,[clampf((f.end-f.start)*.0375,3.1,9.6),"orbit","ffffff",0,1.])
 f.motif=cue[1]
 f.tone=Color(cue[2])
 f.axis=deg_to_rad(cue[3])
 f.force=float(cue[4])
 var total=int(f.end-f.start)
 var seconds=clampf(cue[0],3.,10.)
 var ratio=seconds*40./total
 var clock=PackedFloat64Array([0.])
 var duration=0.
 for i in total:
  var weight=0.
  for hit in f.hits:
   weight=maxf(weight,1.-smoothstep(1.,9.,absf(i+.5-hit)))
  var tail=smoothstep(f.hits[-1]+5.,f.hits[-1]+21.,i)
  var bias=clampf(1.35/ratio-.95,-.52,.72)
  duration+=(1.+weight*bias)*lerpf(1.,.67,tail)
  clock.append(duration)
 for i in clock.size():clock[i]*=seconds*40./duration
 if f.id in [348,358] and f.hits.size()==3:
  var knots=[0]+f.hits+[total]
  var marks=[0.,1.06,1.8,2.68,seconds] if f.id==348 else [0.,1.48,2.34,3.38,seconds]
  for k in 4:
   for j in range(knots[k],knots[k+1]+1):
    clock[j]=40.*lerpf(marks[k],marks[k+1],float(j-knots[k])/(knots[k+1]-knots[k]))
 if f.id in [72,84,85]:
  var keys=[0,f.hits[0],f.hits[-1],total]
  var stops={72:[0.,1.46,4.55,seconds],84:[0.,3.47,4.85,seconds],85:[0.,1.24,3.67,seconds]}[f.id]
  for j in 3:
   for k in range(keys[j],keys[j+1]+1):
    clock[k]=40.*lerpf(stops[j],stops[j+1],float(k-keys[j])/(keys[j+1]-keys[j]))
 track.clock=clock
 f.beat_clock=clock
 f.beats=[]
 for hit in f.hits:f.beats.append(at(clock,hit)/40.)

static func at(clock,t):
 var i=clampi(floori(t),0,clock.size()-2)
 return lerpf(clock[i],clock[i+1],clampf(t-i,0.,1.))

static func invert(clock,x):
 var i=clampi(clock.bsearch(x)-1,0,clock.size()-2)
 return i+clampf((x-clock[i])/(clock[i+1]-clock[i]),0.,1.)
