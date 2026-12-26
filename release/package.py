"""Builds the files a release is made of, under build/. Uploads nothing.
  BROWNOUT-<version>-windows.zip   everything needed to play: unpack it and start BROWNOUT.exe
  BROWNOUT-<version>-source.zip    committed files only (git archive)
The Windows export needs Godot's release template. It is taken from TEMPLATE, else from
build/.tools/templates/windows_release_x86_64.exe, else from the templates installed in Godot."""
import hashlib, os, re, shutil, subprocess, sys, zipfile
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','tests')); from run import GODOT, ROOT
B=os.path.join(ROOT,'build')
VERSION=re.search(r'config/version="([^"]+)"',open(os.path.join(ROOT,'project.godot'),encoding='utf8').read())[1]
NAME=f'BROWNOUT-{VERSION}-windows'; W=os.path.join(B,'windows',NAME); PRESET=os.path.join(ROOT,'export_presets.cfg')
TEMPLATE=os.environ.get('TEMPLATE') or os.path.join(B,'.tools','templates','windows_release_x86_64.exe')
def godot(*a):
    p=subprocess.run([GODOT,'--headless','--path',ROOT,*a],capture_output=True,text=True,encoding='utf8',errors='replace'); return p.returncode,p.stdout+p.stderr
def pack(to,folder):
    with zipfile.ZipFile(to,'w',zipfile.ZIP_DEFLATED,compresslevel=6) as z:
        for d,_,fs in os.walk(folder):
            for f in sorted(fs): z.write(os.path.join(d,f),os.path.join(NAME,os.path.relpath(os.path.join(d,f),folder)))
shutil.rmtree(os.path.join(B,'windows'),ignore_errors=True); os.makedirs(W)
was=open(PRESET,encoding='utf8').read()
try:
    if os.path.exists(TEMPLATE):
        with open(PRESET,'w',encoding='utf8',newline='\n') as f: f.write(was.replace('[preset.0.options]\n','[preset.0.options]\n\ncustom_template/release="%s"' % TEMPLATE.replace('\\','/'),1))
    code,out=godot('--export-release','Windows Desktop',os.path.join(W,'BROWNOUT.exe'))
finally:
    with open(PRESET,'w',encoding='utf8',newline='\n') as f: f.write(was)
trouble=[l for l in out.splitlines() if 'ERROR' in l or 'WARNING' in l]
if code or not os.path.exists(os.path.join(W,'BROWNOUT.exe')) or not os.path.exists(os.path.join(W,'BROWNOUT.pck')): sys.exit('export failed\n'+'\n'.join(trouble or [out[-1500:]]))
for l in trouble: print('  engine says:',l)
L=os.path.join(W,'licences'); os.makedirs(L)
code,out=godot('--script','release/licenses.gd','--',os.path.join(L,'GODOT.txt')); assert code==0,out
shutil.copy(os.path.join(ROOT,'ASSETS.md'),os.path.join(L,'CREDITS.md'))
for f in os.listdir(os.path.join(ROOT,'assets','fonts')):
    if f.endswith('OFL.txt'): shutil.copy(os.path.join(ROOT,'assets','fonts',f),L)
read=open(os.path.join(ROOT,'release','READ_ME_FIRST.txt'),encoding='utf8').read().replace('{version}',VERSION)
with open(os.path.join(W,'READ_ME_FIRST.txt'),'w',encoding='utf-8-sig',newline='\r\n') as f: f.write(read)
win=os.path.join(B,NAME+'.zip'); src=os.path.join(B,f'BROWNOUT-{VERSION}-source.zip'); pack(win,W)
subprocess.run(['git','-C',ROOT,'archive','--format=zip','--prefix=BROWNOUT/','-o',src,'HEAD'],check=True)
names=zipfile.ZipFile(src).namelist(); bad=[n for n in names if any(x in n for x in ('/build/','/.godot/','.log','.env','.exe','.pck','/.git/'))]; assert not bad,bad
with open(os.path.join(B,'SHA256SUMS.txt'),'w',newline='\n') as f:
    for z in (win,src): f.write(f'{hashlib.sha256(open(z,"rb").read()).hexdigest()}  {os.path.basename(z)}\n')
for d,_,fs in os.walk(W):
    for f in sorted(fs): print(f'  {os.path.relpath(os.path.join(d,f),W)} {os.path.getsize(os.path.join(d,f))/1e6:.1f} MB')
for z in (win,src): print(os.path.basename(z),f'{os.path.getsize(z)/1e6:.1f} MB')
