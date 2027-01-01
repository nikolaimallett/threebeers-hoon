#!/usr/bin/env python3
# fetch-bill.py - boot ~zod, run |cat %/mar/bill/hoon, capture output.
# The bill mark is needed in the desk's mar/ for |install to parse desk.bill.
import pty, os, select, sys, time

PIER_DIR = '/Users/nima/.urbit/spike'
URBIT = '/Users/nima/.urbit/urbit'
SHIP = 'zod'
QUIET = 2.0
DEADLINE = 180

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

def main():
    os.environ['PATH'] = os.path.dirname(URBIT) + ':' + os.environ.get('PATH', '')
    pier_path = os.path.join(PIER_DIR, SHIP)
    fresh = not os.path.isdir(pier_path)
    urbit_argv = [URBIT, '-F', SHIP] if fresh else [URBIT, SHIP]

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
        # wait for boot
        sys.stdout.write('[fetch-bill] waiting for boot...\n'); sys.stdout.flush()
        buf, ok = drain(fd, buf, deadline)
        if not ok:
            sys.stdout.write('[fetch-bill] ship exited during boot\n')
            return
        sys.stdout.write('[fetch-bill] boot settled; running |cat %/mar/bill/hoon\n')
        sys.stdout.flush()

        # send |cat
        os.write(fd, b'\x15')
        time.sleep(0.1)
        os.write(fd, b'|cat %/mar/bill/hoon\r\n')
        time.sleep(0.5)

        # drain output
        buf, ok = drain(fd, buf, deadline)
        if not ok:
            sys.stdout.write('[fetch-bill] ship exited during |cat\n')
            return

        # extract the bill mark from the output (between the command echo and the next prompt)
        import re
        clean = re.sub(rb'\x1b\[[0-9;]*[A-Za-z]', b'', buf)
        clean = clean.replace(b'\r', b'')
        # find the section after "|cat %/mar/bill/hoon"
        idx = clean.find(b'|cat %/mar/bill/hoon')
        if idx < 0:
            sys.stdout.write('[fetch-bill] ERROR: |cat command not found in output\n')
            return
        after = clean[idx + len(b'|cat %/mar/bill/hoon'):]
        # the mark is everything until the next "dojo>" prompt
        end = after.find(b'dojo>')
        if end < 0:
            end = len(after)
        mark_data = after[:end].strip()
        sys.stdout.write(f'[fetch-bill] captured {len(mark_data)} bytes\n')
        sys.stdout.flush()

        # write to a file
        out_path = os.path.join(PIER_DIR, 'bill-mark.hoon')
        with open(out_path, 'wb') as f:
            f.write(mark_data)
        sys.stdout.write(f'[fetch-bill] wrote {out_path}\n')

        # shut down
        os.write(fd, b'|exit\r\n')
        time.sleep(1.5)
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