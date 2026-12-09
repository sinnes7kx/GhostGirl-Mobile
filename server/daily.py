"""Ghost Girl Daily v2: standard-library HTTP/SQLite leaderboard.
Run behind HTTPS reverse proxy. Ranked time and daily date are server-owned.
The server verifies circuit moves, not player movement or binary integrity.
"""
import datetime as dt
import json
import os
import re
import secrets
import sqlite3
import time
import ghosts
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

VERSION = 2
COUNTS = (8, 10, 11)
SCRAMBLES = (4, 5, 6)
MAX_MOVES = 256
DB = os.environ.get("DAILY_DB", "daily.sqlite3")


def day_now():
    return dt.datetime.now(dt.timezone.utc).date().isoformat()


def build(seed):
    tier = seed % 3
    count, minimum = COUNTS[tier], SCRAMBLES[tier]
    full = (1 << count) - 1
    rng = (seed ^ (seed >> 11) ^ 0x59d2f15) & 0x7fffffff
    order = list(range(count))
    def advance():
        nonlocal rng
        rng = (rng * 1664525 + 1013904223) & 0x7fffffff
        return rng
    for i in range(count-1, 0, -1):
        j = advance() % (i + 1)
        order[i], order[j] = order[j], order[i]
    masks = [0] * count
    for i, index in enumerate(order):
        masks[index] = (1 << index) | (1 << order[(i-1)%count]) | (1 << order[(i+1)%count])
    state = full
    choices = list(range(count))
    for _ in range(minimum):
        state ^= masks[choices.pop(advance() % len(choices))]
    positions = [[650 + (i%4)*440 + advance()%101-50, 1220 - (i//4)*700] for i in range(count)]
    return dict(seed=seed, tier=tier, count=count, minimum=minimum, full=full,
                initial=state, masks=masks, positions=positions)

def challenge(day):
    return dict(day=day, version=VERSION, **build(int(day.replace("-", ""))))


def verified(moves, spec):
    if not isinstance(moves, list) or not 1 <= len(moves) <= MAX_MOVES:
        return False
    state = spec["initial"]
    for move in moves:
        if type(move) is not int or not 0 <= move < spec["count"]:
            return False
        state ^= spec["masks"][move]
    return state == spec["full"]


def connect():
    db = sqlite3.connect(DB, timeout=10)
    db.row_factory = sqlite3.Row
    return db


def init():
    with connect() as db:
        ghosts.init(db)
        db.executescript("""
        CREATE TABLE IF NOT EXISTS runs_v2(token TEXT PRIMARY KEY, player TEXT NOT NULL,
            name TEXT NOT NULL, day TEXT NOT NULL, started INTEGER NOT NULL, used INTEGER DEFAULT 0);
        CREATE TABLE IF NOT EXISTS scores_v2(day TEXT NOT NULL, player TEXT NOT NULL,
            name TEXT NOT NULL, ms INTEGER NOT NULL, PRIMARY KEY(day,player));
        """)


def board(db, day):
    return [dict(row) for row in db.execute(
        "SELECT name,ms FROM scores_v2 WHERE day=? ORDER BY ms ASC,player ASC LIMIT 20",(day,))]


def start(db, data, now, day):
    player = data.get("player")
    name = data.get("name")
    if data.get("version") != VERSION or not isinstance(player,str) or not re.fullmatch(r"[a-f0-9]{32}",player):
        raise ValueError("Invalid version or player")
    if not isinstance(name,str) or not re.fullmatch(r"[A-Za-z0-9 _.-]{1,20}",name) or not name.strip():
        raise ValueError("Choose a 1–20 character display name")
    if db.execute("SELECT COUNT(*) FROM runs_v2 WHERE player=? AND started>?",(player,now-60000)).fetchone()[0]>=8:
        raise ValueError("Too many starts; try again shortly")
    db.execute("DELETE FROM runs_v2 WHERE started<?",(now-48*3600*1000,))
    token = secrets.token_hex(24)
    db.execute("INSERT INTO runs_v2(token,player,name,day,started) VALUES(?,?,?,?,?)",(token,player,name.strip(),day,now))
    return dict(token=token,**challenge(day))


def finish(db, data, now):
    token = data.get("token")
    if not isinstance(token,str) or not re.fullmatch(r"[a-f0-9]{48}",token):
        raise ValueError("Invalid run")
    db.execute("BEGIN IMMEDIATE")
    row = db.execute("SELECT * FROM runs_v2 WHERE token=?",(token,)).fetchone()
    if not row or row["used"] or data.get("player") != row["player"] or data.get("version")!=VERSION:
        raise ValueError("Invalid or already submitted run")
    ms = now - row["started"]
    if ms < 0 or ms > 48*3600*1000 or not verified(data.get("moves"),challenge(row["day"])):
        raise ValueError("Invalid or expired completion")
    db.execute("UPDATE runs_v2 SET used=1 WHERE token=?",(token,))
    db.execute("""INSERT INTO scores_v2(day,player,name,ms) VALUES(?,?,?,?)
        ON CONFLICT(day,player) DO UPDATE SET name=excluded.name,ms=excluded.ms
        WHERE excluded.ms<scores_v2.ms""",(row["day"],row["player"],row["name"],ms))
    return dict(day=row["day"],ms=ms,leaders=board(db,row["day"]))


class Handler(BaseHTTPRequestHandler):
    def send_json(self, status, data):
        body=json.dumps(data,ensure_ascii=True,separators=(",",":")).encode()
        self.send_response(status)
        self.send_header("Content-Type","application/json")
        self.send_header("Content-Length",str(len(body)))
        self.send_header("Cache-Control","no-store")
        self.end_headers()
        self.wfile.write(body)
    def do_GET(self):
        if self.path.startswith("/v1/ghosts"):
            return self.ghost_request(False)
        if self.path!="/v1/daily":
            return self.send_json(404,{"error":"Not found"})
        day=day_now()
        with connect() as db:
            self.send_json(200,dict(**challenge(day),leaders=board(db,day)))
    def do_POST(self):
        if self.path.startswith("/v1/ghosts"):
            return self.ghost_request(True)
        try:
            if self.path not in ("/v1/start","/v1/finish"):
                return self.send_json(404,{"error":"Not found"})
            size=int(self.headers.get("Content-Length","0"))
            if not 1<=size<=8192:
                return self.send_json(413,{"error":"Invalid request size"})
            data=json.loads(self.rfile.read(size))
            if not isinstance(data,dict):
                raise ValueError("Invalid JSON")
            now=time.time_ns()//1_000_000
            with connect() as db:
                result=start(db,data,now,day_now()) if self.path=="/v1/start" else finish(db,data,now)
            self.send_json(200,result)
        except (ValueError,TypeError,OverflowError):
            self.send_json(400,{"error":"Invalid request or completion"})
        except sqlite3.Error:
            self.send_json(503,{"error":"Leaderboard temporarily unavailable"})

    def ghost_request(self, write):
        if not ghosts.enabled():
            return self.send_json(404,{"error":"Community replays disabled"})
        try:
            now=int(time.time())
            data=None
            if write:
                if self.path not in ("/v1/ghosts/share","/v1/ghosts/remove"):
                    return self.send_json(404,{"error":"Not found"})
                size=int(self.headers.get("Content-Length","0"))
                if not 1<=size<=ghosts.MAX_BYTES:
                    return self.send_json(413,{"error":"Invalid request size"})
                self.connection.settimeout(15)
                data=json.loads(self.rfile.read(size))
                if not isinstance(data,dict):
                    raise ValueError("Invalid JSON")
            with connect() as db:
                status,result=ghosts.post(db,self.path,data,now) if write else ghosts.get(db,self.path,now)
            return self.send_json(status,result)
        except (ValueError,TypeError,OverflowError,RecursionError,TimeoutError):
            return self.send_json(400,{"error":"Invalid replay request"})
        except sqlite3.Error:
            return self.send_json(503,{"error":"Community storage temporarily unavailable"})


if __name__=="__main__":
    init()
    ThreadingHTTPServer((os.environ.get("DAILY_BIND","127.0.0.1"),int(os.environ.get("PORT","8080"))),Handler).serve_forever()
