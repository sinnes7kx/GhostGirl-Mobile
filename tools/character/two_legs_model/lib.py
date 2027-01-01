from where import ROOT,MODELS
import json,struct,io,numpy as np
from PIL import Image
from embreex import rtcore_scene as rs
from embreex.mesh_construction import TriangleMesh
SRC=MODELS+'/ghost_girl_two_legs.glb'
def load(f=SRC):
    b=open(f,'rb').read();n=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+n]);return j,b[20+n+8:]
def acc(j,bn,i):
    a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];t={5126:'<f4',5123:'<u2',5121:'u1',5125:'<u4'}[a['componentType']]
    k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
    o=v.get('byteOffset',0)+a.get('byteOffset',0)
    r=np.frombuffer(bn,t,a['count']*k,o);return r.reshape(-1,k) if k>1 else r
def img(j,bn,i):
    v=j['bufferViews'][j['images'][i]['bufferView']];o=v['byteOffset'];return np.asarray(Image.open(io.BytesIO(bn[o:o+v['byteLength']])).convert('RGB'))
class M: pass
def model():
    j,bn=load();m=M();P=[];UV=[];N=[];F=[];mat=[];off=0;m.tex=[]
    for k,p in enumerate(j['meshes'][0]['primitives']):
        a=p['attributes'];v=acc(j,bn,a['POSITION']);P.append(v);N.append(acc(j,bn,a['NORMAL']));f=acc(j,bn,p['indices']).reshape(-1,3).astype(int)+off
        t=j['materials'][p['material']]['pbrMetallicRoughness']['baseColorTexture'];uv=acc(j,bn,a['TEXCOORD_0']).copy()
        x=t.get('extensions',{}).get('KHR_texture_transform')
        if x: uv=uv*x['scale']+x['offset']
        UV.append(uv);F.append(f);mat.append(np.full(len(f),k));off+=len(v)
        tx=j['textures'][t['index']];s=tx.get('source',tx.get('extensions',{}).get('EXT_texture_webp',{}).get('source'));m.tex.append(img(j,bn,s))
    m.P=np.vstack(P).astype(float);m.N=np.vstack(N).astype(float);m.UV=np.vstack(UV);m.F=np.vstack(F);m.mat=np.concatenate(mat);m.n0=len(P[0]);return m
def render(m,P,yaw=0,W=360,H=640,box=(0,0,2.05),vcol=None,pitch=0,seg=None):
    """box: centre x,y (screen) and height. yaw 0 looks at +Z side."""
    y=np.radians(yaw);p=np.radians(pitch)
    R=np.array([[np.cos(y),0,-np.sin(y)],[0,1,0],[np.sin(y),0,np.cos(y)]]);R=np.array([[1,0,0],[0,np.cos(p),-np.sin(p)],[0,np.sin(p),np.cos(p)]])@R
    Q=P@R.T;s=box[2]/H
    X,Y=np.meshgrid((np.arange(W)+.5-W/2)*s+box[0],(H/2-np.arange(H)-.5)*s+box[1])
    o=np.stack([X.ravel(),Y.ravel(),np.full(W*H,5.)],1).astype(np.float32);d=np.tile(np.float32([0,0,-1]),(W*H,1))
    sc=rs.EmbreeScene();tri=Q[m.F].astype(np.float32);TriangleMesh(sc,tri)
    r=sc.run(o,d,output=1);h=r['primID']>=0;pr=r['primID'][h];u=r['u'][h];v=r['v'][h];w=1-u-v;B=np.stack([w,u,v],1)
    c=np.full((W*H,3),[205,212,222.]);f=m.F[pr]
    if vcol is None:
        uv=(m.UV[f]*B[...,None]).sum(1);col=np.zeros((len(pr),3))
        for k,t in enumerate(m.tex):
            q=m.mat[pr]==k;th,tw=t.shape[:2];col[q]=t[(np.floor((uv[q,1]%1)*th)).astype(int)%th,(np.floor((uv[q,0]%1)*tw)).astype(int)%tw]
    else: col=(vcol[f]*B[...,None]).sum(1)
    a=tri[pr];n=np.cross(a[:,1]-a[:,0],a[:,2]-a[:,0]);n/=np.linalg.norm(n,axis=1)[:,None]+1e-12
    n*=np.sign(n[:,2:]+1e-9);L=np.array([.35,.5,.79]);c[h]=col*(.45+.6*np.clip(n@L,0,1))[:,None]
    im=Image.fromarray(np.clip(c,0,255).astype(np.uint8).reshape(H,W,3))
    if seg is not None:
        from PIL import ImageDraw
        dr=ImageDraw.Draw(im);S=lambda q:((q[0]-box[0])/s+W/2,H/2-(q[1]-box[1])/s)
        for a,b in seg:
            a=S(R@a);b=S(R@b);dr.line([a,b],fill=(255,0,0),width=2);dr.ellipse([a[0]-3,a[1]-3,a[0]+3,a[1]+3],fill=(255,230,0))
    return im
def sheet(ims,cols=None):
    cols=cols or len(ims);w,h=ims[0].size;r=-(-len(ims)//cols);S=Image.new('RGB',(w*cols,h*r))
    for i,x in enumerate(ims): S.paste(x,(i%cols*w,i//cols*h))
    return S
