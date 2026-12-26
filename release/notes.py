"""Prints the release page for one version: how to play, then its part of the changelog.  python release/notes.py 4.0.0-beta.1"""
import os, re, sys
ROOT=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); V=sys.argv[1]
sys.stdout.reconfigure(encoding='utf8',newline='\n')
log=open(os.path.join(ROOT,'CHANGELOG.md'),encoding='utf8').read()
part=re.search(r'^## '+re.escape(V)+r'\n(.*?)(?=^## |\Z)',log,re.M|re.S) or sys.exit(f'CHANGELOG.md says nothing about {V}')
print(f'''**To play on Windows:** download `BROWNOUT-{V}-windows.zip` below, unpack it, and start `BROWNOUT.exe`. Nothing has to be installed.

The game is not signed with a paid certificate, so Windows may show "Windows protected your PC". Choose **More info**, then **Run anyway**.
`SHA256SUMS.txt` lets you check that a download arrived intact.
''')
print(part[1].strip()+f'\n\n[How to play](https://github.com/edge405/BROWNOUT/blob/v{V}/docs/PLAYING.md) · [Report a problem](https://github.com/edge405/BROWNOUT/issues)')
