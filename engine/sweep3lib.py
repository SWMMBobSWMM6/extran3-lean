"""sweep3lib.py - the SWMM 5 report reader of sweep3.py, for score.py."""
import os, re
def swmm_peaks(rpt):
    if not os.path.exists(rpt): return {}, '', 'no report'
    t = open(rpt, errors='replace').read()
    err = re.search(r'ERROR \d+[^\n]*', t)
    d = {}
    m = re.search(r'Node Depth Summary(.*?)\n\s*\n\s*\*{5}', t, re.S)
    if m:
        for line in m.group(1).split('\n'):
            p = line.split()
            if len(p) >= 7 and p[1] in ('JUNCTION', 'OUTFALL', 'STORAGE', 'DIVIDER'):
                try: d[p[0]] = float(p[3])
                except ValueError: pass
    c = re.search(r'Flow Routing Continuity.*?Continuity Error \(%\) \.+\s*(-?[\d.]+)', t, re.S)
    return d, (c.group(1) if c else ''), (err.group(0)[:60] if err else '')
