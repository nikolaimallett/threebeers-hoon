#!/usr/bin/env python3
# poke-settings.py v3 - restart the existing spike pier (agent already
# installed by boot-desk), poke the two settings actions, and print the
# resulting profile via +dbug. Uses boot-desk's proven drain/send: quiet-based
# settling with a dojo> prompt check, not endswith.
import pty, os, select, sys, time, re

PIER_DIR = '/Users/nima/.urbit/spike'
URBIT = '/Users/nima/.urbit/urbit'
SHIP = 'zod'
QUIET = 2.5
DEADLINE = 200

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
            last = time.time()
        if time.time() - last >= quiet and b'dojo>' in buf:
            return buf, True
    return buf, True

def drain_response(fd, buf, start_len, deadline, quiet=3.0):
    """After a command is echoed, wait for the response: quiet for `quiet`
    seconds with the buffer having grown past the echoed command line. The
    echo itself contains 'dojo>', so the plain drain fires early; here we
    require the buffer to have grown beyond start_len + the echoed line and
    then go quiet."""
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
            last = time.time()
        # the response is the data after the echoed command; require growth
        # past the echo and then quiet
        if len(buf) > start_len and time.time() - last >= quiet:
            return buf, True
    return buf, True

def send(fd, cmd):
    os.write(fd, b'\x15')          # flush any stale input line
    time.sleep(0.1)
    os.write(fd, (cmd + '\r\n').encode())

def clean(buf):
    c = re.sub(rb'\x1b\[[0-9;]*[A-Za-z]', b'', buf).replace(b'\r', b'')
    return c.decode('utf-8', 'replace')

def main():
    os.environ['PATH'] = os.path.dirname(URBIT) + ':' + os.environ.get('PATH', '')
    urbit_argv = [URBIT, SHIP]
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
        sys.stdout.write('[poke] booting pier...\n'); sys.stdout.flush()
        buf, ok = drain(fd, buf, deadline)
        if not ok:
            sys.stdout.write('[poke] ship exited during boot\n'); return
        sys.stdout.write('[poke] booted; poking settings\n'); sys.stdout.flush()

        cmds = [
            ":threebeers %noun !>([%update-display-name 'alice'])",
            ":threebeers %noun !>([%toggle-private &])",
            ":threebeers +dbug",
        ]
        for cmd in cmds:
            sys.stdout.write(f'\n[poke] >>> {cmd}\n'); sys.stdout.flush()
            before = len(buf)
            send(fd, cmd)
            buf, ok = drain_response(fd, buf, before, deadline)
            if not ok:
                sys.stdout.write('[poke] ship exited during command\n'); return
            new = clean(buf[before:])
            sys.stdout.write(new); sys.stdout.flush()

        sys.stdout.write('\n[poke] done\n')
        time.sleep(2)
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