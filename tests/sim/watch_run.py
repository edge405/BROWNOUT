"""Bot nights in parallel. Each argument is one job: skill/plan/level/n, for example expert/fair/tanod/6. Stops a job at its first script error.
Usage: python tests/sim/watch_run.py [--verbose] [--limit=55] average/fair/tanod/4 expert/turtle/tanod/4 ..."""
import os, subprocess, sys, tempfile, time
from concurrent.futures import ThreadPoolExecutor
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')); from run import GODOT, ROOT, BAD
flags=[a for a in sys.argv[1:] if a.startswith('--')]; jobs=[a for a in sys.argv[1:] if not a.startswith('--')] or ['average/fair/tanod/3']
limit=next((float(f.split('=')[1]) for f in flags if f.startswith('--limit=')),55)
def go(job):
    skill,plan,level,n,*more=job.split('/'); t=time.time()
    args=[f'--skill={skill}',f'--plan={plan}',f'--level={level}',f'--n={n}',*(f'--{m}' for m in more),*[f for f in flags if '=' not in f]]
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as d, open(d+'/out','wb') as w, open(d+'/out',encoding='utf8',errors='replace') as f:      # as in run.py
        p=subprocess.Popen([GODOT,'--headless','--path',ROOT,'--script','tests/sim/watch_balance.gd','--',*args],stdout=w,stderr=subprocess.STDOUT); why=''
        while p.poll() is None:
            time.sleep(.2); f.seek(0); out=f.read()
            if any(b in out for b in BAD): why='SCRIPT ERROR'; time.sleep(.5)
            elif time.time()-t>limit: why='TIME LIMIT'
            if why: subprocess.run(['taskkill','/F','/T','/PID',str(p.pid)],capture_output=True); p.wait(); break
        f.seek(0); out=f.read()
        if not why and 'INFO' not in out: why=f'NO RESULT, exit code {p.returncode}'
    return job,why,[l for l in out.splitlines() if l.strip() and not l.startswith('Godot Engine')][:400 if not why else 24]
with ThreadPoolExecutor(5) as ex:
    for job,why,out in ex.map(go,jobs): print('==',job,why); print('\n'.join(out))
