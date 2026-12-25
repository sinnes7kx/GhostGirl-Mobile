import os, sys; from scene import *
from scipy.sparse import coo_matrix, diags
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
    IV,IS=hx('e9e4ee'),hx('a9a3cc'); t=np.load(S+'top.npz'); tv=t['v']; tc=mix(np.tile(IV,(len(tv),1)),hx('c9c2e0'),(t['s']*.55)[:,None]); w0,c0,d0=t['wd']; k=((tv[:,2]>.268)&(tv[:,2]<.302)&(np.abs(tv[:,0])<.135)); tt=np.linspace(0,2*np.pi,361); bz=np.array([.266,.268,.284,.300,.302]); bo=np.array([.004,.021,.0225,.021,.004]); B=np.stack([np.stack([(w0+o)*np.sin(tt),c0-(d0+o)*np.cos(tt),np.full(361,q)],1) for q,o in zip(bz,bo)]).reshape(-1,3); i,j=np.meshgrid(np.arange(4),np.arange(360),indexing='ij'); p0=(i*361+j).ravel(); add(B,np.r_[np.c_[p0,p0+1,p0+361],np.c_[p0+1,p0+362,p0+361]],np.tile(hx('9a91c6'),(len(B),1))); add(tv,t['f'][:,::-1],tc)
    M1,R1=1440,420; T=np.linspace(0,2*np.pi,M1,endpoint=False); q=np.linspace(0,1,R1)[:,None]; phs=T+.16*np.sin(3*T+1)+.10*np.sin(5*T+2); amp=sm(q/.9)*.021+.003; fold=np.sin(phs*15+.5*np.sin(q*3))*amp*.62+np.sin(phs*31+1.3)*amp*.22+np.sin(phs*7+2)*amp*.45
    rad=w0+.006+(q**.85)*.118+.030*np.sin(np.clip(q*3.2,0,np.pi))+fold*sm(q/.05+.1); asp=mix(np.full_like(q,d0/w0),.84,sm(q/.6)); zz1=.284-q*(.80+.022*np.sin(3*T+.6)+.012*np.sin(7*T)); SX=rad*np.sin(T); SY=c0*(1-q)+.012*q-rad*asp*np.cos(T); G=np.stack([SX,SY,np.broadcast_to(zz1,SX.shape)],-1).reshape(-1,3)
    i,j=np.meshgrid(np.arange(R1-1),np.arange(M1),indexing='ij'); p0=(i*M1+j).ravel(); p1=(i*M1+(j+1)%M1).ravel(); val=np.clip(fold/(amp+1e-6),-1,1); gc=mix(np.tile(IV,(R1*M1,1)),IS,np.clip(.30*np.maximum(0,-val)+.38*sm((q-.55)/.45),0,1).reshape(-1,1)); hem=((q>.965)|((q>.935)&(q<.945)))*np.ones((1,M1)); gc=mix(gc,hx('8f86bd'),(hem*.6).reshape(-1,1)); add(G,np.r_[np.c_[p0,p0+M1,p1],np.c_[p1,p0+M1,p1+M1]],gc)
# --- legs and feet
if boots: add(v,lg,col)
else:
    lc=np.tile(SK,(n,1)); lc=mix(lc,SH*1.15,(.35*sm((-.30-z)/-.35*0+(z+.45)/.35))[:,None]); q=v.copy(); add(q,lg,lc); ft=np.load(S+'foot.npz'); fv,ff,nail=ft['v'],ft['f'],ft['nail']; zj=-.655
    for sg in (-1,1):
        u=np.unique(lg); u=u[(x[u]*sg>0)&(np.abs(z[u]-zj)<.006)]; cx,cy=[(v[u,i].min()+v[u,i].max())/2 for i in (0,1)]; tb=np.arctan2(v[u,1]-cy,v[u,0]-cx); rb=np.hypot(v[u,0]-cx,v[u,1]-cy); B=np.array([np.median(rb[np.abs(np.angle(np.exp(1j*(tb-t))))<.12]) for t in np.linspace(-np.pi,np.pi,49)])
        p=fv*[-sg if sg>0 else 1,1,1] if False else fv*[(-1 if sg>0 else 1),1,1]; h=p[:,2]; keepf=h[ff].max(1)<.2; ctr=np.stack([np.zeros(len(h)),np.interp(h,[0,.06,.12,.2],[.03,.03,.028,.026])],1); dx=p[:,:2]-ctr; r=np.hypot(*dx.T); t=np.arctan2(dx[:,1],dx[:,0]); w=sm((h-.085)/.10); r=mix(r,np.interp(t,np.linspace(-np.pi,np.pi,49),B),w)
        o=np.c_[cx+r*np.cos(t),cy+(ctr[:,1]-.026)+r*np.sin(t),zj-.2+h]; C=np.tile(SK,(len(o),1)); C=mix(C,SH*1.1,(.30*sm((.02-h)/.02))[:,None]); C=mix(C,hx('a7a4d6'),(nail*.7)[:,None]); add(o,ff[keepf][:,::-1] if sg<0 else ff[keepf],C)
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
if len(sys.argv)>5: np.savez(sys.argv[5],v=V.astype(np.float32),f=F.astype(np.int32),c=(np.clip(C,0,1)*255).astype(np.uint8))
start(); m=mesh('girl',V,F,np.clip(C,0,1)); bpy.context.scene.cycles.samples=int(sys.argv[4]); mt=m.data.materials[0]; nt=mt.node_tree; b=nt.nodes['Principled BSDF']; r=nt.nodes.new('ShaderNodeMath'); r.operation='MULTIPLY'; r.inputs[1].default_value=2.5; r.use_clamp=True; nt.links.new(nt.nodes['Color Attribute'].outputs[0],r.inputs[0]); mm=nt.nodes.new('ShaderNodeMath'); mm.operation='MULTIPLY'; mm.inputs[1].default_value=.45; nt.links.new(r.outputs[0],mm.inputs[0]); nt.links.new(mm.outputs[0],b.inputs['Specular IOR Level'])
for i in views:
    if i=='face': shot(f'{S}r/g_{sys.argv[1]}_{sys.argv[2]}_face.png',(0,0,.70),.62,-18,900,900)
    else: shot(f'{S}r/g_{sys.argv[1]}_{sys.argv[2]}_{i}.png',(0,0,-.01),2.02,float(i),700,1400)
