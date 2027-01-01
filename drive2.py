#!/usr/bin/env python3
# drive2.py - drive a fake ship's dojo through a pseudo-TTY, any ship name.
# Usage: drive2.py <ship> [--keep] '<dojo command>' ['<dojo command>' ...]
#   <ship>  the fake ship name (e.g. zod, bus); the pier is PIER_DIR/<ship>.
#   --keep  after sending commands, keep the ship alive (loop reading) until
#           the process is killed; otherwise send |exit and shut down.
# Boots/restarts the named ship in PIER_DIR. Waits for the ship to settle
# (quiescence) before sending each command. All output goes to <ship>.log and
# stdout. This is drive.py parameterized by ship name, for the two-fake-ship
# integration test (zod + bus on one machine can network).
import pty, os, select, sys, time, signal

PIER_DIR = '/Users/nima/.urbit/spike'
URBIT = '/Users/nima/.urbit/urbit'
QUIET = 2.0          # seconds of silence => settled
DEADLINE = 180       # overall cap

def read_until_settled(fd, log, buf, deadline):
    """Read until the ship has been quiet for QUIET seconds. Returns buf."""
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
            log.write(data); log.flush()
            sys.stdout.buffer.write(data); sys.stdout.buffer.flush()
        # Require the dojo prompt, not just silence: a fresh-pier boot has a
        # silent gap (pill download / vere init) where 2s-quiet fires before
        # the dojo exists, leaving the pier half-initialized. On restart the
        # prompt is already in buf, so this reduces to the old quiet check.
        if time.time() - last >= QUIET and b'dojo>' in buf:
            return buf, True
    return buf, True

def main():
    args = sys.argv[1:]
    if not args:
        sys.stderr.write('usage: drive2.py <ship> [--keep] <cmd> ...\n')
        sys.exit(2)
    ship = args[0]
    args = args[1:]
    keep = '--keep' in args
    if keep:
        args.remove('--keep')
    commands = args

    os.environ['PATH'] = os.path.dirname(URBIT) + ':' + os.environ.get('PATH', '')
    # -F creates the pier when it is absent (urbit refuses otherwise); an
    # existing pier is restarted without -F so it is never re-initialized.
    pier_path = os.path.join(PIER_DIR, ship)
    urbit_argv = [URBIT, '-F', ship] if not os.path.isdir(pier_path) else [URBIT, ship]
    pid, fd = pty.fork()
    if pid == 0:
        os.chdir(PIER_DIR)
        try:
            os.execv(URBIT, urbit_argv)
        except Exception:
            os._exit(127)
        os._exit(127)

    log = open(os.path.join(PIER_DIR, f'{ship}.log'), 'wb')
    deadline = time.time() + DEADLINE
    buf = b''
    try:
        # wait for boot to settle (dojo prompt present + quiet)
        sys.stdout.write('\n[drive] waiting for ship to settle...\n'); sys.stdout.flush()
        buf, ok = read_until_settled(fd, log, buf, deadline)
        if not ok:
            sys.stdout.write('[drive] ship exited during boot\n')
        # send each command, settling after each
        for i, cmd in enumerate(commands):
            sys.stdout.write(f'\n[drive] > {cmd}\n'); sys.stdout.flush()
            try:
                os.write(fd, b'\x15')            # flush any stale input line
                time.sleep(0.1)
                os.write(fd, (cmd + '\r\n').encode())
            except OSError:
                break
            time.sleep(0.3)
            buf, ok = read_until_settled(fd, log, buf, deadline)
            if not ok:
                break
        if keep:
            sys.stdout.write('\n[drive] --keep: ship alive; press Ctrl-C to stop\n')
            # keep the pty open so urbit stays running until killed
            while time.time() < deadline + 3600:
                r, _, _ = select.select([fd], [], [], 1.0)
                if fd in r:
                    try:
                        data = os.read(fd, 65536)
                    except OSError:
                        break
                    if not data:
                        break
                    log.write(data); log.flush()
        else:
            try:
                os.write(fd, b'|exit\n')
                time.sleep(1.5)
            except OSError:
                pass
    finally:
        try:
            os.close(fd)
        except OSError:
            pass
        try:
            os.waitpid(pid, 0)
        except OSError:
            pass
        log.close()

if __name__ == '__main__':
    main()