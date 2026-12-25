import os
import numpy as np
from scipy import ndimage as nd
from skimage.measure import marching_cubes
H=.0012; lo=np.array([-.075,-.165,-.03]); hi=np.array([.075,.09,.25]); n=((hi-lo)/H).astype(int); X=np.stack(np.meshgrid(*[lo[i]+(np.arange(n[i])+.5)*H for i in range(3)],indexing='ij'),-1)
def cap(a,b,ra,rb,sq=(1,1,1)):
    a,b,sq=map(np.array,(a,b,sq)); P=X*sq; a=a*sq; b=b*sq; ab=b-a; t=np.clip(((P-a)@ab)/(ab@ab),0,1); return np.linalg.norm(P-a-t[...,None]*ab,axis=-1)-(ra+(rb-ra)*t)
def u(a,b,r): h=np.clip(.5+.5*(b-a)/r,0,1); return b*(1-h)+a*h-r*h*(1-h)
# right foot seen from above: x+ is the big-toe side, toes point to -y
f=cap((0,.030,.080),(0,.026,.27),.0205,.036); f=u(f,cap((0,.050,.026),(0,.040,.050),.0225,.0185),.026); f=u(f,cap((0,.020,.066),(.005,-.058,.0235),.0215,.0165),.030)
f=u(f,cap((-.005,.035,.020),(-.0165,-.060,.0145),.0195,.0150),.022); f=u(f,cap((.0165,-.072,.0165),(-.022,-.058,.0130),.0165,.0125),.018)
f=u(f,cap((.0165,.025,.082),(.0165,.025,.083),.0068,.0068),.014); f=u(f,cap((-.0165,.032,.074),(-.0165,.032,.075),.0068,.0068),.014)     # ankle bones
f=u(f,cap((0,.052,.055),(0,.044,.15),.0075,.012),.022)       # heel tendon
toes=None
for a,b,ra,rb in (((.0190,-.082,.0160),(.0160,-.1235,.0112),.0112,.0104),((.0035,-.084,.0165),(.0020,-.1245,.0088),.0080,.0074),((-.0090,-.079,.0155),(-.0120,-.1165,.0084),.0076,.0070),((-.0200,-.072,.0140),(-.0240,-.1055,.0080),.0072,.0066),((-.0295,-.062,.0125),(-.0345,-.0905,.0076),.0070,.0063)):
    c=cap(a,b,ra,rb); toes=c if toes is None else u(toes,c,.0014)
f=u(f,toes,.007); f=np.maximum(f,-(X[...,2]-.0015)); f=nd.gaussian_filter(f,.8); f=np.maximum(f,X[...,2]-.235)
v,F,_,_=marching_cubes(f.astype(np.float32),0,spacing=(H,)*3); v=v+lo+H/2; F=F[:,::-1]
nail=np.zeros(len(v)); 
for x,y,r in ((.0158,-.1290,.0062),(.0018,-.1285,.0043),(-.0122,-.1200,.0040),(-.0243,-.1090,.0037),(-.0350,-.0935,.0034)): nail=np.maximum(nail,(np.hypot(v[:,0]-x,(v[:,1]-y)*.9)<r)&(v[:,2]>.0135-.004*(r<.006)))
np.savez(os.environ['GG_WORK']+'/foot.npz',v=v,f=F,nail=nail); print(len(v))
