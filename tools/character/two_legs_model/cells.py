"""cells.py CLIP... : bone matrices and points of every cell, hair moved by the same springs as ghost_girl_springs.gd"""
from poses import *
K13=range(2,15);HI=np.array([[IX[f'Hair{k:02d}_{l}'] for l in range(1,5)] for k in K13]);HEAD=IX['Head'];SP=IX['Spine']
CF=dict(st=.9,dr=.4,gr=.12,soft=.6,push=.14,wind=.05,mx=.24)
EXT={} # extra forward speed the game gives her, units a second
def springs(L,t,loop,wind):
    n=len(t);dt=1/60;G=bfk(L);ln=np.array([[np.linalg.norm(Ln[f'Hair{k:02d}_{l+1}'][:3,3]) for l in(1,2,3)]+[.1] for k in K13]);LL=np.stack([[Ln[names[i]] for i in r] for r in HI])
    soft=1+(CF['soft']-1)*np.linspace(0,1,4);probe=G[:,SP]@np.r_[np.linalg.inv(m.Mn['Spine'])@[0,1.2,-.25,1]];probe=probe[:,:3]
    if loop: seq=list(range(n-1))*(max(4,int(4/t[-1])+1))+[n-1]
    else: seq=[0]*120+list(range(n))
    tip=prev=None;last=probe[seq[0]];slow=np.zeros(3);out=np.zeros((n,13,4,4,4))
    for s in seq:
        v=(probe[s]-last)/dt+wind[s];last=probe[s]
        if tip is None: slow=v.copy()
        slow+=(v-slow)*(1-np.exp(-dt/.25));f=(slow-v)*CF['push']-v*CF['wind'];k=np.linalg.norm(f);f=f*min(1,CF['mx']/max(k,1e-9))+[0,-CF['gr'],0]
        H=np.broadcast_to(G[s,HEAD],(13,4,4));new=np.zeros((13,4,3));first=tip is None
        if first: tip=np.zeros((13,4,3));prev=tip.copy()
        for l in range(4):
            B=H@LL[:,l];o=B[:,:3,3];ax=B[:,:3,1]
            if first: x=o+ax*ln[:,l:l+1]
            else:
                x=tip[:,l]+(tip[:,l]-prev[:,l])*(1-CF['dr'])+ax*CF['st']*soft[l]*dt+f*dt
                e=nrm2(x-o);c_=np.clip((e*ax).sum(1),-1,1);w_=np.arccos(c_);z=w_>.38;q_=nrm2(e-c_[:,None]*ax+1e-9);e=np.where(z[:,None],ax*np.cos(.38)+q_*np.sin(.38),e);x=o+e*ln[:,l:l+1] # no lock bends more than 22 degrees per joint
                a=G[s,SP,:3,3];d=G[s,SP,:3,1];h=np.clip((x-a)@d,-.30,.24);q=x-a-h[:,None]*d;r=np.linalg.norm(q,axis=1);p=r<.105
                x[p]+=q[p]/r[p][:,None]*(.105-r[p])[:,None];x=o+nrm2(x-o)*ln[:,l:l+1]
            new[:,l]=x;B=B.copy();B[:,:3,:3]=align(B[:,:3,:3],x-o);H=B;out[s,:,l]=B
        prev=new.copy() if first else tip;tip=new
    return out
def nrm2(v): return v/np.linalg.norm(v,axis=1)[:,None]
def turnto(L,b,R,w): a=Ro.from_matrix(L[:,IX[b],:3,:3]);L[:,IX[b],:3,:3]=(a*Ro.from_rotvec((a.inv()*Ro.from_matrix(R)).as_rotvec()*np.reshape(w,(-1,1)))).as_matrix()
def fist(L,g): # g: how closed the hook hand is, per frame
    F=[oldlocal(MO.solve({**IDLE0,'arms':[IDLE0['arms'][0],{**IDLE0['arms'][1],'grip':x}]})) for x in(0.,HOLD)]
    for b in('LeftFingers','LeftFingerTips'): turnto(L,b,np.tile(F[1][b][:3,:3],(len(L),1,1)),np.asarray(g)/HOLD)
IDLE0=FN['idle'](0.)
def clip(name):
    loop=name in LOOPS;diva=name in('idle','nails','walk')
    if diva:
        Li,ti=idle(m,A)
        if name=='idle': L,t=Li,ti
        elif name=='nails': L,t=nails(m,A,Li)
        else: L,t=walk(m,A)
        T=t[-1];n=int(round(T*60))+1;tt=np.linspace(0,T,n);Q=np.empty((n,len(names),4,4));i=np.clip(np.searchsorted(t,tt,side='right')-1,0,len(t)-2);f=(tt-t[i])/(t[i+1]-t[i])
        for b in range(len(names)):
            a=Ro.from_matrix(L[i,b,:3,:3]);r=(a.inv()*Ro.from_matrix(L[i+1,b,:3,:3])).as_rotvec();Q[:,b]=L[i,b];Q[:,b,:3,:3]=(a*Ro.from_rotvec(r*f[:,None])).as_matrix();Q[:,b,:3,3]=L[i,b,:3,3]*(1-f)[:,None]+L[i+1,b,:3,3]*f[:,None]
        L=Q;t=tt;To=TT[name];O=[solve(name,min(x*To/T,To)) for x in t];g=np.array([HOLD if name!='nails' else hold('nails',x*To/T) for x in t]);fist(L,g)
        # with the hook in it her wrist is calmer
        H0=oldlocal(O[0])['LeftHand'][:3,:3];turnto(L,'LeftHand',np.tile(H0,(n,1,1)),.75*g/HOLD)
        if name=='nails': # start and end exactly in the idle's first picture
            pass
        wind=np.zeros((n,3));wind[:,2]=.0 if name!='walk' else 1.8
    else:
        L,t,O=build(name);n=len(t);g=np.array([o['curl'][1] for o in O]);wind=np.zeros((n,3));wind[:,2]=[min(5.,max(-5.,o['wind'])) for o in O]
        if hasattr(FN[name],'f'): wind[:,1]=[FN[name].f['vz'](x)[0] for x in t]
    if name in('jump','swing','airhook','release','fall'): # in the air her thighs stay low enough for the skirt to cover them
        air=np.ones(len(t)) if name!='jump' else np.array([float(sm((x-.13)/.08)*(1-sm((x-.84)/.08))) for x in t]);G=bfk(L);dn=-G[:,IX['Hips'],:3,1]
        for s in('Left','Right'):
            i=IX[s+'UpperLeg'];d=G[:,i,:3,1];an=np.degrees(np.arccos(np.clip((d*dn).sum(1),-1,1)));lim=np.where(an>28,28+20*np.tanh((an-28)/20),an);ax=np.cross(d,dn);ax/=np.linalg.norm(ax,axis=1)[:,None]+1e-9
            R=Ro.from_rotvec(ax*np.radians((an-lim)*air)[:,None]).as_matrix()@G[:,i,:3,:3];L[:,i,:3,:3]=G[:,IX['Hips'],:3,:3].transpose(0,2,1)@R
    L,_=drape(m,L,loop);H=springs(L,t,loop,wind);G=bfk(L);G[:,HI]=H
    return t,G,O,g
def points(Gf,o,g,turn,cant):
    a=np.radians(-55*(1-turn));C=acting.CHAIN*[1,1,0];at=C+MO.rz(a-np.radians(-55)).apply(np.array([0,.06,0])-C);R=np.array([np.cos(a),0,-np.sin(a)]);a0=g3(at);flat=lambda q:[float((q-a0)@R),float(q[1]-Y0)]
    D={b:Gf[IX[b]]@np.linalg.inv(m.Mn[b]) for b in('LeftHand','RightHand','Head','Spine')};lean=lambda M:float(np.arctan2(M[:3,1]@R,M[1,1]))
    hands=[flat(Gf[IX[s+'Hand'],:3,3]+Gf[IX[s+'Hand'],:3,:3]@m.Mn[s+'Hand'][:3,:3].T@np.array([sg*.025,-.085,.01])) for s,sg in(('Right',-1),('Left',1))]
    y=Gf[IX['LeftGripPoint'],:3,:3]@m.Mo['LeftGripPoint'][:3,:3].T@np.array([0,0,1.]);gr=(flat(Gf[IX['LeftGripPoint'],:3,3]),float(np.arctan2(y[1],y@R))+cant,float(g))
    return dict(hands=hands,grip=gr,gripz=Gf[IX['LeftGripPoint'],:3,3],head=flat(Gf[IX['HaloPoint'],:3,3]),head_lean=lean(D['Head']),back=flat(Gf[IX['WingsPoint'],:3,3]),back_lean=lean(D['Spine']),yaw=float(a),at=at)
NEWT={'idle':5.,'nails':7.6}
if __name__=='__main__':
    import time
    for base in sys.argv[1:]:
        t0=time.time();c=CL[base];nm,a=src[base];t,G,O,g=clip(nm);T=TT[nm];k=NEWT.get(nm,T)/T;out=[]
        for x in c['time']:
            u=(x+a)*k;i=min(int(round(u*60)),len(t)-1)
            out.append((G[i],points(G[i],O[i],g[i],O[i].get('turn',0.),O[i].get('cant',0.)),O[i].get('blink',0.)))
        hh=G[:,HI[:,3]][:,:,:3,1];ang=np.degrees(np.arccos(np.clip((hh*(G[:,HEAD,None,:3,:3]@np.linalg.inv(m.Mn['Head'][:3,:3])@np.stack([m.Mn[names[i]][:3,1] for i in HI[:,3]])[None,:,:,None])[...,0]).sum(-1),-1,1)))
        old=np.array(c['grip']).reshape(-1,4);new=np.array([[p['grip'][0][0]*62,-p['grip'][0][1]*62,p['grip'][1],p['grip'][2]] for _,p,_ in out]);oh=np.array(c['head']).reshape(-1,3);nh=np.array([[p['head'][0]*62,-p['head'][1]*62,p['head_lean']] for _,p,_ in out])
        print(f"{base:14s} hair tip max {ang.max():.0f} typical {np.median(ang):.0f} deg; grip moved mean {np.linalg.norm(old[:,:2]-new[:,:2],axis=1).mean():.1f}px max {np.linalg.norm(old[:,:2]-new[:,:2],axis=1).max():.1f}; angle {abs(np.angle(np.exp(1j*(old[:,2]+new[:,2])))).mean():.2f}; curl {abs(old[:,3]-new[:,3]).max():.2f}; head moved {np.linalg.norm(oh[:,:2]-nh[:,:2],axis=1).mean():.1f}px {time.time()-t0:.0f}s",flush=True)
        pickle.dump(dict(cells=out,length=c['length']*k,time=[x*k for x in c['time']]),open(f'cells/{base}.pkl','wb'))
