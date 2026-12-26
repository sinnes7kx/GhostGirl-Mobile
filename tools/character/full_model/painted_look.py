"""The shaded look for Ghost Girl (gloss, satin, violet shadows, moonlit rim), as a still next to her plain materials.
GG_WORK=... python3 painted_look.py OUT 0 or 1   (0 plain, 1 shaded). shaded_look.jpg shows both; it is the target for the Godot shader."""
import sys
import numpy as np, bpy, animate as A, scene, sheets as S, motion as M
def paint(m,kind):
    t=m.node_tree; L=t.links; N=t.nodes; b=N['Principled BSDF']; col=N['Color Attribute'].outputs[0]; end=N['Material Output']
    def n(k,**q):
        x=N.new('ShaderNode'+k)
        for a,v in q.items(): setattr(x,a,v)
        return x
    def math(op,a,c=None):
        x=n('Math',operation=op)
        for i,v in enumerate((a,c)):
            if v is None: continue
            if isinstance(v,(int,float)): x.inputs[i].default_value=v
            else: L.new(v,x.inputs[i])
        return x.outputs[0]
    def dot(v,d):
        x=n('VectorMath',operation='DOT_PRODUCT'); L.new(v,x.inputs[0]); d=np.array(d,float); x.inputs[1].default_value=tuple(d/np.linalg.norm(d)); return x.outputs['Value']
    def ramp(f,*stops):
        x=n('ValToRGB'); e=x.color_ramp.elements; x.color_ramp.interpolation='EASE'
        while len(e)<len(stops): e.new(.5)
        for q,(p,c) in zip(e,stops): q.position=p; q.color=(*c,1)
        L.new(f,x.inputs[0]); return x.outputs[0]
    def mix(mode,a,c,f=1.):
        x=n('MixRGB',blend_type=mode); 
        if isinstance(f,(int,float)): x.inputs[0].default_value=f
        else: L.new(f,x.inputs[0])
        for i,v in ((1,a),(2,c)):
            if isinstance(v,tuple): x.inputs[i].default_value=(*v,1)
            else: L.new(v,x.inputs[i])
        return x.outputs[0]
    g=n('NewGeometry'); v=n('VectorTransform',vector_type='NORMAL',convert_from='WORLD',convert_to='CAMERA'); L.new(g.outputs['Normal'],v.inputs[0]); nc=v.outputs[0]
    # camera space here: x right, y up, z into the picture
    key=math('ADD',math('MULTIPLY',dot(nc,(.45,.75,-.62)),.5),.5)
    ao=n('AmbientOcclusion',samples=4); ao.inputs['Distance'].default_value=.22; occ=ao.outputs['AO']
    face=dot(nc,(0,0,-1)); edge=math('SUBTRACT',1.,math('MAXIMUM',face,0.))
    if kind=='hair':   tone=((.0,(.20,.17,.42)),(.42,(.36,.33,.62)),(.60,(.72,.74,.95)),(.86,(1.05,1.05,1.12)))
    elif kind=='dress': tone=((.0,(.30,.24,.50)),(.40,(.50,.43,.72)),(.60,(.86,.82,.98)),(.85,(1.10,1.07,1.08)))
    else:              tone=((.0,(.40,.27,.48)),(.38,(.66,.50,.70)),(.56,(.94,.86,.95)),(.85,(1.08,1.03,1.04)))
    lit=ramp(key,*tone); c=mix('MULTIPLY',col,lit); c=mix('MULTIPLY',c,ramp(occ,(.15,(.42,.34,.60)),(.75,(1,1,1))),.85)
    if kind=='hair':   # two bands of gloss across the strands, broken up by the strands' own light and dark
        band=math('SUBTRACT',1.,math('MULTIPLY',math('ABSOLUTE',math('SUBTRACT',dot(nc,(.25,.80,-.55)),.80)),5.5)); br=n('RGBToBW'); L.new(col,br.inputs[0])
        s=math('MULTIPLY',math('POWER',math('MAXIMUM',band,0.),1.4),math('POWER',br.outputs[0],.8)); c=mix('ADD',c,(.55,.60,.80),math('MINIMUM',s,1.))
    if kind=='dress':  # satin: a broad soft sheen that follows the folds
        s=math('POWER',math('MAXIMUM',dot(nc,(.35,.45,-.82)),0.),14.); c=mix('ADD',c,(.22,.20,.24),s)
    if kind=='body':
        s=math('POWER',math('MAXIMUM',dot(nc,(.30,.60,-.74)),0.),26.); c=mix('ADD',c,(.10,.09,.11),s); c=mix('ADD',c,(.16,.05,.09),math('POWER',edge,2.2))
    # moonlight catches her outline from behind, more on the upper side
    r=math('MULTIPLY',math('POWER',edge,3.2),math('MAXIMUM',math('ADD',dot(nc,(-.75,.55,.2)),.35),0.)); br2=n('RGBToBW'); L.new(col,br2.inputs[0]); lum=math('MINIMUM',math('MULTIPLY',br2.outputs[0],3.),1.)
    c=mix('ADD',c,(.62,.72,1.10),math('MULTIPLY',math('MINIMUM',math('MULTIPLY',r,1.5),1.),lum))
    em=n('Emission'); L.new(c,em.inputs[0]); em.inputs[1].default_value=.94; ms=n('MixShader'); ms.inputs[0].default_value=.80; b.inputs['Roughness'].default_value={'hair':.38,'dress':.45}.get(kind,.55); L.new(b.outputs[0],ms.inputs[1]); L.new(em.outputs[0],ms.inputs[2]); L.new(ms.outputs[0],end.inputs[0])
out,new=sys.argv[1],int(sys.argv[2]); old=scene.mesh
girl,P,st=A.loop('idle'); s=scene.start(); s.render.threads_mode='FIXED'; s.render.threads=4
o,q=P[0],st[0]
obs=[(scene.mesh(n,v,f,c),S.KIND.get(n,'body')) for n,(v,f,c) in girl.shape(o,q).items()]
if new:
    for ob,k in obs: paint(ob.data.materials[0],'hair' if k=='tie' else k)
cam,at,R,_=A.view(o,-55); scene.lights(np.radians(cam+55)); s.cycles.max_bounces=3; s.cycles.samples=20
at=(at[0],at[1],M.FLOOR+.80); scene.shot(out+'_full.png',at,1.85,cam,560,860)
h=P[0]['head'][0]; scene.shot(out+'_face.png',(h[0],h[1],h[2]+.02),.62,cam,560,560)
