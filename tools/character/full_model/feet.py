import os
import numpy as np
from scipy import ndimage as nd
from skimage.measure import marching_cubes
H=.0012; lo=np.array([-.075,-.165,-.03]); hi=np.array([.075,.09,.25]); n=((hi-lo)/H).astype(int); X=np.stack(np.meshgrid(*[lo[i]+(np.arange(n[i])+.5)*H for i in range(3)],indexing='ij'),-1)
def cap(a,b,ra,rb,sq=(1,1,1)):
    a,b,sq=map(np.array,(a,b,sq)); P=X*sq; a=a*sq; b=b*sq; ab=b-a; t=np.clip(((P-a)@ab)/(ab@ab),0,1); return np.linalg.norm(P-a-t[...,None]*ab,axis=-1)-(ra+(rb-ra)*t)
def u(a,b,r): h=np.clip(.5+.5*(b-a)/r,0,1); return b*(1-h)+a*h-r*h*(1-h)
# right foot seen from above: x+ is the big-toe side, toes point to -y
f=cap((0,.030,.075),(0,.026,.27),.0275,.040); f=u(f,cap((0,.052,.030),(0,.040,.050),.026,.022),.03); f=u(f,cap((0,.018,.066),(.006,-.055,.026),.026,.020),.03)
f=u(f,cap((-.006,.035,.022),(-.018,-.060,.016),.022,.017),.022); f=u(f,cap((.018,-.070,.018),(-.024,-.056,.014),.0185,.014),.018)
f=u(f,cap((.024,.024,.080),(.024,.024,.081),.011,.011),.016); f=u(f,cap((-.024,.032,.072),(-.024,.032,.073),.011,.011),.016)     # ankle bones
f=u(f,cap((0,.056,.060),(0,.050,.16),.009,.014),.022)       # heel tendon
toes=None
for a,b,ra,rb in (((.021,-.080,.017),(.018,-.118,.012),.0130,.0115),((.004,-.082,.016),(.003,-.117,.0095),.0092,.0082),((-.0095,-.077,.015),(-.0125,-.108,.009),.0086,.0077),((-.0215,-.070,.0135),(-.0255,-.096,.0085),.0082,.0073),((-.0320,-.060,.012),(-.0365,-.082,.008),.0078,.0070)):
    c=cap(a,b,ra,rb); toes=c if toes is None else u(toes,c,.0022)
f=u(f,toes,.009); f=np.maximum(f,-(X[...,2]-.0015)); f=nd.gaussian_filter(f,1.2); f=np.maximum(f,X[...,2]-.235)
v,F,_,_=marching_cubes(f.astype(np.float32),0,spacing=(H,)*3); v=v+lo+H/2; F=F[:,::-1]
nail=np.zeros(len(v)); 
for x,y,r in ((.018,-.124,.0072),(.003,-.1205,.005),(-.0125,-.1115,.0046),(-.0258,-.0995,.0043),(-.037,-.085,.004)): nail=np.maximum(nail,(np.hypot(v[:,0]-x,(v[:,1]-y)*.9)<r)&(v[:,2]>.0135-.004*(r<.006)))
np.savez(os.environ['GG_WORK']+'/foot.npz',v=v,f=F,nail=nail); print(len(v))
