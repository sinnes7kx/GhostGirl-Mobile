from where import ROOT,MODELS
import sys,json,struct,numpy as np
from lib import *
import scipy.sparse as sp
OLD=MODELS+'/ghost_girl_rigged.glb'
Sc=(1.6402729749679565-.0014999317936599255)/(.9510825276374817+.9519575238227844);Y0=.0014999317936599255
T=lambda p:(np.asarray(p,float)+[0,.9519575238227844,0])*Sc+[0,Y0,0]
ss=lambda x:(lambda t:t*t*(3-2*t))(np.clip(x,0,1))
nrm=lambda v:np.asarray(v)/np.linalg.norm(v)
def rmin(a,b):
    a=nrm(a);b=nrm(b);v=np.cross(a,b);c=a@b;K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]);return np.eye(3)+K+K@K/(1+c)
ref=json.load(open('ref.json'));names=list(ref);par={n:(ref[n]['parent'] if ref[n]['parent'] in ref else None) for n in names}
Mo={n:np.array(ref[n]['M']) for n in names}
for n in names:
    u,_,v=np.linalg.svd(Mo[n][:3,:3]);Mo[n][:3,:3]=u@v
def build():
    m=model();Z=np.load('lab.npz');lab=Z['lab'];first=Z['first'];inv=Z['inv'];comp=Z['comp']
    P=m.P[first];f=inv[m.F];n=len(P);x,y,z=P.T
    E=np.vstack([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]])
    from scipy.sparse.csgraph import connected_components as CC0
    lab=lab.copy()
    for rep in range(2): # stray specks join what surrounds them
        for grp,lim in(((0,),60),((1,2,3,4),60)):
            iq=np.where(np.isin(lab,grp))[0];mp=np.full(n,-1);mp[iq]=np.arange(len(iq));e_=mp[E];e_=e_[(e_>=0).all(1)]
            _,c_=CC0(sp.coo_matrix((np.ones(len(e_)),(e_[:,0],e_[:,1])),(len(iq),)*2),False);bc_=np.bincount(c_)
            for q_ in np.where(bc_<lim)[0]:
                vs=iq[c_==q_];nb=E[np.isin(E,vs).any(1)].ravel();nb=lab[nb[~np.isin(nb,vs)]];nb=nb[nb>=0]
                if len(nb): lab[vs]=np.bincount(nb).argmax();print('speck',bc_[q_],grp,'->',lab[vs[0]],P[vs].mean(0).round(2))
    J={'Root':(0,0,0),'Hips':(.003,.10,0),'Spine':(.002,.30,0),'Head':(.002,.622,-.05)}
    # original-space joints (scaled afterwards by T)
    leg={'Left':[(.092,.06,-.02),(.047,-.42,-.045),(-.007,-.80,-.078),(-.012,-.925,.0)],'Right':[(-.076,.06,-.003),(-.018,-.42,.037),(.035,-.80,.030),(.054,-.925,.095)]}
    arm={'Left':[(.03,.535,-.045),(.112,.515,-.048),(.167,.268,-.058),(.236,.108,-.001),(.268,.045,.006),(.276,.012,.016),(.272,-.02,.024)],
         'Right':[(-.03,.535,-.04),(-.104,.515,-.042),(-.161,.268,-.050),(-.236,.108,-.006),(-.271,.040,.002),(-.280,.004,.012),(-.279,-.03,.018)]}
    pos={k:T(v) for k,v in J.items()};pos['Root']=np.zeros(3);tail={'Hips':pos['Spine'],'Spine':None}
    dirs={}
    for s in leg:
        q=[T(p) for p in leg[s]]
        for k,b in enumerate(('UpperLeg','LowerLeg','Foot','Toes')):
            pos[s+b]=q[k];dirs[s+b]=(q[k+1]-q[k]) if k<3 else np.array([0,0,1.])
        q=[T(p) for p in arm[s]]
        for k,b in enumerate(('Shoulder','UpperArm','LowerArm','Hand','Fingers','FingerTips')): pos[s+b]=q[k];dirs[s+b]=q[k+1]-q[k]
    # ---- hair chains
    hair=lab==0;hc=np.array([0,0,-.04]);hy=[.668,.548,.428,.308,.19]
    ang=np.arctan2(x-hc[0],z-hc[2]);hth=np.array([np.arctan2(Mo[f'Hair{k:02d}_1'][0,3],Mo[f'Hair{k:02d}_1'][2,3]+.02) for k in range(1,15)])
    use=[]
    for k in range(14):
        pts=[];last=None
        for lv,h in enumerate(hy):
            w=hair*np.exp(-((y-h)/.03)**2)*np.exp(-(np.angle(np.exp(1j*(ang-hth[k])))/.16)**2);w*=np.hypot(x,z+.04)>.06
            if w.sum()>1.2: last=(P*w[:,None]).sum(0)/w.sum();ok=True
            else:
                ok=False
                if last is None: r=.1;last=np.array([r*np.sin(hth[k]),h,-.04+r*np.cos(hth[k])])
            pts.append((np.array([last[0],h,last[2]]),ok))
        use.append(sum(o for _,o in pts));q=[T(p) for p,_ in pts]
        for l in range(4): pos[f'Hair{k+1:02d}_{l+1}']=q[l];dirs[f'Hair{k+1:02d}_{l+1}']=q[l+1]-q[l]
    print('hair levels found',use)
    use=np.array(use)>=2;use[0]=False
    # ---- skirt
    sy=[.215,.085,-.035,-.155,-.275];sc=np.array([.005,0,0.0])
    tors=lab==2;legax=lambda s,yy:np.stack([np.interp(yy,[-.42,.06],[leg[s][1][i],leg[s][0][i]]) for i in(0,2)],-1)
    vn=np.zeros((n,3));fn=np.cross(P[f[:,1]]-P[f[:,0]],P[f[:,2]]-P[f[:,0]])
    for k in range(3): np.add.at(vn,f[:,k],fn)
    vn/=np.linalg.norm(vn,axis=1)[:,None]+1e-15
    stump=np.zeros(n,bool);side=np.where(x>.008,1,-1)
    for s,g in(('Left',1),('Right',-1)):
        a=legax(s,y);r=np.stack([x,z],1)-a;d=np.hypot(*r.T);stump|=tors&(side==g)&(y<.045)&(d<.112)&((vn[:,[0,2]]*r).sum(1)>0)
    # a real thigh stump has the skirt lying outside it: check with rays, then clean up by neighbours
    q=np.where(stump)[0];rr=np.stack([P[q,0]-np.where(side[q]>0,legax('Left',y[q])[:,0],legax('Right',y[q])[:,0]),0*q,P[q,2]-np.where(side[q]>0,legax('Left',y[q])[:,1],legax('Right',y[q])[:,1])],1);rr/=np.linalg.norm(rr,axis=1)[:,None]
    scn=rs.EmbreeScene();TriangleMesh(scn,P[f[tors[f].all(1)]].astype(np.float32));hitn=np.zeros(len(q))
    for tw in(-.5,-.2,.2,.5):
        c_,s_=np.cos(tw),np.sin(tw);dd=np.stack([rr[:,0]*c_+rr[:,2]*s_,0*rr[:,0],-rr[:,0]*s_+rr[:,2]*c_],1);hh_=scn.run((P[q]+dd*.004).astype(np.float32),dd.astype(np.float32),output=1);hitn+=(hh_['primID']>=0)&(hh_['tfar']<.25)
    stump[:]=False;stump[q]=hitn>=3
    ec=E[tors[E].all(1)];Ac=sp.coo_matrix((np.ones(len(ec)),(ec[:,0],ec[:,1])),(n,n));Ac=((Ac+Ac.T)>0).astype(float).tocsr();dg=np.asarray(Ac.sum(1)).ravel()+1e-9
    for _ in range(6): fr_=Ac@stump/dg;stump=np.where(fr_>.6,True,np.where(fr_<.4,False,stump))&tors&(y<.06)
    from scipy.sparse.csgraph import connected_components as CC
    si=np.where(stump)[0];_,cl=CC(Ac[si][:,si],False);bc=np.bincount(cl);print('stump parts',np.sort(bc)[::-1][:8]);stump[si[bc[cl]<60]]=False
    sk=tors&~stump;sa=np.arctan2(x-sc[0],z-sc[2]);sth=np.arange(12)*np.pi/6
    for k in range(12):
        pts=[];last=None
        for h in sy:
            w=sk*np.exp(-((y-h)/.03)**2)*np.exp(-(np.angle(np.exp(1j*(sa-sth[k])))/.2)**2)*(np.hypot(x,z)>.05)
            if w.sum()>.5: last=(P*w[:,None]).sum(0)/w.sum()
            pts.append(T([last[0],h,last[2]]))
        for l in range(4): pos[f'Skirt{k+1:02d}_{l+1}']=pts[l];dirs[f'Skirt{k+1:02d}_{l+1}']=pts[l+1]-pts[l]
    # ---- rest matrices: same axes as the old rig, turned the least needed to follow this body
    Mn={}
    for b in names:
        M=np.eye(4)
        if b=='WingsPoint': M=Mo[b].copy();M[:3,3]=T((0,.47,-.115))
        elif b=='HaloPoint': M=Mo[b].copy();M[:3,3]=[pos['Head'][0],Mo[b][1,3],-.02]
        elif b.endswith('GripPoint'): h=b.replace('GripPoint','Hand');M=Mn[h]@np.linalg.inv(Mo[h])@Mo[b]
        else:
            M[:3,:3]=(rmin(Mo[b][:3,1],dirs[b]) if b in dirs else np.eye(3))@Mo[b][:3,:3];M[:3,3]=pos[b]
        Mn[b]=M
    # ================= weights
    ix={b:i for i,b in enumerate(names)};W=np.zeros((n,len(names)))
    def sd(j,d1,d2,mask):  # signed distance over a joint, original units
        nn=nrm(nrm(d1)+nrm(d2));return (P[mask]-j)@nn
    def chain(mask,bones,js,h,base=1.):
        js=[np.array(q,float) for q in js];w=np.ones(mask.sum())*base
        for k in range(1,len(bones)):
            d1=js[k]-js[k-1];d2=js[k+1]-js[k];t=ss(sd(js[k],d1,d2,mask)/(2*h[k-1])+.5);W[mask,ix[bones[k-1]]]+=w*(1-t);w=w*t
        W[mask,ix[bones[-1]]]+=w
    wt=np.zeros(n)
    for s,cs in(('Right',(1,4)),('Left',(3,2))):
        mk=np.isin(comp,cs);chain(mk,[s+b for b in('UpperLeg','LowerLeg','Foot','Toes')],leg[s]+[tuple(np.array(leg[s][3])+[0,-.004,.06])],[.05,.028,.014])
        q=stump&(side==(1 if s=='Left' else -1));t=ss((.075-y[q])/.13);W[q,ix[s+'UpperLeg']]=t;W[q,ix['Hips']]=1-t
    # torso, neck, head
    def spine(mask):
        yy=y[mask];zz=z[mask];a=ss((yy-.21)/.17);W[mask,ix['Hips']]+=1-a
        hd=ss(((yy-.622)*.9+(zz+.05)*.42)/.085+.5)*(yy>.55);W[mask,ix['Spine']]+=a*(1-hd);W[mask,ix['Head']]+=a*hd
    # skirt share
    q=sk;yy=y[q];wsk=ss((sy[0]+.02-yy)/.12);back=np.clip(-np.cos(sa[q]),0,1)*(z[q]<0);wsk=ss((sy[0]+.02-.10*back-yy)/.13)
    base=np.zeros((q.sum(),len(names)));spine(q);base=W[q]*(1-wsk[:,None]);W[q]=0
    u=(sa[q]%(2*np.pi))/(np.pi/6);k0=np.floor(u).astype(int)%12;fr=u-np.floor(u)
    lv=np.zeros((q.sum(),4));rem=np.ones(q.sum())
    for l in range(3): t=ss((sy[l+1]-yy)/.09+.5);lv[:,l]=rem*(1-t);rem=rem*t
    lv[:,3]=rem;r=np.arange(q.sum())
    for l in range(4):
        for kk,ww in((k0,1-fr),((k0+1)%12,fr)): np.add.at(base,(r,np.array([[ix[f'Skirt{a+1:02d}_{l+1}'] for l in range(4)] for a in range(12)])[kk,l]),wsk*ww*lv[:,l])
    W[q]=base
    # shoulders on torso label
    for s,g in(('Left',1),('Right',-1)):
        q=tors&(y>.38);sx=g*x[q];yy=y[q];brea=1-ss((z[q]-.005)/.05)
        edge=np.interp(yy,[.40,.46,.52],[.118,.108,.088]);t=ss((sx-edge)/.055)*np.maximum(brea,0)
        c=ss((sx-.035)/.06)*ss((yy-.47)/.05)*brea*(1-t)*.6
        keep=1-t-c;W[q]*=keep[:,None];W[q,ix[s+'UpperArm']]+=t;W[q,ix[s+'Shoulder']]+=c
        a=lab==(3 if g>0 else 4);chain(a,[s+b for b in('UpperArm','LowerArm','Hand','Fingers','FingerTips')],arm[s][1:],[.04,.022,.010,.009])
        # thumb stays with the hand
        th=np.where(a)[0];A0=np.array([g*.250,.075,.034]);B0=np.array([g*(.2645 if g>0 else .2696),.015,.050]);C0=np.array(arm[s][4]);
        def dl(p,a_,b_): t_=np.clip((p-a_)@(b_-a_)/((b_-a_)@(b_-a_)),0,1);return np.linalg.norm(p-a_-t_[:,None]*(b_-a_),axis=1)
        idx_tip=np.array([g*(.2887 if g>0 else .2987),-.0134 if g>0 else -.024,.0442 if g>0 else .0327]);idx_b=np.array([g*.283,.05,.034])
        d1=dl(P[th],A0,B0);d2=dl(P[th],idx_b,idx_tip);thumb=th[(d1<.02)&(d1<d2)&(P[th,1]<.08)];W[thumb]=0;W[thumb,ix[s+'Hand']]=1
    spine(lab==1)
    # hair
    q=hair;yy=y[q];r=np.arange(q.sum());an=ang[q];lv=np.zeros((q.sum(),5));rem=np.ones(q.sum());t=ss((hy[0]+.03-yy)/.10);lv[:,0]=1-t;rem=t.copy()
    for l in range(3): t=ss((hy[l+1]-yy)/.09+.5);lv[:,l+1]=rem*(1-t);rem=rem*t
    lv[:,4]=rem;W[q,ix['Head']]=lv[:,0]
    K=np.where(use)[0];th=np.sort(hth[K]%(2*np.pi));K=K[np.argsort(hth[K]%(2*np.pi))];a=an%(2*np.pi);i1=np.searchsorted(th,a)%len(K);i0=(i1-1)%len(K)
    span=(th[i1]-th[i0])%(2*np.pi);fr=((a-th[i0])%(2*np.pi))/span
    Hq=np.zeros((q.sum(),len(names)));tab=np.array([[ix[f'Hair{k+1:02d}_{l+1}'] for l in range(4)] for k in range(14)])
    for l in range(4):
        for kk,ww in((K[i0],1-fr),(K[i1],fr)): np.add.at(Hq,(r,tab[kk,l]),ww*lv[:,l+1])
    W[q]+=Hq
    # ---- smooth inside each region (never between hair/arm/skirt/legs)
    reg=lab.copy();reg[lab==1]=2;reg[(lab==3)|(lab==4)]=2;reg[stump]=7;reg[lab<0]=10+comp[lab<0]
    e=E[reg[E[:,0]]==reg[E[:,1]]];A=sp.coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(n,n));A=((A+A.T)>0).astype(float).tocsr();D=np.asarray(A.sum(1)).ravel();D[D==0]=1
    for _ in range(4): 
        Wn=sp.diags(1/D)@(A@W);g=(np.asarray(A.sum(1)).ravel()>0)&(reg<8);W[g]=.5*W[g]+.5*Wn[g]
    # top 4
    o=np.argsort(-W,1)[:,:4];w=np.take_along_axis(W,o,1);w[w<.004]=0;w/=w.sum(1)[:,None]
    # triangles that glue hair to the body: one copy follows the body, one follows the hair
    m.lab0=lab;fl=lab[f];hh=fl==0;kb=hh.sum(1);br=np.where((kb>0)&(kb<3)&(fl.min(1)>=0)&(P[f][:,:,1].min(1)<.68))[0]
    Wd=np.zeros((n,len(names)));Wd[np.arange(n)[:,None],o]=w
    from scipy.spatial import cKDTree
    Wo=np.zeros_like(Wd);iv_=np.unique(f[br]);
    for own,oth in((lab==0,(lab>0)&~stump),((lab>0),lab==0)): # what a glued corner would weigh on the other side
        vs=iv_[own[iv_]];ot=np.where(oth)[0];_,nn_=cKDTree(P[ot]).query(P[vs],4);Wo[vs]=Wd[ot[nn_]].mean(1)
    Fn=[m.F.copy()];src=[];wx=[];base_n=len(m.P)
    def dup(faces,moveHair):
        out=m.F[faces].copy();acc_={};
        for r_,fc in enumerate(faces):
            mv=hh[fc]==moveHair;pass
            for c in np.where(mv)[0]:
                tgt=Wo[f[fc,c]]
                key=(m.F[fc,c],moveHair)
                if key not in acc_: acc_[key]=[len(src),tgt.copy(),1];src.append(m.F[fc,c]);wx.append(None)
                else: acc_[key][1]+=tgt;acc_[key][2]+=1
                out[r_,c]=base_n+acc_[key][0]
        for v in acc_.values(): wx[v[0]]=v[1]/v[2]
        return out
    A_=dup(br[kb[br]==1],True);B_=dup(br[kb[br]==2],False);keep=np.ones(len(m.F),bool);keep[br]=False
    m.F=np.vstack([m.F[keep],A_,B_]);m.mat=np.r_[m.mat[keep],m.mat[br]]
    # close the holes on the shoulders that the hair used to hide
    bod=(hh.sum(1)<2)&(fl.min(1)>=0);bf=f[bod];de=np.vstack([bf[:,[0,1]],bf[:,[1,2]],bf[:,[2,0]]]);ky=lambda e:e[:,0]*n+e[:,1]
    be=de[~np.isin(ky(de),ky(de[:,::-1]))];nx={}
    for a_,b_ in be: nx.setdefault(a_,[]).append(b_)
    uvv=first[np.argmin(np.linalg.norm(P-[0,.45,-.085],axis=1)+9*(lab!=2))];srcuv=[];fillF=[];newP=[];newN=[]
    srcuv=list(src)
    while nx:
        s0=next(iter(nx));lp=[s0];cur=s0;seen={s0:0}
        while cur in nx:
            t_=nx[cur].pop();
            if not nx[cur]: del nx[cur]
            if t_ in seen: lp=lp[seen[t_]:];break
            seen[t_]=len(lp);lp.append(t_);cur=t_
        q=P[lp]
        if len(lp)<5 or not(.36<q[:,1].mean()<.585): continue
        # three shrinking rings, smoothed, so the patch is rounded instead of a cone
        k_=len(lp);c0=q.mean(0);rings=[];qq=q.copy()
        for s_ in(0,.3,.6,.85):
            for _ in range(int(20*s_)): qq=.5*qq+.25*(np.roll(qq,1,0)+np.roll(qq,-1,0))
            rings.append(c0+(qq-c0)*(1-s_))
        rings.append(c0[None]);ids=[]
        Wl=np.where((lab[lp]==0)[:,None],Wo[lp],Wd[lp]);cen=Wl.mean(0)
        for ri,rp in enumerate(rings):
            st_=base_n+len(src);fr2=(0,.3,.6,.85,1)[ri]
            for vi,p_ in enumerate(rp):
                src.append(uvv);srcuv.append(uvv);wx.append(Wl[vi]*(1-fr2)+cen*fr2 if len(rp)>1 else cen);newP.append((len(src)-1,p_,nrm(p_-np.array([p_[0]*.4,.40,.0]))))
            ids.append(np.arange(st_,st_+len(rp)))
        for A0_,B0_ in zip(ids[:-1],ids[1:]):
            for i_ in range(k_):
                j_=(i_+1)%k_
                if len(B0_)>1: fillF+=[[A0_[j_],A0_[i_],B0_[i_]],[A0_[j_],B0_[i_],B0_[j_]]]
                else: fillF.append([A0_[j_],A0_[i_],B0_[0]])
        print('patched hole',k_,'edges at',c0.round(2),'size',(q.max(0)-q.min(0)).round(2))
    if fillF: m.F=np.vstack([m.F,np.array(fillF)]);m.mat=np.r_[m.mat,np.zeros(len(fillF),int)]
    srcuv=np.r_[np.arange(base_n),np.array(srcuv)];m.srcuv=srcuv
    src=np.array(src);WX=np.array(wx);o2=np.argsort(-WX,1)[:,:4];w2=np.take_along_axis(WX,o2,1);w2/=w2.sum(1)[:,None]
    m.src=np.r_[np.arange(base_n),src];print('glued faces split',len(br),'extra verts',len(src))
    for k_ in('P','N','UV'): setattr(m,k_,getattr(m,k_)[m.src])
    for i_,p_,n_ in newP: m.P[base_n+i_]=p_;m.N[base_n+i_]=n_
    o=np.vstack([o[inv],o2]);w=np.vstack([w[inv],w2]);inv=inv[m.src]
    m.J4=o;m.W4=w;m.R=reg[inv];m.Pn=T(m.P);m.Mo=Mo;m.Mn=Mn;m.leg=leg;m.reg=reg;m.inv=inv;m.stump=stump[inv];return m
    m.J4=o[inv];m.W4=w[inv];m.R=reg[inv];m.Pn=T(m.P);m.Mo=Mo;m.Mn=Mn;m.leg=leg;m.reg=reg;m.inv=inv;m.stump=stump[inv]
    return m
def local(M): return {b:(np.linalg.inv(M[par[b]])@M[b] if par[b] else M[b]) for b in names}
def fk(L):
    G={}
    for b in names: G[b]=G[par[b]]@L[b] if par[b] else L[b]
    return G
def skin(m,G):
    A=np.stack([G[b]@np.linalg.inv(m.Mn[b]) for b in names])[:,:3];ph=np.c_[m.Pn,np.ones(len(m.Pn))]
    return np.einsum('ij,ijk->ik',m.W4,np.einsum('ijkl,il->ijk',A[m.J4],ph))
def rot(ax,deg):
    a=np.radians(deg);v=nrm(ax);K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]);return np.eye(3)+np.sin(a)*K+(1-np.cos(a))*K@K
def pose(m,rots):
    """rots: bone -> 3x3 in world axes, applied about the joint on top of the parent's motion"""
    L=local(m.Mn);G={}
    for b in names:
        G[b]=G[par[b]]@L[b] if par[b] else L[b].copy()
        if b in rots: d=G[par[b]][:3,:3]@m.Mn[par[b]][:3,:3].T;G[b][:3,:3]=d@rots[b]@d.T@G[b][:3,:3]
    return G
