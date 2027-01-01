"""Opt-in, unranked community replay storage. No account or real name required."""
import hashlib
import json
import math
import os
import re
import secrets
from urllib.parse import urlsplit, parse_qs

COMPAT = "campaign-2026-12-26-v2"
ROOMS = ("weighed_door","lantern_bride","checkerboard_sacristy","second_hand","moon_lock","long_chain","falling_weight","wandering_anchor","hall_of_reflections","moonwoven_passage","borrowed_light","ancient_reliquary","lucid_grove","lucid_beam_room","lucid_catapult_room","lucid_spore_room","spore_glasscap","spore_prism_sluice","spore_velvet_reversal","spore_mycelium_heart","lamplighters_loft")
# Animations and how many cells each has (player/ghost_girl_sheets.gd).
CELLS = {"hook_idle":64, "idle_nails":64, "hook_walk":32, "stroll":32, "hook_jump":40, "fall":24, "land_tidy":40, "object_rest":24, "hook_swing":40, "hook_release":24, "hook_use":32, "hook_air":32, "spell_cast":40, "object_pickup":24, "object_carry":32, "object_throw":32}
ANIMS = {a+"_"+d: n for a,n in CELLS.items() for d in ("right","left")}
MAX_BYTES = 4*1024*1024
MAX_TICKS = 54000
TTL = 30*86400
CAPACITY = 120

def enabled():
    return os.environ.get("GHOST_BOARD_ENABLED") == "1"

def init(db):
    db.execute("""CREATE TABLE IF NOT EXISTS ghost_replays_v1(
        id TEXT PRIMARY KEY, owner_hash TEXT NOT NULL, room TEXT NOT NULL,
        compat TEXT NOT NULL, ticks INTEGER NOT NULL, created INTEGER NOT NULL,
        tape TEXT NOT NULL, UNIQUE(owner_hash,room,compat))""")

def number(v, lo, hi, integer=False):
    return type(v) in (int,float) and lo<=v<=hi and math.isfinite(v) and (not integer or v==int(v))

def validate(tape):
    if not isinstance(tape,dict) or not number(tape.get("version"),2,2,True) or tape.get("room") not in ROOMS or not number(tape.get("ticks"),1,MAX_TICKS,True):
        raise ValueError("Invalid tape")
    samples=tape.get("samples")
    if not isinstance(samples,list) or not 2<=len(samples)<=MAX_TICKS//3+2:
        raise ValueError("Invalid samples")
    prior=-1
    for s in samples:
        if not isinstance(s,list) or len(s)!=12 or not number(s[0],0,MAX_TICKS,True) or not prior<int(s[0]) or (prior>=0 and int(s[0])-prior>3):
            raise ValueError("Invalid timeline")
        prior=int(s[0])
        if not number(s[1],-10000,10000) or not number(s[2],-10000,10000) or not isinstance(s[3],str) or s[3] not in ANIMS or not number(s[4],0,ANIMS[s[3]]-1,True) or not number(s[5],-8,8) or type(s[6]) is not bool:
            raise ValueError("Invalid pose")
        if not number(s[7],-500,500) or not number(s[8],-500,500) or not number(s[9],0.01,4) or not number(s[10],0.01,4) or not number(s[11],0,1):
            raise ValueError("Invalid transform")
    if samples[0][0]!=0 or prior!=int(tape["ticks"]):
        raise ValueError("Invalid endpoints")
    return dict(version=2,room=tape["room"],ticks=prior,samples=samples)

def owner_hash(data):
    key=data.get("owner")
    if not isinstance(key,str) or not re.fullmatch(r"[a-f0-9]{64}",key):
        raise ValueError("Invalid owner key")
    return hashlib.sha256(key.encode("ascii")).hexdigest()

def cleanup(db,now):
    db.execute("DELETE FROM ghost_replays_v1 WHERE created<=?",(now-TTL,))

def get(db,path,now):
    url=urlsplit(path)
    q=parse_qs(url.query)
    if q.get("compat")!=[COMPAT]:
        return 409,{"error":"Replay compatibility mismatch"}
    cleanup(db,now)
    if url.path=="/v1/ghosts":
        room=q.get("room",[""])[0]
        if room not in ROOMS:
            raise ValueError("Unknown room")
        rows=db.execute("SELECT id,ticks FROM ghost_replays_v1 WHERE room=? AND compat=? ORDER BY ticks,id LIMIT 30",(room,COMPAT))
        return 200,{"room":room,"compat":COMPAT,"runs":[{"id":r[0],"name":"Echo "+r[0][:6].upper(),"ticks":r[1]} for r in rows],"verified":False}
    match=re.fullmatch(r"/v1/ghosts/([a-f0-9]{32})",url.path)
    if match:
        row=db.execute("SELECT tape FROM ghost_replays_v1 WHERE id=? AND compat=?",(match[1],COMPAT)).fetchone()
        if row:
            return 200,{"compat":COMPAT,"tape":json.loads(row[0]),"verified":False}
    return 404,{"error":"Replay unavailable"}

def post(db,path,data,now):
    if data.get("compat")!=COMPAT:
        return 409,{"error":"Replay compatibility mismatch"}
    owner=owner_hash(data)
    db.execute("BEGIN IMMEDIATE")
    cleanup(db,now)
    if path=="/v1/ghosts/remove":
        count=db.execute("DELETE FROM ghost_replays_v1 WHERE owner_hash=?",(owner,)).rowcount
        return 200,{"removed":count}
    if path!="/v1/ghosts/share" or data.get("consent") is not True:
        raise ValueError("Explicit sharing consent required")
    tape=validate(data.get("tape"))
    payload=json.dumps(tape,separators=(",",":"),allow_nan=False)
    if len(payload.encode("utf-8"))>MAX_BYTES-1024:
        return 413,{"error":"Replay too large"}
    old=db.execute("SELECT id FROM ghost_replays_v1 WHERE owner_hash=? AND room=? AND compat=?",(owner,tape["room"],COMPAT)).fetchone()
    if old is None and db.execute("SELECT COUNT(*) FROM ghost_replays_v1").fetchone()[0]>=CAPACITY:
        return 503,{"error":"Community storage full"}
    identifier=old[0] if old else secrets.token_hex(16)
    db.execute("""INSERT INTO ghost_replays_v1 VALUES(?,?,?,?,?,?,?)
        ON CONFLICT(owner_hash,room,compat) DO UPDATE SET ticks=excluded.ticks,created=excluded.created,tape=excluded.tape""",
        (identifier,owner,tape["room"],COMPAT,tape["ticks"],now,payload))
    return 200,{"id":identifier,"expires_in_days":30,"verified":False}
