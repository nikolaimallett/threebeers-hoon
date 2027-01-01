#!/usr/bin/env python3
# poke-raw2.py - boot the pier, poke settings, capture responses by waiting
# for the buffer to GROW past the echoed command line, then go quiet. The
# plain drain fires early because the boot prompt already contains 'dojo>',
# so this waits for actual response data after each send.
import pty, os, select, sys, time

PIER_DIR = '/Users/nima/.urbit/spike'
URBIT = '/Users/nima/.urbit/urbit'
SHIP = 'zod'
QUIET = 3.0
DEADLINE = 240
OUT = '/Users/nima/.urbit/spike/poke-raw.log'

def drain_boot(fd, buf, deadline, quiet=4.0):
    """Boot: wait for quiet + dojo> prompt."""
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

def drain_resp(fd, buf, start, deadline, quiet=QUIET):
    """Response: wait until the buffer has grown past `start` (the echo +
    response arrived) and then gone quiet. The echo of the command counts as
    growth, so we require growth AND quiet; the response follows the echo."""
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
        if len(buf) > start and time.time() - last >= quiet:
            return buf, True
    return buf, True

def send(fd, cmd):
    os.write(fd, b'\x15')
    time.sleep(0.1)
    os.write(fd, (cmd + '\r\n').encode())

def main():
    os.environ['PATH'] = os.path.dirname(URBIT) + ':' + os.environ.get('PATH', '')
    pid, fd = pty.fork()
    if pid == 0:
        os.chdir(PIER_DIR)
        try:
            os.execv(URBIT, [URBIT, SHIP])
        except Exception:
            os._exit(127)
        os._exit(127)

    log = open(OUT, 'wb')
    deadline = time.time() + DEADLINE
    buf = b''
    try:
        buf, ok = drain_boot(fd, buf, deadline)
        log.write(b'\n=== BOOTED ===\n'); log.flush()
        if not ok:
            log.write(b'=== BOOT FAILED ===\n'); return
        cmds = [
            ":threebeers %noun !>([%update-display-name 'alice'])",
            ":threebeers %noun !>([%toggle-private &])",
            ":threebeers +dbug",
        ]
        for cmd in cmds:
            log.write(f'\n=== CMD: {cmd} ===\n'.encode()); log.flush()
            start = len(buf)
            send(fd, cmd)
            buf, ok = drain_resp(fd, buf, start, deadline)
            log.write(b'\n=== END CMD ===\n'); log.flush()
            if not ok:
                log.write(b'=== SHIP EXITED ===\n'); break
        log.write(b'\n=== DONE ===\n'); log.flush()
        time.sleep(1)
    finally:
        log.close()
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