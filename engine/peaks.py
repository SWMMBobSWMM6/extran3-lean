#!/usr/bin/env python3
"""peaks.py - read the summary tables of an EXTRAN III report: maximum depth by junction and
maximum flow by conduit.  Used by sweep2.py.  Run with python3 -I."""
import re
def peaks(path):
    t = open(path, errors='replace').read()
    dep, flo = {}, {}
    m = re.search(r'F O R  J U N C T I O N S(.*?)(?:S U M M A R Y|\Z)', t, re.S)
    if m:
        for line in m.group(1).split('\n'):
            p = line.split()
            if len(p) >= 6 and p[0].isdigit():
                try: dep[int(p[0])] = float(p[3])
                except ValueError: pass
    m = re.search(r'F O R  C O N D U I T S(.*)', t, re.S)
    if m:
        for line in m.group(1).split('\n'):
            p = line.split()
            if len(p) >= 8 and p[0].isdigit():
                try: flo[int(p[0])] = float(p[4])
                except ValueError: pass
    c = re.search(r'ERROR IN CONTINUITY, PERCENT =\s*(\S+)', t)
    return dep, flo, (c.group(1) if c else '')
if __name__ == '__main__':
    import sys
    d, f, c = peaks(sys.argv[1]); print(len(d), 'junctions', len(f), 'conduits', 'continuity', c); print(d); print(f)
