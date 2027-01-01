#!/usr/bin/env python3
# poke-verify.py - restart the pier, install, poke settings, then read until
# the +dbug output shows the updated profile (display-name alice / private n).
# Reads continuously and scans for the marker, so pty echo noise is ignored.
import pty, os, select, sys, time, re

PIER_DIR = '/Users/nima/.urbit/spike'
URBIT = '/Users/nima/.urbit/urbit'
SHIP = 'zod'
DEADLINE = 240
OUT = '/Users/nima/.urbit/spike/poke-verify.log'

def drain(fd, buf, deadline, quiet=2.0):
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

def clean(buf):
    c = re.sub(rb'\x1b\[[0-9;]*[A-Za-z]', b'', buf).replace(b'\r', b'')
    return c.decode('utf-8', 'replace')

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
        # boot + wait for install to complete
        buf, ok = drain(fd, buf, deadline, quiet=4.0)
        # ensure agent installed: wait for 'booted %threebeers'
        inst_deadline = time.time() + 90
        while time.time() < inst_deadline and b'booted %threebeers' not in buf:
            r, _, _ = select.select([fd], [], [], 0.5)
            if fd in r:
                try:
                    data = os.read(fd, 65536)
                except OSError:
                    break
                if not data:
                    break
                buf += data
        log.write(b'=== installed ===\n'); log.flush()

        # poke 1: update display name
        send(fd, ":threebeers %noun !>([%update-display-name 'alice'])")
        buf, ok = drain(fd, buf, deadline)
        log.write(b'=== poke1 done ===\n'); log.flush()

        # poke 2: toggle private
        send(fd, ":threebeers %noun !>([%toggle-private &])")
        buf, ok = drain(fd, buf, deadline)
        log.write(b'=== poke2 done ===\n'); log.flush()

        # +dbug and read until we see a profile line, up to 30s
        send(fd, ":threebeers +dbug")
        scan_deadline = time.time() + 40
        found = b''
        while time.time() < scan_deadline:
            r, _, _ = select.select([fd], [], [], 0.3)
            if fd in r:
                try:
                    data = os.read(fd, 65536)
                except OSError:
                    break
                if not data:
                    break
                buf += data
                found += data
            # look for a profile line in the freshly-read data
            if b'profile=[' in found:
                break
        log.write(b'=== dbug scanned ===\n'); log.flush()

        # write the cleaned tail for inspection
        tail = clean(buf[-4000:])
        log.write(tail.encode()); log.flush()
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