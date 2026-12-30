"""Stages scenes of the watch, a few engines at a time, and lays them out on one sheet: build/watch_sheet.png
python tests/visual/watch_shoot.py dusk itak aso ...   SIZE=1920x1080 changes the resolution; LANG_=fil the language; Q=0 to 2 the graphics quality."""
import os, subprocess, sys, time
from concurrent.futures import ThreadPoolExecutor
from PIL import Image
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')); from run import GODOT, ROOT
S=sys.argv[1:]; N=int(os.environ.get('N','3')); EACH=max(1,-(-len(S)//N))
LIMIT=float(os.environ.get('LIMIT','50'))
def go(job):
    n,part=job
    if not part: return []
    log=f'{ROOT}/build/watch/log{os.getpid()}_{n}.txt'; os.makedirs(os.path.dirname(log),exist_ok=True); t=time.time(); bad=0; why=''
    with open(log,'w',encoding='utf8') as f:
        p=subprocess.Popen([GODOT,'--disable-vsync','--fixed-fps','60','--path',ROOT,'--resolution',os.environ.get('SIZE','1280x720'),'--script','tests/harness.gd','--','--run=visual/watch_shots','--profile=shots'+str(n)+os.environ.get('LANG_','en'),'--shots='+','.join(part),'--lang='+os.environ.get('LANG_','en'),*(['--quality='+os.environ['Q']] if 'Q' in os.environ else [])],stdout=f,stderr=subprocess.STDOUT)
        while p.poll() is None:
            time.sleep(.2); out=open(log,encoding='utf8',errors='replace').read()
            if 'SCRIPT ERROR' in out: bad=bad or time.time()
            if bad and time.time()-bad>1.5: why='ERROR stopped at the first script error'
            elif time.time()-t>LIMIT: why='ERROR over the time limit'
            if why: subprocess.run(['taskkill','/F','/T','/PID',str(p.pid)],capture_output=True); p.wait(); break
    out=open(log,encoding='utf8',errors='replace').read()+why
    return list(dict.fromkeys(l.strip() for l in out.splitlines() if ('ERROR' in l and 'leaked at exit' not in l) or 'res://' in l and 'at:' in l))[:12]
t0=time.time()
with ThreadPoolExecutor(N) as ex:
    for e in ex.map(go,[(i,S[i::N]) for i in range(N)]):
        if e: print('\n'.join(e))
L=os.environ.get('LANG_','en'); fs=[f'{ROOT}/build/watch/{s}'+('_'+L if L!='en' else '')+'.png' for s in S]; fs=[f for f in fs if os.path.exists(f) and os.path.getmtime(f)>=t0-1]
W=Image.new('RGB',(1920,360*((len(fs)+2)//3)))
for i,f in enumerate(fs): W.paste(Image.open(f).convert('RGB').resize((640,360)),(i%3*640,i//3*360))
W.save(ROOT+'/build/'+os.environ.get('OUT','watch_sheet')+'.png'); print([os.path.basename(f)[:-4] for f in fs],f'{time.time()-t0:.0f}s')
