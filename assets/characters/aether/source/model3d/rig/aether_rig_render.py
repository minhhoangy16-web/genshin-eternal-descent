# Aether v4 — rig, animate (Idle + Run) and render toon sprite strips.
# Runs with the Blender Python module (bpy 5.3) or inside Blender 5.3:
#   blender --background --python aether_rig_render.py -- --src aether_v4_fixed.blend --out OUTDIR
# Output: OUTDIR/aether_<anim>_<dir>.png (8 x 256 frames) + .json (fps, anchor, hand per frame)
#         OUTDIR/aether_v4_rigged.blend (rig + actions, editable)
import bpy, bmesh, math, json, os, sys, argparse
import numpy as np
from mathutils import Matrix, Vector, Quaternion, Euler
from bpy_extras.object_utils import world_to_camera_view

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
ap = argparse.ArgumentParser()
ap.add_argument("--src", required=True)
ap.add_argument("--out", required=True)
ap.add_argument("--anims", default="idle,run")
ap.add_argument("--dirs", default="s,se,e,ne,n")
ap.add_argument("--frames", default="")          # e.g. "0,3" to render a subset
ap.add_argument("--res", type=int, default=512)   # render size, downscaled to 256
ap.add_argument("--samples", type=int, default=12)
ap.add_argument("--rest", action="store_true")    # render rest pose only
args = ap.parse_args(argv)
os.makedirs(args.out, exist_ok=True)

FRAME = 256
ANCHOR = (128, 236)
TARGET_H = 0.70     # world units mapped to ~220 px (tuned on the idle S frame)

bpy.ops.wm.open_mainfile(filepath=args.src)
scene = bpy.context.scene
mesh_obj = bpy.data.objects["Aether"]

# ---------------------------------------------------------------- parts
me = mesh_obj.data
co = np.array([v.co for v in me.vertices])
bm = bmesh.new(); bm.from_mesh(me); bm.verts.ensure_lookup_table()
lab = -np.ones(len(bm.verts), int); nparts = 0
for v in bm.verts:
    if lab[v.index] >= 0:
        continue
    st = [v]; lab[v.index] = nparts
    while st:
        x = st.pop()
        for e in x.link_edges:
            w = e.other_vert(x)
            if lab[w.index] < 0:
                lab[w.index] = nparts; st.append(w)
    nparts += 1
edges = np.array([[e.verts[0].index, e.verts[1].index] for e in bm.edges])
bm.free()

# ---------------------------------------------------------------- trim the fringe
# The model's bangs hang 3 cm in front of the face, so from the 35 deg game camera
# they hide the eyes. Lift the front hair upward and back (sprite readability only).
def vertex_colors():
    img = None
    for n in me.materials[0].node_tree.nodes:
        if n.type == "BSDF_PRINCIPLED" and n.inputs["Base Color"].links:
            img = n.inputs["Base Color"].links[0].from_node.image
    Wd, Ht = img.size
    px = np.empty(Wd * Ht * 4, np.float32); img.pixels.foreach_get(px); px = px.reshape(Ht, Wd, 4)
    uv = np.empty(len(me.loops) * 2, np.float32); me.uv_layers.active.data.foreach_get("uv", uv); uv = uv.reshape(-1, 2)
    lv = np.empty(len(me.loops), np.int32); me.loops.foreach_get("vertex_index", lv)
    xi = np.clip((uv[:, 0] % 1) * Wd, 0, Wd - 1).astype(int); yi = np.clip((uv[:, 1] % 1) * Ht, 0, Ht - 1).astype(int)
    col = np.zeros((len(me.vertices), 3)); cnt = np.zeros(len(me.vertices))
    np.add.at(col, lv, px[yi, xi, :3]); np.add.at(cnt, lv, 1)
    return col / np.maximum(cnt, 1)[:, None]

FRINGE = float(os.environ.get("AETHER_FRINGE", "1.0"))
if FRINGE > 0:
    vc = vertex_colors()
    r_, g_, b_ = vc[:, 0], vc[:, 1], vc[:, 2]
    hairmask = (lab == np.argmax(np.bincount(lab))) & (r_ > 0.5) & (g_ > 0.38) & (b_ < 0.38) & (co[:, 2] > 0.58)
    w = np.clip((-0.06 - co[:, 1]) / 0.03, 0, 1) * np.clip((0.75 - co[:, 2]) / 0.05, 0, 1)
    w *= np.clip((0.10 - np.abs(co[:, 0] + 0.004)) / 0.03, 0, 1)
    w = np.where(hairmask, w, 0.0) * FRINGE
    co[:, 2] += w * 0.55 * np.clip(0.735 - co[:, 2], 0, None)
    co[:, 1] += w * 0.45 * np.clip(-0.095 - co[:, 1], 0, None)
    me.vertices.foreach_set("co", co.astype(np.float32).ravel())
    me.update()
    print("fringe verts moved:", int((w > 0.01).sum()))
sizes = np.bincount(lab)
order = np.argsort(-sizes)
BODY = order[0]
# braid = the part whose centre is furthest back (+y) and above mid-height; cape = the rest
cent = {p: co[lab == p].mean(0) for p in order}
braid_part = max([p for p in order[1:] if sizes[p] > 1000], key=lambda p: cent[p][1] + (1 if cent[p][2] > 0.45 else 0))
cape_parts = [p for p in order[1:] if p != braid_part]
print("parts", [(int(p), int(sizes[p])) for p in order], "braid", int(braid_part))

# ---------------------------------------------------------------- armature
B = {
    # name: (head, tail, parent)
    "root": ((-0.02, 0.03, 0.0), (-0.02, 0.03, 0.08), None),
    "pelvis": ((-0.022, 0.0, 0.30), (-0.018, 0.0, 0.38), "root"),
    "spine": ((-0.018, 0.0, 0.38), (-0.01, 0.0, 0.47), "pelvis"),
    "chest": ((-0.01, 0.0, 0.47), (-0.006, 0.0, 0.575), "spine"),
    "neck": ((-0.006, 0.0, 0.575), (-0.004, 0.0, 0.625), "chest"),
    "head": ((-0.004, 0.0, 0.625), (-0.004, 0.0, 0.80), "neck"),
    "shoulder.L": ((0.02, -0.015, 0.56), (0.10, -0.02, 0.548), "chest"),
    "upper_arm.L": ((0.10, -0.02, 0.548), (0.185, -0.022, 0.546), "shoulder.L"),
    "forearm.L": ((0.185, -0.022, 0.546), (0.248, -0.026, 0.540), "upper_arm.L"),
    "hand.L": ((0.248, -0.026, 0.540), (0.312, -0.032, 0.535), "forearm.L"),
    "shoulder.R": ((-0.032, -0.015, 0.572), (-0.112, -0.017, 0.580), "chest"),
    "upper_arm.R": ((-0.112, -0.017, 0.580), (-0.19, -0.018, 0.580), "shoulder.R"),
    "forearm.R": ((-0.19, -0.018, 0.580), (-0.25, -0.022, 0.580), "upper_arm.R"),
    "hand.R": ((-0.25, -0.022, 0.580), (-0.312, -0.028, 0.583), "forearm.R"),
    "thigh.L": ((0.03, -0.012, 0.30), (0.026, 0.035, 0.185), "pelvis"),
    "shin.L": ((0.026, 0.035, 0.185), (0.022, 0.066, 0.065), "thigh.L"),
    "foot.L": ((0.022, 0.066, 0.065), (0.025, -0.004, 0.015), "shin.L"),
    "thigh.R": ((-0.07, -0.012, 0.30), (-0.075, 0.03, 0.185), "pelvis"),
    "shin.R": ((-0.075, 0.03, 0.185), (-0.086, 0.044, 0.065), "thigh.R"),
    "foot.R": ((-0.086, 0.044, 0.065), (-0.098, -0.022, 0.015), "shin.R"),
    "braid_1": ((0.0, 0.08, 0.645), (0.0, 0.117, 0.56), "head"),
    "braid_2": ((0.0, 0.117, 0.56), (0.0, 0.117, 0.47), "braid_1"),
    "braid_3": ((0.0, 0.117, 0.47), (0.0, 0.117, 0.375), "braid_2"),
    "cape_1": ((0.0, 0.04, 0.60), (0.0, 0.066, 0.40), "chest"),
    "cape_2": ((0.0, 0.066, 0.40), (0.0, 0.08, 0.15), "cape_1"),
}
arm_data = bpy.data.armatures.new("AetherRig")
rig = bpy.data.objects.new("AetherRig", arm_data)
scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")
for name, (h, t, p) in B.items():
    eb = arm_data.edit_bones.new(name)
    eb.head = Vector(h); eb.tail = Vector(t); eb.roll = 0.0
for name, (h, t, p) in B.items():
    if p:
        eb = arm_data.edit_bones[name]
        eb.parent = arm_data.edit_bones[p]
        eb.use_connect = (Vector(arm_data.edit_bones[p].tail) - Vector(h)).length < 1e-6
arm_data.edit_bones["root"].use_deform = False
bpy.ops.object.mode_set(mode="OBJECT")
REST = {b.name: b.matrix_local.to_3x3().copy() for b in arm_data.bones}


# ---------------------------------------------------------------- weights
def seg_dist(p, a, b):
    a = np.array(a); b = np.array(b); ab = b - a
    t = np.clip(((p - a) @ ab) / (ab @ ab), 0, 1)
    return np.linalg.norm(p - (a + t[:, None] * ab), axis=1)


deform = [n for n in B if n != "root"]
D = {n: seg_dist(co, B[n][0], B[n][1]) for n in deform}
W = np.zeros((len(co), len(deform)))
idx = {n: i for i, n in enumerate(deform)}
x, y, z = co[:, 0], co[:, 1], co[:, 2]


def assign(mask, cands, power=4.0):
    if not mask.any():
        return
    d = np.stack([D[c][mask] for c in cands], 1) + 0.004
    w = 1.0 / d ** power
    w /= w.sum(1, keepdims=True)
    for j, c in enumerate(cands):
        W[mask, idx[c]] += w[:, j]


body = lab == BODY
armL = body & (x > 0.092) & (z > 0.48) & (z < 0.66)
armR = body & (x < -0.104) & (z > 0.48) & (z < 0.66)
legs = body & (z < 0.335) & ~armL & ~armR
legL = legs & (x > -0.012)
legR = legs & (x <= -0.012)
head = body & (z >= 0.60) & ~armL & ~armR
torso = body & ~armL & ~armR & ~legs & ~head
assign(armL, ["chest", "shoulder.L", "upper_arm.L", "forearm.L", "hand.L"])
assign(armR, ["chest", "shoulder.R", "upper_arm.R", "forearm.R", "hand.R"])
assign(legL, ["pelvis", "thigh.L", "shin.L", "foot.L"])
assign(legR, ["pelvis", "thigh.R", "shin.R", "foot.R"])
assign(head, ["chest", "neck", "head"], 3.0)
assign(torso, ["pelvis", "spine", "chest", "neck", "shoulder.L", "shoulder.R"], 3.0)
# hair below the neck line stays with the head
hair_low = head & (z < 0.64)
# braid and cape
br = lab == braid_part
assign(br, ["head", "braid_1", "braid_2", "braid_3"], 3.0)
cp = np.isin(lab, cape_parts)
assign(cp, ["chest", "cape_1", "cape_2"], 2.0)

# smooth body weights along mesh edges (keeps limb seams soft)
for it in range(6):
    acc = np.zeros_like(W); cnt = np.zeros(len(co))
    np.add.at(acc, edges[:, 0], W[edges[:, 1]]); np.add.at(cnt, edges[:, 0], 1)
    np.add.at(acc, edges[:, 1], W[edges[:, 0]]); np.add.at(cnt, edges[:, 1], 1)
    nb = acc / np.maximum(cnt, 1)[:, None]
    W = np.where(body[:, None], 0.5 * W + 0.5 * nb, W)
# keep the three strongest influences
for i in range(len(W)):
    r = W[i]
    if (r > 0).sum() > 3:
        r[np.argsort(r)[:-3]] = 0
    s = r.sum()
    W[i] = r / s if s > 0 else r
for n in deform:
    g = mesh_obj.vertex_groups.new(name=n)
    col = W[:, idx[n]]
    for vi in np.nonzero(col > 0.002)[0]:
        g.add([int(vi)], float(col[vi]), "REPLACE")
mod = mesh_obj.modifiers.new("Armature", "ARMATURE")
mod.object = rig
mesh_obj.parent = rig

# ---------------------------------------------------------------- posing helpers
def rx(d): return Matrix.Rotation(math.radians(d), 3, "X")
def ry(d): return Matrix.Rotation(math.radians(d), 3, "Y")
def rz(d): return Matrix.Rotation(math.radians(d), 3, "Z")


def set_world_delta(name, Q):
    """Q: rotation in armature axes, relative to the parent (as if the parent were at rest)."""
    R = REST[name]
    pb = rig.pose.bones[name]
    pb.rotation_mode = "QUATERNION"
    pb.rotation_quaternion = (R.inverted() @ Q @ R).to_quaternion()


def bump(ph, centre, width):
    d = (ph - centre + math.pi) % (2 * math.pi) - math.pi
    return math.exp(-(d / width) ** 2)


def pose_idle(t):
    ph = 2 * math.pi * t
    br = math.sin(ph)            # breath: peak on key 5 (t=0.5 -> sin=0), use cos shifted
    br = -math.cos(ph)           # -1 at key 1 (low), +1 at key 5 (peak)
    P = {}
    P["pelvis"] = rz(2) @ rx(0)
    P["spine"] = rx(-1.0 - 0.8 * br)
    P["chest"] = rx(-1.5 - 1.4 * br) @ rz(-2)
    P["neck"] = rx(-3.0 + 0.6 * br)
    P["head"] = rx(-11 + 0.5 * br) @ rz(3)
    for s, sg in (("L", 1), ("R", -1)):
        down = 72 - 2.5 * br
        P["shoulder." + s] = ry(sg * (2 + 1.2 * br))
        P["upper_arm." + s] = rx(-4 if s == "R" else 3) @ ry(sg * down)
        P["forearm." + s] = rz(-sg * (18 if s == "R" else 12)) @ rx(0)
        P["hand." + s] = rz(-sg * 6)
    P["thigh.L"] = ry(-4) @ rx(-3)
    P["shin.L"] = rx(6)
    P["foot.L"] = rx(-3) @ rz(6)
    P["thigh.R"] = ry(4) @ rx(2)
    P["shin.R"] = rx(5)
    P["foot.R"] = rx(-2) @ rz(-6)
    P["braid_1"] = rx(3 + 1.5 * math.sin(ph - 0.9)) @ ry(1.5 * math.sin(ph - 0.6))
    P["braid_2"] = rx(1.5 * math.sin(ph - 1.5)) @ ry(1.8 * math.sin(ph - 1.2))
    P["braid_3"] = rx(1.5 * math.sin(ph - 2.1)) @ ry(2.2 * math.sin(ph - 1.8))
    P["cape_1"] = rx(3 + 1.2 * math.sin(ph - 1.0))
    P["cape_2"] = rx(2 + 1.6 * math.sin(ph - 1.6))
    lift = 0.0025 * br
    return P, lift, False


# ---------------------------------------------------------------- run cycle (leg IK)
# Run v2: the legs are driven by two-bone IK along planned ankle paths, so the
# stance foot stays flat and moves back at a steady speed (no knee pops), the
# swing foot kicks up behind and reaches forward, and the hips dip at
# mid-stance and rise in the short flight phase.
RUN_FRAMES = 10
RUN_FPS = 28
RUN_STANCE = 0.30          # fraction of the cycle each foot is on the ground
RUN_HALF_STRIDE = 0.100    # ankle travel either side of the stance centre (matches 360 px/s within ~20%)
RUN_SWING_H = 0.085        # how high the ankle lifts in swing
RUN_BOB = 0.010            # hip dip at mid-stance / rise in flight
RUN_CROUCH = 0.012         # running crouch so the knees never lock


def _seg_len(a, b):
    return (Vector(a) - Vector(b)).length


def _leg_geom(s):
    hip = Vector(B["thigh." + s][0])
    knee = Vector(B["shin." + s][0])
    ankle = Vector(B["shin." + s][1])
    l1 = (knee - hip).length
    l2 = (ankle - knee).length
    # rest angles from straight down, about X (+ = foot towards +Y, i.e. backwards)
    a1 = math.atan2(knee.y - hip.y, hip.z - knee.z)
    a2 = math.atan2(ankle.y - knee.y, knee.z - ankle.z)
    return hip, ankle, l1, l2, a1, a2


LEG = {s: _leg_geom(s) for s in ("L", "R")}


def _smooth(x):
    x = min(1.0, max(0.0, x))
    return x * x * (3 - 2 * x)


def run_ankle(u):
    """Ankle target for one leg at leg phase u in [0,1): (dy, dz, pitch_deg).
    dy is relative to the hip's rest Y (negative = forward); dz is the lift
    above the rest ankle height. u=0 is foot contact."""
    A = RUN_HALF_STRIDE
    D = RUN_STANCE
    if u < D:
        k = u / D
        y = -A + 2 * A * k
        z = 0.0
        # heel peels off the ground in the last third of stance (toe stays down)
        pitch = 34 * _smooth((k - 0.62) / 0.38)
        return y, z, pitch
    sw = (u - D) / (1 - D)
    # back-kick then a long forward reach, landing slightly ahead of -A then settling
    fwd = _smooth(min(1.0, sw * 1.15))
    y = A + 0.45 * A * math.sin(math.pi * min(1.0, sw * 2.2)) * (1 - fwd) - 2 * A * fwd
    z = RUN_SWING_H * math.sin(math.pi * sw ** 0.8)
    # toes point down as the foot leaves, then come up before landing
    pitch = 34 * (1 - _smooth(sw / 0.45)) - 14 * _smooth((sw - 0.55) / 0.45)
    return y, z, pitch


def leg_ik(s, dy, dz, pitch, hip_dz):
    hip, ankle, l1, l2, a1, a2 = LEG[s]
    ty = hip.y + 0.025 + dy
    tz = ankle.z + dz
    # heel lift pivots the foot about the toe: the ankle rises a little
    if pitch > 0 and dz < 0.02:
        foot_len, gamma = 0.086, math.radians(35)
        tz += foot_len * (math.sin(gamma + math.radians(pitch)) - math.sin(gamma))
    hy, hz = hip.y, hip.z + hip_dz
    vy, vz = ty - hy, tz - hz
    dist = math.hypot(vy, vz)
    dist = min(dist, (l1 + l2) * 0.995)
    phi = math.atan2(vy, -vz)                      # target direction from straight down
    cos_a = (l1 * l1 + dist * dist - l2 * l2) / (2 * l1 * dist)
    alpha = math.acos(max(-1.0, min(1.0, cos_a)))
    th1 = phi - alpha                              # knee bends forward
    ky, kz = hy + l1 * math.sin(th1), hz - l1 * math.cos(th1)
    th2 = math.atan2(ty - ky, kz - tz)
    d_thigh = math.degrees(th1 - a1)
    d_shin = math.degrees(th2 - a2) - d_thigh
    d_foot = -(d_thigh + d_shin) + pitch
    return d_thigh, d_shin, d_foot


def pose_run(t):
    P = {}
    ph = 2 * math.pi * t
    c = math.cos(ph)
    # hips: dip at each mid-stance (t = D/2 and 0.5 + D/2), rise in flight
    bob = -RUN_BOB * math.cos(4 * math.pi * (t - RUN_STANCE / 2)) - RUN_CROUCH
    P["pelvis"] = rz(7 * c)
    P["spine"] = rx(7) @ rz(-4 * c)
    P["chest"] = rx(5 + 1.5 * math.cos(4 * math.pi * (t - RUN_STANCE / 2))) @ rz(-8 * c)
    P["neck"] = rx(-5)
    P["head"] = rx(-11 + 1.5 * math.cos(4 * math.pi * (t - RUN_STANCE / 2) + 0.6)) @ rz(3 * c)
    for s, sg in (("L", 1), ("R", -1)):
        u = (t + (0.0 if s == "L" else 0.5)) % 1.0
        dy, dz, pitch = run_ankle(u)
        # slight toe-out per leg
        d_thigh, d_shin, d_foot = leg_ik(s, dy, dz, pitch, bob)
        P["thigh." + s] = rx(d_thigh) @ ry(-sg * 3)
        P["shin." + s] = rx(d_shin)
        P["foot." + s] = rx(d_foot)
        lp = 2 * math.pi * u                        # cos(lp)=1 at this leg's contact
        swing = 34 * math.cos(lp)                   # this arm goes back when this leg is forward
        P["shoulder." + s] = ry(sg * 4) @ rz(-sg * 3 * math.cos(lp))
        P["upper_arm." + s] = rx(swing - 6) @ ry(sg * 66)
        P["forearm." + s] = rz(-sg * (80 - 14 * math.cos(lp)))
        P["hand." + s] = rz(-sg * 8)
    lag = ph - 1.1
    P["braid_1"] = rx(12 + 4 * math.sin(4 * math.pi * t - 1.1)) @ ry(8 * math.sin(lag))
    P["braid_2"] = rx(6 + 5 * math.sin(4 * math.pi * t - 1.9)) @ ry(9 * math.sin(lag - 0.6))
    P["braid_3"] = rx(5 + 5 * math.sin(4 * math.pi * t - 2.7)) @ ry(10 * math.sin(lag - 1.2))
    P["cape_1"] = rx(8 + 3 * math.sin(4 * math.pi * t - 1.0)) @ ry(4 * math.sin(lag))
    P["cape_2"] = rx(13 + 5 * math.sin(4 * math.pi * t - 1.8)) @ ry(6 * math.sin(lag - 0.7))
    return P, ("abs", bob), False


ANIM = {"idle": (pose_idle, 8, 8), "run": (pose_run, RUN_FRAMES, RUN_FPS)}   # fn, frames, fps


def apply_pose(P, lift):
    for n in deform:
        set_world_delta(n, P.get(n, Matrix.Identity(3)))
    rig.pose.bones["root"].location = (0, 0, 0)
    bpy.context.view_layer.update()
    if isinstance(lift, tuple):          # IK poses: the hip height is planned, no auto-grounding
        rig.pose.bones["root"].location = (0, lift[1], 0)
        bpy.context.view_layer.update()
        return
    # ground the lowest point of the feet, then add the gait lift
    low = 1e9
    for s in ("L", "R"):
        for bn in ("foot.", "shin."):
            pb = rig.pose.bones[bn + s]
            for p in (pb.head, pb.tail):
                low = min(low, (rig.matrix_world @ p).z)
    rest_low = 0.015
    dz = rest_low - low + lift
    rig.pose.bones["root"].location = (0, dz, 0)   # root bone local Y == world Z (bone points up)
    bpy.context.view_layer.update()


# ---------------------------------------------------------------- toon material + outline
def toon_material():
    src = me.materials[0]
    img = None
    for n in src.node_tree.nodes:
        if n.type == "BSDF_PRINCIPLED":
            lk = n.inputs["Base Color"].links
            if lk:
                img = lk[0].from_node.image
    mat = bpy.data.materials.new("AetherToon")
    mat.use_nodes = True
    nt = mat.node_tree; nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    tex = nt.nodes.new("ShaderNodeTexImage"); tex.image = img
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    light = nt.nodes.new("ShaderNodeCombineXYZ")
    lv = Vector((-0.35, -0.75, 0.9)).normalized()   # set per direction in render loop
    light.inputs[0].default_value, light.inputs[1].default_value, light.inputs[2].default_value = lv
    dot = nt.nodes.new("ShaderNodeVectorMath"); dot.operation = "DOT_PRODUCT"
    nt.links.new(geo.outputs["Normal"], dot.inputs[0]); nt.links.new(light.outputs[0], dot.inputs[1])
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.interpolation = "CONSTANT"
    ramp.color_ramp.elements[0].position = 0.0
    ramp.color_ramp.elements[0].color = (0.70, 0.66, 0.78, 1)   # cool shadow tint
    ramp.color_ramp.elements[1].position = 0.42
    ramp.color_ramp.elements[1].color = (1, 1, 1, 1)
    e = ramp.color_ramp.elements.new(0.93); e.color = (1.10, 1.08, 1.02, 1)  # small highlight band
    mr = nt.nodes.new("ShaderNodeMapRange")
    mr.inputs["From Min"].default_value = -1; mr.inputs["From Max"].default_value = 1
    nt.links.new(dot.outputs["Value"], mr.inputs["Value"])
    nt.links.new(mr.outputs["Result"], ramp.inputs["Fac"])
    mul = nt.nodes.new("ShaderNodeMix"); mul.data_type = "RGBA"; mul.blend_type = "MULTIPLY"
    mul.inputs["Factor"].default_value = 1.0
    nt.links.new(tex.outputs["Color"], mul.inputs[6]); nt.links.new(ramp.outputs["Color"], mul.inputs[7])
    em = nt.nodes.new("ShaderNodeEmission")
    nt.links.new(mul.outputs[2], em.inputs["Color"])
    nt.links.new(em.outputs[0], out.inputs["Surface"])
    return mat, light


def outline_material():
    mat = bpy.data.materials.new("Outline")
    mat.use_nodes = True
    nt = mat.node_tree; nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    tr = nt.nodes.new("ShaderNodeBsdfTransparent")
    em = nt.nodes.new("ShaderNodeEmission"); em.inputs["Color"].default_value = (0.11, 0.07, 0.06, 1)
    mix = nt.nodes.new("ShaderNodeMixShader")
    nt.links.new(geo.outputs["Backfacing"], mix.inputs[0])
    nt.links.new(em.outputs[0], mix.inputs[1]); nt.links.new(tr.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], out.inputs["Surface"])
    return mat


toon, light_node = toon_material()
me.materials.clear(); me.materials.append(toon)
me.materials.append(outline_material())
sol = mesh_obj.modifiers.new("Outline", "SOLIDIFY")
sol.thickness = 0.0032
sol.offset = 1.0
sol.use_flip_normals = True
sol.use_rim = False
sol.material_offset = 1
sol.use_quality_normals = True

# ---------------------------------------------------------------- turntable + camera
turn = bpy.data.objects.new("Turntable", None)
scene.collection.objects.link(turn)
rig.parent = turn
rig.location = (0.028, -0.035, 0.0)    # ground centre between the feet -> origin

cam_data = bpy.data.cameras.new("SpriteCam")
cam_data.type = "ORTHO"
cam = bpy.data.objects.new("SpriteCam", cam_data)
scene.collection.objects.link(cam)
scene.camera = cam
EL = math.radians(float(os.environ.get("AETHER_EL", "35")))
dist = 5.0
cam.location = (0.0, -dist * math.cos(EL), dist * math.sin(EL))
cam.rotation_euler = (math.pi / 2 - EL, 0.0, 0.0)
pix_per_unit = 220.0 / TARGET_H * (args.res / FRAME)
cam_data.ortho_scale = args.res / pix_per_unit
# put the origin at the anchor pixel
cam_data.shift_x = 0.0
cam_data.shift_y = (ANCHOR[1] - FRAME / 2) / FRAME

scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.cycles.samples = args.samples
scene.cycles.use_denoising = False
scene.cycles.max_bounces = 0
scene.cycles.transparent_max_bounces = 8
scene.render.film_transparent = True
scene.render.resolution_x = args.res
scene.render.resolution_y = args.res
scene.render.resolution_percentage = 100
scene.render.filter_size = 1.2
scene.view_settings.view_transform = "Standard"
scene.view_settings.look = "None"
scene.render.image_settings.file_format = "PNG"
scene.render.image_settings.color_mode = "RGBA"

DIRS = {"s": 0, "se": 45, "e": 90, "ne": 135, "n": 180}


def project(world):
    v = world_to_camera_view(scene, cam, world)
    return (v.x * FRAME, (1.0 - v.y) * FRAME, v.z)


from PIL import Image
frames_subset = [int(f) for f in args.frames.split(",")] if args.frames else None
summary = {}
for anim in args.anims.split(","):
    fn, nframes, fps = ANIM[anim]
    for d in args.dirs.split(","):
        turn.rotation_euler = (0, 0, math.radians(DIRS[d]))
        # light stays fixed relative to the camera: from the upper front-left of the screen
        light_node.inputs[0].default_value = -0.45
        light_node.inputs[1].default_value = -0.65
        light_node.inputs[2].default_value = 0.95
        strip = Image.new("RGBA", (FRAME * nframes, FRAME), (0, 0, 0, 0))
        meta = {"anim": anim, "dir": d, "fps": fps, "loop": True, "frame_size": [FRAME, FRAME],
                "anchor": list(ANCHOR), "source": "aether_v4_rigged.blend (3D toon render)", "frames": []}
        for k in range(nframes):
            if frames_subset is not None and k not in frames_subset:
                meta["frames"].append({}); continue
            P, lift, air = fn(k / nframes) if not args.rest else ({}, 0.0, False)
            apply_pose(P, lift)
            if os.environ.get("AETHER_DIAG"):
                out = []
                for sd in ("L", "R"):
                    fb = rig.pose.bones["foot." + sd]
                    an = rig.matrix_world @ fb.head
                    to = rig.matrix_world @ fb.tail
                    out.append(f"{sd} ank({an.y:+.3f},{an.z:.3f}) toe({to.y:+.3f},{to.z:.3f})")
                print("DIAG", anim, d, k, " | ".join(out), flush=True)
                continue
            path = os.path.join(args.out, f"_tmp_{anim}_{d}_{k}.png")
            scene.render.filepath = path
            bpy.ops.render.render(write_still=True)
            im = Image.open(path).convert("RGBA").resize((FRAME, FRAME), Image.LANCZOS)
            strip.paste(im, (k * FRAME, 0))
            os.remove(path)
            hb = rig.pose.bones["hand.R"]
            hw = rig.matrix_world @ (hb.head.lerp(hb.tail, 0.55))
            hx, hy, hdepth = project(hw)
            cb = rig.pose.bones["chest"]
            cx, cy, cdepth = project(rig.matrix_world @ cb.head)
            meta["frames"].append({"hand": [round(hx, 2), round(hy, 2)],
                                   "weapon_behind": bool(hdepth > cdepth + 0.01),
                                   "impact": False})
        strip.save(os.path.join(args.out, f"aether_{anim}_{d}.png"))
        with open(os.path.join(args.out, f"aether_{anim}_{d}.json"), "w") as f:
            json.dump(meta, f, indent=2)
        print("wrote", anim, d, flush=True)

apply_pose({}, 0.0)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(args.out, "aether_v4_rigged.blend"))
print("done")
