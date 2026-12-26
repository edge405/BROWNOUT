"""Runs every headless suite in parallel. A suite passes only with a PASS line, exit code 0 and no script errors.
Usage: python tests/run.py [suite ...]   flow_shift@3 plays only night index 3. Set GODOT to override the engine path."""
import glob, os, subprocess, sys, time
from concurrent.futures import ThreadPoolExecutor
ROOT=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GODOT=os.environ.get('GODOT',r'C:\Godot\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe')
BAD=('SCRIPT ERROR','Parse Error','Compile Error','SHADER ERROR','FAILED:')
def run(job):
    t=time.time(); name,_,night=job.partition('@')
    script=[f'tests/{name}.gd','--'] if name.startswith('unit_') else ['tests/harness.gd','--','--run='+name]
    args=['--profile=test_'+job.replace('@','_')]+(['--night='+night] if night else [])
    try: p=subprocess.run([GODOT,'--headless','--fixed-fps','60','--path',ROOT,'--script',*script,*args],capture_output=True,text=True,encoding='utf8',errors='replace',timeout=170)
    except subprocess.TimeoutExpired as e: return job,False,'TIMEOUT\n'+(e.stdout or b'').decode('utf8','replace')[-1500:],time.time()-t
    out=p.stdout+p.stderr; good=p.returncode==0 and f'PASS {name}' in out and not any(b in out for b in BAD)
    return job,good,out,time.time()-t
def jobs():
    names=sorted(os.path.basename(f)[:-3] for f in glob.glob(ROOT+'/tests/*_*.gd'))
    return [j for n in names for j in ([f'{n}@{k}' for k in (0,2,3,4)] if n=='flow_shift' else [n])]
if __name__=='__main__':
    bad=0
    with ThreadPoolExecutor(5) as ex:
        for name,good,out,dt in ex.map(run,sys.argv[1:] or jobs()):
            lines=[l for l in out.splitlines() if l.startswith('PASS') or l.startswith('INFO')] if good else [l for l in out.splitlines() if l.strip()][-40:]
            print(f"[{'ok' if good else 'FAIL'}] {name} {dt:.1f}s\n    "+'\n    '.join(lines)); bad+=not good
    print('ALL PASS' if not bad else f'{bad} SUITE(S) FAILED'); sys.exit(bad>0)
