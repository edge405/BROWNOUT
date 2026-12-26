"""Builds local release files under build/. Nothing is uploaded.
  BROWNOUT-source.zip   committed files only (git archive)
  windows/              real export when Godot templates are installed; otherwise the exported pack
                        beside a copy of the local engine binary, which plays the pack directly."""
import os, shutil, subprocess, sys, zipfile
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','tests')); from run import GODOT, ROOT
B=os.path.join(ROOT,'build'); W=os.path.join(B,'windows'); os.makedirs(W,exist_ok=True)
def godot(*a): p=subprocess.run([GODOT,'--headless','--path',ROOT,*a],capture_output=True,text=True,encoding='utf8',errors='replace'); return p.returncode,p.stdout+p.stderr
for f in os.listdir(W): os.remove(os.path.join(W,f))
exe,pck=os.path.join(W,'BROWNOUT.exe'),os.path.join(W,'BROWNOUT.pck')
code,out=godot('--export-release','Windows Desktop',exe)
if code==0 and os.path.exists(exe): kind='template export'
else:
    print('template export unavailable:',next((l.strip() for l in out.splitlines() if 'template' in l.lower()),out[-300:]))
    code,out=godot('--export-pack','Windows Desktop',pck); assert code==0 and os.path.exists(pck),out[-2000:]
    shutil.copyfile(GODOT.replace('_console.exe','.exe'),exe); kind='exported pack + editor engine binary (larger than a template export)'
code,out=godot('--script','release/licenses.gd','--',os.path.join(W,'GODOT_LICENSES.txt')); assert code==0,out
for f,to in (('docs/PLAYING.md','HOW_TO_PLAY.md'),('ASSETS.md','CREDITS.md')): shutil.copy(os.path.join(ROOT,f),os.path.join(W,to))
for f in os.listdir(os.path.join(ROOT,'assets','fonts')):
    if f.endswith('OFL.txt'): shutil.copy(os.path.join(ROOT,'assets','fonts',f),W)
z=os.path.join(B,'BROWNOUT-source.zip'); subprocess.run(['git','-C',ROOT,'archive','--format=zip','--prefix=BROWNOUT/','-o',z,'HEAD'],check=True)
names=zipfile.ZipFile(z).namelist(); bad=[n for n in names if any(x in n for x in ('/build/','/.godot/','.log','.env','.exe','.pck','/.git/'))]; assert not bad,bad
print('windows build:',kind); [print(f'  {f} {os.path.getsize(os.path.join(W,f))/1e6:.1f} MB') for f in sorted(os.listdir(W))]; print(f'source zip: {len(names)} files, {os.path.getsize(z)/1e6:.1f} MB')
