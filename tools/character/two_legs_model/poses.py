"""every game cell as bone matrices of the new model -> cells.pkl"""
from where import ROOT,MODELS
import sys,re,json,pickle,numpy as np
FM=ROOT+'/tools/character/full_model'
from diva import *
sys.path.append(FM)
import motion as MO, acting
from motion import sm
txt=open(FM+'/../../../player/ghost_girl_sheets.gd').read()
CL=json.loads(re.sub(r'\s+',' ',txt[txt.index('const CLIPS := ')+15:]))
FL=MO.FLOOR;C3=np.array([[1,0,0],[0,0,1],[0,-1,0.]])   # model (x, -forward, up) -> glb
g3=lambda p:C3@np.asarray(p)+[0,-FL+Y0,0]
HOLD=.8
src=dict(hook_idle=('idle',0),idle_nails=('nails',0),hook_walk=('run',0),stroll=('walk',0),hook_jump=('jump',.13),fall=('fall',0),land_tidy=('jump',1.2),object_rest=('carry_idle',0),hook_swing=('swing',0),hook_use=('hook',0),hook_air=('airhook',0),hook_release=('release',0),spell_cast=('spell',.30),object_throw=('throw',0),object_carry=('carry',0),object_pickup=('pickup',.20))
FN={**acting.CLIPS,'run':MO.run,'walk':MO.walk,'carry':acting.carry};TT={**{k:c.T for k,c in acting.CLIPS.items()},'run':MO.RUN_TIME,'walk':MO.WALK_TIME,'carry':MO.RUN_TIME}
LOOPS={'idle','walk','run','fall','carry','carry_idle'}
def hold(n,t):
    T=TT[n]
    return {'idle':HOLD,'run':HOLD,'walk':HOLD,'fall':HOLD}.get(n) or dict(jump=lambda:HOLD*(1-sm((t-1.2)/.25)+sm((t-T+.3)/.25)),release=lambda:HOLD*sm((t-.25)/.2),nails=lambda:HOLD*(1-sm(t/.25)+sm((t-T+.3)/.25)),spell=lambda:HOLD*sm((t-T+.3)/.25),throw=lambda:HOLD*sm((t-T+.3)/.25)).get(n,lambda:0.)()
COLLAR=MO.fit(np.array([.028,.020,.500]))
def mat(R,at,frm): m=np.eye(4);m[:3,:3]=R.as_matrix();m[:3,3]=at-m[:3,:3]@frm;return m
def world(o):
    S_=MO.side;W={'Root':np.eye(4)};J,R=o['pelvis'];W['Hips']=mat(R,J,MO.PELVIS);cj,cr=o['chest'];W['Spine']=W['WingsPoint']=mat(cr,cj,MO.WAIST);nj,hr=o['head'];W['Head']=W['HaloPoint']=mat(hr,nj,MO.NECK)
    go=lambda m,p:m[:3,:3]@p+m[:3,3]
    for i,S in enumerate(('Right','Left')):
        s=(-1,1)[i];h,H,Rt,((b,toe),(a,ank),(k,knee))=o['legs'][i];m=W[S+'UpperLeg']=mat(Rt,h,H);R=Rt
        for n,j,v in(('LowerLeg',k,knee),('Foot',a,ank),('Toes',b,toe)): R=R*Ro.from_rotvec(v);m=W[S+n]=mat(R,go(m,j),j)
        lift=o['raised'][i][1];c,J0=S_(COLLAR,s),S_(MO.SHOULDER,s);turn=Ro.align_vectors([J0+lift-c],[J0-c])[0] if abs(lift).max()>1e-9 else Ro.identity();W[S+'Shoulder']=mat(cr*turn,go(W['Spine'],c),c)
        _,J0,R,(t2,t1,wr,el)=o['arms'][i];m=W[S+'UpperArm']=mat(R,go(W[S+'Shoulder'],J0),J0)
        for n,(j,v) in(('LowerArm',el),('Hand',wr),('Fingers',t1),('FingerTips',t2)): R=R*Ro.from_rotvec(v);m=W[S+n]=mat(R,go(m,j),j)
        W[S+'GripPoint']=W[S+'Hand']
    return W
body=[b for b in names if not ch(b)]
C4=np.eye(4);C4[:3,:3]=C3;C4[1,3]=-FL+Y0;C4i=np.linalg.inv(C4)
def oldlocal(o):
    W=world(o);G={b:C4@W[b]@C4i@m.Mo[b] for b in body};return {b:np.linalg.inv(G[par[b]])@G[b] if par[b] else G[b] for b in body}
def solve(clip,t):
    T=TT[clip];p=FN[clip](t%T if clip in LOOPS else t);p['arms']=[p['arms'][0],{**p['arms'][1],'grip':max(p['arms'][1].get('grip',0.),hold(clip,t%T if clip in LOOPS else t))}];return MO.solve(p)
m=getm();prep(m);Lo=local(m.Mo);Ln=local(m.Mn);A=retarget(m)
leg=lambda L:sum(np.linalg.norm(L['Left'+b][:3,3]) for b in('LowerLeg','Foot'));RR=leg(Ln)/leg(Lo)
def build(clip,fps=60):
    T=TT[clip];loop=clip in LOOPS;n=int(round(T*fps))+1;t=np.linspace(0,T,n);O=[solve(clip,x) for x in t]
    L=np.tile(np.stack([Ln[b] for b in names]),(n,1,1,1))
    for f,o in enumerate(O):
        q=oldlocal(o)
        for b in body:
            if b.endswith('Point'): continue
            L[f,IX[b],:3,:3]=q[b][:3,:3]
        h=q['Hips'][:3,3];to=Lo['Hips'][:3,3];L[f,IX['Hips'],:3,3]=[h[0]*RR,m.stand+(h[1]-to[1])*RR,h[2]*RR]
    key={'run':'run-loop','walk':'walk-loop','idle':'idle-loop','fall':'fall-loop','carry':'carry-loop','carry_idle':'carry_idle-loop'}.get(clip,clip)
    L=hang(m,L,loop,t)
    if key in A:
        S=dense(m,A[key],np.minimum(t,A[key]['Hips']['rotation'][0][-1]))
        for b in names:
            if b[:5]=='Skirt': L[:,IX[b]]=S[:,IX[b]]
    w=np.array([FN[clip].f['hang'](x)[0] if hasattr(FN[clip],'f') else 0. for x in t])
    if w.max()>.01:
        G=bfk(L);gp=g3(acting.CHAIN);L[:,IX['Hips'],:3,3]+=w[:,None]*(gp-G[:,IX['LeftGripPoint'],:3,3]);G=bfk(L)
        off=G[:,IX['RightHand'],:3,3]-G[:,IX['RightGripPoint'],:3,3];tg=g3(acting.CHAIN-[0,0,.055])+off;K=L.copy();a=G[:,IX['RightUpperArm'],:3,3];e=G[:,IX['RightLowerArm'],:3,3]
        ik(K,'RightUpperArm','RightLowerArm','RightHand',tg,(e-a),G[:,IX['RightHand'],:3,:3]);R1=Ro.from_matrix
        for b in('RightUpperArm','RightLowerArm','RightHand'):
            a_=R1(L[:,IX[b],:3,:3]);L[:,IX[b],:3,:3]=(a_*Ro.from_rotvec((a_.inv()*R1(K[:,IX[b],:3,:3])).as_rotvec()*w[:,None])).as_matrix()
    return L,t,O
if __name__=='__main__':
    # check against the old file's own keys
    j={k:v for k,v in old_anims().items()}
    for c in('hook','spell','jump'):
        D=j[c];tt=D['Head']['rotation'][0];e=0;eh=0
        for x in tt[[5,len(tt)//2,-5]]:
            q=oldlocal(solve(c,x+1/60))
            i=np.searchsorted(tt,x)
            for b in body:
                if b.endswith('Point') or 'Finger' in b: continue
                e=max(e,np.degrees((Ro.from_quat(D[b]['rotation'][1][min(i,len(D[b]['rotation'][1])-1)]).inv()*Ro.from_matrix(q[b][:3,:3])).magnitude()))
            p=D['Hips']['translation'][1];eh=max(eh,abs(p[min(i,len(p)-1)]-q['Hips'][:3,3]).max())
        print(c,'max bone angle off',round(e,3),'hips off',round(eh,4))
    print('leg ratio',RR)
    for c in('swing','airhook','release','hook'):
        L,t,O=build(c);G=bfk(L);P=[(G[:,IX[s+'GripPoint'],:3,3]) for s in('Left','Right')]
        print(c,len(t),'left grip',P[0][len(t)//2].round(3),'old',g3(O[len(t)//2]['grip'][1][0]).round(3),'hands apart',np.linalg.norm(P[0]-P[1],axis=1)[[0,len(t)//2,-1]].round(3),'head',G[len(t)//2,IX['HaloPoint'],:3,3].round(3))
