"""Prepare new runtime images, then install reviewed candidates with archived masters."""
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
from datetime import datetime
from PIL import Image, ImageChops, ImageStat

ROOT = Path(__file__).resolve().parents[1]
BACKUPS = ROOT.parent / '历史归档/素材备份'
LEDGER = ROOT / 'tools/lossless.json'
INDICES = [ROOT / 'assets' / (stem+'.json') for stem in ('interlude','nao_rooms','chapter_two')]

def read(path):
    return json.loads(path.read_bytes())

def save(path, value):
    temp = path.with_suffix('.json.tmp')
    temp.write_text(json.dumps(value, ensure_ascii=False, indent=2 if path==LEDGER else None, separators=(',', ':')), 'utf8')
    temp.replace(path)

def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

MAIN = ROOT/'hd_ch1/index.json'

def indices():
    for index in [MAIN,*INDICES]:
        data = read(index)
        yield index,data,data if index==MAIN else data['hd']

def eligible(rows):
    protected = set()
    for key,row in rows.items():
        if isinstance(row[-1],dict) and 'xor' in row[-1]:
            protected.update((key,row[-1]['xor']))
    for key,row in rows.items():
        if key in protected or not row[0].endswith('.png'):
            continue
        if key.startswith(('award_', 'menu', 'ui_', 'front_')) or key in ('p妖梦独白背景.jpg','earth_boulder.png'):
            continue
        if row[4]=='neural' or (row[4]=='cubic' and key.startswith(('h','p','b'))):
            yield ROOT/'hd_ch1'/row[0]

def pending():
    exceptions = read(LEDGER)
    paths = set((ROOT/'art').rglob('*.png'))
    for _,_,rows in indices():
        paths.update(eligible(rows))
    jobs = {}
    for path in sorted(paths):
        key = path.relative_to(ROOT).as_posix()
        if path.stat().st_size >= 48000 and exceptions.get(key)!=digest(path):
            jobs[key] = .93 if key.startswith(('hd_ch1/a','art/skill_fx/')) else .96
    return jobs

def prepare(effects=(), lossless=()):
    jobs = pending()
    if not (set(effects)|set(lossless))<=jobs.keys() or set(effects)&set(lossless):
        raise ValueError('Choose distinct pending files for each category')
    for key in effects:
        jobs[key] = .93
    for key in lossless:
        jobs[key] = 0
    if not jobs:
        print('No pending images')
        return
    folder = BACKUPS / datetime.now().strftime('TH813HD-%Y%m%d-%H%M%S-WebP')
    folder.mkdir(parents=True)
    print(folder, len(jobs), flush=True)
    save(folder/'jobs.json', jobs)
    save(folder/'sources.json', {k:digest(ROOT/k) for k in jobs})
    engine = os.environ.get('GODOT') or shutil.which('godot') or 'E:/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe'
    subprocess.run([engine,'--headless','--path',str(ROOT),'--script','tools/demo_webp.gd','--',
                    (folder/'candidates').as_posix(),(folder/'jobs.json').as_posix()],
                   creationflags=getattr(subprocess,'CREATE_NO_WINDOW',0), check=True)
    manifest = read(folder/'candidates/manifest.json')
    for key,q in jobs.items():
        if q and key not in manifest:
            with Image.open(ROOT/key) as img:
                img.verify()
    report = {}
    for key in manifest:
        target = folder/'candidates'/(key+'.webp')
        with Image.open(ROOT/key) as a, Image.open(target) as b:
            if a.size!=b.size:
                raise ValueError(key)
            diff = ImageChops.difference(a.convert('RGBa'), b.convert('RGBa'))
            if diff.getchannel('a').getbbox():
                raise ValueError('alpha '+key)
            report[key] = [digest(target),round(max(ImageStat.Stat(diff).rms[:3]),3)]
    from html import escape
    with (folder/'compare.html').open('w',encoding='utf8') as page:
        page.write('<meta charset=utf-8><style>body{background:#494455;color:white}section{overflow:auto;height:62vh}img{display:block}button{position:sticky;top:0}</style>'
                   '<button onclick="document.body.style.zoom=document.body.style.zoom==2?1:2">1× / 2×</button> 鼠标移入查看母版')
        for key in report:
            original = folder/key
            backup(folder, ROOT/key)
            page.write(f'<h3>{escape(key)}</h3><section><img loading="lazy" src="candidates/{escape(key)}.webp" '
                       f'data-original="{original.as_uri()}" onmouseenter="this.dataset.webp=this.src;this.src=this.dataset.original" '
                       'onmouseleave="this.src=this.dataset.webp"></section>')
    save(folder/'review.json', report)
    print('Largest channel RMS',sorted(report,key=lambda k:-report[k][1])[:8])

def backup(folder, path):
    dest = folder / path.relative_to(ROOT)
    dest.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(path, dest)
    if digest(dest)!=digest(path):
        raise ValueError(path)

def apply(folder, keep):
    sources = read(folder/'sources.json')
    jobs = read(folder/'jobs.json')
    report = read(folder/'review.json')
    if (folder/'plan.json').exists() or jobs.keys()!=pending().keys() or not keep<=jobs.keys():
        raise ValueError('Batch already applied or changed. Prepare again.')
    plan = {}
    ledger = read(LEDGER)
    for key,q in jobs.items():
        src = ROOT/key
        if digest(src)!=sources[key]:
            raise ValueError(key)
        if not q or key in keep or key not in report:
            if src.with_suffix('.webp').exists():
                raise ValueError('Resolve previous WebP before keeping PNG: '+key)
            ledger[key] = sources[key]
            continue
        candidate = folder/'candidates'/(key+'.webp')
        dst = src.with_suffix('.webp')
        if digest(candidate)!=report[key][0] or candidate.stat().st_size>=src.stat().st_size:
            raise ValueError(key)
        if digest(folder/key)!=sources[key]:
            raise ValueError(key)
        if dst.exists():
            backup(folder, dst)
        plan[key] = [dst.relative_to(ROOT).as_posix(), sources[key], report[key][0], q,
                     src.stat().st_size, candidate.stat().st_size]
        ledger.pop(key, None)
    updates = {}
    for index,data,rows in indices():
        for row in rows.values():
            key = 'hd_ch1/'+row[0]
            if key in plan:
                row[0] = Path(plan[key][0]).name
                updates[index] = data
    for path in [LEDGER,*updates]:
        backup(folder,path)
    save(folder/'plan.json',plan)
    for key,(dest,before,after,*metadata) in plan.items():
        dst = ROOT/dest
        temp = dst.with_suffix('.webp.tmp')
        shutil.copyfile(folder/'candidates'/(key+'.webp'),temp)
        if digest(temp)!=after:
            raise ValueError(key)
        temp.replace(dst)
    for index,data in updates.items():
        save(index,data)
    save(LEDGER,ledger)
    for key in plan:
        src = ROOT/key
        if src.resolve().is_relative_to(ROOT) and digest(src)==digest(folder/key)==sources[key]:
            src.unlink()
        else:
            raise ValueError(key)
    subprocess.run([sys.executable,'-X','utf8',str(ROOT/'verification/texture_check.py'),str(folder)],check=True)

def make(path):
    """Reuse the reviewed HD file only while the original asset hash matches."""
    if not hasattr(make, 'cache'):
        make.cache = {}
        for index in INDICES:
            if index.exists():
                make.cache.update(read(index)['hd'])
    row = make.cache.get(path.name)
    if row and row[0].endswith('.webp') and (ROOT/'hd_ch1'/row[0]).is_file() and row[5]==digest(path):
        return path.name,row
    from build_hd import make as upscale
    return upscale(path)

def finish_import():
    if pending():
        prepare()
        raise SystemExit('Review candidates and run runtime_images.py apply before continuing.')

def check():
    jobs = pending()
    if jobs:
        raise SystemExit('Review new PNGs with tools/runtime_images.py prepare: '+', '.join(jobs))

if __name__=='__main__':
    import argparse
    parser = argparse.ArgumentParser()
    actions = parser.add_subparsers(dest='action',required=True)
    batch = actions.add_parser('prepare')
    batch.add_argument('--effect',action='append',default=[])
    batch.add_argument('--lossless',action='append',default=[])
    actions.add_parser('check')
    install = actions.add_parser('apply')
    install.add_argument('archive',type=Path)
    install.add_argument('--keep',action='append',default=[])
    args = parser.parse_args()
    if args.action=='prepare':
        prepare(args.effect,args.lossless)
    elif args.action=='check':
        check()
    else:
        apply(args.archive.resolve(),set(args.keep))
