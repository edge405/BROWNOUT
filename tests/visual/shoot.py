"""Runs capture scenarios in parallel (3 at a time) and builds a contact sheet at build/sheet.png.
python tests/visual/shoot.py lit dark ...   Add SIZE=1920x1080 in the environment to change resolution."""
import glob, os, subprocess, sys, time
from concurrent.futures import ThreadPoolExecutor
from PIL import Image
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')); from run import GODOT, ROOT
S=sys.argv[1:] or ['title','lit','dark','wetdry','leaf','roof','yard','dawn']; t0=time.time()
def go(s):
    p=subprocess.run([GODOT,'--path',ROOT,'--resolution',os.environ.get('SIZE','1280x720'),'--script','tests/harness.gd','--','--run=visual/shots','--profile=shots',s],capture_output=True,text=True,encoding='utf8',errors='replace',timeout=90)
    return s,list(dict.fromkeys(l.strip() for l in (p.stdout+p.stderr).splitlines() if 'ERROR' in l or 'res://' in l and 'at:' in l))[:8]
with ThreadPoolExecutor(3) as ex:
    for s,e in ex.map(go,S): print(s,'clean' if not e else e)
fs=[f for f in sorted(glob.glob(ROOT+'/build/shot_*.png'),key=os.path.getmtime) if os.path.getmtime(f)>=t0-1]
W=Image.new('RGB',(1920,360*((len(fs)+2)//3)))
for i,f in enumerate(fs): W.paste(Image.open(f).convert('RGB').resize((640,360)),(i%3*640,i//3*360))
W.thumbnail((1920,1900)); W.save(ROOT+'/build/sheet.png'); print([os.path.basename(f)[5:-4] for f in fs])
