#!/bin/bash
# all.sh OUT: every frame of every layer. Needs GG_GLB, GG_SEG (segment.py, then folds.py) and the bpy module.
cd "$(dirname "$0")"; O=$1; mkdir -p "$O"
python3 - <<'P' | xargs -P "${JOBS:-4}" -L 1 python3 render.py "$O" > "$O/log.txt" 2>&1
from poses import ORDER, FRAMES
from dresses import DRESSES
jobs = [f'{a}:{i}' for a in ORDER for i in range(FRAMES.get(a, 16))]
for layer in ['body', 'hair_back', 'hair_front', *DRESSES]:
    for k in range(4): print(layer, *jobs[k::4])
P
