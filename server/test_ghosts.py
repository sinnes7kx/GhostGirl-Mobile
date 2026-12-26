import copy
import json
import os
import tempfile
import threading
import unittest
import urllib.request
import urllib.error
from unittest.mock import patch
import daily
import ghosts

def tape():
    sample=[0,100,620,"hook_idle_right",0,0,False,24,-122,0.43,0.43,1]
    end=sample.copy()
    end[0]=3
    return dict(version=2,room="weighed_door",ticks=3,samples=[sample,end])

class GhostTests(unittest.TestCase):
    def setUp(self):
        self.temp=tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        old=daily.DB
        self.addCleanup(setattr,daily,"DB",old)
        daily.DB=os.path.join(self.temp.name,"test.sqlite")
        daily.init()
        self.owner="a"*64
        self.data=dict(compat=ghosts.COMPAT,owner=self.owner,consent=True,tape=tape())

    def test_validation(self):
        self.assertEqual(ghosts.validate(tape()),tape())
        for key,value in [("room","../other"),("ticks",True),("ticks",8),("version",1)]:
            bad=tape()
            bad[key]=value
            with self.assertRaises(ValueError):
                ghosts.validate(bad)
        for index,value in [(0,0),(1,float("nan")),(3,"invalid"),(4,64),(6,1),(9,-1)]:
            bad=tape()
            bad["samples"][1][index]=value
            with self.assertRaises(ValueError):
                ghosts.validate(bad)

    def test_share_replace_remove_expire(self):
        path="/v1/ghosts?room=weighed_door&compat="+ghosts.COMPAT
        with daily.connect() as db:
            self.assertEqual(ghosts.get(db,path,100)[1]["runs"],[])
        with daily.connect() as db:
            status,result=ghosts.post(db,"/v1/ghosts/share",self.data,100)
            self.assertEqual(status,200)
            identifier=result["id"]
        with daily.connect() as db:
            public=ghosts.get(db,path,101)[1]
            self.assertEqual(len(public["runs"]),1)
            self.assertNotIn(self.owner,json.dumps(public))
            self.assertFalse(public["verified"])
            self.assertEqual(ghosts.get(db,"/v1/ghosts/"+identifier+"?compat="+ghosts.COMPAT,101)[1]["tape"],tape())
        with daily.connect() as db:
            result=ghosts.post(db,"/v1/ghosts/share",self.data,102)[1]
            self.assertEqual(result["id"],identifier)
        with daily.connect() as db:
            self.assertEqual(ghosts.post(db,"/v1/ghosts/remove",dict(compat=ghosts.COMPAT,owner="b"*64),103)[1]["removed"],0)
        with daily.connect() as db:
            self.assertEqual(ghosts.post(db,"/v1/ghosts/remove",self.data,104)[1]["removed"],1)
        with daily.connect() as db:
            self.assertEqual(ghosts.get(db,path,105)[1]["runs"],[])
        with daily.connect() as db:
            ghosts.post(db,"/v1/ghosts/share",self.data,110)
        with daily.connect() as db:
            self.assertEqual(ghosts.get(db,path,110+ghosts.TTL)[1]["runs"],[])

    def test_consent_compat_capacity(self):
        with daily.connect() as db:
            with self.assertRaises(ValueError):
                ghosts.post(db,"/v1/ghosts/share",dict(self.data,consent=False),100)
        with daily.connect() as db:
            self.assertEqual(ghosts.post(db,"/v1/ghosts/share",dict(self.data,compat="old"),100)[0],409)
        with patch.object(ghosts,"CAPACITY",0),daily.connect() as db:
            self.assertEqual(ghosts.post(db,"/v1/ghosts/share",self.data,100)[0],503)

    def test_http(self):
        service=daily.ThreadingHTTPServer(("127.0.0.1",0),daily.Handler)
        thread=threading.Thread(target=service.serve_forever,daemon=True)
        thread.start()
        self.addCleanup(thread.join,5)
        self.addCleanup(service.server_close)
        self.addCleanup(service.shutdown)
        base="http://127.0.0.1:%d"%service.server_address[1]
        def call(path,payload=None):
            request=urllib.request.Request(base+path,data=None if payload is None else json.dumps(payload).encode(),headers={"Content-Type":"application/json"})
            with urllib.request.urlopen(request,timeout=5) as response:
                return json.load(response)
        path="/v1/ghosts?room=weighed_door&compat="+ghosts.COMPAT
        with patch.dict(os.environ,{"GHOST_BOARD_ENABLED":"0"}):
            with self.assertRaises(urllib.error.HTTPError) as error:
                call(path)
            self.assertEqual(error.exception.code,404)
        with patch.dict(os.environ,{"GHOST_BOARD_ENABLED":"1"}):
            result=call("/v1/ghosts/share",self.data)
            self.assertEqual(call(path)["runs"][0]["id"],result["id"])
            self.assertEqual(call("/v1/ghosts/"+result["id"]+"?compat="+ghosts.COMPAT)["tape"],tape())
            self.assertEqual(call("/v1/ghosts/remove",self.data)["removed"],1)
            self.assertEqual(call(path)["runs"],[])
            self.assertEqual(call("/v1/daily")["version"],daily.VERSION)

if __name__=="__main__":
    unittest.main()
