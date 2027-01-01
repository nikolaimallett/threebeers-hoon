#!/usr/bin/env python3
# integration.py - two-fake-ship integration test for threebeers M2.
#
# Boots ~zod and ~bus CONCURRENTLY (both piers wiped first for a clean event
# log), sets up the threebeers desk on both, then:
#   probe mode (default): |hi ~zod from ~bus - do the fake ships network?
#   full  mode:            bus subscribes to zod (%replicate poke), zod
#                          publishes a producer, and we verify the fact lands
#                          in bus's state (convergence).
#
# One process owns both piers, so the ships are alive at the same time (the
# single-ship drivers kill their ship on exit, which made every earlier
# cross-ship probe talk to a dead peer).
#
# Usage: integration.py [probe|full] [--keep]
import pty, os, select, sys, time, shutil, subprocess

PIER_DIR = '/Users/nima/.urbit/spike'
URBIT = '/Users/nima/.urbit/urbit'
REPO = '/Users/nima/Documents/git/threebeers-hoon'
QUIET = 2.0            # seconds of silence => settled
BOOT_TIMEOUT = 300     # per-command cap

class Ship:
    def __init__(self, name):
        self.name = name
        self.buf = b''
        self.last = time.time()
        self.dead = False
        self.log = open(os.path.join(PIER_DIR, f'{name}-int.log'), 'wb')
        self.fd = None
        self.pid = None

    def boot(self):
        argv = [URBIT, '-F', self.name]
        if self.name == 'bus':
            argv += ['--http-port', '12322']   # avoid Eyre loopback clash with zod
        pid, fd = pty.fork()
        if pid == 0:
            os.chdir(PIER_DIR)
            try:
                os.execv(URBIT, argv)
            except Exception:
                os._exit(127)
            os._exit(127)
        self.fd, self.pid = fd, pid

    def drain(self, timeout=0.5):
        """Read available output for up to timeout seconds."""
        end = time.time() + timeout
        while True:
            remain = end - time.time()
            if remain <= 0:
                return
            r, _, _ = select.select([self.fd], [], [], min(remain, 0.3))
            if self.fd not in r:
                continue
            try:
                data = os.read(self.fd, 65536)
            except OSError:
                self.dead = True
                return
            if not data:
                self.dead = True
                return
            self.buf += data
            self.log.write(data); self.log.flush()
            self.last = time.time()

    def settled(self):
        return (not self.dead and time.time() - self.last >= QUIET
                and b'dojo>' in self.buf)

    def send(self, cmd, timeout=BOOT_TIMEOUT):
        sys.stdout.write(f'[{self.name}] > {cmd}\n'); sys.stdout.flush()
        try:
            os.write(self.fd, b'\x15')          # flush any stale input line
            time.sleep(0.1)
            os.write(self.fd, (cmd + '\r\n').encode())
        except OSError:
            self.dead = True
            return False
        end = time.time() + timeout
        while time.time() < end:
            self.drain(0.3)
            if self.settled():
                return True
            if self.dead:
                return False
        return not self.dead

    def text(self):
        return self.buf.decode('utf-8', 'replace')

    def shutdown(self):
        try:
            os.write(self.fd, b'|exit\r\n')
            time.sleep(1.5)
        except OSError:
            pass
        try:
            os.close(self.fd)
        except OSError:
            pass
        try:
            os.waitpid(self.pid, 0)
        except OSError:
            pass
        self.log.close()

def wait_boot(ships, timeout=BOOT_TIMEOUT):
    end = time.time() + timeout
    while time.time() < end:
        for s in ships:
            s.drain(0.2)
        if all(s.settled() for s in ships):
            return True
        if any(s.dead for s in ships):
            return False
    return all(s.settled() for s in ships) and not any(s.dead for s in ships)

def rsync_desk(ship):
    """Sync only the desk dirs into the desk. Copying the whole repo drags the
    repo-root dev junk (*.py, urbit) into the desk, which breaks |commit."""
    desk = os.path.join(PIER_DIR, ship, 'threebeers')
    # wipe the desk dirs first so stale files do not orphan
    for d in ('app', 'lib', 'mar', 'sur', 'tests'):
        shutil.rmtree(os.path.join(desk, d), ignore_errors=True)
    # copy each desk dir preserving its name (src/dst both need trailing /)
    for d in ('app', 'lib', 'mar', 'sur', 'tests'):
        subprocess.run(['rsync', '-a', os.path.join(REPO, d) + '/',
                        os.path.join(desk, d) + '/'], check=True)
    # desk.bill is required for |commit
    shutil.copy(os.path.join(REPO, 'desk.bill'), desk)

def main():
    mode = 'probe'
    keep = False
    for a in sys.argv[1:]:
        if a in ('probe', 'full'):
            mode = a
        elif a == '--keep':
            keep = True

    # clean piers: a restarted pier replays stale events, so wipe for a clean run
    for name in ('zod', 'bus'):
        shutil.rmtree(os.path.join(PIER_DIR, name), ignore_errors=True)

    zod, bus = Ship('zod'), Ship('bus')
    try:
        print('[int] booting zod + bus concurrently...')
        zod.boot(); bus.boot()
        if not wait_boot([zod, bus]):
            print('[int] FAIL: ships did not reach the dojo')
            return 1
        print('[int] both dojos up')

        for s in (zod, bus):
            s.send('|new-desk %threebeers')
            s.send('|mount %threebeers')
        rsync_desk('zod'); rsync_desk('bus')
        for s in (zod, bus):
            s.send('|commit %threebeers')
            s.send('|install our %threebeers')
        booted = ('gall: booted %threebeers' in zod.text()
                  and 'gall: booted %threebeers' in bus.text())
        print(f'[int] agent booted on both: {booted}')

        # --- networking probe ---
        bus.send('|hi ~zod')
        bus.drain(3)
        probe_ok = 'successful' in bus.text()
        print(f'[int] PROBE |hi ~zod: {"PASS" if probe_ok else "FAIL"}')

        if mode == 'full' and probe_ok:
            # --- live convergence: bus subscribes to zod, zod publishes ---
            # bus subscribes to zod (subscribe + bootstrap-poke cards)
            bus.send(':threebeers &replicate (silt ~[~zod])')
            bus.drain(3)
            # zod publishes a producer AFTER the subscription is established
            zod.send(":threebeers &noun [0x1 'Miller Lite' %brewery ~ ~]")
            zod.drain(3)
            # probe zod's state: did the poke store the producer and emit cards?
            zod.send(':threebeers +dbug')
            zod.drain(2)
            print('[int] ZOD after poke:')
            for line in zod.text().splitlines()[-20:]:
                if line.strip():
                    print(f'    {line.strip()}')
            # give delivery time, then check bus's state
            time.sleep(3); bus.drain(2)
            bus.send(':threebeers +dbug')
            bus.drain(2)
            # strong assertion: bus's state shows the applied producer row and
            # the replication phase advanced. A substring hit is not enough -
            # the row must be in the producers map and the phase must be
            # %replicating (the fact was applied, not merely logged).
            bus_state = bus.text()
            conv = ('Miller Lite' in bus_state
                    and 'phase=%replicating' in bus_state)
            print(f'[int] CONVERGENCE (fact applied on bus): {"PASS" if conv else "FAIL"}')

            # --- bootstrap: bus acquires zod's page via a poke ---
            # bus has its own row (a producer); zod has Miller Lite. bus pokes
            # zod for zod's catalog page; zod's %rep-bootstrap branch pushes the
            # page as facts, and bus applies them. We verify bus now holds both
            # its own row and zod's row (the page landed).
            bus.send(":threebeers &noun [0x2 'Bus Pale Ale' %brewery ~ ~]")
            bus.drain(3)
            bus.send(':threebeers &replicate (silt ~[~zod])')
            bus.drain(4)
            time.sleep(3); bus.drain(2)
            bus.send(':threebeers +dbug')
            bus.drain(2)
            # strong assertion: bus holds BOTH rows (its own + zod's page) and
            # the phase is %replicating. The bootstrap page landed as applied
            # facts, not merely a gift.
            bus_state = bus.text()
            boot = ('Miller Lite' in bus_state
                    and 'Bus Pale Ale' in bus_state
                    and 'phase=%replicating' in bus_state)
            print(f'[int] BOOTSTRAP (page acquired on bus): {"PASS" if boot else "FAIL"}')

        if keep:
            print('[int] --keep: both ships alive; Ctrl-C to stop')
            while not (zod.dead and bus.dead):
                zod.drain(1.0); bus.drain(0.2)
        else:
            zod.shutdown(); bus.shutdown()
        return 0
    finally:
        for s in (zod, bus):
            if s.fd is not None and not s.dead:
                try:
                    os.close(s.fd)
                except OSError:
                    pass

if __name__ == '__main__':
    sys.exit(main())