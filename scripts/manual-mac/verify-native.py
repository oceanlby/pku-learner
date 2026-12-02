"""Verify every loadable Mach-O file in the mounted application, including its embedded Python wheels."""
from pathlib import Path
import os, subprocess, sys
app=Path(sys.argv[1])
magic={bytes.fromhex(value) for value in ('feedface','cefaedfe','feedfacf','cffaedfe','cafebabe','bebafeca','cafebabf','bfbafeca')}
count=0
for folder,_,files in os.walk(app):
    for name in files:
        file=Path(folder)/name
        if file.is_symlink() or not file.is_file(): continue
        with file.open('rb') as stream:
            if stream.read(4) not in magic: continue
        kind=subprocess.check_output(['/usr/bin/file','-b',file],text=True).lower()
        if 'mach-o' not in kind or not any(word in kind for word in ('executable','dynamically linked shared library','bundle','dynamic linker')): continue
        subprocess.run(['/usr/bin/codesign','--verify','--strict','--all-architectures',file],check=True)
        count+=1
if not count: raise RuntimeError('No loadable Mach-O files found')
print(f'{count} loadable Mach-O files passed strict verification')
