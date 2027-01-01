#!/usr/bin/env python3
# poke-final.py - the decisive settings verification.
# Boots a FRESH pier, installs the agent, pokes the two settings actions,
# then scrays +dbug. Captures the pty to a raw log. To defeat the pty echo
# (which replays the typed command line and contains 'dojo>'), each command
# is followed by a drain that requires the buffer to have GROWN past the
# echoed command AND then gone quiet, so the response (which arrives after
# the echo) is captured before we return.
import pty, os, select, sys, time, re, subprocess

PIER_DIR = '/Users/nima/.urbit/spike'
URBIT = '/Users/nima/.urbit/urbit'
SHIP = 'zod'
DESK = 'threebeers'
DESK_DIR = os.path.join(PIER_DIR, SHIP, DESK)
REPO = '/Users/nima/Documents/git/threebeers-hoon'
RAW = os.path.join(PIER_DIR, 'poke-final-raw.log')
DEADLINE = 300

def drain(fd, raw, buf, deadline, quiet=2.0, start=None):
    """Read until quiet. If start is given, also require len(buf) > start
    (the response grew the buffer past the echoed command line)."""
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
            raw.write(data); raw.flush()
            last = time.time()
        quiet_ok = time.time() - last >= quiet
        if start is None:
            if quiet_ok and b'dojo>' in buf:
                return buf, True
        else:
            if quiet_ok and len(buf) > start:
                return buf, True
    return buf, True

def send(fd, cmd):
    os.write(fd, b'\x15')
    time.sleep(0.1)
    os.write(fd, (cmd + '\r\n').encode())

def main():
    # wipe the pier for a trustworthy, un-polluted run
    if os.path.isdir(os.path.join(PIER_DIR, SHIP)):
        subprocess.run(['rm', '-rf', os.path.join(PIER_DIR, SHIP)])
    os.environ['PATH'] = os.path.dirname(URBIT) + ':' + os.environ.get('PATH', '')
    pid, fd = pty.fork()
    if pid == 0:
        os.chdir(PIER_DIR)
        try:
            os.execv(URBIT, [URBIT, '-F', SHIP])
        except Exception:
            os._exit(127)
        os._exit(127)

    raw = open(RAW, 'wb')
    deadline = time.time() + DEADLINE
    buf = b''
    try:
        buf, ok = drain(fd, raw, buf, deadline, quiet=4.0)
        sys.stdout.write('[poke] booted\n'); sys.stdout.flush()
        if not ok:
            sys.stdout.write('[poke] boot failed\n'); return

        for cmd in [f'|new-desk %{DESK}, =gall &', f'|mount %{DESK}']:
            send(fd, cmd); time.sleep(0.3)
            buf, ok = drain(fd, raw, buf, deadline)
            if not ok: sys.stdout.write('[poke] exited\n'); return
        # wait for desk dir
        d = time.time() + 30
        while time.time() < d and not os.path.isdir(DESK_DIR):
            time.sleep(0.3)
        sys.stdout.write(f'[poke] desk mounted: {os.path.isdir(DESK_DIR)}\n'); sys.stdout.flush()

        # rsync repo into desk
        subprocess.run(['rsync', '-a', '--delete', REPO + '/', DESK_DIR + '/',
            '--exclude', '.git', '--exclude', 'sys.kelvin', '--exclude', 'docs',
            '--exclude', 'scripts', '--exclude', 'gen', '--exclude', '*.md',
            '--exclude', '.DS_Store', '--exclude', '.gitignore',
            '--exclude', '.gitattributes'], capture_output=True)
        sys.stdout.write('[poke] rsync done\n'); sys.stdout.flush()

        send(fd, f'|commit %{DESK}'); time.sleep(0.3)
        buf, ok = drain(fd, raw, buf, deadline)
        if not ok: sys.stdout.write('[poke] exited\n'); return
        sys.stdout.write('[poke] committed\n'); sys.stdout.flush()

        send(fd, f'|install our %{DESK}'); time.sleep(0.3)
        # wait for booted marker
        idl = time.time() + 90
        while time.time() < idl and b'booted %' + DESK.encode() not in buf:
            r, _, _ = select.select([fd], [], [], 0.3)
            if fd in r:
                try:
                    data = os.read(fd, 65536)
                except OSError:
                    break
                if not data: break
                buf += data; raw.write(data); raw.flush()
        sys.stdout.write(f'[poke] installed: {b"booted %" + DESK.encode() in buf}\n'); sys.stdout.flush()

        # the three verification commands, each captured with growth+quiet
        cmds = [
            (":threebeers %noun !>([%update-display-name 'alice'])", 'poke1'),
            (":threebeers %noun !>([%toggle-private &])", 'poke2'),
            (":threebeers +dbug", 'dbug'),
        ]
        for cmd, label in cmds:
            sys.stdout.write(f'[poke] >>> {label}\n'); sys.stdout.flush()
            start = len(buf)
            send(fd, cmd); time.sleep(0.3)
            buf, ok = drain(fd, raw, buf, deadline, quiet=3.0, start=start)
            sys.stdout.write(f'[poke] {label} captured (+{len(buf)-start} bytes)\n'); sys.stdout.flush()
            if not ok: sys.stdout.write('[poke] exited\n'); return

        sys.stdout.write('[poke] done\n'); sys.stdout.flush()
        time.sleep(1)
    finally:
        raw.close()
        try: os.close(fd)
        except OSError: pass
        try: os.waitpid(pid, 0)
        except OSError: pass

if __name__ == '__main__':
    main()