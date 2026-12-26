import os
from pathlib import Path
ROOT=str(Path(__file__).resolve().parents[2]); WORK=os.environ.get('GG_WORK','/tmp/level_art'); os.makedirs(WORK,exist_ok=True)
import numpy as np, cv2, time
im=cv2.imread(ROOT+'/art/weighed_door/hall_background.jpg'); H,W=im.shape[:2]
M=dict(np.load(WORK+'/cut.npz')); Y,X=np.mgrid[:H,:W].astype(np.float32)
luma=cv2.cvtColor(im,cv2.COLOR_BGR2GRAY).astype(np.float32)
el=lambda r:cv2.getStructuringElement(2,(2*r+1,)*2)
dil=lambda m,r:cv2.dilate(m.astype(np.uint8),el(r))>0
ero=lambda m,r:cv2.erode(m.astype(np.uint8),el(r),borderValue=1)>0
def poly(p):
    m=np.zeros((H,W),np.uint8); cv2.fillPoly(m,[np.array(p,np.int32)],1); return m>0
def soft(m,s=.9): return np.clip(cv2.GaussianBlur(m.astype(np.float32),(0,0),s)*1.3-.15,0,1)
def fill(src,hole,known=None,scale=.5,seed=1):
    """Paint `hole` from its surroundings: big shapes first, then grain."""
    bad=hole if known is None else (hole|~known)
    a=cv2.resize(src,None,fx=scale,fy=scale,interpolation=3); b=cv2.resize(bad.astype(np.uint8),(a.shape[1],a.shape[0]),interpolation=0)
    b=cv2.dilate(b,el(1)); q=cv2.inpaint(a,b,9,cv2.INPAINT_TELEA)
    g=cv2.GaussianBlur(q,(0,0),2.5); w=cv2.GaussianBlur(b.astype(np.float32),(0,0),2)[...,None]; q=q*(1-w)+g*w
    q=cv2.resize(q.astype(np.float32),(W,H),interpolation=3)
    n=np.random.RandomState(seed).randn(H//2,W//2).astype(np.float32); n=cv2.GaussianBlur(n,(0,0),1.1)*3+cv2.GaussianBlur(n,(0,0),5)*22
    q+=cv2.resize(n,(W,H))[...,None]
    w=cv2.GaussianBlur(dil(bad,1).astype(np.float32),(0,0),1.2)[...,None]
    return np.clip(src*(1-w)+q*w,0,255).astype(np.uint8)
# ---- window panes -------------------------------------------------------
arch=poly([(977,302),(985,240),(1010,190),(1060,130),(1130,85),(1230,45),(1420,24),(1560,50),(1640,95),(1690,170),(1710,302)])
up=arch&(cv2.GaussianBlur(luma,(0,0),.8)>104)&(Y<303)
up=cv2.morphologyEx(up.astype(np.uint8),cv2.MORPH_OPEN,el(1)); n,l,st,_=cv2.connectedComponentsWithStats(up); up=np.isin(l,[i for i in range(1,n) if st[i,4]>60])
low=(X>978)&(X<1706)&(Y>=300)&(Y<782)
for a,b in [(1110,1139),(1308,1345),(1489,1518),(1631,1649)]: low&=~((X>a)&(X<b))
bar=np.zeros((H,W),bool)
for c in (1039,1214.5,1582,1679): bar|=abs(X-c)<3.2
bar|=(abs(Y-301)<2.6)&((X<1308)|(X>1650)); bar|=(abs(Y-399)<2.4)&((X<1308)|(X>1650)); bar|=(abs(Y-684)<2.6)&(X<1112)
main=(up|low)&~(bar&(Y>298))
def side(p,xs,ys,t):
    r=poly(p); u=r&(luma>t)&(Y<275); u=cv2.morphologyEx(u.astype(np.uint8),cv2.MORPH_OPEN,el(1))>0
    d=r&(Y>=275)
    for c,h in xs: d&=~(abs(X-c)<h)
    for c in ys: d&=~(abs(Y-c)<2.2)
    return u|d
sl=side([(668,290),(672,230),(735,108),(800,230),(804,290),(804,508),(668,508)],[(697.5,3),(732.5,5),(770,3)],[364,461],84)
sr=side([(1797,290),(1800,230),(1840,100),(1884,230),(1886,290),(1886,700),(1797,700)],[(1818,3),(1841,4.5),(1866,3)],[364,460,508,608],84)
fade=np.where(X<900,np.clip((500-Y)/70,0,1),np.where(X>1790,np.clip((600-Y)/140,0,1),np.clip((783-Y)/3,0,1)))
pane=np.maximum(soft(main),np.maximum(soft(sl),soft(sr)))*fade
# ---- depth-ordered pieces -----------------------------------------------
band=(X<2010)&(X>1935)&(Y>560)
vine=M['vineR']&(X<2016)&(Y>280)
floor=poly([(0,900),(232,897),(420,903),(700,898),(1158,902),(1160,962),(1580,964),(1576,899),(1700,892),(2010,888),(2240,880),(2400,905),(2400,1230),(0,1230)])
rose_floor=poly([(205,870),(275,880),(275,900),(205,905)])|poly([(385,880),(430,850),(430,905),(385,900)])
doorway=poly([(2050,430),(2090,385),(2150,350),(2210,385),(2255,440),(2260,900),(2050,900)])
FRONT=M['pil']|M['lace']|(M['lan1'])|M['ledge']|M['arch']|M['rpil']|M['lan2']|vine|floor|(rose_floor&(luma>40))|doorway
FRONT|=M['pil']; FRONT=cv2.morphologyEx(FRONT.astype(np.uint8),cv2.MORPH_CLOSE,el(2))>0
COLS=(M['col1']|M['col2']|M['col3']|M['col4']|M['col5']|M['ban1']|M['ban2']|M['garl']|M['garR'])
FG=M['fgl']|M['fgr']
T=time.time()
front_rgb=fill(im,dil(FG,3)); 
# columns, with whatever stood in front of them painted back in
colshape=COLS.copy()
for c,x0,x1 in (('col3',813,928),('col5',1944,2006)):
    ys=np.where(M[c].any(1))[0]; pass
colshape|=poly([(1953,250),(1998,250),(1998,640),(2006,680),(2006,888),(1944,888),(1944,680),(1953,640)])
cols_rgb=fill(im,dil(FRONT&~FG,3)&colshape&~(COLS&~dil(FRONT,3)),known=None)
wall_rgb=fill(im,(dil(COLS|FRONT|colshape,5)|(dil(M['ledge'],22)&(X<600))|(dil(vine,16)&(X<2020)&(Y>560)))&(Y<960)|(Y>=905))
wall_rgb=np.where(dil(pane>.35,1)[...,None],fill(wall_rgb,dil(pane>.35,1),scale=1),wall_rgb)
# col5 hides behind its lamp: borrow its twin's stone, lit like its own
hid=dil(FRONT&~FG,4)&colshape&(X>1930); lowf=lambda a:cv2.GaussianBlur(a.astype(np.float32),(0,0),14)
twin=np.roll(cols_rgb,215,1).astype(np.float32); lit=lowf(cols_rgb)/np.maximum(lowf(twin),8)
hw=cv2.GaussianBlur(hid.astype(np.float32),(0,0),2)[...,None]; cols_rgb=np.clip(cols_rgb*(1-hw)+twin*lit*hw,0,255).astype(np.uint8)
diff=np.abs(cv2.GaussianBlur(im,(0,0),.8).astype(np.float32)-wall_rgb).max(2); key=np.clip((cv2.dilate(diff,el(2))-14)/16,0,1); key=cv2.GaussianBlur(key,(0,0),1)
loose=(M['ledge']&((X<582)|(Y<509)))|vine|rose_floor|M['lan1']|M['lan2']
loose&=~floor
# the world outside
o=im.copy(); p8=pane>.97; known=ero(p8,2)&~dil(COLS|FRONT,3)
def mirror(o,kn,a,b,lo,hi):   # reflect x-range [a,b] outward to [lo,hi]
    for x in range(lo,a): o[:,x]=o[:,min(2*a-x,b)]; kn[:,x]=kn[:,min(2*a-x,b)]
    for x in range(b+1,hi): o[:,x]=o[:,max(2*b-x,a)]; kn[:,x]=kn[:,max(2*b-x,a)]
mirror(o,known,980,1704,870,1750); mirror(o,known,671,801,560,870); mirror(o,known,1800,1883,1750,2010)

CX,CY,R=1479,232,136
R0=np.hypot(X-CX,Y-CY)
raw=ero(p8,2)&~dil(COLS|FRONT,3)&(X>978)&(X<1706)
x0,x1,y0,y1=900,1780,0,800
def fsr(src,kn,box,sc):
    x0,x1,y0,y1=box; a=cv2.resize(src[y0:y1,x0:x1],None,fx=sc,fy=sc,interpolation=3); k=cv2.resize(kn[y0:y1,x0:x1].astype(np.uint8),(a.shape[1],a.shape[0]),interpolation=0)
    k=cv2.erode(k,el(1)); lab=cv2.cvtColor(a,cv2.COLOR_BGR2Lab); d=np.zeros_like(lab); cv2.xphoto.inpaint(lab,k*255,d,cv2.xphoto.INPAINT_FSR_FAST)
    r=src.copy(); r[y0:y1,x0:x1]=cv2.resize(cv2.cvtColor(d,cv2.COLOR_Lab2BGR),(x1-x0,y1-y0),interpolation=3); return r
E1=np.hypot((X-1419)/112,(Y-147)/50); E2=np.hypot((X-1483)/136,(Y-266)/99)
clean=raw&(ero(up,5)|(Y>303))
sky_kn=clean&(R0>R+9)&(E1>1.08)&(E2>1.06)
moon_kn=clean&(R0<R-7)&((E1<.86)|(E2<.90))

BX=(970,1712,16,790)
scene=fsr(im,raw,BX,.5)                       # castle, bridge and trees, bars painted out
def bridge(src,y0,y1):
    r=src.astype(np.float32).copy()
    for a,b in [(1033,1045),(1106,1143),(1208,1221),(1304,1349),(1485,1522),(1576,1588),(1627,1653),(1673,1685)]:
        g=b-a+1; mid=(a+b)/2
        for x in range(a,b+1):
            yy=np.arange(y0,y1); xl=2*a-1-x; xr=2*b+1-x
            L=np.dstack([np.interp(yy-.062*(x-xl),np.arange(H),r[:,xl,c]) for c in range(3)])[0]; Rr=np.dstack([np.interp(yy+.062*(xr-x),np.arange(H),src[:,xr,c]) for c in range(3)])[0]
            t=np.clip((x-mid)/7+.5,0,1); r[y0:y1,x]=L*(1-t)+Rr*t
    return np.clip(r,0,255).astype(np.uint8)
for y,a,b in ((301,970,1310),(301,1645,1712),(399,970,1310),(399,1645,1712),(684,970,1115)):   # glazing bars
    u,d=y-6,y+6; t=((np.arange(u,d)-u)/(d-u))[:,None,None]; scene_src=im if y==301 and a==970 else scene_src
    scene_src=scene_src.copy(); scene_src[u:d,a:b]=(scene_src[u-1,a:b][None]*(1-t)+scene_src[d,a:b][None]*t).astype(np.uint8)
scene=bridge(scene_src,372,784)
sky=fsr(im,sky_kn&(Y<470),(970,1712,16,470),.35)
moon=fsr(im,moon_kn,(CX-R-6,CX+R+6,CY-R-6,CY+R+6),.5)
def keep(kn): return cv2.GaussianBlur((~dil(~kn,1)).astype(np.float32),(0,0),1.5)[...,None]
def grade(a): # paint has no stray hues: hold the fill to the sky's own purple
    l=cv2.cvtColor(a,cv2.COLOR_BGR2GRAY).astype(np.float32); return l
v=im[raw&(Y<470)].astype(np.float32); lv=v@np.array([.114,.587,.299]); fit=[np.polyfit(lv,v[:,c],2) for c in range(3)]
def tint(a):
    l=cv2.cvtColor(a,cv2.COLOR_BGR2GRAY).astype(np.float32); return np.dstack([np.polyval(f,l) for f in fit])
w=keep(sky_kn&(Y<470)); sky=im*w+cv2.GaussianBlur(tint(sky),(0,0),1.6)*(1-w)
scene=scene.astype(np.float32)
w=keep(moon_kn); moon=im*w+cv2.GaussianBlur(tint(moon),(0,0),1.2)*(1-w)
disc=np.clip((R-R0)/1.8+.5,0,1)[...,None]
soft_m=cv2.GaussianBlur(moon.astype(np.float32),(0,0),7); wk=cv2.GaussianBlur(moon_kn.astype(np.float32),(0,0),4)[...,None]; moon=moon*wk+soft_m*(1-wk); mg=moon.mean(2,keepdims=True); moon=mg*.62+moon*.38; moon=np.clip((moon-198)*1.12+np.array([222,206,212]),0,250)*(1-.16*np.clip(R0/R,0,1)[...,None]**3)
rim=np.exp(-((R0-R+4)/5)**2)[...,None]*26
halo=np.exp(-np.clip(R0-R,0,None)/60)[...,None]*np.array([40,26,32])
castle=np.clip((112-cv2.GaussianBlur(luma,(0,0),.8))/18,0,1)*raw*((X>1520)&(Y>325)&(Y<430)); castle=castle.astype(np.float32)[...,None]
night=sky+halo*(1-disc); night=night*(1-disc)+(moon+rim)*disc; nc=cv2.morphologyEx(night.astype(np.float32),cv2.MORPH_CLOSE,el(6)); nw=cv2.GaussianBlur(((nc-night).max(2)>7).astype(np.float32),(0,0),1.5)[...,None]*(Y<312)[...,None]; night=night*(1-nw)+nc*nw; night=night*(1-castle)+im*castle
yy=np.clip((Y-385)/45,0,1)[...,None]; o=np.clip(night*(1-yy)+scene*yy,0,255).astype(np.uint8)
g=np.random.RandomState(3).randn(H,W).astype(np.float32); o=np.clip(o+cv2.GaussianBlur(g,(0,0),1)[...,None]*2.2,0,255).astype(np.uint8)
base=o.copy()
o[:18]=o[18]
base=o.copy()
for x in range(600,982): o[:,x]=base[:,1964-x]
for x in range(1699,1960): o[:,x]=base[:,3398-x]
sidek=(ero(p8,2)&~dil(COLS|FRONT,6))
for a0,b0,lo,hi in ((673,799,500,868),(1801,1868,1766,2060)):
    piece=fill(im,~(sidek&(X>=a0)&(X<=b0)),scale=.5); r=b0-a0; xs=np.arange(W); m=np.abs(((xs-a0)%(2*r))); m=np.where(m>r,2*r-m,m)+a0
    piece=piece[:,m.astype(int)]; ww=np.clip(np.minimum(X-lo,hi-X)/40,0,1)[...,None]; o=(o*(1-ww)+piece*ww).astype(np.uint8)
low=fill(o,(Y>778)|(X<520)|(X>2040),scale=.25)
out=low; print('fill',time.time()-T)
def save(n,rgb,a):
    a=(np.clip(a,0,1)*255).astype(np.uint8); cv2.imwrite(f'{WORK}/L_{n}.png',np.dstack([rgb,a]))
save('outside',out,np.ones((H,W)))
wa=(1-pane)*(Y<975); save('wall',wall_rgb,wa)
save('cols',cols_rgb,soft(colshape)*np.where(X<700,1,1)*np.clip((892-Y)/45,0,1))
fa=soft(FRONT|(FG&(Y>900))); fa=np.where(dil(loose,1)&~floor&~dil(M['ledge']&~loose,1)&~M['pil']&~M['arch'],fa*key,fa)
save('front',front_rgb,fa)
save('near',im,soft(FG))
