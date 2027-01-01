import copy
from rig import *
def export(m,anims,path):
    j,bn=load();j=copy.deepcopy(j);buf=bytearray(bn);used=len(buf)
    def add(a,ctype,typ,target=None,mm=False):
        a=np.ascontiguousarray(a);
        while len(buf)%4: buf.append(0)
        v={'buffer':0,'byteOffset':len(buf),'byteLength':a.nbytes}
        if target: v['target']=target
        buf.extend(a.tobytes());j['bufferViews'].append(v);c={'bufferView':len(j['bufferViews'])-1,'componentType':ctype,'count':len(a),'type':typ}
        if mm: c['min']=np.atleast_1d(a.min(0)).astype(float).tolist();c['max']=np.atleast_1d(a.max(0)).astype(float).tolist()
        j['accessors'].append(c);return len(j['accessors'])-1
    # start again with only the pictures from the original file (bytes unchanged)
    imgs=[bytes(bn[j['bufferViews'][i['bufferView']]['byteOffset']:][:j['bufferViews'][i['bufferView']]['byteLength']]) for i in j['images']]
    raw=np.vstack([acc(load()[0],bn,p['attributes']['TEXCOORD_0']) for p in j['meshes'][0]['primitives']])[m.srcuv]
    j['bufferViews']=[];j['accessors']=[];buf.clear()
    for i,b in zip(j['images'],imgs):
        while len(buf)%4: buf.append(0)
        j['bufferViews'].append({'buffer':0,'byteOffset':len(buf),'byteLength':len(b)});buf.extend(b);i['bufferView']=len(j['bufferViews'])-1
    for k,p in enumerate(j['meshes'][0]['primitives']):
        F=m.F[m.mat==k];u,iv=np.unique(F,return_inverse=True);F=iv.reshape(-1,3);J=m.J4[u].copy();w=m.W4[u].astype(np.float32);w/=w.sum(1)[:,None];J[w==0]=0
        nn=m.N[u];nn=nn/np.linalg.norm(nn,axis=1)[:,None]
        p['attributes']={'POSITION':add(m.Pn[u].astype('<f4'),5126,'VEC3',34962,True),'NORMAL':add(nn.astype('<f4'),5126,'VEC3',34962),'TEXCOORD_0':add(raw[u].astype('<f4'),5126,'VEC2',34962),
          'JOINTS_0':add(J.astype('u1'),5121,'VEC4',34962),'WEIGHTS_0':add(w,5126,'VEC4',34962)}
        p['indices']=add(F.astype('<u2').ravel() if len(u)<65535 else F.astype('<u4').ravel(),5123 if len(u)<65535 else 5125,'SCALAR',34963)
    from scipy.spatial.transform import Rotation as Ro
    L=local(m.Mn);j['nodes']=[{'name':'GhostGirl','children':[1,2]},{'name':'ghost_girl_two_legs','mesh':0,'skin':0}];ni={b:i+2 for i,b in enumerate(names)}
    for b in names:
        n={'name':b,'translation':L[b][:3,3].tolist(),'rotation':Ro.from_matrix(L[b][:3,:3]).as_quat().tolist()};c=[ni[x] for x in names if par[x]==b]
        if c: n['children']=c
        j['nodes'].append(n)
    ib=np.stack([np.linalg.inv(m.Mn[b]).T for b in names]).astype('<f4').reshape(-1,16)
    j['skins']=[{'name':'GhostGirl','joints':[ni[b] for b in names],'inverseBindMatrices':add(ib,5126,'MAT4'),'skeleton':ni['Root']}]
    j['animations']=[];tc={}
    for k,D in anims.items():
        a={'name':k,'channels':[],'samplers':[]}
        for b in names:
            for pth,(t,v) in D[b].items():
                t=np.asarray(t,'<f4')
                if t.tobytes() not in tc: tc[t.tobytes()]=add(t,5126,'SCALAR',None,True)
                a['samplers'].append({'input':tc[t.tobytes()],'output':add(np.asarray(v,'<f4'),5126,'VEC4' if pth=='rotation' else 'VEC3'),'interpolation':'LINEAR'})
                a['channels'].append({'sampler':len(a['samplers'])-1,'target':{'node':ni[b],'path':pth}})
        j['animations'].append(a)
    while len(buf)%4: buf.append(0)
    j['scenes']=[{'name':'Scene','nodes':[0]}];j['buffers']=[{'byteLength':len(buf)}];j['asset']['generator']='ghost girl rig script'
    s=json.dumps(j,separators=(',',':')).encode();s+=b' '*(-len(s)%4)
    with open(path,'wb') as f: f.write(struct.pack('<4sII',b'glTF',2,28+len(s)+len(buf))+struct.pack('<I4s',len(s),b'JSON')+s+struct.pack('<I4s',len(buf),b'BIN\0')+buf)
