import os, sys; from scene import *
from scipy.sparse import coo_matrix, diags
from scipy.ndimage import gaussian_filter1d
from scipy.sparse.csgraph import connected_components
from matplotlib.path import Path
S=os.environ['GG_WORK'].rstrip('/')+'/'; hx=lambda h: np.array([int(h[i:i+2],16) for i in (0,2,4)])/255.
sm=lambda t: (lambda t:t*t*(3-2*t))(np.clip(t,0,1)); mix=lambda a,b,w: a*(1-w)+b*w
PAL={'patch':dict(red=hx('94384c'),teal=hx('3d7080'),dark=hx('262235'),pale=hx('d9d5e8'),yoke=hx('2c2740')),'moon':dict(red=hx('9a82cc'),teal=hx('86a6d6'),dark=hx('45486f'),pale=hx('f1effc'),yoke=hx('5a5a8a'))}
P=PAL[sys.argv[1]]; outfit,feet,style=sys.argv[2].split('-'); boots=feet=='boots'; plain=outfit=='ivory'; views=sys.argv[3].split(','); SK=hx('d6d8f0'); SH=hx('8f8fc4')
d=np.load(S+'whole.npz'); v,f,c=d['v'].astype(float),d['f'],d['c']/255.
x,z=v[:,0],v[:,2]; ax=np.abs(x); face=(v[:,1]<-.01)&(ax<.072)
e=np.concatenate([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]]); mk=face&((np.hypot((x+.038)/.021,(z-.796)/.034)<1)|(np.hypot((ax-.047)/.016,(z-.712)/.024)<1)); e=e[mk[e].any(1)]; ids=np.unique(e); k=np.searchsorted(ids,e); A=coo_matrix((np.ones(2*len(e)),(np.r_[k[:,0],k[:,1]],np.r_[k[:,1],k[:,0]])),(len(ids),)*2).tocsr(); D=np.asarray(A.sum(1)).ravel()[:,None]; q=v[ids]; mm=mk[ids][:,None]
for _ in range(150): q=q+((A@q)/D-q)*.7*mm
v[ids]=q
for _ in range(2):        # finer triangles where the features are painted
    pick=((np.abs(v[:,0])<.078)&(v[:,2]>.660)&(v[:,2]<.792)&(v[:,1]<-.02))[f].all(1)&~((np.abs(v[:,2]-.72)<.018)[f].all(1)); F0=f[pick]; ed=np.sort(np.concatenate([F0[:,[0,1]],F0[:,[1,2]],F0[:,[2,0]]]),1); ue,ei=np.unique(ed,axis=0,return_inverse=True); ei=ei.ravel().reshape(3,-1)+len(v); v=np.r_[v,v[ue].mean(1)]; c=np.r_[c,c[ue].mean(1)]; f=np.r_[f[~pick],np.c_[F0[:,0],ei[0],ei[2]],np.c_[ei[0],F0[:,1],ei[1]],np.c_[ei[2],ei[1],F0[:,2]],np.c_[ei[0],ei[1],ei[2]]].astype(np.int64)
lum=c.mean(1); x,y,z=v.T; ax=np.abs(x)
skinny=(c[:,0]>.50)&(c[:,0]-c[:,2]>.02)&(c.max(1)-c.min(1)<.33)&(c[:,0]>c[:,1])&(c[:,1]>=c[:,2]*.95)
def dye(c):
    l=c.mean(1); w=np.clip((c[:,0]-np.maximum(c[:,1],c[:,2]))/.13,0,1)[:,None]; t=np.clip((np.minimum(c[:,1],c[:,2])-c[:,0])/.07,0,1)[:,None]; g=np.clip(l/.72,0,1)[:,None]
    return np.clip(mix(P['dark'],P['pale'],g)*(1-w)*(1-t)+P['red']*w*np.clip(l/.27,.3,1.7)[:,None]+P['teal']*t*(1-w)*np.clip(l/.30,.3,1.7)[:,None],0,1)
col=dye(c); skin=lambda l: mix(SH*.55,SK,sm(np.clip(l/.82,0,1))[:,None])
# --- head: silver hair, white face, hollow eyes
head=(z>np.where(ax>.085,np.interp(ax,[.085,.13,.18],[.617,.617,.596]),.635))&(ax<.26); red=(c[:,0]-np.maximum(c[:,1],c[:,2])>.13); face=Path([(-.030,.838),(-.060,.815),(-.074,.785),(-.076,.74),(-.071,.70),(-.045,.63),(.045,.63),(.071,.70),(.076,.74),(.071,.768),(.045,.785),(.015,.811),(-.015,.832)]).contains_points(np.c_[x,z])&(y<-.005)
g=np.clip((lum-.05)/.20,0,1)[:,None]**.75; hair=mix(hx('6d74a2'),hx('eef0fb'),g); tone=np.where((skinny|(lum>.45))[:,None]&(ax<.10)[:,None]&(z<.80)[:,None],skin(lum),hair)
pale=(ax>.085)&(lum>.40)&~red; tone=np.where(pale[:,None],P['pale'],tone); tone=np.where((red&(ax>.080))[:,None],col,tone); col=np.where(head[:,None],tone,col)
eye=np.hypot((ax-.0405)/.0205,(z-.7465-.12*(ax-.0405))/.0160); inface=face&head; fc=np.tile(SK,(n:=len(v),1)); ring=np.exp(-np.maximum(eye-1,0)*2.6)*.62; fc=mix(fc,hx('8783b4'),ring[:,None])
bx=np.array([.0150,.022,.032,.043,.054,.064,.071]); bz=np.array([.7715,.7765,.7815,.7838,.7820,.7765,.7705]); bw=np.array([.0012,.0021,.0024,.0022,.0018,.0012,.0004]); bd=np.abs(z-np.interp(ax,bx,bz))/np.interp(ax,bx,bw); fc=mix(fc,hx('6f6c98'),((1-sm((bd-.75)/.5))*(ax>.0145)*(ax<.0715)*.9)[:,None])
lx=np.abs(x+.0005)/.0285; lb=.6652+.0185*np.clip(lx,0,1)**2.3; lt=.6843+.0010*np.cos(np.clip(lx*3.4-1,-3.14,3.14))-.0006*np.clip(lx,0,1)**2; lip=sm((z-lb)/.0014)*sm((lt-z)/.0012)*sm((1-lx)/.10); ml=np.exp(-((z-(.6795+.0040*lx**2))/.0011)**2); fc=mix(fc,mix(hx('a98bb4'),hx('5d4468'),ml[:,None]*.8),(lip*.88)[:,None])
fc=fc*sm((eye-.80)/.30)[:,None]; col=np.where(inface[:,None],fc,col); v[:,1]+=np.where(face,.010*sm((1.05-eye)/.5),0)
# --- closed neckline: the open skin becomes a dark lace yoke up to the choker
neck=(z>.455)&(z<.652)&(ax<.115)&skinny&(y<.10); chin=(z>.628)&(y<-.045); neck&=~chin&~head|((z<.640)&(y>-.045)&neck)
e=np.concatenate([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]]); near=(z>.44)&(z<.66)&(ax<.13)&(y<.02); e=e[near[e].all(1)]; n=len(v); A=coo_matrix((np.ones(2*len(e)),(np.r_[e[:,0],e[:,1]],np.r_[e[:,1],e[:,0]])),(n,n)).tocsr(); ids=np.flatnonzero(near); A=A[ids][:,ids]; D=np.asarray(A.sum(1)).ravel()+1e-9; w=neck[ids]*1.; w0=w.copy(); q=v[ids]
for _ in range(120): w=np.maximum(w0*0,(A@w)/D)*.5+w0*.5
for _ in range(160): q=q+((A@q)/D[:,None]-q)*(.6*w0)[:,None]
q[:,1]-=.0035*w0*sm((w-.4)/.4); v[ids]=q; th=np.arctan2(x,-(y-.02)); lace=.5+.5*np.sin(x*2*np.pi/.0105+3*np.sin(z*55))*np.sin(z*2*np.pi/.0105); rib=.80+.20*np.cos(x*2*np.pi/.021)
yk=mix(P['yoke']*.75,P['yoke']*1.9,(sm((lace-.62)/.2)*.55)[:,None])*rib[:,None]; col=np.where(neck[:,None],np.clip(yk,0,1),col)
# --- a modest bodice: ease the corset front back to one gentle line
zz=[.32,.36,.40,.44,.48,.52,.56]; ease=np.interp(z,zz,[0,.004,.022,.034,.034,.018,0])*sm((-.015-y)/.075)*(ax<.150); v[:,1]+=ease; y=v[:,1]
# --- take the puppets, strings, arms and (barefoot) boots away
string=(ax>.074)&(ax<.102)&(z<.720)&(z>.655)&(y<.03)&~face
skull=np.sqrt((x/.1125)**2+((y-.025)/.125)**2+((z-.80)/.113)**2); nobunch=(z>.60)&(skull>1.0)&~face&~((ax<.075)&(z<.70))&~((ax<.110)&(z<.79))|((ax>.10)&(z>.575)&(skull>1)&(lum*0+z>.66))
half=np.interp(z,[-.5,-.078,.048,.22,.285],[.37,.37,.345,.235,.150])+.004
def beyond(sg,a,b,end): a,b=np.array(a),np.array(b); u=(b-a)/np.linalg.norm(b-a); q=np.c_[x,z]-a; t=q@u; r=np.abs(q[:,0]*-u[1]+q[:,1]*u[0]); L=np.linalg.norm(b-a); return (x*sg>.13)&((t>L+end)|(r>.095)|(y<-.135)|(skinny&(lum>.60)&(c.max(1)-c.min(1)<.24)&(t>L-.03)))&(z<.80)
cut=np.zeros(n,bool); up=z>.285; sl=(z>.36)&up&(z<.66); bodyw=np.interp(z,[.285,.34,.40,.44],[.150,.125,.14,.30])
cut|=up&(z<.44)&(ax>bodyw)&~((z>.385)&(ax>.145)&(ax<.27)); cut|=sl&beyond(-1,(-.150,.55),(-.206,.4375),.052); cut|=sl&beyond(1,(.150,.57),(.225,.487),.036); cut|=(z>.60)&(ax>.252); cut|=(z<=.285)&(ax>half); cut|=(z<.56)&(y<-.155)&(ax>.10)&up
skirt=(z<.285)&~((z<-.10)&(ax<.158)&(y<.12)&(y>-.115)); low=z<=.285; leg=(z<-.13)&(ax<.158)&(np.abs(y)<.13); cut|=low&~skirt&~leg; cut|=string; cut|=(z>.44)&(z<.62)&(x>.245)&((y<-.06)|(x>.275))
if style in ('long','bob'): cut|=nobunch
cut|=up if plain else (z>.652)|((z>.60)&(ax>.10)&(z>.618))
def comp(F,least):
    q=np.unique(F,return_inverse=True); k=q[1].reshape(-1,3); m=len(q[0]); _,l=connected_components(coo_matrix((np.ones(2*len(k),np.int8),(np.r_[k[:,0],k[:,1]],np.r_[k[:,1],k[:,2]])),(m,m)),False); s=np.bincount(l[k[:,0]]); return F[s[l[k[:,0]]]>=least]
keep=~cut[f].any(1); fz=z[f]; top=comp(f[keep&(fz.min(1)>=.285-.004)],2500); isk=skirt&low;  sk=comp(f[keep&isk[f].all(1)],2500); lg=f[keep&leg[f].all(1)]
if not boots: lg=lg[fz[keep&leg[f].all(1)].min(1)>-.668]
lg=comp(lg,60000 if not boots else 40000)
parts=[]
def add(V,F,C): u,i=np.unique(F,return_inverse=True); parts.append((V[u],i.reshape(-1,3),C[u]))
plain or add(v,top,col)
# --- the skirt, a little longer, over two more tiers cut from its own lower half
og=np.load(S+'oldgirl.npz'); DY=-.028; O=lambda n:(og[n+'_v'].astype(float)+[0,DY,0],og[n+'_f'],og[n+'_c'].astype(float)); fit=lambda c,m: np.clip(c*(SK/m),0,1)
q,g,k=O('face'); l=k.mean(1); add(q,g,fit(k,np.median(k,0)*1.02)*sm((l-.20)/.25)[:,None]); q,g,k=O('neck'); g=g[(q[:,2]>(.560 if plain else .642))[g].all(1)]; add(q,g,fit(k,np.median(k,0)))
hv,hf,hc=O('hair'); hc=np.clip(hc**.88,0,1); front=[[.28,.34,.40,.46,.52,.57,.60,.64],[-.100,-.108,-.120,-.127,-.122,-.100,-.075,-.05]] if plain else [[.28,.34,.40,.46,.52,.57,.60,.64],[-.120,-.120,-.128,-.130,-.122,-.095,-.075,-.05]]
ty=np.interp(hv[:,2],*front); tx=np.interp(hv[:,2],[.28,.40,.50,.58,.62],[.12,.15,.19,.17,.08]); inn=(np.abs(hv[:,0])<tx)&(hv[:,1]<.02)&(hv[:,1]>ty)&(hv[:,2]<.62)
for sg in (-1,1):          # move each front lock forward as one piece
    L=(hv[:,0]*sg>0)&(hv[:,1]<.03)&(hv[:,2]<.72); b=np.clip(((hv[:,2]-.1)/.01).astype(int),0,63); need=np.zeros(64); p=inn&L; np.maximum.at(need,b[p],(hv[:,1]-ty+.006)[p]); need=np.convolve(np.maximum.reduce([np.roll(need,k) for k in range(-3,4)]),np.ones(9)/9,'same'); hv[:,1]-=np.where(L,np.interp(hv[:,2],.105+.01*np.arange(64),need)*sm((.03-hv[:,1])/.03),0)
if style in ('bob','pigtails'): th=np.arctan2(hv[:,0],hv[:,1]-.03); rng=np.random.default_rng(4); jag=(.560 if style=='bob' else .625)+.014*np.interp((th+np.pi)*22,np.arange(140),rng.uniform(-1,1,140)); hf=hf[(hv[:,2]>jag)[hf].all(1)]
add(hv,hf,hc)
if style in ('half','pigtails'): bm=(z>np.interp(ax,[.085,.13,.18],[.617,.617,.596]))&(ax>.088)&(ax<.252)&(np.sqrt((x/.1125)**2+((y-.025)/.125)**2+((z-.80)/.113)**2)>1.02)&~((ax<.110)&(z<.79)); add(v+[0,.005,.012],comp(f[bm[f].all(1)],2500),np.where(((c[:,0]-c[:,2]>.10))[:,None],col,np.clip(col*[.97,.99,1.0],0,1)))
dep=np.maximum(0,.285-z); a=np.arctan2(x,-y/.64); S1=v.copy(); S1[:,2]=.285-dep*1.16; (None if plain else add(S1,sk,col))
for shift,turn,flare,shade in () if plain else ((.185,.9,.95,.86),(.345,2.3,1.03,.74)):
    q=v.copy(); ct,st=np.cos(turn),np.sin(turn); X,Y=x,y/.64; q[:,0]=(X*ct-Y*st)*flare; q[:,1]=(X*st+Y*ct)*.64*flare; zz=.285-dep*1.10-shift; floor=-.60-(.10 if shift>.3 else 0); q[:,2]=np.where(zz<floor,floor+(zz-floor)*.33,zz); F=sk[(z[sk].max(1)<.075)]; add(q,F,col*shade)
tt=np.linspace(0,2*np.pi,241)[:-1]; zs=np.linspace(.24,-.47,60); plain or 0; rr0=np.interp(zs,[-.47,-.2,-.03,.1,.24],[.262,.268,.258,.205,.105]); G=np.stack([np.stack([r*(1+.02*np.sin(tt*30))*np.sin(tt),-.64*r*(1+.02*np.sin(tt*30))*np.cos(tt),np.full(240,q)],1) for r,q in zip(rr0,zs)]).reshape(-1,3)
i,j=np.meshgrid(np.arange(59),np.arange(240),indexing='ij'); p0=(i*240+j).ravel(); p1=(i*240+(j+1)%240).ravel(); plain or add(G,np.r_[np.c_[p0,p0+240,p1],np.c_[p1,p0+240,p1+240]],np.tile(P['dark']*.8,(len(G),1)))
if plain:
    IV,IS=hx('e9e4ee'),hx('a9a3cc'); t=np.load(S+'top.npz'); tv=t['v']; tc=mix(np.tile(IV,(len(tv),1)),hx('d9d4e8'),(t['s']*.45)[:,None]); w0,c0,d0=t['wd']; k=((tv[:,2]>.268)&(tv[:,2]<.302)&(np.abs(tv[:,0])<.135)); tt=np.linspace(0,2*np.pi,361); bz=np.array([.2765,.2785,.2825,.2865,.2885]); bo=np.array([.003,.0098,.0118,.0098,.003]); B=np.stack([np.stack([(w0+o)*np.sin(tt),c0-(d0+o)*np.cos(tt),np.full(361,q)],1) for q,o in zip(bz,bo)]).reshape(-1,3); i,j=np.meshgrid(np.arange(4),np.arange(360),indexing='ij'); p0=(i*361+j).ravel(); add(B,np.r_[np.c_[p0,p0+1,p0+361],np.c_[p0+1,p0+362,p0+361]],np.tile(mix(IV,IS,.16),(len(B),1))); add(tv,t['f'][:,::-1],tc)
    # knee length: slim at the waist, opening into large soft waves with a rolled hem
    M1,R1=1440,380; T=np.linspace(0,2*np.pi,M1,endpoint=False); q=np.linspace(0,1,R1)[:,None]; nw=7; ph=nw*T+.75*np.sin(2*T+.5)+.45*np.sin(3*T+2.1); size=1+.22*np.sin(2*T+1)+.14*np.sin(5*T); grow=q**1.55; turn=.75*np.sin(1.7*q)
    wave=np.cos(ph+turn*2); pleat=.0022*np.sin(T*44+2*np.sin(T*5))*np.exp(-q/.16); small=np.cos(ph*3+1.0+turn*5)*.10*np.sin(np.pi*np.clip(q*1.25,0,1)); amp=.0030+.056*grow*size; rad=w0+.006+.030*np.sin(np.clip(q*3.0,0,np.pi))*(1-q)+.132*q**.92+amp*(wave+small)*sm(q/.05+.1)+pleat
    TT=T+(.62/nw)*grow*np.sin(ph+turn*2); asp=mix(np.full_like(q,d0/w0),.88,sm(q/.6)); zz1=.284-q*.625+.030*grow*wave*size+.006*np.sin(2*T+.6)*q
    G3=np.stack([rad*np.sin(TT),c0*(1-q)+.012*q-rad*asp*np.cos(TT),zz1],-1); val=np.clip(wave+small,-1,1); gc=mix(np.tile(IV,(R1*M1,1)),IS,np.clip(.46*np.maximum(0,-val)*sm(q/.3)+.16*sm((q-.55)/.45),0,1).reshape(-1,1))
    i,j=np.meshgrid(np.arange(R1-1),np.arange(M1),indexing='ij'); p0=(i*M1+j).ravel(); p1=(i*M1+(j+1)%M1).ravel(); add(G3.reshape(-1,3),np.r_[np.c_[p0,p0+M1,p1],np.c_[p1,p0+M1,p1+M1]],gc)
    H0=G3[-1]; tg=np.roll(H0,-1,0)-np.roll(H0,1,0); tg/=np.linalg.norm(tg,axis=1)[:,None]; dn=G3[-1]-G3[-12]; dn-=tg*(dn*tg).sum(1)[:,None]; dn/=np.linalg.norm(dn,axis=1)[:,None]; sd=np.cross(tg,dn); u=np.linspace(0,2*np.pi,14,endpoint=False)[:,None,None]; HT=(H0+.0052*(np.cos(u)*dn+np.sin(u)*sd)).reshape(-1,3); i,j=np.meshgrid(np.arange(14),np.arange(M1),indexing='ij'); f0=lambda a,b:((a%14)*M1+b%M1).ravel(); tf=np.r_[np.c_[f0(i,j),f0(i+1,j),f0(i,j+1)],np.c_[f0(i,j+1),f0(i+1,j),f0(i+1,j+1)]]
    ce=HT[tf].mean(1)-H0[tf[:,0]%M1]; nn=np.cross(HT[tf[:,1]]-HT[tf[:,0]],HT[tf[:,2]]-HT[tf[:,0]]); tf=np.where(((nn*ce).sum(1)<0)[:,None],tf[:,::-1],tf); add(HT,tf,np.tile(mix(IV,IS,.12),(len(HT),1)))
# --- legs and feet
if boots: add(v,lg,col)
else:
    lc=np.tile(SK,(n,1)); lc=mix(lc,SH*1.15,(.35*sm((-.30-z)/-.35*0+(z+.45)/.35))[:,None]); q=v.copy(); add(q,lg[z[lg].min(1)>-.508],lc); ft=np.load(S+'foot.npz'); fv,ff,nail=ft['v'],ft['f'],ft['nail']; zj=-.655
    ZT,HB,NA=-.500,.098,96; av=np.linspace(-np.pi,np.pi,NA,endpoint=False); wrap=lambda d: np.angle(np.exp(1j*d))
    def ring(P,h,c=None):           # outline of a limb at one height: centre and radius per angle
        p=P[np.abs(P[:,2]-h)<.004][:,:2]; c=(p.min(0)+p.max(0))/2 if c is None else c; d=p-c; t=np.arctan2(d[:,1],d[:,0]); r=np.hypot(*d.T); R=np.array([np.median(r[np.abs(wrap(t-a))<.09]) if (np.abs(wrap(t-a))<.09).any() else np.nan for a in av]); ok=~np.isnan(R); return c,gaussian_filter1d(np.interp(av,np.r_[av[ok]-2*np.pi,av[ok],av[ok]+2*np.pi],np.tile(R[ok],3)),1.5,mode='wrap')
    LV=np.unique(lg); 
    for sg in (-1,1):
        P=v[LV[x[LV]*sg>0]]; j=P[np.abs(P[:,2]+.655)<.006]; base=(j.min(0)+j.max(0))/2; a0=sg*.13; fx=fv*[(-1 if sg>0 else 1),1,1]; X,Y=fx[:,0],fx[:,1]-.026; o=np.c_[base[0]+X*np.cos(a0)-Y*np.sin(a0),base[1]+X*np.sin(a0)+Y*np.cos(a0),-.855+fx[:,2]]; h=fx[:,2]; ZB=-.855+HB
        c1,r1=ring(P,ZT); c1u,r1u=ring(P,ZT+.03); c0,r0=ring(o,ZB); c0d,r0d=ring(o,ZB-.012); L=ZT-ZB; tt=np.linspace(0,1,70)[:,None]; H=[2*tt**3-3*tt**2+1,tt**3-2*tt**2+tt,-2*tt**3+3*tt**2,tt**3-tt**2]
        her=lambda a,da,b,db: H[0]*a+H[1]*da*L+H[2]*b+H[3]*db*L; RR=her(r1,(r1-r1u)/.03,r0,(r0d-r0)/.012*.8); CC=her(c1,(c1-c1u)/.03,c0,(c0d-c0)/.012*.8)
        G=np.stack([CC[:,:1]+RR*np.cos(av),CC[:,1:]+RR*np.sin(av),np.repeat(ZT-L*tt,NA,1)],-1).reshape(-1,3); i,jj=np.meshgrid(np.arange(69),np.arange(NA),indexing='ij'); p0=(i*NA+jj).ravel(); p1=(i*NA+(jj+1)%NA).ravel(); add(G,np.r_[np.c_[p0,p0+NA,p1],np.c_[p1,p0+NA,p1+NA]],np.tile(SK,(len(G),1)))
        C=np.tile(SK,(len(o),1)); C=mix(C,SH*1.1,(.22*sm((.012-h)/.012))[:,None]); C=mix(C,hx('c9c8ea'),(nail*.6)[:,None]); k=h[ff].max(1)<HB+.0015; add(o,ff[k][:,::-1] if sg<0 else ff[k],C)
# --- arms: the model's own right arm, lowered; mirrored for the left
q,g,k=O('arm'); k=fit(k,np.median(k,0))
from scipy.ndimage import gaussian_filter      # the upper arm was fused to the old dress: rebuild it as one smooth sleeve of skin
J=.135; zs=np.linspace(J,.47,90); an=np.linspace(-np.pi,np.pi,72,endpoint=False); CX=np.interp(zs,[.10,.15,.20,.24,.30,.35,.47],[-.232,-.205,-.185,-.172,-.160,-.150,-.145]); CY=np.interp(zs,[.12,.2,.3,.47],[.022,.040,.060,.062])+DY; RR=np.full((90,72),np.nan)
for i,h in enumerate(zs):
    p=q[np.abs(q[:,2]-h)<.005]; dx,dy=p[:,0]-CX[i],p[:,1]-CY[i]; r=np.hypot(dx,dy); t=np.arctan2(dy,dx); md=np.median(r)
    for j in range(72):
        w=(np.abs(np.angle(np.exp(1j*(t-an[j]))))<.07)&(r>md*np.interp(h,[.17,.21],[.3,.72]))&(r<md*np.interp(h,[.17,.21],[2.,1.22]))
        if w.any() and not (h>.215 and abs(np.angle(np.exp(1j*(an[j]+.5))))<1.25): RR[i,j]=np.median(r[w])
    ok=~np.isnan(RR[i]); RR[i]=np.interp(an,np.r_[an[ok]-2*np.pi,an[ok],an[ok]+2*np.pi],np.tile(RR[i][ok],3))
SM=gaussian_filter(RR,(7,3),mode=('nearest','wrap')); w=sm((zs-J)/.09)[:,None]; RR=RR*(1-w)+SM*w; g=g[(q[:,2]<J+.004)[g].all(1)]
k=mix(k,SK,sm((q[:,2]-J+.09)/.085)[:,None]); lq=np.stack([CX[:,None]+RR*np.cos(an),CY[:,None]+RR*np.sin(an),np.repeat(zs[:,None],72,1)],-1).reshape(-1,3); i,j=np.meshgrid(np.arange(89),np.arange(72),indexing='ij'); p0=(i*72+j).ravel(); p1=(i*72+(j+1)%72).ravel(); lf=np.r_[np.c_[p0,p1,p0+72],np.c_[p1,p1+72,p0+72]]+len(q); q=np.r_[q,lq]; g=np.r_[g,lf]; k=np.r_[k,np.tile(SK,(len(lq),1))]
if not plain: g=g[(q[:,2]<.440)[g].all(1)]; q=(q-[-.147,.034,.43])*[.90,.90,1]+[-.199,.004,.43]
add(q,g,k); add(q*[-1,1,1],g[:,::-1],k)
V=np.concatenate([p[0] for p in parts]); o=np.cumsum([0]+[len(p[0]) for p in parts]); F=np.concatenate([p[1]+k for p,k in zip(parts,o)]); C=np.concatenate([p[2] for p in parts]); print(sys.argv[1:],len(V),len(F),flush=True)
if len(sys.argv)>5: np.savez(sys.argv[5],**{f'{k}{i}':a.astype(t) for i,q in enumerate(parts) for k,a,t in zip('vfc',q,(np.float32,np.int32,np.float32))},skirt=G3 if plain else 0)
if views==['none']: sys.exit()
start(); m=mesh('girl',V,F,np.clip(C,0,1)); bpy.context.scene.cycles.samples=int(sys.argv[4]); mt=m.data.materials[0]; nt=mt.node_tree; b=nt.nodes['Principled BSDF']; r=nt.nodes.new('ShaderNodeMath'); r.operation='MULTIPLY'; r.inputs[1].default_value=2.5; r.use_clamp=True; nt.links.new(nt.nodes['Color Attribute'].outputs[0],r.inputs[0]); mm=nt.nodes.new('ShaderNodeMath'); mm.operation='MULTIPLY'; mm.inputs[1].default_value=.45; nt.links.new(r.outputs[0],mm.inputs[0]); nt.links.new(mm.outputs[0],b.inputs['Specular IOR Level'])
for i in views:
    if i=='face': shot(f'{S}r/g_{sys.argv[1]}_{sys.argv[2]}_face.png',(0,0,.70),.62,-18,900,900)
    else: shot(f'{S}r/g_{sys.argv[1]}_{sys.argv[2]}_{i}.png',(0,0,-.01),2.02,float(i),700,1400)
