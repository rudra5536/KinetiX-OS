"""Run the renderer in the graphics root and the viewer in the original Qt runtime."""
import os
import pathlib
import subprocess
import time

base = pathlib.Path('/run/kinetix')
root = pathlib.Path('/run/graphics')
work = root / 'tmp/runtime'
env = dict(PATH='/usr/bin', HOME='/tmp', XDG_RUNTIME_DIR='/tmp/runtime',
           LIBGL_ALWAYS_SOFTWARE='1', EGL_PLATFORM='surfaceless',
           MESA_SHADER_CACHE_DISABLE='true', LP_NUM_THREADS='2')

def player():
    os.setgroups([])
    os.setgid(1000)
    os.setuid(1000)

def sandbox():
    os.chroot(root)
    os.chdir('/')
    player()
    os.chdir('/tmp/runtime')

def main():
    if not work.is_dir() or not (root/'proc/self/fd').is_dir():
        print('[KX-CUBE] Graphics mount is not ready. Try again after diagnostics.',flush=True)
        return
    # Remove stale frames only with player privileges.
    subprocess.run(['/usr/bin/python3','-I','-c',
        'from pathlib import Path\nfor n in ("info.txt","0.bmp","1.bmp","info.tmp","frame.tmp"): Path(n).unlink(missing_ok=True)'],
        cwd=work, preexec_fn=player,check=True)
    with open(base/'cube','rb') as binary:
        fd = binary.fileno()
        proc = subprocess.Popen(['/proc/self/fd/'+str(fd)], pass_fds=(fd,),
                                preexec_fn=sandbox, env=env)
    try:
        for _ in range(900):
            if proc.poll() is not None:
                print('[KX-CUBE] Renderer exited',proc.returncode,flush=True)
                return
            if (work/'info.txt').exists():
                break
            time.sleep(.1)
        else:
            print('[KX-CUBE] First frame timeout',flush=True)
            return
        lib='/usr/lib/kinetix/lib'
        subprocess.run([lib+'/ld-linux-x86-64.so.2','--library-path',lib,
                        '/usr/lib/kinetix/bin/qml',str(base/'Cube.qml')],
                       env=dict(os.environ,QML_XHR_ALLOW_FILE_READ='1'),
                       preexec_fn=player,check=True)
    finally:
        proc.terminate()
        try:
            proc.wait(timeout=3)
        except subprocess.TimeoutExpired:
            proc.kill()
            proc.wait()
        print('[KX-CUBE] Returning to console',flush=True)

if __name__=='__main__':
    main()
