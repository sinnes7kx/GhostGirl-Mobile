"""which layer a spot of the resting body belongs to: 0 body, 1 dress, 2 hair"""
import numpy as np
NECK=np.array([[-.125,1.36],[-.108,1.325],[-.100,1.29],[-.094,1.255],[-.080,1.232],[-.05,1.215],[-.012,1.204],[.012,1.204],[.05,1.215],[.080,1.232],[.094,1.255],[.100,1.29],[.108,1.325],[.125,1.36]])
def classify(lab,stump,leg,p):
    """lab per spot (0 hair 1 head 2 torso 3/4 arms), p rest position"""
    x,y,z=p.T;c=np.zeros(len(p),int);c[lab==0]=2;t=lab==2
    low=np.interp(x,NECK[:,0],NECK[:,1],left=9,right=9);skin=t&(z>-.045)&(y>low)
    ax=abs(x);cuff=1.204+(ax-.09)*.42;t_=np.clip((1.24-y)/.24,0,1);arm=t&(y<cuff)&(y>1.03)&(np.hypot(ax-(.140+.045*t_),z+.050-.012*t_)<.047)
    c[t&~arm]=1   # closed neckline, as on the game's own white dress
    up=((lab==3)|(lab==4))&(y>cuff);c[up]=1
    c[stump|leg]=0;c[(stump|leg)&(y>.60)]=1;return c   # a lining under the skirt
