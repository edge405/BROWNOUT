"""Checks tracked files: every relative link and image resolves, headings linked to exist, and nothing names a personal
computer or address. Run after editing documentation."""
import os, re, subprocess, sys
ROOT=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
files=subprocess.run(['git','-C',ROOT,'ls-files','--cached','--others','--exclude-standard'],capture_output=True,text=True,check=True).stdout.split('\n')
files=[f for f in files if f and os.path.exists(os.path.join(ROOT,f))]; known=set(files); bad=[]
read=lambda f: open(os.path.join(ROOT,f),encoding='utf8',errors='ignore').read()
PERSONAL=re.compile(r'[A-Za-z]:[\\/]+(?:Users|Godot)\b|/(?:home|Users|c/Users)/\w+|[\w.+-]+@(?:gmail|yahoo|outlook|hotmail|icloud)\.\w+',re.I)
for f in files:
    if f.endswith(('.md','.gd','.py','.sh','.cfg','.godot','.txt','.tscn','.gdshader','.gdshaderinc')) and f!='tests/docs.py':
        bad+=[f'{f}: machine or personal detail "{m[0]}"' for m in PERSONAL.finditer(read(f))]
    if not f.endswith('.md'): continue
    text=read(f)
    for link in re.findall(r'\]\(([^)\s]+)\)',text):
        if re.match(r'[a-z]+:',link): continue
        path,_,anchor=link.partition('#'); to=os.path.normpath(os.path.join(os.path.dirname(f),path)).replace('\\','/') if path else f
        if to not in known: bad.append(f'{f}: broken link {link}')
        elif anchor and anchor not in [re.sub(r'[^\w\- ]','',h.lower()).strip().replace(' ','-') for h in re.findall(r'^#+ (.+)$',read(to),re.M)]: bad.append(f'{f}: no heading #{anchor} in {to}')
    for path in re.findall(r'`((?:art|core|data|docs|game|player|release|services|shaders|tests|town|ui|visitors|world)/[\w./]*)`',text):
        if path.rstrip('/') not in known and not any(k.startswith(path.rstrip('/')+'/') for k in files): bad.append(f'{f}: no such path {path}')
used={os.path.normpath(os.path.join(os.path.dirname(f),l)).replace('\\','/') for f in files if f.endswith('.md') for l in re.findall(r'\]\(([^)\s#]+)',read(f))}
bad+=[f'{f}: screenshot is not used' for f in files if f.startswith('docs/screenshots/') and f not in used]
print('\n'.join(bad) or f'PASS docs: {sum(f.endswith(".md") for f in files)} documents'); sys.exit(bool(bad))
