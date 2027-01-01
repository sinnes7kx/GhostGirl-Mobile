"""the same rigged model with its dress as a mesh of its own, for the Wardrobe"""
import exp as XP,inspect
import sys
from diva import *
from cls import classify
s=inspect.getsource(XP.export)
def once(a,b):
    global s;assert s.count(a)==1,a;s=s.replace(a,b)
once("    for k,p in enumerate(j['meshes'][0]['primitives']):\n        F=m.F[m.mat==k]","    base=j['meshes'][0]['primitives'];extra=copy.deepcopy(base[0]);base.append(extra)\n    for k,p in enumerate(base):\n        F=m.F[(m.mat==(0 if k==2 else k))&(DR if k==2 else ~DR)]")
once("    ib=np.stack","    j['meshes']=[{'name':'Body','primitives':base[:2]},{'name':'Dress','primitives':[extra]}]\n    ib=np.stack")
once("{'name':'GhostGirl','children':[1,2]},{'name':'ghost_girl_two_legs','mesh':0,'skin':0}","{'name':'GhostGirl','children':[1,2,3]},{'name':'Body','mesh':0,'skin':0},{'name':'Dress','mesh':1,'skin':0}")
once("ni={b:i+2","ni={b:i+3")
m=getm();l=m.lab0[m.inv][m.F];nh=(l==0).sum(1);lb=np.where(nh>1,0,np.median(l,axis=1).astype(int));lb=np.where((nh<=1)&(lb==0),2,lb)
DR=(classify(lb,m.stump[m.F].any(1),m.mat==1,m.Pn[m.F].mean(1))==1)&(m.mat==0);print('dress triangles',DR.sum())
XP.__dict__['DR']=DR;exec(s,XP.__dict__)
O=everything(m);XP.__dict__['export'](m,{k:sparse(L,t) for k,(L,t) in O.items()},sys.argv[1])
