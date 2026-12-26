"""Runs the balance model, one process per profile."""
import os, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')); from run import GODOT, ROOT
def go(p): o=subprocess.run([GODOT,'--headless','--path',ROOT,'--script','tests/sim/balance.gd','--',p],capture_output=True,text=True,timeout=110); return '\n'.join(l for l in (o.stdout+o.stderr).splitlines() if l.strip() and 'Godot Engine' not in l)
with ThreadPoolExecutor(5) as ex: [print(r) for r in ex.map(go,['novice','average','expert','serve_all','refuse_all','camper','endless_novice','endless_average','endless_expert'])]
