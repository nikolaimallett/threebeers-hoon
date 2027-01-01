#!/usr/bin/env python3
# probe-base.py - boot ~zod, mount %base, report whether /lib/sail exists and
# dump the base desk's lib/mar listing. Used to decide how to vendor Sail.
import pty, os, select, sys, time, re

PIER_DIR = '/Users/nima/.urbit/spike'
URBIT = '/Users/nima/.urbit/urbit'
SHIP = 'zod'
QUIET = 2.0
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

def clean(buf):
    c = re.sub(rb'\x1b\[[0-9;]*[A-Za-z]', b'', buf).replace(b'\r', b'')
    return c.decode('utf-8', 'replace')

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
        sys.stdout.write('[probe] booting...\n'); sys.stdout.flush()
        buf, ok = drain(fd, buf, deadline)
        if not ok:
            sys.stdout.write('[probe] ship exited during boot\n'); return
        sys.stdout.write('[probe] booted; mounting %base\n'); sys.stdout.flush()

        for cmd in ['|mount %base', '+vats %base']:
            os.write(fd, b'\x15'); time.sleep(0.1)
            os.write(fd, (cmd + '\r\n').encode()); time.sleep(0.4)
            buf, ok = drain(fd, buf, deadline)
            if not ok:
                sys.stdout.write(f'[probe] ship exited after {cmd}\n'); return

        text = clean(buf)
        # print the tail so we can see vats/mount output
        lines = [l for l in text.split('\n') if l.strip()]
        sys.stdout.write('[probe] === output tail ===\n')
        for l in lines[-25:]:
            sys.stdout.write(l[:160] + '\n')

        # now try to read the sail lib from base
        sys.stdout.write('[probe] === |cat %/lib/sail/hoon ===\n'); sys.stdout.flush()
        os.write(fd, b'\x15'); time.sleep(0.1)
        os.write(fd, b'|cat %/lib/sail/hoon\r\n'); time.sleep(0.6)
        buf, ok = drain(fd, buf, deadline)
        text = clean(buf)
        idx = text.find('|cat %/lib/sail/hoon')
        if idx >= 0:
            after = text[idx + len('|cat %/lib/sail/hoon'):]
            end = after.find('dojo>')
            if end < 0: end = len(after)
            sail = after[:end].strip()
            sys.stdout.write(f'[probe] sail lib length: {len(sail)} bytes\n')
            if len(sail) > 200:
                with open(os.path.join(PIER_DIR, 'sail-lib.hoon'), 'w') as f:
                    f.write(sail)
                sys.stdout.write('[probe] wrote sail-lib.hoon\n')
                sys.stdout.write(sail[:400] + '\n')
            else:
                sys.stdout.write(f'[probe] sail NOT at %/lib/sail/hoon: {sail[:120]!r}\n')
        else:
            sys.stdout.write('[probe] |cat sail command not echoed\n')

        os.write(fd, b'|exit\r\n'); time.sleep(1.5)
    finally:
        try: os.close(fd)
        except OSError: pass
        try: os.waitpid(pid, 0)
        except OSError: pass

if __name__ == '__main__':
    main()