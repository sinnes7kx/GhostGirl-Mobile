import datetime as dt
import itertools
import os
import tempfile
import unittest
import daily

class TestDaily(unittest.TestCase):
    def test_contract(self):
        spec=daily.build(20261206)
        self.assertEqual(spec["initial"],154)
        self.assertEqual(spec["masks"],[41,194,28,13,84,161,82,162])
        self.assertEqual(spec["positions"][0],[606,1220])
    def test_solvable_dates(self):
        day=dt.date(2026,1,1)
        for offset in range(730):
            spec=daily.challenge((day+dt.timedelta(days=offset)).isoformat())
            self.assertNotEqual(spec["initial"],255)
            self.assertEqual(len(set(spec["masks"])),8)
            self.assertFalse(any(daily.verified(list(m),spec) for n in range(1,4) for m in itertools.combinations(range(8),n)))
            self.assertTrue(any(daily.verified(list(m),spec) for m in itertools.combinations(range(8),4)))
    def test_rank_and_replay(self):
        with tempfile.TemporaryDirectory() as d:
            daily.DB=os.path.join(d,"scores.sqlite3")
            daily.init()
            data=dict(player="a"*32,name="Ghost",version=1)
            with daily.connect() as db:
                run=daily.start(db,data,1000,"2026-12-06")
            solution=next(list(m) for m in itertools.combinations(range(8),4) if daily.verified(list(m),run))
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
if __name__=="__main__":
    unittest.main()
