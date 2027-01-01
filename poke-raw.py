#!/usr/bin/env python3
# poke-raw.py - boot the pier, poke settings, dump RAW pty output to a file
# so the response can be inspected without pty-echo interference. No cleanup,
# no filtering - just capture everything and let the reader parse it.
import pty, os, select, sys, time

PIER_DIR = '/Users/nima/.urbit/spike'
URBIT = '/Users/nima/.urbit/urbit'
SHIP = 'zod'
QUIET = 3.0
DEADLINE = 200
OUT = '/Users/nima/.urbit/spike/poke-raw.log'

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
        buf, ok = drain(fd, buf, deadline)
        log.write(b'\n=== BOOTED ===\n'); log.flush()
        cmds = [
            ":threebeers %noun !>([%update-display-name 'alice'])",
            ":threebeers %noun !>([%toggle-private &])",
            ":threebeers +dbug",
        ]
        for cmd in cmds:
            log.write(f'\n=== CMD: {cmd} ===\n'.encode()); log.flush()
            send(fd, cmd)
            buf, ok = drain(fd, buf, deadline)
            log.write(b'=== END CMD ===\n'); log.flush()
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