from pathlib import Path
import os,shutil,sys,subprocess
root=Path.cwd()
src=root/'horizon-6087/run.sh'
s=src.read_text()
line='cp -RL /usr/share/novnc/. "$web/"'
if s.count(line)!=1:sys.exit("Expected original horizon-6087/run.sh")
tmp=Path(os.environ['KX_TEMP'])
if not (root/'src/mark.png').is_file():sys.exit("Missing src/mark.png")
if not (root/'kx-gap/guard.js').is_file():sys.exit("Missing kx-gap/guard.js")
def patch(web):
    page=web/'vnc.html'
    if not page.exists() or not (web/'app/ui.js').is_file():return
    text=page.read_text()
    if '</body>' not in text:sys.exit('Missing noVNC HTML body')
    shutil.copyfile(root/'src/mark.png',web/'kx-mark.png')
    shutil.copyfile(root/'kx-gap/guard.js',web/'kx-gap.js')
    if 'src="kx-gap.js"' not in text:
        page.write_text(text.replace('</body>','<script src="kx-gap.js"></script>\n</body>'))
    print("Patched noVNC",web)
if len(sys.argv)>1:
    patch(Path(sys.argv[1]))
else:
    new=src.with_name('run-loading.sh')
    new.write_text(s.replace(line,line+'\npython3 kx-gap/install.py "$web"'))
    subprocess.run(['bash','-n',str(new)],check=True)
    new.chmod(0o755)
    for web in tmp.glob('vnc87-*'):
        if web.is_dir() and not web.is_symlink() and web.stat().st_uid==os.getuid():
            patch(web)
    print("Launcher ready: bash horizon-6087/run-loading.sh")
