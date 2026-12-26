"""Runs every headless suite in parallel. A suite passes only with a PASS line, exit code 0 and no script errors.
Usage: python tests/run.py [suite ...]   Set GODOT to override the engine path."""
import glob, os, subprocess, sys, time
from concurrent.futures import ThreadPoolExecutor
ROOT=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GODOT=os.environ.get('GODOT',r'C:\Godot\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe')
BAD=('SCRIPT ERROR','Parse Error','Compile Error','SHADER ERROR','FAILED:')
def run(name):
    t=time.time()
    script=[f'tests/{name}.gd','--'] if name.startswith('unit_') else ['tests/harness.gd','--','--run='+name]
    try: p=subprocess.run([GODOT,'--headless','--fixed-fps','60','--path',ROOT,'--script',*script,'--profile=test_'+name],capture_output=True,text=True,encoding='utf8',errors='replace',timeout=170)
    except subprocess.TimeoutExpired as e: return name,False,'TIMEOUT\n'+(e.stdout or b'').decode('utf8','replace')[-1500:],time.time()-t
    out=p.stdout+p.stderr; good=p.returncode==0 and f'PASS {name}' in out and not any(b in out for b in BAD)
    return name,good,out,time.time()-t
if __name__=='__main__':
    names=sys.argv[1:] or sorted(os.path.basename(f)[:-3] for f in glob.glob(ROOT+'/tests/*_*.gd'))
    bad=0
    with ThreadPoolExecutor(4) as ex:
        for name,good,out,dt in ex.map(run,names):
            lines=[l for l in out.splitlines() if l.startswith('PASS') or l.startswith('INFO')] if good else [l for l in out.splitlines() if l.strip()][-40:]
            print(f"[{'ok' if good else 'FAIL'}] {name} {dt:.1f}s\n    "+'\n    '.join(lines)); bad+=not good
    print('ALL PASS' if not bad else f'{bad} SUITE(S) FAILED'); sys.exit(bad>0)
