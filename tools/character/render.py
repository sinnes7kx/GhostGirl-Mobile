"""render.py OUT layer[,layer] anim:frame ... | layer = body, hair_back, hair_front or a dress id.

Stacked bottom to top: hair_back, body, dress, hair_front. Nothing knows which
dress or hairstyle the other layers show, so any combination fits together."""
import json, math, os, sys
import bpy
import numpy as np
from mathutils import Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from rig import Rig, UP, FWD
from dresses import DRESSES, C
from poses import pose
from shading import painted, ink

CELL_W, CELL_H = 216, 288
WORLD_H = 108.6                       # the cell's height in game units, as before
UNIT = 43.0                           # game units per model unit
BASE = 335 / 362                      # foot line within a cell
GRIP = (172 / 271, 36 / 362)          # both hands, every swing frame
CAM = math.radians(-52)
LINE, CHEEK = .0048, .612              # ink width; height of the blush
PAL = dict(skin=C('f0ecf9'), slip=C('b9afc6'))
RIGHT = np.array([math.cos(CAM), math.sin(CAM), 0]); TO = np.array([math.sin(CAM), -math.cos(CAM), 0])


def cell(q, shift):
    """Model point -> game units from the foot origin (x right, y down)."""
    q = np.asarray(q) + shift
    return [float(q.dot(RIGHT)) * UNIT, -float(q[2]) * UNIT]


class Studio:
    def __init__(self, glb, seg, scale=1, samples=40):
        bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=glb)
        img = [i for i in bpy.data.images if i.size[0] and 'normal' not in i.name.lower()][0]
        for o in list(bpy.data.objects): bpy.data.objects.remove(o)
        self.rig = Rig(seg); sc = self.sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = samples; sc.cycles.max_bounces = 0; sc.cycles.use_denoising = False; sc.cycles.transparent_max_bounces = 16
        sc.render.threads_mode = 'FIXED'; sc.render.threads = 1; sc.render.use_persistent_data = False
        sc.render.film_transparent = True; sc.view_settings.view_transform = 'Standard'
        sc.render.resolution_x, sc.render.resolution_y = CELL_W * scale, CELL_H * scale
        px = np.array(img.pixels[:]).reshape(img.size[1], img.size[0], 4); eye = px[:, :, :3].max(2) < .16; closed = px.copy(); closed[eye, :3] = [.86, .83, .90]
        import scipy.ndimage as nd
        closed[nd.binary_dilation(eye, iterations=5), :3] = [.86, .83, .90]
        shut = bpy.data.images.new('shut', img.size[0], img.size[1]); shut.pixels = closed.ravel().tolist(); shut.pack()
        bump = bpy.data.images.get('normal'); bump.colorspace_settings.name = 'Non-Color'
        to = lambda d: tuple(Vector(RIGHT * d[0] + TO * d[1] + UP * d[2]).normalized())
        key, rim = to((.62, .62, .62)), to((-1, -.25, .35)); shade, deep = (.50, .47, .78), (.30, .26, .54)
        hair = dict(image=img, normal=(bump, .8), tint=(C('d6cdf0'), .74), shine=(C('fdfaff'), C('9d94dc'), C('a79dd6'), .800), edge=(-.02, .16))
        self.mats = {'hair': painted('hair', key, rim, (.52, .50, .84), (.26, .23, .50), **hair)}
        for k, i in (('face', img), ('shut', shut)): self.mats[k] = painted(k, key, rim, (.80, .72, .90), (.52, .44, .70), image=i, tint=(C('f6eef8'), .30), edge=(-.45, -.15), blush=C('eab0cc'))
        self.mats['skin'] = painted('skin', key, rim, (.68, .58, .84), (.42, .34, .62), edge=(-.06, .20))
        self.mats['dress'] = painted('dress', key, rim, shade, deep); self.mats['slip'] = painted('slip', key, rim, shade, deep)
        self.lines = {k: ink('ink_' + k, C(c)) for k, c in dict(hair='5b5488', face='6d5a86', skin='6d5a86', dress='3d3560', slip='3d3560').items()}
        cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera = cam
        cam.data.type = 'ORTHO'; cam.data.ortho_scale = WORLD_H / UNIT
        cam.location = Vector(TO * 6) + Vector((0, 0, (BASE - .5) * WORLD_H / UNIT)); cam.rotation_euler = Vector(-TO).to_track_quat('-Z', 'Y').to_euler()
        self.objs = []

    def frame(self, anim, i, layers, out):
        p = pose(anim, i); info = None
        for layer in layers:
            for o in self.objs: me = o.data; bpy.data.objects.remove(o); bpy.data.meshes.remove(me)
            self.objs = []
            J, parts = self.rig.build(p, DRESSES.get(layer.removeprefix('preview:'), DRESSES['ivory']), PAL); shift = np.zeros(3)
            hands = (J['handR'] + J['handL']) / 2
            if anim == 'hook_swing':
                now = cell(hands, 0); want = [(GRIP[0] - .5) * WORLD_H * CELL_W / CELL_H, (GRIP[1] - BASE) * WORLD_H]
                shift = RIGHT * (want[0] - now[0]) / UNIT - UP * (want[1] - now[1]) / UNIT
            head = J['neck'] + J['Rh'] @ np.array([0, .04, .23])
            fore = J['armR'][3] @ np.array([0, 0, -1.])
            info = dict(hand=cell(J['handR'], shift), hand_angle=float(math.atan2(-fore[2], fore.dot(RIGHT))), hook=bool(p['hook'] > .5), hands=cell(hands, shift), head=cell(head, shift), back=cell(J['body'](np.array([0, .07, .36])), shift), tilt=float(math.asin(np.clip((J['Rh'] @ UP).dot(RIGHT), -1, 1))))
            for name, (v, f, c) in parts.items():
                want = layer.startswith('preview') or {'body': name in ('skin', 'slip', 'face'), 'hair_back': name == 'hair', 'hair_front': name == 'hair'}.get(layer, name == 'dress')
                if not want and (layer in ('body', 'hair_back') or name == 'hair'): continue
                me = bpy.data.meshes.new(name); me.from_pydata((v + shift).tolist(), [], [tuple(map(int, q)) for q in f])
                if name in ('hair', 'face'):
                    uv = me.uv_layers.new(); uv.data.foreach_set('uv', np.asarray(c, dtype=np.float32).reshape(-1))
                else:
                    a = me.color_attributes.new('c', 'FLOAT_COLOR', 'POINT'); a.data.foreach_set('color', np.c_[c, np.ones(len(c))].astype(np.float32).reshape(-1))
                me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); me.materials.append(self.mats['shut' if name == 'face' and p['blink'] > .5 else name]); me.update()
                if name in ('hair', 'face'):
                    rest = self.rig.head[name][0]; at = me.attributes.new('rest', 'FLOAT_VECTOR', 'POINT'); at.data.foreach_set('vector', rest.astype(np.float32).reshape(-1))
                    if name == 'face':
                        cheek = np.exp(-(((np.abs(rest[:, 0]) - .050) / .020) ** 2 + ((rest[:, 2] - CHEEK) / .011) ** 2)); me.attributes.new('blush', 'FLOAT', 'POINT').data.foreach_set('value', cheek.astype(np.float32))
                o = bpy.data.objects.new(name, me); self.sc.collection.objects.link(o); self.objs.append(o); o.is_holdout = not want
                if name == 'slip': continue
                nor = np.empty(len(v) * 3, np.float32); me.vertex_normals.foreach_get('vector', nor); shell = me.copy(); w = v + shift + nor.reshape(-1, 3) * LINE
                shell.vertices.foreach_set('co', w.astype(np.float32).reshape(-1)); shell.materials.clear(); shell.materials.append(self.lines[name]); shell.update()
                o = bpy.data.objects.new(name + '_line', shell); o.visible_shadow = False; self.sc.collection.objects.link(o); self.objs.append(o); o.is_holdout = not want
            self.sc.render.filepath = os.path.abspath(f'{out}/{layer.replace(':', '_')}-{anim}-{i:02d}.png'); bpy.ops.render.render(write_still=True)
        return info


if __name__ == '__main__':
    out, layers, jobs = sys.argv[1], sys.argv[2].split(','), sys.argv[3:]; os.makedirs(out, exist_ok=True)
    S = Studio(os.environ['GG_GLB'], os.environ['GG_SEG'], int(os.environ.get('GG_SCALE', 1)), int(os.environ.get('GG_SAMPLES', 40)))
    for j in jobs:
        a, i = j.split(':'); json.dump(S.frame(a, int(i), layers, out), open(f'{out}/{a}-{int(i):02d}.json', 'w'))
