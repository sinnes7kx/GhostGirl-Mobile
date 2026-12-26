import os, json
from pathlib import Path
ROOT=str(Path(__file__).resolve().parents[2]); WORK=os.environ.get('GG_WORK','/tmp/level_art'); os.makedirs(WORK,exist_ok=True)
import numpy as np, cv2
D=ROOT+'/art/weighed_door/depth/'; H,W=1230,2400
Y,X=np.mgrid[:H,:W].astype(np.float32); st=lambda a,b,v:(lambda t:t*t*(3-2*t))(np.clip((v-a)/(b-a),0,1)); g=lambda a,s:cv2.GaussianBlur(a.astype(np.float32),(0,0),s)
bump=lambda c,w:np.clip(1-((X-c)/w)**2,0,1)
caps=[(352,224),(623,190),(870,146),(1760,145),(1975,144)]
# how far behind the playing plane: 0 = where she walks, 0.5 = the moon
k_out=.44+0*X
k_wall=.17-.07*st(800,960,Y)
rib=sum(np.exp(-((X-c)/70)**2)*(1-st(y,y+70,Y)) for c,y in caps); k_wall-=.055*np.clip(g(rib,20),0,1)
k_wall-=.10*st(1990,2080,X); k_wall-=.08*(1-st(150,330,X)); k_wall-=.03*(1-st(0,110,Y))
k_col=.115-.02*sum(np.sqrt(bump(c,48)) for c,_ in caps)-.03*st(780,890,Y)
ban=(((X>445)&(X<540))|((X>1868)&(X<1932)))&(Y>55)&(Y<480); k_col=np.where(ban,.12,k_col); k_col-=.03*g((Y<130)&(X<790)&(X>540),30)
fl=.05*np.clip((946-Y)/50,0,1)
stand=.05*(1-st(0,1,0)*0)*st(560,905,Y)          # things on the floor keep their feet on it
wallish=.035
k_fr=np.where(Y>895,fl,stand); side=np.maximum(1-st(330,520,X),st(1880,2000,X)); k_fr=np.where(Y<=895,k_fr*(1-side)+np.maximum(wallish,stand)*side,k_fr)
k_fr=g(k_fr,7); pit=(X>1165)&(X<1572); k_fr=np.where((Y>960)&pit,.03*np.clip((1120-Y)/140,0,1),k_fr); k_fr[Y>1125]=0
k_near=-.10+0*X
sway=lambda:np.zeros((H,W),np.float32)
s_col=sway(); s_col=np.where(ban,(np.clip(Y-90,0,None)/380)**1.5,s_col); vine=(X>560)&(X<600)&(Y>150)&(Y<350); s_col=np.maximum(s_col,.35*vine*np.clip((Y-150)/200,0,1))
s_fr=sway(); s_fr=np.maximum(s_fr,.55*st(205,260,X)*(1-st(478,500,X))*st(60,190,Y)*(1-st(215,255,Y)))
s_fr=np.maximum(s_fr,.45*np.exp(-((X-645)/26)**2)*st(570,690,Y)*(1-st(700,740,Y)))
s_near=.25*np.clip((Y-960)/200,0,1)
L={'outside':(k_out,sway(),(560,0,2000,800)),'wall':(k_wall,sway(),(0,0,2400,976)),'columns':(k_col,s_col,(280,0,2020,900)),'front':(k_fr,s_fr,(0,0,2400,1230)),'near':(k_near,s_near,(0,944,2400,1230))}
C=20; res={}
wa=cv2.imread(WORK+'/L_wall.png',-1)[...,3]; fa=cv2.imread(WORK+'/L_front.png',-1)[...,3]
def hidden(n,x0,x1,y0,y1):   # solid cover for the whole distance this patch can travel
    if n=='outside': m,a,b=wa,150,55
    elif n=='wall': m,a,b=fa,62,24
    elif n=='columns': m,a,b=fa,44,18
    else: return False
    return y1<H and m[max(0,y0-b):y1+b,max(0,x0-a):x1+a].min()>250
for n,(k,s,(x0,y0,x1,y1)) in L.items():
    im=cv2.imread(WORK+'/L_'+{'columns':'cols'}.get(n,n)+'.png',-1)[y0:y1,x0:x1]
    if n=='outside': im=im[...,:3]
    # the hall's colour grade and vignette, painted in so no phone has to do it per pixel
    p=im[...,2::-1].astype(np.float32)/255; l=(p@np.array([.2126,.7152,.0722],np.float32))[...,None]; p=np.clip(l+(p-l)*1.3,0,1)**1.08
    e=np.hypot(X[y0:y1,x0:x1]/W-.5,Y[y0:y1,x0:x1]/H-.5); p*=(1-st(.30,.72,e)*.08)[...,None]; im=im.copy(); im[...,:3]=np.clip(p[...,::-1]*255+.5,0,255).astype(np.uint8)
    cv2.imwrite(D+n+'.webp',im,[cv2.IMWRITE_WEBP_QUALITY,94])
    al=np.full(im.shape[:2],255) if n=='outside' else im[...,3]
    xs=np.unique(np.r_[np.arange(x0,x1,C),x1]); ys=np.unique(np.r_[np.arange(y0,y1,C),y1]); nx=len(xs)
    vid={}; v=[];uv=[];c=[];idx=[]
    def vert(i,j):
        if (i,j) not in vid:
            x,y=xs[i],ys[j]; yy,xx=min(y,H-1),min(x,W-1); vid[i,j]=len(v)//2
            sc=1.05 if n=='near' else 1.0
            px=(1200+(x-1200)*sc)/1.5; py=(y if n!='near' else 944+(y-944)*1.05)/1.5
            v.extend([round(float(px),3),round(float(py),3)]); uv.extend([round((x-x0)/(x1-x0),6),round((y-y0)/(y1-y0),6)])
            q=(float(k[yy,xx])+.25)*255; hi=int(q); c.extend([hi,int((q-hi)*255),int(255*min(1,float(s[yy,xx])))])
        return vid[i,j]
    for j in range(len(ys)-1):
        for i in range(nx-1):
            if al[ys[j]-y0:ys[j+1]-y0,xs[i]-x0:xs[i+1]-x0].max()>2 and not hidden(n,xs[i],xs[i+1],ys[j],ys[j+1]):
                a,b,d,e=vert(i,j),vert(i+1,j),vert(i+1,j+1),vert(i,j+1); idx+= [a,b,d,a,d,e]
    res[n]=dict(v=v,uv=uv,c=c,i=idx); print(n,im.shape,len(v)//2,len(idx)//3)
json.dump(res,open(WORK+'/mesh.json','w'))
