from where import ROOT,MODELS
from diva import *
import exp,os,sys
m=getm();O=everything(m);A={k:sparse(L,t) for k,(L,t) in O.items()}
p=MODELS+'/ghost_girl_two_legs_rigged.glb'
if len(sys.argv)>1: p=sys.argv[1]
elif os.path.exists(p): sys.exit('name taken')
exp.export(m,A,p);print(p,os.path.getsize(p));print({k:float(t[-1]) for k,(L,t) in O.items()})
