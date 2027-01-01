#!/usr/bin/env python3
# run-tests.py - boot a fresh ~zod, sync the threebeers desk, run all five
# test suites. One process owns the pier so the ships stay alive together.
# Usage: run-tests.py [--keep]
import pty, os, select, sys, time, shutil
from integration import Ship, wait_boot, rsync_desk, PIER_DIR

def main():
    keep = '--keep' in sys.argv
    shutil.rmtree(os.path.join(PIER_DIR, 'zod'), ignore_errors=True)
    zod = Ship('zod')
    try:
        print('[test] booting zod...')
        zod.boot()
        if not wait_boot([zod]):
            print('[test] FAIL: ship did not reach the dojo')
            return 1
        zod.send('|new-desk %threebeers')
        zod.send('|mount %threebeers')
        rsync_desk('zod')
        zod.send('|commit %threebeers')
        zod.send('|install our %threebeers')
        time.sleep(2); zod.drain(2)
        booted = 'gall: booted %threebeers' in zod.text()
        print(f'[test] agent booted: {booted}')
        suites = ['dedupe', 'views', 'catalog', 'checkin', 'replication']
        for s in suites:
            zod.send(f'-test /=threebeers=/tests/lib/{s} ~')
            time.sleep(1); zod.drain(1)
        time.sleep(3); zod.drain(3)
        out = zod.text()
        for line in out.splitlines():
            if 'ok=' in line or 'test' in line.lower() and ('%' in line):
                print(f'    {line.strip()}')
        # count ok=%.y occurrences
        print(f'[test] ok=%.y count: {out.count("ok=%.y")}')
        if keep:
            print('[test] --keep: ship alive; Ctrl-C to stop')
            while not zod.dead:
                zod.drain(1.0)
        else:
            zod.shutdown()
        return 0
    finally:
        if zod.fd is not None and not zod.dead:
            try:
                os.close(zod.fd)
            except OSError:
                pass

if __name__ == '__main__':
    sys.exit(main())