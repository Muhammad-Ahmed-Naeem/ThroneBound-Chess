"""Bake modular scenery for Godot. Run with Python 3 and NumPy from the repo root.

All dimensions are game units, Y up. Bays and stands face +Z. Material tags
on the output meshes are bound to shared resources by the environment script.
"""
import json
from pathlib import Path
from struct import pack

import numpy as np

OUT = Path(__file__).resolve().parents[2] / "assets/environments/keep"
parts = {}


def patch(tag, xyz, flip=False):
    """An indexed, smooth parametric surface with a separate UV island."""
    p = np.asarray(xyz, float)
    h, w = p.shape[:2]
    u, v = np.meshgrid(np.linspace(0, 1, w), np.linspace(0, 1, h))
    vertical, horizontal = np.gradient(p, axis=(0, 1))
    normal = np.cross(horizontal, vertical)
    normal /= np.maximum(np.linalg.norm(normal, axis=-1, keepdims=True), 1e-10)
    data = np.dstack([p, -normal if flip else normal, u, 1 - v]).reshape(-1, 8)
    i = np.arange(w*h).reshape(h, w)[:-1, :-1].reshape(-1, 1)
    faces = (i + [0, 1, w, w, 1, w+1]).reshape(-1, 3)
    parts.setdefault(tag, []).append((data, faces[:, ::-1] if flip else faces))


def bake(name):
    """One mesh per finish, no runtime construction or dependencies."""
    views, arrays, nodes, meshes = [], [], [], []
    buf = bytearray()

    def accessor(values, kind, integer=False):
        x = np.asarray(values, '<u4' if integer else '<f4')
        views.append(dict(buffer=0, byteOffset=len(buf), byteLength=x.nbytes))
        arrays.append(dict(bufferView=len(views)-1, componentType=5125 if integer else 5126,
                           count=len(x), type=kind, min=x.min(0).tolist(), max=x.max(0).tolist()))
        buf.extend(x.tobytes())
        return len(arrays)-1

    for tag, pieces in parts.items():
        offset = 0
        triangles = []
        for data, faces in pieces:
            triangles.append(faces+offset)
            offset += len(data)
        verts = np.vstack([data for data, _ in pieces])
        attr = dict(POSITION=accessor(verts[:, :3], "VEC3"),
                    NORMAL=accessor(verts[:, 3:6], "VEC3"),
                    TEXCOORD_0=accessor(verts[:, 6:], "VEC2"))
        index = accessor(np.vstack(triangles).reshape(-1, 1), "SCALAR", True)
        nodes.append(dict(mesh=len(meshes), name=tag))
        meshes.append(dict(name=tag, primitives=[dict(attributes=attr, indices=index)]))
    scene = dict(asset=dict(version="2.0"), scene=0, scenes=[dict(nodes=list(range(len(nodes))))],
                 meshes=meshes, nodes=nodes, buffers=[dict(byteLength=len(buf))],
                 bufferViews=views, accessors=arrays)
    header = json.dumps(scene, separators=(',', ':')).encode()
    header += b' ' * (-len(header) % 4)
    data = pack('<4sIII4s', b'glTF', 2, 28+len(header)+len(buf), len(header), b'JSON')
    (OUT / (name + ".glb")).write_bytes(data + header + pack('<I4s', len(buf), b'BIN\0') + buf)
    parts.clear()


def block(tag, center, size, bevel=0, angle=0):
    # Extrude a chamfered rectangle with a rolled edge at top and bottom.
    x, y, z = np.array(size)*0.5
    b = min(bevel, x*.46, y*.46, z*.46)
    def ring(h, inset):
        a, c = x-inset, z-inset
        d = max(.001, b-inset*.5)
        p = np.array([(a-d,h,c), (a,h,c-d), (a,h,-c+d), (a-d,h,-c),
                      (-a+d,h,-c), (-a,h,-c+d), (-a,h,c-d), (-a+d,h,c)])
        co, si = np.cos(angle), np.sin(angle)
        return p @ [[co, si, 0], [-si, co, 0], [0, 0, 1]] + center
    loops = [ring(-y, b), ring(y, b)]
    if b > 0:
        loops[1:1] = [ring(-y+b, 0), ring(y-b, 0)]
    for a, c in zip(loops, loops[1:]):
        for i in range(8):
            patch(tag, [a[[i-1, i]], c[[i-1, i]]])
    for cap, flip in [(loops[0], True), (loops[-1], False)]:
        patch(tag, [cap[[0, 1, 2, 3]], cap[[7, 6, 5, 4]]], flip)


def turn(tag, at, profile, count=24, depth=1):
    a = np.linspace(0, -np.pi*2, count+1)
    ring = np.column_stack((np.cos(a), 0*a, np.sin(a)*depth))
    for (y, r), (h, s) in zip(profile, profile[1:]):
        patch(tag, [at+ring*max(r, .001)+[0, y, 0], at+ring*max(s, .001)+[0, h, 0]])


def sweep(tag, path, radius, count=10):
    p = np.asarray(path)
    tangents = np.gradient(p, axis=0)
    tangents /= np.linalg.norm(tangents, axis=1, keepdims=True)
    axis = np.array([0, 0, 1]) if abs(tangents[0, 2]) < .9 else np.array([1, 0, 0])
    left = np.cross(tangents, axis)
    left /= np.linalg.norm(left, axis=1, keepdims=True)
    right = np.cross(tangents, left)
    a = np.linspace(0, 2*np.pi, count+1)[None, :, None]
    patch(tag, p[:, None, :] + radius*(left[:, None, :]*np.cos(a)+right[:, None, :]*np.sin(a)))


def arch(tag, x, spring, z, width, rise, radius):
    for sign in [-1, 1]:
        path = [(x+sign*width*(1-t*t), spring+rise*t, z) for t in np.linspace(0, 1, 26)]
        sweep(tag, path, radius)


def column(x, z, foot, top, r):
    height = top-foot
    turn("Ashlar", (x,foot,z), [(0,0),(0,1.6*r),(.8,1.6*r),(1.2,1.4*r),
         (1.7,1.4*r),(2,1.2*r),(2.1,r),(height-2,r),(height-1.85,1.17*r),
         (height-1.5,1.16*r),(height-.6,1.52*r),(height,1.52*r),(height,0)], 16)
    for a in np.linspace(0, np.pi*2, 8, endpoint=False):
        center = (x+r*np.cos(a),foot,z+r*np.sin(a))
        turn("Carving", center, [(1.9,r*.36),(2.48,r*.36),(2.58,r*.26),
             (height-2.4,r*.26),(height-2.2,r*.38),(height-1.54,r*.38)], 12)
    for y in [2.68, height-2.42]:
        turn("Carving", (x,foot+y,z), [(0,1.1*r),(.15,1.32*r),(.33,1.32*r),(.44,1.1*r)], 16)
    block("Carving", (x,top,z), (3.36*r,.64,3.36*r),.135)


def gallery():
    # Recessed apse with three principal lancets and a rose.
    block("Wall", (0, 8, -2), (74, 50, 2))
    block("Carving", (0,-9.7,0), (73,1.8,3.6),.21)
    block("Carving", (0,-8.5,0), (73,.6,4.3),.14)
    block("Wall", (0,-13.72,.1), (73,5,3))
    block("Oak", (0,16,.8), (73,1.6,3),.17)
    # Deep jambs and archivolts. The foremost shafts carry a second order of ribs.
    for sign in [-1, 1]:
        for x in [7.85, 21.3, 33.35]:
            block("Ashlar", (x*sign,3,1), (3.3,39,5),.22)
            column(x*sign, 4.0, -16.45, 5.3, 1.54)
            column(x*sign, 4.0, 5.6, 21, 1.08)
        for x in [14.6, 27.4]:
            for r, z, stone in [(5.25,2.8,"Carving"), (5.8,2.3,"Ashlar")]:
                arch(stone, x*sign, 4.93, z, r, r*1.29, .42)
            block("Recess", (x*sign, -.58, -.79), (8.65,15.1,.32),.1)
            block("Carving", (x*sign,-6.69,1.32),(10.8,.75,3.32),.16)
        for i in range(4):
            x, z = (5.4 + .43*i)*sign, .42+i*.49
            turn("Carving", (x,-7.8,z), [(0,.33),(12.9,.33),(13.15,.48)], 12)
        for x in [1.68, 5.04]:
            turn("Carving", (sign*x,-7.93,.1), [(0,.19),(9.38,.19),(9.76,.08)], 10)
        # Projecting string courses under the gallery.
        for y in [-11.5, -8.07]:
            block("Carving", (sign*15.4,y,1.42),(27,.35,1.8),.072)
    for r, z in [(5.4,.42),(5.83,.91),(6.26,1.4),(6.69,1.89),(7.85,4)]:
        arch("Carving", 0, 5.22, z, r, r*1.39, .34 if r < 7 else .68)
    for x in [-3.36,0,3.36]:
        arch("Carving", x, 1.42,.10,1.68,2.74,.174)
    for radius, thick in [(3.32,.16),(3.63,.13),(1.01,.111)]:
        a = np.linspace(0,2*np.pi,65)
        sweep("Carving", list(zip(radius*np.cos(a), 6.85+radius*np.sin(a), .1+0*a)), thick)
    for i in range(12):
        a = (i+.5)*np.pi/6
        sweep("Carving", [(r*np.sin(a), 6.85+r*np.cos(a),.1) for r in [1,3.3]], .078, 8)
    patch("Glass", [[(-5.25,-7.9,-.35),(5.25,-7.9,-.35)],
                    [(-5.25,13.5,-.35),(5.25,13.5,-.35)]])
    bake("gallery")


def pennant():
    # Tension at the loops, relaxed pleats below, a pooled central point.
    u, v = np.meshgrid(np.linspace(-1,1,53), np.linspace(0,1,31))
    hem = 2.24*np.abs(u) + .22*np.sin(6*u+.56)
    x = u*(2.24+.31*v+.12*np.sin(4*v+u))
    y = v*14.6 + hem*(1-v) - .15*np.cos(u*np.pi*6)*v
    z = (.28*np.cos(14*u+.91*v)+.09*np.sin(25*u-3*v)+.19*np.cos(u*5+v*4)
         +.13*np.sin(9*v+u*4)*(1-v)+.08*np.sin(8*u+5*v))
    patch("Damask", np.dstack((x,y,z)))
    sweep("Bronze", [(-3.43,14.8,0),(3.43,14.8,0)], .095)
    for s in (-1,1):
        turn("Bronze", (s*3.45,14.8,0),[(-.32,0),(0,.25),(.38,0)],12)
        block("Iron",(s*2.83,14.74,-1.41),(.21,.2,3),.04)
    for x in np.linspace(-2.45,2.45,9):
        block("Braid",(x,14.6,.03),(.12,.75,.3),.048)
    bake("pennant")


def pedestal():
    turn("Ashlar",(0,0,0),[(0,4.08),(.36,4.08),(.6,3.65),(1,3.65),
         (1.21,4.04),(1.4,4.04),(1.4,0)],12,.73)
    turn("Bronze",(0,.74,0),[(0,3.66),(.1,3.66)],12,.73)
    # Paired ferrules receive the butt of a polearm on either flank.
    for s in [-1, 1]:
        turn("Bronze", (s*3.01,1.38,1.34), [(0,.41),(.12,.39),(.19,.28),
             (.55,.27),(.59,.33),(.68,.33),(.68,.22),(.15,.22)], 16)
    # A fitted wool mantle behind the vambraces.
    u, v = np.meshgrid(np.linspace(-1,1,39),np.linspace(0,1,25))
    x = (3.45-1.47*v)*u
    y = 1.98+12.43*v+.18*np.cos(u*6)*(1-v)
    z = -1.62+(.18*np.sin(18*u+2*v)+.25*np.cos(9*u+v))*(1.3-.6*v)+.64*u*u
    patch("Mantle",np.dstack((x,y,z)))
    # Stepped gorget bridges the collar and the separate helm.
    turn("Iron",(0,15.36,-.43),[(-.69,1.38),(-.42,1.17),(.31,1.06)],32)
    turn("Bronze",(0,15.36,-.43),[(-.52,1.28),(-.445,1.24)],32)
    bake("pedestal")


def brazier():
    # Riveted iron torch basket and scrolled wall standoff.
    block("Iron",(0,-1.7,-2.23),(1.02,4.71,.31),.11)
    turn("Iron",(0,0,0),[(-3.7,0),(-3.42,.24),(-1,.22),(-.9,.48),
        (-.68,.51),(-.61,.31),(.28,.78),(.39,.81),(.39,0)],16)
    sweep("Iron",[(0,-3.2,-2.2),(0,-3,-1.44),(0,-2.5,-.53),(0,-2.15,0)],.16)
    sweep("Iron",[(0,-1,-2.29),(0,-1,0)],.16)
    for a in np.arange(10)*np.pi/5:
        sweep("Iron",[(np.cos(a)*r,y,np.sin(a)*r) for r,y in
                      [(.5,-.89),(.92,.33),(1.12,.92)]],.082,7)
    for y,r in [(-.39,.69),(.39,.95)]:
        turn("Bronze",(0,y,0),[(0,r),(.15,r)],20)
    bake("torch")


def trophy():
    # Paired swords rest on oak rails behind a convex heater shield.
    for y in [-2.6,0,2.6]:
        block("Oak",(0,y,-1.05),(7.44,.64,.68),.08)
        for x in [-2.87,2.87]:
            block("Iron",(x,y,-1.04),(.33,.78,.83),.045)
    for x in [-2.13,2.13]:
        block("Oak",(x,0,-1.51),(.77,7.33,.49),.08)
    u,v = np.meshgrid(np.linspace(-1,1,29),np.linspace(0,1,16))
    x = 2.21*u*(1-.98*(1-v)**3)
    y = -2.96+5.44*v + .31*np.cos(u*2)*v**5
    z = 1.11-.12*x*x-.17*(1-v)
    face = np.dstack((x,y,z))
    patch("Shield",face)
    for border in [face[:,0],face[:,-1],face[-1]]:
        sweep("Bronze",border,.115)
    bake("trophy")


def dais():
    for i in range(8):
        w,d = 34.0-.49*i, 34-1.36*i
        y = -16.5+(i+.5)*.875
        block("Ashlar",(0,y,0),(w,.875,d),.083)
        block("Carving",(0,y+.29,0),(w+.28,.20,d+.28),.071)
    block("Paving",(0,-9.51,0),(30.56,.07,24.39),.013)
    bake("dais")


if __name__ == "__main__":
    gallery()
    pennant()
    pedestal()
    brazier()
    trophy()
    dais()
