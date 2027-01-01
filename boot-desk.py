#!/usr/bin/env python3
# boot-desk.py - one-shot desk bootstrap for the threebeers spike.
# Runs the full M0 sequence in one process, because the sequence needs a
# filesystem step (rsync) interleaved between dojo commands, which drive.py
# cannot do:
#   1. boot (or restart) ~zod in PIER_DIR (-F only when the pier is absent)
#   2. |new-desk %threebeers
#   3. |mount %threebeers        -> desk dir appears on disk (clay)
#   4. rsync the repo into the desk dir (sys.kelvin preserved)
#   5. |commit %threebeers
#   6. |install our %threebeers  -> desk.bill starts the agent
#   7. +code                     -> the web login code, for the Eyre login test
#   8. :threebeers +dbug         -> live agent state (if the syntax holds)
# Then keeps the ship alive (--keep semantics) until killed.
# All dojo output goes to spike.log (truncated each run) and stdout.
import pty, os, select, sys, time, subprocess

PIER_DIR = '/Users/nima/.urbit/spike'
URBIT = '/Users/nima/.urbit/urbit'
SHIP = 'zod'
DESK = 'threebeers'
DESK_DIR = os.path.join(PIER_DIR, SHIP, DESK)
REPO = '/Users/nima/Documents/git/threebeers-hoon'
LOG = os.path.join(PIER_DIR, 'spike.log')
QUIET = 2.0            # seconds of silence => settled
DEADLINE = 300         # overall cap for the whole sequence

def mark(msg):
    sys.stdout.write(f'\n[boot-desk] {msg}\n'); sys.stdout.flush()

def drain(fd, log, buf, deadline, quiet=QUIET, need_prompt=True):
    """Read the pty until quiet (and prompt seen, if need_prompt)."""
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
        if time.time() - last >= quiet:
            if not need_prompt or b'dojo>' in buf:
                return buf, True
    return buf, True

def send(fd, cmd):
    os.write(fd, b'\x15')          # flush any stale input line
    time.sleep(0.1)
    os.write(fd, (cmd + '\r\n').encode())

def main():
    os.environ['PATH'] = os.path.dirname(URBIT) + ':' + os.environ.get('PATH', '')
    pier_path = os.path.join(PIER_DIR, SHIP)
    fresh = not os.path.isdir(pier_path)
    urbit_argv = [URBIT, '-F', SHIP] if fresh else [URBIT, SHIP]
    mark(f'pier {"absent -> creating with -F" if fresh else "present -> restarting"}')

    pid, fd = pty.fork()
    if pid == 0:
        os.chdir(PIER_DIR)
        try:
            os.execv(URBIT, urbit_argv)
        except Exception:
            os._exit(127)
        os._exit(127)

    log = open(LOG, 'wb')
    deadline = time.time() + DEADLINE
    buf = b''
    ok = True
    try:
        mark('waiting for boot to settle (dojo prompt + quiet)...')
        buf, ok = drain(fd, log, buf, deadline)
        if not ok:
            mark('ship exited during boot'); return
        mark('boot settled; creating desk with Gall support (=gall &)')
        send(fd, f'|new-desk %{DESK}, =gall &')
        time.sleep(0.3)
        buf, ok = drain(fd, log, buf, deadline)
        if not ok:
            mark('ship exited after |new-desk'); return

        mark('mounting desk')
        send(fd, f'|mount %{DESK}')
        time.sleep(0.3)
        # the desk dir appears on disk once clay mounts it; keep draining
        # the pty while polling for it
        desk_deadline = time.time() + 30
        while time.time() < desk_deadline:
            if os.path.isdir(DESK_DIR):
                break
            r, _, _ = select.select([fd], [], [], 0.5)
            if fd in r:
                try:
                    data = os.read(fd, 65536)
                except OSError:
                    ok = False; break
                if not data:
                    ok = False; break
                buf += data
                log.write(data); log.flush()
                sys.stdout.buffer.write(data); sys.stdout.buffer.flush()
        if not ok:
            mark('ship exited while waiting for mount'); return
        if not os.path.isdir(DESK_DIR):
            mark('ERROR: desk dir never appeared after |mount'); return
        mark(f'desk mounted: {sorted(os.listdir(DESK_DIR))}')

        # =gall & populated the desk with Gall support files (mar/bill,
        # mar/mime, mar/json, lib/default-agent, ...). The repo's mar/ is
        # missing the marks clay needs to parse desk.bill, so vendor them
        # from the freshly-created desk into the repo before rsync; after
        # this the repo is self-contained and rsync carries them in.
        desk_mar = os.path.join(DESK_DIR, 'mar')
        repo_mar = os.path.join(REPO, 'mar')
        if os.path.isdir(desk_mar):
            for f in sorted(os.listdir(desk_mar)):
                src = os.path.join(desk_mar, f)
                dst = os.path.join(repo_mar, f)
                if os.path.isfile(src) and not os.path.exists(dst):
                    import shutil
                    shutil.copy2(src, dst)
                    mark(f'vendored mar/{f} into repo')

        mark('rsyncing repo into desk (sys.kelvin preserved)')
        rs = subprocess.run(
            ['rsync', '-a', '--delete', REPO + '/', DESK_DIR + '/',
             '--exclude', '.git', '--exclude', 'sys.kelvin',
             '--exclude', 'docs', '--exclude', 'scripts', '--exclude', 'gen',
             '--exclude', '*.md', '--exclude', '.DS_Store',
             '--exclude', '.gitignore', '--exclude', '.gitattributes'],
            capture_output=True, text=True)
        mark(f'rsync rc={rs.returncode} {rs.stderr.strip()[:200]}')
        if rs.returncode != 0:
            return

        mark('committing desk')
        send(fd, f'|commit %{DESK}')
        time.sleep(0.3)
        buf, ok = drain(fd, log, buf, deadline)
        if not ok:
            mark('ship exited after |commit'); return

        mark('installing agent (|install our %threebeers)')
        send(fd, '|install our %' + DESK)
        time.sleep(0.3)
        install_deadline = time.time() + 90
        while time.time() < install_deadline:
            if b'booted %' + DESK.encode() in buf:
                break
            r, _, _ = select.select([fd], [], [], 0.5)
            if fd in r:
                try:
                    data = os.read(fd, 65536)
                except OSError:
                    ok = False; break
                if not data:
                    ok = False; break
                buf += data
                log.write(data); log.flush()
                sys.stdout.buffer.write(data); sys.stdout.buffer.flush()
        if not ok:
            mark('ship exited during install'); return
        if b'booted %' + DESK.encode() in buf:
            mark('AGENT BOOTED')
        else:
            mark('WARNING: no "gall: booted" seen within 90s')

        mark('fetching web login code (+code)')
        send(fd, '+code')
        time.sleep(0.3)
        buf, ok = drain(fd, log, buf, deadline)
        if not ok:
            mark('ship exited after +code'); return

        mark('checking live agent state (:threebeers +dbug)')
        send(fd, f':{DESK} +dbug')
        time.sleep(0.3)
        buf, ok = drain(fd, log, buf, deadline)
        if not ok:
            mark('ship exited after +dbug'); return

        mark('poking settings: update-display-name')
        send(fd, f":{DESK} %noun !>([%update-display-name 'alice'])")
        time.sleep(0.3)
        buf, ok = drain(fd, log, buf, deadline)
        if not ok:
            mark('ship exited after settings poke 1'); return

        mark('poking settings: toggle-private')
        send(fd, f":{DESK} %noun !>([%toggle-private &])")
        time.sleep(0.3)
        buf, ok = drain(fd, log, buf, deadline)
        if not ok:
            mark('ship exited after settings poke 2'); return

        mark('checking settings result (:threebeers +dbug)')
        send(fd, f':{DESK} +dbug')
        time.sleep(0.3)
        buf, ok = drain(fd, log, buf, deadline)
        if not ok:
            mark('ship exited after final +dbug'); return

        mark('sequence complete; keeping ship alive (kill this process to stop)')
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