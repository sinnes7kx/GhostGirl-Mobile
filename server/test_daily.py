import datetime as dt
import itertools
import json
import threading
import urllib.request
import urllib.error
import os
import tempfile
import unittest
import daily

class TestDaily(unittest.TestCase):
    def test_contract(self):
        spec=daily.build(20261206)
        self.assertEqual((spec["initial"],spec["tier"],spec["count"],spec["minimum"]),(416,1,10,5))
        self.assertEqual(spec["masks"],[161,770,44,28,280,37,704,193,274,578])
        self.assertEqual(spec["positions"],[[630,1220],[1106,1220],[1570,1220],[2005,1220],[631,520],[1112,520],[1570,520],[2014,520],[694,-180],[1098,-180]])
        spec=daily.build(20261207)
        self.assertEqual((spec["initial"],spec["tier"],spec["count"],spec["minimum"]),(628,2,11,6))
        self.assertEqual(spec["masks"],[1537,546,324,168,1104,42,84,392,388,515,1041])
        self.assertEqual(spec["positions"],[[627,1220],[1081,1220],[1483,1220],[2006,1220],[674,520],[1074,520],[1571,520],[1977,520],[628,-180],[1070,-180],[1480,-180]])
        spec=daily.build(20261208)
        self.assertEqual((spec["initial"],spec["tier"],spec["count"],spec["minimum"]),(102,0,8,4))
        self.assertEqual(spec["masks"],[131,19,140,76,50,112,104,133])
        self.assertEqual(spec["positions"],[[667,1220],[1064,1220],[1530,1220],[1935,1220],[622,520],[1105,520],[1578,520],[1996,520]])
    def test_solvable_dates(self):
        day=dt.date(2026,1,1)
        tiers=set()
        for offset in range(730):
            spec=daily.challenge((day+dt.timedelta(days=offset)).isoformat())
            tiers.add(spec["tier"])
            count,minimum=spec["count"],spec["minimum"]
            self.assertNotEqual(spec["initial"],spec["full"])
            self.assertEqual(len(set(spec["masks"])),count)
            self.assertFalse(any(daily.verified(list(m),spec) for n in range(1,minimum) for m in itertools.combinations(range(count),n)))
            self.assertTrue(any(daily.verified(list(m),spec) for m in itertools.combinations(range(count),minimum)))
        self.assertEqual(tiers,{0,1,2})
    def test_rank_and_replay(self):
        with tempfile.TemporaryDirectory() as d:
            daily.DB=os.path.join(d,"scores.sqlite3")
            daily.init()
            data=dict(player="a"*32,name="Ghost",version=daily.VERSION)
            with daily.connect() as db:
                run=daily.start(db,data,1000,"2026-12-06")
            solution=next(list(m) for m in itertools.combinations(range(run["count"]),run["minimum"]) if daily.verified(list(m),run))
            with daily.connect() as db:
                with self.assertRaises(ValueError):
                    daily.finish(db,dict(**data,token=run["token"],moves=[0]),2000)
            with daily.connect() as db:
                result=daily.finish(db,dict(**data,token=run["token"],moves=solution),31000)
                self.assertEqual(result["ms"],30000)
            with daily.connect() as db:
                with self.assertRaises(ValueError):
                    daily.finish(db,dict(**data,token=run["token"],moves=solution),32000)
            with daily.connect() as db:
                run=daily.start(db,data,40000,"2026-12-06")
            with daily.connect() as db:
                result=daily.finish(db,dict(**data,token=run["token"],moves=solution),60000)
                self.assertEqual(result["leaders"],[dict(name="Ghost",ms=20000)])
            with daily.connect() as db:
                self.assertEqual(daily.board(db,"2026-12-07"),[])
    def test_http_round_trip(self):
        with tempfile.TemporaryDirectory() as d:
            daily.DB=os.path.join(d,"http.sqlite3")
            daily.init()
            service=daily.ThreadingHTTPServer(("127.0.0.1",0),daily.Handler)
            thread=threading.Thread(target=service.serve_forever,daemon=True)
            thread.start()
            base="http://127.0.0.1:%d" % service.server_address[1]
            def request(path,payload=None):
                body=None if payload is None else json.dumps(payload).encode()
                req=urllib.request.Request(base+path,data=body,headers={"Content-Type":"application/json"})
                with urllib.request.urlopen(req,timeout=5) as response:
                    return json.load(response)
            try:
                board=request("/v1/daily")
                self.assertEqual(board["version"],daily.VERSION)
                profile=dict(player="b"*32,name="Moon Runner",version=daily.VERSION)
                run=request("/v1/start",profile)
                self.assertEqual(run["seed"],board["seed"])
                solution=next(list(m) for m in itertools.combinations(range(run["count"]),run["minimum"]) if daily.verified(list(m),run))
                payload=dict(**profile,token=run["token"],moves=solution)
                with self.assertRaises(urllib.error.HTTPError) as error:
                    request("/v1/finish",dict(payload,moves=[999]))
                self.assertEqual(error.exception.code,400)
                result=request("/v1/finish",payload)
                self.assertEqual(result["leaders"][0]["name"],"Moon Runner")
                self.assertEqual(request("/v1/daily")["leaders"],result["leaders"])
                with self.assertRaises(urllib.error.HTTPError) as error:
                    request("/v1/finish",payload)
                self.assertEqual(error.exception.code,400)
            finally:
                service.shutdown()
                service.server_close()
                thread.join(timeout=5)

if __name__=="__main__":
    unittest.main()
