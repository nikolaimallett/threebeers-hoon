#!/usr/bin/env python3
# diag-build.py - restart the existing spike pier and build the threebeers
# lib/app files directly with -build-file, capturing the real compile errors.
# This surfaces why lib/catalog.hoon fails (the -find.put-producer root cause)
# instead of theorizing. Builds dedupe, catalog, then the app.
import pty, os, select, sys, time, re

PIER_DIR = '/Users/nima/.urbit/spike'
URBIT = '/Users/nima/.urbit/urbit'
SHIP = 'zod'
DESK = 'threebeers'
QUIET = 2.0
DEADLINE = 120

def drain(fd, buf, deadline, quiet=QUIET):
    last = time.time()
    while time.time() < deadline:
        r, _, _ = select.select([fd], [], [], 0.3)
        if fd in r:
            try:
                data = os.read(fd, 65536)
            except OSError:
                return buf, False
            if not data:
                return buf, False
            buf += data
        if time.time() - last >= quiet and b'dojo>' in buf:
            return buf, True
    return buf, True

def clean(buf):
    c = re.sub(rb'\x1b\[[0-9;]*[A-Za-z]', b'', buf).replace(b'\r', b'')
    return c.decode('utf-8', 'replace')

def main():
    os.environ['PATH'] = os.path.dirname(URBIT) + ':' + os.environ.get('PATH', '')
    pier_path = os.path.join(PIER_DIR, SHIP)
    if not os.path.isdir(pier_path):
        sys.stdout.write('[diag] pier absent - run boot-desk.py first\n')
        return
    urbit_argv = [URBIT, SHIP]   # restart existing pier, no -F

    pid, fd = pty.fork()
    if pid == 0:
        os.chdir(PIER_DIR)
        try:
            os.execv(URBIT, urbit_argv)
        except Exception:
            os._exit(127)
        os._exit(127)

    deadline = time.time() + DEADLINE
    buf = b''
    try:
        sys.stdout.write('[diag] booting existing pier...\n'); sys.stdout.flush()
        buf, ok = drain(fd, buf, deadline)
        if not ok:
            sys.stdout.write('[diag] ship exited during boot\n'); return
        sys.stdout.write('[diag] booted; building lib files\n'); sys.stdout.flush()

        cmds = [
            f'=dd -build-file /={DESK}=/lib/dedupe/hoon',
            f'=dc -build-file /={DESK}=/lib/catalog/hoon',
            f'=da -build-file /={DESK}=/app/threebeers/hoon',
        ]
        for cmd in cmds:
            sys.stdout.write(f'[diag] > {cmd}\n'); sys.stdout.flush()
            os.write(fd, b'\x15'); time.sleep(0.1)
            os.write(fd, (cmd + '\r\n').encode()); time.sleep(0.4)
            buf, ok = drain(fd, buf, deadline)
            if not ok:
                sys.stdout.write('[diag] ship exited\n'); return

        sys.stdout.write('[diag] === full output ===\n')
        sys.stdout.write(clean(buf))
        sys.stdout.write('\n[diag] done\n')
        # keep ship alive so we can poke more
        while time.time() < deadline + 3600:
            r, _, _ = select.select([fd], [], [], 1.0)
            if fd in r:
                try:
                    data = os.read(fd, 65536)
                except OSError:
                    break
                if not data:
                    break
    finally:
        try:
            os.close(fd)
        except OSError:
            pass
        try:
            os.waitpid(pid, 0)
        except OSError:
            pass

if __name__ == '__main__':
    main()