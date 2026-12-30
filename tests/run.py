"""Runs every headless suite in parallel. A suite passes only with a PASS line, exit code 0 and no script errors.
Usage: python tests/run.py [suite ...]   flow_shift@3 plays only night index 3. The engine comes from GODOT, else from the PATH.
A script that cannot load leaves the engine idling, so such a suite is stopped at once instead of timing out."""
import glob, os, shutil, subprocess, sys, tempfile, time
from concurrent.futures import ThreadPoolExecutor, as_completed
ROOT=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GODOT=os.environ.get('GODOT') or shutil.which('godot') or sys.exit('Set GODOT to the Godot 4.8 executable (on Windows, the console one).')
BAD=('SCRIPT ERROR','Parse Error','Compile Error','SHADER ERROR','FAILED:')
DEAD=('Parse Error','Compile Error','Failed to load script')
SPLIT={'flow_shift':(0,2,3,4),'flow_town':range(6),'flow_language':('en','fil','hil'),'net_play':('coop','versus','hunter','rough'),'net_watch':('watch','rough','race')}
LONG=('flow_mouse','flow_restart','flow_story','flow_replay','net_','unit_tape','unit_town','flow_menu','flow_keys','flow_shift','flow_town')      # longest first, so none is left running alone at the end
def run(job,limit=float(os.environ.get("LIMIT","280"))):      # generous: other programs may be using the machine
    t=time.time(); name,_,night=job.partition('@')
    live=name.startswith('net_')      # two real processes talking: real time, not fixed steps
    script=[f'tests/{name}.gd','--'] if name.startswith('unit_') else ['tests/harness.gd','--','--run='+name]
    args=['--profile=test_'+job.replace('@','_')]+(['--'+('mode' if live else 'night')+'='+night] if night else [])
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as d, open(d+'/out','wb') as w, open(d+'/out',encoding='utf8',errors='replace') as f:      # two handles: reading must not move where the game writes
        p=subprocess.Popen([GODOT,'--headless',*(['--max-fps','120'] if live else ['--fixed-fps','60']),'--path',ROOT,'--script',*script,*args],stdout=w,stderr=subprocess.STDOUT); why=''; dead=0
        while p.poll() is None:
            time.sleep(.15); f.seek(0); out=f.read()
            if any(d in out for d in DEAD): dead=dead or time.time()
            if dead and time.time()-dead>2: why='SCRIPT DID NOT LOAD\n'
            elif time.time()-t>limit: why='TIMEOUT\n'
            if why: subprocess.run(['taskkill','/F','/T','/PID',str(p.pid)],capture_output=True); p.wait(); break
        f.seek(0); out=why+f.read()
    good=p.returncode==0 and not why and f'PASS {name}' in out and not any(b in out for b in BAD)
    return job,good,out,time.time()-t
def jobs():
    names=sorted(os.path.basename(f)[:-3] for f in glob.glob(ROOT+'/tests/*_*.gd') if not f.endswith('_bot.gd'))
    js=[j for n in names for j in ([f'{n}@{k}' for k in SPLIT[n]] if n in SPLIT else [n])]
    return sorted(js,key=lambda j: next((i for i,l in enumerate(LONG) if j.startswith(l)),99))
if __name__=='__main__':
    bad=[]; t=time.time()
    want=sys.argv[1:] or jobs(); real=[j for j in want if j.startswith('net_')]
    # Two processes talking in real time must not be starved by the others, so they go last and two by two.
    for batch,wide in (([j for j in want if j not in real],6),(real,2)):
      with ThreadPoolExecutor(wide) as ex:
        for f in as_completed([ex.submit(run,j) for j in batch]):
            name,good,out,dt=f.result()
            lines=[l for l in out.splitlines() if l.startswith(('PASS','INFO'))] if good else [l for l in out.splitlines() if l.strip()][-40:]
            print(f"[{'ok' if good else 'FAIL'}] {name} {dt:.1f}s\n    "+'\n    '.join(lines),flush=True); bad+=[] if good else [name]
    print(('ALL PASS' if not bad else 'FAILED: '+' '.join(bad))+f' in {time.time()-t:.0f}s'); sys.exit(bool(bad))
