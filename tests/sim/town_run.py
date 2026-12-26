"""Barangay balance, one process per (skill, night). python tests/sim/town_run.py [runs] [skill ...]"""
import subprocess, sys
from concurrent.futures import ThreadPoolExecutor
import os; sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')); from run import GODOT, ROOT
runs=sys.argv[1] if len(sys.argv)>1 else '12'; skills=sys.argv[2:] or ['novice','average','expert']
def go(j):
    try: p=subprocess.run([GODOT,'--headless','--path',ROOT,'--script','tests/sim/town_balance.gd','--',j[0],runs,str(j[1]),str(j[1])],capture_output=True,text=True,encoding='utf8',errors='replace',timeout=100)
    except subprocess.TimeoutExpired as e: return f'{j} TIMEOUT'
    o=(p.stdout+p.stderr).splitlines(); bad=[l for l in o if 'ERROR' in l or 'at:' in l][:4]
    return '\n'.join([l for l in o if l.strip() and 'Godot Engine' not in l and 'INFO' not in l and not 'ERROR' in l and not 'at:' in l and '[' != l.strip()[:1]][:2]+bad)
with ThreadPoolExecutor(6) as ex:
    for r in ex.map(go,[(s,n) for s in skills for n in range(6)]): print(r,flush=True)
