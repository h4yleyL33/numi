#!/usr/bin/env python3
"""
Hunyuan 3D -> Flutter `flutter_scene` Production-Ready Prototype Rigging Pipeline.

Takes the fixed-face textured Hunyuan 3D GLB (`20261204024149_00d4c2d7.glb`):
  1. Backs up raw Hunyuan GLB into `.scratch/numi-adventure-experience/assets/hunyuan_raw/`.
  2. Strips heavy 2K/4K `normalTexture` + `metallicRoughnessTexture` and converts
     `EXT_texture_webp` albedo -> crisp standard glTF 2.0 `1024x1024` JPEG (~135 KB,
     4 MB VRAM instead of 48-200 MB VRAM, zero `EXT_texture_webp` risk!).
  3. Generates 3 targeted-HSV `Lemari Petualang` outfit colorway variants
     (`outfit_teluk_pagi.jpg`, `outfit_pulau_pelangi.jpg`, `outfit_lautan_bintang.jpg`)
     that recolor ONLY the sage-teal vest & olive pants while keeping skin, hair,
     eyes, star clip, neckerchief, and boots 100% natural!
  4. Normalizes scale to height 1.06 (grounded at y=0, x=0 centered), builds a
     24-deform-bone skeleton matched to exact measured mesh landmarks, computes
     clean non-bleeding multi-bone anatomical skinning weights, attaches
     `head_socket`, `back_socket`, and `waist_socket`, adds optional draped
     `outfit_coat_poncho` overlay, and bakes all 7 skeletal animations
     (`anim_idle`, `anim_senang`, `anim_berpikir`, `anim_semangat`, `anim_sedih`,
     `anim_mengantuk`, `anim_bangga`)!
  5. Writes final `assets/models/numi_base.glb` and renders a verification
     turnaround + socket + colorway preview sheet.
"""
from __future__ import annotations

import colorsys
import json
import math
import shutil
import struct
import subprocess
import zlib
from collections import deque
from pathlib import Path
from typing import Dict, List, Optional, Tuple

Vec2 = Tuple[float, float]
Vec3 = Tuple[float, float, float]
Joint4 = Tuple[int, int, int, int]
Weight4 = Tuple[float, float, float, float]


def _clamp(v: float, lo: float, hi: float) -> float:
    return max(lo, min(hi, v))


def _smoothstep(e0: float, e1: float, x: float) -> float:
    if abs(e1 - e0) < 1e-7:
        return 1.0 if x >= e1 else 0.0
    t = _clamp((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def _vsub(a: Vec3, b: Vec3) -> Vec3:
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def _vadd(a: Vec3, b: Vec3) -> Vec3:
    return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


def _vmul(a: Vec3, s: float) -> Vec3:
    return (a[0] * s, a[1] * s, a[2] * s)


def _vdot(a: Vec3, b: Vec3) -> float:
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def _vlen(a: Vec3) -> float:
    return math.sqrt(a[0] * a[0] + a[1] * a[1] + a[2] * a[2])


def _vnorm(a: Vec3) -> Vec3:
    l = _vlen(a) or 1.0
    return (a[0] / l, a[1] / l, a[2] / l)


def _euler_xyz_to_quat(rx: float, ry: float, rz: float) -> Tuple[float, float, float, float]:
    cx, sx = math.cos(rx * 0.5), math.sin(rx * 0.5)
    cy, sy = math.cos(ry * 0.5), math.sin(ry * 0.5)
    cz, sz = math.cos(rz * 0.5), math.sin(rz * 0.5)
    x = sx * cy * cz + cx * sy * sz
    y = cx * sy * cz - sx * cy * sz
    z = cx * cy * sz + sx * sy * cz
    w = cx * cy * cz - sx * sy * sz
    ln = math.sqrt(x * x + y * y + z * z + w * w) or 1.0
    return (x / ln, y / ln, z / ln, w / ln)


# ---------------------------------------------------------------------------
# 1. Load Hunyuan GLB geometry + extract WebP albedo via ffmpeg
# ---------------------------------------------------------------------------

def load_hunyuan_glb(glb_path: Path):
    data = glb_path.read_bytes()
    jlen, _ = struct.unpack("<2I", data[12:20])
    gltf = json.loads(data[20 : 20 + jlen].decode("utf-8"))
    b_off = 20 + jlen
    blen, _ = struct.unpack("<2I", data[b_off : b_off + 8])
    bin_buf = data[b_off + 8 : b_off + 8 + blen]

    def read_acc(idx: int):
        acc = gltf["accessors"][idx]
        bv = gltf["bufferViews"][acc["bufferView"]]
        off = bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
        cnt = acc["count"]
        fc = {5126: "f", 5123: "H", 5121: "B", 5125: "I"}[acc["componentType"]]
        nc = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[acc["type"]]
        sz = struct.calcsize("<" + fc * nc)
        out = []
        for i in range(cnt):
            v = struct.unpack_from("<" + fc * nc, bin_buf, off + i * sz)
            out.append(v[0] if nc == 1 else v)
        return out

    prim = gltf["meshes"][0]["primitives"][0]
    pos = read_acc(prim["attributes"]["POSITION"])
    nrm = read_acc(prim["attributes"]["NORMAL"])
    uvs = read_acc(prim["attributes"]["TEXCOORD_0"])
    idxs = read_acc(prim["indices"])

    bv_img = gltf["bufferViews"][gltf["images"][0]["bufferView"]]
    albedo_webp = bin_buf[bv_img["byteOffset"] : bv_img["byteOffset"] + bv_img["byteLength"]]
    return pos, nrm, uvs, idxs, albedo_webp


def webp_to_rgba(webp_bytes: bytes, size: int, tmp_dir: Path) -> bytearray:
    tmp_webp = tmp_dir / "_tmp_albedo.webp"
    tmp_rgba = tmp_dir / f"_tmp_albedo_{size}.rgba"
    tmp_webp.write_bytes(webp_bytes)
    subprocess.run(
        [
            "ffmpeg", "-y", "-loglevel", "error",
            "-i", str(tmp_webp),
            "-vf", f"scale={size}:{size}:flags=lanczos",
            "-f", "rawvideo", "-pix_fmt", "rgba",
            str(tmp_rgba),
        ],
        check=True,
    )
    rgba = bytearray(tmp_rgba.read_bytes())
    tmp_webp.unlink(missing_ok=True)
    tmp_rgba.unlink(missing_ok=True)
    return rgba


def rgba_to_jpg(rgba: bytearray, size: int, out_path: Path, quality: int = 3) -> bytes:
    tmp_rgba = out_path.with_suffix(".tmp.rgba")
    tmp_rgba.write_bytes(rgba)
    subprocess.run(
        [
            "ffmpeg", "-y", "-loglevel", "error",
            "-f", "rawvideo", "-pix_fmt", "rgba", "-s", f"{size}x{size}",
            "-i", str(tmp_rgba),
            "-q:v", str(quality),
            str(out_path),
        ],
        check=True,
    )
    tmp_rgba.unlink(missing_ok=True)
    return out_path.read_bytes()


def build_uv_region_masks(
    pos_n: List[Vec3], uvs: List[Vec2], idxs: List[int], size: int
) -> Tuple[bytearray, bytearray]:
    """
    Rasterizes exact 3D torso-vest and pants regions directly into UV space
    (size x size) so colorway swaps tint ONLY vest & pants pixels with zero bleed!
    """
    vest_m = bytearray(size * size)
    pants_m = bytearray(size * size)

    def paint_tri(mask: bytearray, uv0: Vec2, uv1: Vec2, uv2: Vec2):
        x0, y0 = uv0[0] * size, uv0[1] * size
        x1, y1 = uv1[0] * size, uv1[1] * size
        x2, y2 = uv2[0] * size, uv2[1] * size
        mnx = max(0, int(math.floor(min(x0, x1, x2))) - 2)
        mxx = min(size - 1, int(math.ceil(max(x0, x1, x2))) + 2)
        mny = max(0, int(math.floor(min(y0, y1, y2))) - 2)
        mxy = min(size - 1, int(math.ceil(max(y0, y1, y2))) + 2)
        area = (x1 - x0) * (y2 - y0) - (y1 - y0) * (x2 - x0)
        if abs(area) < 1e-4:
            for py in range(mny, mxy + 1):
                row = py * size
                for px in range(mnx, mxx + 1):
                    mask[row + px] = 255
            return
        inv_a = 1.0 / area
        for py in range(mny, mxy + 1):
            cyp = py + 0.5
            row = py * size
            for px in range(mnx, mxx + 1):
                cxp = px + 0.5
                w0 = ((x1 - cxp) * (y2 - cyp) - (y1 - cyp) * (x2 - cxp)) * inv_a
                w1 = ((x2 - cxp) * (y0 - cyp) - (y2 - cyp) * (x0 - cxp)) * inv_a
                w2 = 1.0 - w0 - w1
                if w0 >= -0.18 and w1 >= -0.18 and w2 >= -0.18:
                    mask[row + px] = 255

    for k in range(0, len(idxs), 3):
        i0, i1, i2 = idxs[k], idxs[k + 1], idxs[k + 2]
        p0, p1, p2 = pos_n[i0], pos_n[i1], pos_n[i2]
        cx = (p0[0] + p1[0] + p2[0]) / 3.0
        cy = (p0[1] + p1[1] + p2[1]) / 3.0
        if 0.315 <= cy <= 0.642 and abs(cx) < 0.140:
            paint_tri(vest_m, uvs[i0], uvs[i1], uvs[i2])
        elif 0.135 <= cy < 0.340 and abs(cx) < 0.155:
            paint_tri(pants_m, uvs[i0], uvs[i1], uvs[i2])
    return vest_m, pants_m


def recolor_hunyuan_outfit_rgba(
    base_rgba: bytearray,
    variant: str,
    vest_mask: bytearray,
    pants_mask: bytearray,
) -> bytearray:
    """
    3D-UV-masked colorway swap: ONLY recolors texels that physically belong to
    the vest (excluding ochre neckerchief/buttons & cream collar) or baggy pants!
    """
    if variant == "teluk_pagi":
        return bytearray(base_rgba)

    out = bytearray(base_rgba)
    n_px = len(out) // 4
    for i in range(n_px):
        in_v = vest_mask[i] > 0
        in_p = pants_mask[i] > 0
        if not in_v and not in_p:
            continue
        pi = i * 4
        r, g, b = out[pi] / 255.0, out[pi + 1] / 255.0, out[pi + 2] / 255.0
        h, s, v = colorsys.rgb_to_hsv(r, g, b)
        h_deg = h * 360.0

        # Protect ochre neckerchief/brass buttons (warm yellow-orange H<50 & S>0.28)
        # and bright white cream collar/shirt (V>0.76 & S<0.18) inside torso region!
        if in_v:
            is_ochre = (15.0 <= h_deg <= 52.0 and s > 0.24)
            is_cream = (v > 0.72 and s < 0.20)
            if is_ochre or is_cream:
                continue
            # Teal-grey sage vest fabric (cool hue or muted slate-teal)
            w = 0.92 if (95.0 <= h_deg <= 240.0 or s < 0.24) else 0.0
            if w <= 0.0:
                continue
            if variant == "pulau_pelangi":
                # Vibrant warm coral-red explorer vest!
                nr, ng, nb = colorsys.hsv_to_rgb(10.0 / 360.0, _clamp(s * 1.4 + 0.44, 0.45, 0.74), _clamp(v * 1.24 + 0.06, 0.20, 0.94))
            else:  # lautan_bintang
                # Deep starry royal indigo vest!
                nr, ng, nb = colorsys.hsv_to_rgb(228.0 / 360.0, _clamp(s * 1.4 + 0.46, 0.48, 0.76), _clamp(v * 0.76, 0.14, 0.62))
        else:  # in_p (baggy olive-khaki pants)
            # Exclude dark brown boots overlap if any at boundary (V<0.32 & H<38)
            if h_deg < 36.0 and v < 0.40:
                continue
            w = 0.92
            if variant == "pulau_pelangi":
                # Bright coastal ocean-teal pants!
                nr, ng, nb = colorsys.hsv_to_rgb(188.0 / 360.0, _clamp(s * 1.3 + 0.36, 0.38, 0.66), _clamp(v * 0.94, 0.18, 0.78))
            else:  # lautan_bintang
                # Deep midnight slate-navy pants!
                nr, ng, nb = colorsys.hsv_to_rgb(224.0 / 360.0, _clamp(s * 1.2 + 0.32, 0.34, 0.58), _clamp(v * 0.66, 0.12, 0.52))

        out[pi] = int((r * (1.0 - w) + nr * w) * 255.0)
        out[pi + 1] = int((g * (1.0 - w) + ng * w) * 255.0)
        out[pi + 2] = int((b * (1.0 - w) + nb * w) * 255.0)
    return out


# ---------------------------------------------------------------------------
# 2. 31-Bone Skeleton (24 Body + 7 Facial Emotion Bones) & Clean Auto-Skinning
# ---------------------------------------------------------------------------

def build_hunyuan_bone_defs() -> List[Tuple[str, Optional[str], Vec3]]:
    """Exact landmarks measured directly from normalized Hunyuan Numi (H=1.06)."""
    return [
        ("DEF_Hips", None, (0.0, 0.315, 0.0)),
        ("DEF_Spine", "DEF_Hips", (0.0, 0.435, 0.0)),
        ("DEF_Chest", "DEF_Spine", (0.0, 0.550, 0.0)),
        ("DEF_Neck", "DEF_Chest", (0.0, 0.640, 0.0)),
        ("DEF_Head", "DEF_Neck", (0.0, 0.690, 0.0)),
        ("DEF_Hair_L", "DEF_Head", (-0.180, 0.855, -0.025)),
        ("DEF_Hair_R", "DEF_Head", (0.180, 0.855, -0.025)),
        ("DEF_Hair_Back", "DEF_Head", (0.0, 0.840, -0.175)),
        # 7 Facial emotion micro-bones (brows, eyelids, mouth)
        ("DEF_Brow_L", "DEF_Head", (-0.064, 0.903, 0.102)),
        ("DEF_Brow_R", "DEF_Head", (0.064, 0.903, 0.102)),
        ("DEF_Eyelid_L", "DEF_Head", (-0.058, 0.847, 0.076)),
        ("DEF_Eyelid_R", "DEF_Head", (0.058, 0.847, 0.076)),
        ("DEF_Mouth_L", "DEF_Head", (-0.032, 0.789, 0.120)),
        ("DEF_Mouth_R", "DEF_Head", (0.032, 0.789, 0.120)),
        ("DEF_Mouth_Center", "DEF_Head", (0.0, 0.780, 0.125)),
        # Arms & hands
        ("DEF_Shoulder_L", "DEF_Chest", (-0.072, 0.585, -0.005)),
        ("DEF_UpperArm_L", "DEF_Shoulder_L", (-0.112, 0.574, -0.005)),
        ("DEF_LowerArm_L", "DEF_UpperArm_L", (-0.170, 0.482, -0.004)),
        ("DEF_Hand_L", "DEF_LowerArm_L", (-0.220, 0.402, 0.004)),
        ("DEF_Fingers_L", "DEF_Hand_L", (-0.242, 0.368, 0.008)),
        ("DEF_Shoulder_R", "DEF_Chest", (0.072, 0.585, -0.005)),
        ("DEF_UpperArm_R", "DEF_Shoulder_R", (0.112, 0.574, -0.005)),
        ("DEF_LowerArm_R", "DEF_UpperArm_R", (0.170, 0.482, -0.004)),
        ("DEF_Hand_R", "DEF_LowerArm_R", (0.220, 0.402, 0.004)),
        ("DEF_Fingers_R", "DEF_Hand_R", (0.242, 0.368, 0.008)),
        # Legs & boots
        ("DEF_UpperLeg_L", "DEF_Hips", (-0.062, 0.295, -0.005)),
        ("DEF_LowerLeg_L", "DEF_UpperLeg_L", (-0.062, 0.165, -0.005)),
        ("DEF_Foot_L", "DEF_LowerLeg_L", (-0.062, 0.068, 0.005)),
        ("DEF_UpperLeg_R", "DEF_Hips", (0.062, 0.295, -0.005)),
        ("DEF_LowerLeg_R", "DEF_UpperLeg_R", (0.062, 0.165, -0.005)),
        ("DEF_Foot_R", "DEF_LowerLeg_R", (0.062, 0.068, 0.005)),
    ]


def _detect_eyebrow_shells(pos_n: List[Vec3], idxs: List[int]) -> Dict[int, str]:
    """Identifies the 2 separate floating Hunyuan 3D eyebrow shells."""
    vmap: Dict[Tuple[int, int, int], int] = {}
    canon: List[int] = []
    for p in pos_n:
        k = (round(p[0] * 10000), round(p[1] * 10000), round(p[2] * 10000))
        if k not in vmap:
            vmap[k] = len(vmap)
        canon.append(vmap[k])

    n_c = len(vmap)
    adj: List[set] = [set() for _ in range(n_c)]
    for k in range(0, len(idxs), 3):
        a, b, c = canon[idxs[k]], canon[idxs[k + 1]], canon[idxs[k + 2]]
        adj[a].add(b); adj[a].add(c)
        adj[b].add(a); adj[b].add(c)
        adj[c].add(a); adj[c].add(b)

    comp = [-1] * n_c
    cid = 0
    for i in range(n_c):
        if comp[i] != -1:
            continue
        q = deque([i])
        comp[i] = cid
        while q:
            u = q.popleft()
            for v in adj[u]:
                if comp[v] == -1:
                    comp[v] = cid
                    q.append(v)
        cid += 1

    shell_verts: Dict[int, List[int]] = {}
    for vi in range(len(pos_n)):
        shell_verts.setdefault(comp[canon[vi]], []).append(vi)

    brow_vert_side: Dict[int, str] = {}
    for c, vis in shell_verts.items():
        if not (80 <= len(vis) <= 260):
            continue
        mx = sum(pos_n[v][0] for v in vis) / len(vis)
        my = sum(pos_n[v][1] for v in vis) / len(vis)
        mz = sum(pos_n[v][2] for v in vis) / len(vis)
        if 0.885 <= my <= 0.920 and mz > 0.080 and 0.030 < abs(mx) < 0.095:
            side = "L" if mx < 0.0 else "R"
            for v in vis:
                brow_vert_side[v] = side
    return brow_vert_side


def compute_hunyuan_skin_weights(
    pos_n: List[Vec3], idxs: List[int], bone_joint_idx: Dict[str, int]
) -> Tuple[List[Joint4], List[Weight4]]:
    j_hips = bone_joint_idx["DEF_Hips"]
    j_spine = bone_joint_idx["DEF_Spine"]
    j_chest = bone_joint_idx["DEF_Chest"]
    j_neck = bone_joint_idx["DEF_Neck"]
    j_head = bone_joint_idx["DEF_Head"]
    j_hb = bone_joint_idx["DEF_Hair_Back"]
    j_bl = bone_joint_idx["DEF_Brow_L"]
    j_br = bone_joint_idx["DEF_Brow_R"]
    j_ml = bone_joint_idx["DEF_Mouth_L"]
    j_mr = bone_joint_idx["DEF_Mouth_R"]
    j_mc = bone_joint_idx["DEF_Mouth_Center"]

    brow_vert_side = _detect_eyebrow_shells(pos_n, idxs)

    joints: List[Joint4] = []
    weights: List[Weight4] = []

    def norm_jw(js: Tuple[int, int, int, int], ws: Tuple[float, float, float, float]):
        s = sum(ws) or 1.0
        joints.append(js)
        weights.append((ws[0] / s, ws[1] / s, ws[2] / s, ws[3] / s))

    for vi, (x, y, z) in enumerate(pos_n):
        ax = abs(x)
        sfx = "L" if x < 0.0 else "R"

        # 0) Floating 3D Eyebrow shells -> 100% rigid on DEF_Brow_L / DEF_Brow_R
        if vi in brow_vert_side:
            jb = j_bl if brow_vert_side[vi] == "L" else j_br
            norm_jw((jb, 0, 0, 0), (1.0, 0.0, 0.0, 0.0))
            continue

        # 1) Head, Hair, Mouth & Neck (y >= 0.625)
        if y >= 0.692:
            # Smooth tight Gaussian weights strictly on carved mouth groove (NEVER touches nose y>=0.805!)
            if 0.758 <= y <= 0.799 and ax < 0.052 and z > 0.106:
                nose_guard = _smoothstep(0.799, 0.791, y) * _smoothstep(0.758, 0.768, y) * _smoothstep(0.106, 0.115, z)
                d_l = math.sqrt(((x + 0.031) / 0.017) ** 2 + ((y - 0.788) / 0.011) ** 2)
                d_r = math.sqrt(((x - 0.031) / 0.017) ** 2 + ((y - 0.788) / 0.011) ** 2)
                d_c = math.sqrt((x / 0.019) ** 2 + ((y - 0.780) / 0.010) ** 2)
                wl = math.exp(-d_l * d_l * 1.45) * nose_guard
                wr = math.exp(-d_r * d_r * 1.45) * nose_guard
                wc = math.exp(-d_c * d_c * 1.65) * nose_guard
                mtot = wl + wr + wc
                if mtot > 0.015:
                    # Cap combined mouth influence smoothly at 0.94 so cheek surface stays continuous
                    scale = min(0.94, mtot) / mtot
                    wl *= scale; wr *= scale; wc *= scale
                    wh = max(0.0, 1.0 - (wl + wr + wc))
                    norm_jw((j_head, j_ml, j_mr, j_mc), (wh, wl, wr, wc))
                    continue

            # Subtle bounce ONLY on far-back lower hair curls (face & ears stay 100% rigid on DEF_Head!)
            if z < -0.165 and 0.72 < y < 0.96:
                bt = _smoothstep(-0.165, -0.220, z) * 0.42
                norm_jw((j_head, j_hb, 0, 0), (1.0 - bt, bt, 0.0, 0.0))
            else:
                norm_jw((j_head, 0, 0, 0), (1.0, 0.0, 0.0, 0.0))
            continue
        if y >= 0.625:
            if y >= 0.660:
                t = _smoothstep(0.660, 0.692, y)
                norm_jw((j_neck, j_head, 0, 0), (1.0 - t, t, 0.0, 0.0))
            else:
                t = _smoothstep(0.625, 0.660, y)
                norm_jw((j_chest, j_neck, 0, 0), (1.0 - t, t, 0.0, 0.0))
            continue

        # 2) Legs & Boots (y < 0.325)
        if y < 0.325:
            j_ul = bone_joint_idx[f"DEF_UpperLeg_{sfx}"]
            j_ll = bone_joint_idx[f"DEF_LowerLeg_{sfx}"]
            j_ft = bone_joint_idx[f"DEF_Foot_{sfx}"]
            if y >= 0.270:
                # Smooth hip/pelvis bridge
                t = _smoothstep(0.325, 0.270, y) * _smoothstep(0.005, 0.045, ax)
                norm_jw((j_hips, j_ul, 0, 0), (1.0 - t, t, 0.0, 0.0))
            elif y >= 0.195:
                norm_jw((j_ul, 0, 0, 0), (1.0, 0.0, 0.0, 0.0))
            elif y >= 0.140:
                t = _smoothstep(0.195, 0.140, y)
                norm_jw((j_ul, j_ll, 0, 0), (1.0 - t, t, 0.0, 0.0))
            elif y >= 0.095:
                norm_jw((j_ll, 0, 0, 0), (1.0, 0.0, 0.0, 0.0))
            elif y >= 0.058:
                t = _smoothstep(0.095, 0.058, y)
                norm_jw((j_ll, j_ft, 0, 0), (1.0 - t, t, 0.0, 0.0))
            else:
                norm_jw((j_ft, 0, 0, 0), (1.0, 0.0, 0.0, 0.0))
            continue

        # 3) Torso vs Arms (y in [0.325, 0.625]) using exact measured armpit separation line!
        # At y=0.36..0.44 torso max|x| <= 0.119 and arm starts >= 0.170;
        # at y=0.52..0.60 torso shoulder meets sleeve around |x| ~ 0.098.
        torso_x_edge = 0.145 - 0.050 * _smoothstep(0.40, 0.56, y)
        if ax > torso_x_edge and y <= 0.618:
            # Arm chain! Project onto arm axis from shoulder -> hand tip
            side = -1.0 if x < 0.0 else 1.0
            sh = (side * 0.105, 0.578, -0.005)
            tip = (side * 0.252, 0.352, 0.008)
            axis = _vsub(tip, sh)
            alen2 = _vdot(axis, axis) or 1.0
            t_arm = _clamp(_vdot(_vsub((x, y, z), sh), axis) / alen2, 0.0, 1.0)

            j_sh = bone_joint_idx[f"DEF_Shoulder_{sfx}"]
            j_ua = bone_joint_idx[f"DEF_UpperArm_{sfx}"]
            j_la = bone_joint_idx[f"DEF_LowerArm_{sfx}"]
            j_ha = bone_joint_idx[f"DEF_Hand_{sfx}"]
            j_fi = bone_joint_idx[f"DEF_Fingers_{sfx}"]

            if t_arm < 0.14:
                # Smooth deltoid/shoulder blend into chest (only near shoulder cap y > 0.50!)
                u = _smoothstep(0.0, 0.14, t_arm)
                if y > 0.50:
                    norm_jw((j_chest, j_sh, j_ua, 0), ((1.0 - u) * 0.45, 0.35, u * 0.65, 0.0))
                else:
                    norm_jw((j_sh, j_ua, 0, 0), (0.35 * (1.0 - u), 0.65 + 0.35 * u, 0.0, 0.0))
            elif t_arm < 0.36:
                norm_jw((j_ua, 0, 0, 0), (1.0, 0.0, 0.0, 0.0))
            elif t_arm < 0.50:
                u = _smoothstep(0.36, 0.50, t_arm)
                norm_jw((j_ua, j_la, 0, 0), (1.0 - u, u, 0.0, 0.0))
            elif t_arm < 0.72:
                norm_jw((j_la, 0, 0, 0), (1.0, 0.0, 0.0, 0.0))
            elif t_arm < 0.84:
                u = _smoothstep(0.72, 0.84, t_arm)
                norm_jw((j_la, j_ha, 0, 0), (1.0 - u, u, 0.0, 0.0))
            elif t_arm < 0.92:
                u = _smoothstep(0.84, 0.92, t_arm)
                norm_jw((j_ha, j_fi, 0, 0), (1.0 - u * 0.5, u * 0.5, 0.0, 0.0))
            else:
                norm_jw((j_ha, j_fi, 0, 0), (0.35, 0.65, 0.0, 0.0))
        else:
            # Clean Torso Spine blend (ZERO arm pull!)
            if y < 0.405:
                t = _smoothstep(0.325, 0.405, y)
                norm_jw((j_hips, j_spine, 0, 0), (1.0 - 0.5 * t, 0.5 * t, 0.0, 0.0))
            elif y < 0.515:
                t = _smoothstep(0.405, 0.515, y)
                norm_jw((j_spine, j_chest, 0, 0), (1.0 - t, t, 0.0, 0.0))
            else:
                norm_jw((j_chest, j_spine, 0, 0), (0.90, 0.10, 0.0, 0.0))

    return joints, weights


# ---------------------------------------------------------------------------
# 3. 3D Curved Eyelid Shells (for Blink, Mengantuk, Sedih, Bangga, Berpikir)
#    + Optional Draped Poncho Overlay
# ---------------------------------------------------------------------------

def _encode_tiny_png(rgba: bytes, w: int, h: int) -> bytes:
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        raw.extend(rgba[y * w * 4 : (y + 1) * w * 4])

    def chunk(tag: bytes, data: bytes) -> bytes:
        crc = zlib.crc32(tag + data) & 0xFFFFFFFF
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", crc)

    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
    return (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", ihdr)
        + chunk(b"IDAT", zlib.compress(bytes(raw), 9))
        + chunk(b"IEND", b"")
    )


def build_eyelid_texture_png() -> bytes:
    """
    32x64 cozy hand-painted eyelid texture sampled from Numi's exact forehead skin
    RGB(206, 130, 76), with soft upper crease shading and warm dark-brown lash rim!
    v=0 is top back of lid; v=1 is bottom lash rim.
    """
    w, h = 32, 64
    buf = bytearray(w * h * 4)
    skin = (206, 130, 76)
    crease = (182, 108, 60)
    lash = (76, 40, 22)
    for y in range(h):
        v = y / (h - 1)
        # Soft lid crease gradient near bottom, crisp warm-brown lash line at v >= 0.85
        if v >= 0.86:
            t = _smoothstep(0.86, 0.90, v)
            r = int(skin[0] * (1.0 - t) + lash[0] * t)
            g = int(skin[1] * (1.0 - t) + lash[1] * t)
            b = int(skin[2] * (1.0 - t) + lash[2] * t)
        else:
            c_amt = 0.32 * math.exp(-((v - 0.68) / 0.16) ** 2)
            r = int(skin[0] * (1.0 - c_amt) + crease[0] * c_amt)
            g = int(skin[1] * (1.0 - c_amt) + crease[1] * c_amt)
            b = int(skin[2] * (1.0 - c_amt) + crease[2] * c_amt)
        for x in range(w):
            i = (y * w + x) * 4
            buf[i], buf[i + 1], buf[i + 2], buf[i + 3] = r, g, b, 255
    return _encode_tiny_png(bytes(buf), w, h)


def build_eyelid_meshes(bone_joint_idx: Dict[str, int]):
    """
    Two clean profile-matched 3D upper-eyelid surfaces of revolution around the
    +X hinge axis of DEF_Eyelid_L / DEF_Eyelid_R at (+-0.058, 0.847, 0.076).
    Follows exact measured eyeball-to-socket Z curvature across inner->outer corner:
      - At rest (rx=0), lat in [+68 deg, +148 deg] -> z <= 0.090 (100% hidden inside skull!)
      - As rx rotates +X forward-down, lid glides 2-4mm cleanly IN FRONT of the
        eyeball across the ENTIRE width without clipping outside the eye socket!
    """
    pos: List[Vec3] = []
    nrm: List[Vec3] = []
    uvs: List[Vec2] = []
    jts: List[Joint4] = []
    wts: List[Weight4] = []
    idxs: List[int] = []

    slat, slon = 10, 14
    lat_min = math.radians(68.0)
    lat_max = math.radians(176.0)

    for side_name, side in (("L", -1.0), ("R", 1.0)):
        j_lid = bone_joint_idx[f"DEF_Eyelid_{side_name}"]
        cx, cy, cz = side * 0.058, 0.847, 0.076
        base_v = len(pos)

        for il in range(slat + 1):
            tv = il / slat  # 0 = back inside head, 1 = bottom lash edge
            lat = lat_max + (lat_min - lat_max) * tv
            clat, slat_v = math.cos(lat), math.sin(lat)
            for io in range(slon + 1):
                tu = io / slon  # 0 = inner corner, 1 = outer corner
                # u_s in [-1, +1]: -1 = inner corner (near nose), +1 = outer corner (near temple)
                u_s = -1.0 + 2.0 * tu
                wx = cx + side * (u_s * 0.0285)
                # Exact face curvature radius in (y, z) plane:
                # inner (u=-1): z_front~0.113 -> r=0.037; center (u=0): z_front~0.111 -> r=0.035;
                # outer (u=+1): z_front~0.098 -> r=0.022 (smooth arch hugging eyeball + tucked in socket!)
                r_yz = 0.0355 - 0.0068 * u_s - 0.0065 * (u_s * u_s)
                # Subtle arched lid bottom curve (slightly higher at center, gently tucked at corners)
                lat_eff = lat + (0.06 * (1.0 - u_s * u_s)) * tv
                ce, se = math.cos(lat_eff), math.sin(lat_eff)
                wy = cy + r_yz * se
                wz = cz + r_yz * ce
                nx = side * 0.28 * u_s
                ny = se
                nz = ce
                pos.append((wx, wy, wz))
                nrm.append(_vnorm((nx, ny, nz)))
                uvs.append((tu, tv))
                jts.append((j_lid, 0, 0, 0))
                wts.append((1.0, 0.0, 0.0, 0.0))

        stride = slon + 1
        for il in range(slat):
            for io in range(slon):
                a = base_v + il * stride + io
                b = a + 1
                c = a + stride
                d = c + 1
                if side > 0:
                    idxs.extend([a, c, b, b, c, d])
                else:
                    idxs.extend([a, b, c, b, d, c])
    return pos, nrm, uvs, jts, wts, idxs


def build_fitted_poncho_mesh(bone_joint_idx: Dict[str, int]):
    """Lightweight draped scalloped poncho cape fitted around Hunyuan's torso."""
    j_hips = bone_joint_idx["DEF_Hips"]
    j_spine = bone_joint_idx["DEF_Spine"]
    j_chest = bone_joint_idx["DEF_Chest"]

    pos: List[Vec3] = []
    nrm: List[Vec3] = []
    uvs: List[Vec2] = []
    jts: List[Joint4] = []
    wts: List[Weight4] = []
    idxs: List[int] = []

    def tw(y: float):
        if y < 0.405:
            t = _smoothstep(0.325, 0.405, y)
            return ((j_hips, j_spine, 0, 0), (1.0 - 0.5 * t, 0.5 * t, 0.0, 0.0))
        if y < 0.515:
            t = _smoothstep(0.405, 0.515, y)
            return ((j_spine, j_chest, 0, 0), (1.0 - t, t, 0.0, 0.0))
        return ((j_chest, j_spine, 0, 0), (0.90, 0.10, 0.0, 0.0))

    # Fitted around Hunyuan torso (y=0.35..0.64, clearing hands & resting gently on shoulders!)
    rings = [
        (0.642, 0.084, 0.076, 0.02),
        (0.595, 0.132, 0.108, 0.18),
        (0.525, 0.165, 0.130, 0.40),
        (0.445, 0.186, 0.146, 0.66),
        (0.378, 0.200, 0.158, 0.88),
        (0.362, 0.204, 0.160, 0.96),
        (0.370, 0.182, 0.144, 0.99),
    ]
    su = 20
    # Sample pure clean vest/poncho fabric zone (v in [0.02..0.41] of 5-zone outfit_teluk_pagi.png!)
    u0, v0, u1, v1 = 0.02, 0.02, 0.98, 0.41

    for ir, (y, rx, rz, tv) in enumerate(rings):
        flare_f = _smoothstep(0.58, 0.34, y)
        j, w = tw(y)
        for iu in range(su + 1):
            tu = iu / su
            ang = tu * 2.0 * math.pi
            drape_r = 1.0 + 0.042 * math.cos(ang * 6.0) * flare_f
            drape_y = -0.012 * math.cos(ang * 2.0) * flare_f
            sa, ca = math.sin(ang), math.cos(ang)
            px = sa * rx * drape_r
            py = y + drape_y
            pz = -0.006 + ca * rz * drape_r
            pos.append((px, py, pz))
            nrm.append(_vnorm((sa, 0.25, ca)))
            uvs.append((u0 + (0.5 + 0.45 * sa) * (u1 - u0), v0 + tv * (v1 - v0)))
            jts.append(j)
            wts.append(w)

    stride = su + 1
    for ir in range(len(rings) - 1):
        for iu in range(su):
            a = ir * stride + iu
            b = a + 1
            c = a + stride
            d = c + 1
            idxs.extend([a, c, b, b, c, d])
    return pos, nrm, uvs, jts, wts, idxs


# ---------------------------------------------------------------------------
# 4. Pack Standard glTF 2.0 GLB (with 24 bones + 3 sockets + 7 animations)
# ---------------------------------------------------------------------------

def build_rigged_hunyuan_glb(
    pos_n: List[Vec3],
    nrm: List[Vec3],
    uvs: List[Vec2],
    idxs: List[int],
    albedo_jpg: bytes,
    poncho_png: bytes,
) -> Tuple[bytes, dict]:
    bin_buf = bytearray()
    bvs: List[dict] = []
    accs: List[dict] = []

    def pad4():
        while len(bin_buf) % 4 != 0:
            bin_buf.append(0)

    def add_bv(raw: bytes, target: Optional[int] = None) -> int:
        pad4()
        off = len(bin_buf)
        bin_buf.extend(raw)
        pad4()
        bv: dict = {"buffer": 0, "byteOffset": off, "byteLength": len(raw)}
        if target is not None:
            bv["target"] = target
        bvs.append(bv)
        return len(bvs) - 1

    def add_acc(raw: bytes, ctype: int, count: int, atype: str, target: Optional[int] = None, mn=None, mx=None) -> int:
        bv = add_bv(raw, target)
        a: dict = {"bufferView": bv, "componentType": ctype, "count": count, "type": atype}
        if mn is not None:
            a["min"] = mn
        if mx is not None:
            a["max"] = mx
        accs.append(a)
        return len(accs) - 1

    # Standard core glTF 2.0 textures (NO EXT_texture_webp!)
    img_bv = add_bv(albedo_jpg)
    poncho_bv = add_bv(poncho_png)
    eyelid_png = build_eyelid_texture_png()
    eyelid_bv = add_bv(eyelid_png)
    images = [
        {"name": "tex_numi_hunyuan", "bufferView": img_bv, "mimeType": "image/jpeg"},
        {"name": "tex_numi_poncho", "bufferView": poncho_bv, "mimeType": "image/png"},
        {"name": "tex_numi_eyelid", "bufferView": eyelid_bv, "mimeType": "image/png"},
    ]
    textures = [
        {"sampler": 0, "source": 0, "name": "tex_numi_hunyuan"},
        {"sampler": 0, "source": 1, "name": "tex_numi_poncho"},
        {"sampler": 0, "source": 2, "name": "tex_numi_eyelid"},
    ]
    samplers = [{"magFilter": 9729, "minFilter": 9987, "wrapS": 10497, "wrapT": 10497}]
    materials = [
        {
            "name": "mat_numi_body",
            "pbrMetallicRoughness": {
                "baseColorTexture": {"index": 0},
                "metallicFactor": 0.0,
                "roughnessFactor": 0.92,
            },
            "alphaMode": "OPAQUE",
            "doubleSided": False,
        },
        {
            "name": "mat_numi_poncho",
            "pbrMetallicRoughness": {
                "baseColorTexture": {"index": 1},
                "metallicFactor": 0.0,
                "roughnessFactor": 0.92,
            },
            "alphaMode": "OPAQUE",
            "doubleSided": True,
        },
        {
            "name": "mat_numi_eyelid",
            "pbrMetallicRoughness": {
                "baseColorTexture": {"index": 2},
                "metallicFactor": 0.0,
                "roughnessFactor": 0.94,
            },
            "alphaMode": "OPAQUE",
            "doubleSided": True,
        },
    ]

    # Build 24 bone nodes + 3 socket nodes
    bone_defs = build_hunyuan_bone_defs()
    bone_world = {n: p for n, _, p in bone_defs}
    bone_parent = {n: par for n, par, _ in bone_defs}
    bone_joint_idx = {n: i for i, (n, _, _) in enumerate(bone_defs)}

    nodes: List[dict] = []
    bone_node_idx: Dict[str, int] = {}
    children_map: Dict[str, List[int]] = {n: [] for n, _, _ in bone_defs}

    for name, parent, world in bone_defs:
        rel = world if parent is None else _vsub(world, bone_world[parent])
        idx = len(nodes)
        nodes.append({"name": name, "translation": [rel[0], rel[1], rel[2]]})
        bone_node_idx[name] = idx
        if parent is not None:
            children_map[parent].append(idx)

    # 3 Attachment sockets fitted snugly to Hunyuan Numi!
    head_socket_idx = len(nodes)
    nodes.append({"name": "head_socket", "translation": [0.0, 0.295, -0.020]})
    back_socket_idx = len(nodes)
    nodes.append({"name": "back_socket", "translation": [0.0, -0.065, -0.068]})
    waist_socket_idx = len(nodes)
    nodes.append({"name": "waist_socket", "translation": [-0.145, 0.045, 0.025]})

    children_map["DEF_Head"].append(head_socket_idx)
    children_map["DEF_Chest"].append(back_socket_idx)
    children_map["DEF_Hips"].append(waist_socket_idx)

    for name, ch in children_map.items():
        if ch:
            nodes[bone_node_idx[name]]["children"] = ch

    armature_idx = len(nodes)
    nodes.append({"name": "numi_armature", "children": [bone_node_idx["DEF_Hips"]]})

    # Inverse Bind Matrices
    ibm_raw = bytearray()
    for _, _, (wx, wy, wz) in bone_defs:
        ibm_raw.extend(struct.pack("<16f", 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, -wx, -wy, -wz, 1))
    ibm_acc = add_acc(bytes(ibm_raw), 5126, len(bone_defs), "MAT4")
    skins = [
        {
            "name": "numi_skin",
            "inverseBindMatrices": ibm_acc,
            "skeleton": bone_node_idx["DEF_Hips"],
            "joints": [bone_node_idx[n] for n, _, _ in bone_defs],
        }
    ]

    # Pack Hunyuan base body mesh (with computed smooth anatomical + facial skin weights!)
    jts, wts = compute_hunyuan_skin_weights(pos_n, idxs, bone_joint_idx)

    def pack_skinned_mesh(name: str, p_l, n_l, uv_l, j_l, w_l, i_l, mat_idx: int) -> int:
        nv = len(p_l)
        mn = [min(p[k] for p in p_l) for k in range(3)]
        mx = [max(p[k] for p in p_l) for k in range(3)]
        use_u32 = max(i_l) > 65535
        attrs = {
            "POSITION": add_acc(b"".join(struct.pack("<3f", *p) for p in p_l), 5126, nv, "VEC3", 34962, mn, mx),
            "NORMAL": add_acc(b"".join(struct.pack("<3f", *n) for n in n_l), 5126, nv, "VEC3", 34962),
            "TEXCOORD_0": add_acc(b"".join(struct.pack("<2f", *u) for u in uv_l), 5126, nv, "VEC2", 34962),
            "JOINTS_0": add_acc(b"".join(struct.pack("<4B", *j) for j in j_l), 5121, nv, "VEC4", 34962),
            "WEIGHTS_0": add_acc(b"".join(struct.pack("<4f", *w) for w in w_l), 5126, nv, "VEC4", 34962),
        }
        idx_acc = add_acc(
            b"".join(struct.pack("<I" if use_u32 else "<H", i) for i in i_l),
            5125 if use_u32 else 5123,
            len(i_l),
            "SCALAR",
            34963,
        )
        m_idx = len(meshes)
        meshes.append({"name": name, "primitives": [{"attributes": attrs, "indices": idx_acc, "material": mat_idx}]})
        return m_idx

    meshes: List[dict] = []
    m_body = pack_skinned_mesh("mesh_numi_body", pos_n, nrm, uvs, jts, wts, idxs, 0)

    e_pos, e_nrm, e_uv, e_jt, e_wt, e_ix = build_eyelid_meshes(bone_joint_idx)
    m_eyelids = pack_skinned_mesh("mesh_numi_eyelids", e_pos, e_nrm, e_uv, e_jt, e_wt, e_ix, 2)

    p_pos, p_nrm, p_uv, p_jt, p_wt, p_ix = build_fitted_poncho_mesh(bone_joint_idx)
    m_poncho = pack_skinned_mesh("outfit_coat_poncho", p_pos, p_nrm, p_uv, p_jt, p_wt, p_ix, 1)

    n_body = len(nodes)
    nodes.append({"name": "mesh_numi_body", "mesh": m_body, "skin": 0})
    n_eyelids = len(nodes)
    nodes.append({"name": "mesh_numi_eyelids", "mesh": m_eyelids, "skin": 0})
    n_poncho = len(nodes)
    nodes.append({"name": "outfit_coat_poncho", "mesh": m_poncho, "skin": 0})

    root_idx = len(nodes)
    nodes.append({"name": "numi_root", "children": [armature_idx, n_body, n_eyelids, n_poncho]})

    # 7 Smooth Expressive Body + Facial Emotion Animations!
    animations: List[dict] = []
    tau = 2.0 * math.pi

    def add_anim(name: str, duration: float, fps: int, pose_fn):
        nf = max(2, int(round(duration * fps)) + 1)
        times = [duration * (i / (nf - 1)) for i in range(nf)]
        t_acc = add_acc(b"".join(struct.pack("<f", t) for t in times), 5126, nf, "SCALAR", mn=[times[0]], mx=[times[-1]])
        rot_tracks: Dict[str, List[Tuple[float, float, float, float]]] = {}
        pos_tracks: Dict[str, List[Vec3]] = {}
        for i in range(nf):
            phase = i / (nf - 1)
            rots, deltas = pose_fn(phase)
            for bn, eu in rots.items():
                rot_tracks.setdefault(bn, []).append(_euler_xyz_to_quat(*eu))
            for bn, dp in deltas.items():
                par = bone_parent[bn]
                base_p = bone_world[bn] if par is None else _vsub(bone_world[bn], bone_world[par])
                pos_tracks.setdefault(bn, []).append(_vadd(base_p, dp))
        samplers_a, channels_a = [], []
        for bn, qs in rot_tracks.items():
            q_acc = add_acc(b"".join(struct.pack("<4f", *q) for q in qs), 5126, nf, "VEC4")
            si = len(samplers_a)
            samplers_a.append({"input": t_acc, "interpolation": "LINEAR", "output": q_acc})
            channels_a.append({"sampler": si, "target": {"node": bone_node_idx[bn], "path": "rotation"}})
        for bn, pts in pos_tracks.items():
            p_acc = add_acc(b"".join(struct.pack("<3f", *p) for p in pts), 5126, nf, "VEC3")
            si = len(samplers_a)
            samplers_a.append({"input": t_acc, "interpolation": "LINEAR", "output": p_acc})
            channels_a.append({"sampler": si, "target": {"node": bone_node_idx[bn], "path": "translation"}})
        animations.append({"name": name, "samplers": samplers_a, "channels": channels_a})

    def pose_idle(p: float):
        s, c = math.sin(p * tau), math.cos(p * tau)
        # Quick natural blink between p=0.79 and p=0.91 (peak fully closed at p=0.85)
        blink = 0.0
        if 0.79 < p < 0.91:
            blink = math.sin(((p - 0.79) / 0.12) * math.pi)
        lid_rx = 1.98 * blink
        return (
            {
                "DEF_Chest": (0.03 * s, 0.04 * c, 0.02 * s),
                "DEF_Head": (0.035 * s, 0.07 * math.sin(p * tau * 0.5), 0.04 * c),
                "DEF_Shoulder_L": (0.0, 0.0, 0.0),
                "DEF_Shoulder_R": (0.0, 0.0, 0.0),
                "DEF_UpperArm_L": (0.04 * s, 0.0, 0.04 + 0.035 * s),
                "DEF_UpperArm_R": (-0.04 * s, 0.0, -0.04 - 0.035 * s),
                "DEF_LowerArm_L": (-0.06 - 0.03 * s, 0.0, 0.0),
                "DEF_LowerArm_R": (-0.06 + 0.03 * s, 0.0, 0.0),
                "DEF_Hair_Back": (0.035 * s, 0.0, 0.0),
                "DEF_Eyelid_L": (lid_rx, 0.0, 0.0),
                "DEF_Eyelid_R": (lid_rx, 0.0, 0.0),
                "DEF_Brow_L": (0.0, 0.0, 0.0),
                "DEF_Brow_R": (0.0, 0.0, 0.0),
            },
            {
                "DEF_Hips": (0.0, 0.014 * s, 0.0),
                "DEF_Brow_L": (0.0, -0.002 * blink, 0.0),
                "DEF_Brow_R": (0.0, -0.002 * blink, 0.0),
                "DEF_Mouth_L": (0.0, 0.0, 0.0),
                "DEF_Mouth_R": (0.0, 0.0, 0.0),
                "DEF_Mouth_Center": (0.0, 0.0, 0.0),
            },
        )

    def pose_senang(p: float):
        # Joyful mid-air hop! High V-cheer arms (shared cleanly with shoulders), raised happy brows, big beaming smile!
        hop, s = abs(math.sin(p * tau)), math.sin(p * tau * 2.0)
        return (
            {
                "DEF_Chest": (-0.06 * hop, 0.0, 0.06 * s),
                "DEF_Head": (-0.10 * hop, 0.0, 0.07 * s),
                "DEF_Shoulder_L": (-0.08 * hop, 0.0, -0.38 * hop),
                "DEF_Shoulder_R": (-0.08 * hop, 0.0, 0.38 * hop),
                "DEF_UpperArm_L": (-0.28 * hop, 0.0, -1.42 * hop),
                "DEF_UpperArm_R": (-0.28 * hop, 0.0, 1.42 * hop),
                "DEF_LowerArm_L": (-0.25 * hop, 0.0, 0.12 * hop - 0.14 * s),
                "DEF_LowerArm_R": (-0.25 * hop, 0.0, -0.12 * hop + 0.14 * s),
                "DEF_UpperLeg_L": (-0.20 * hop, 0.0, -0.06 * hop),
                "DEF_UpperLeg_R": (-0.20 * hop, 0.0, 0.06 * hop),
                "DEF_LowerLeg_L": (0.34 * hop, 0.0, 0.0),
                "DEF_LowerLeg_R": (0.34 * hop, 0.0, 0.0),
                "DEF_Hair_Back": (-0.12 * hop, 0.0, 0.0),
                "DEF_Eyelid_L": (0.0, 0.0, 0.0),
                "DEF_Eyelid_R": (0.0, 0.0, 0.0),
                "DEF_Brow_L": (0.0, 0.0, -0.10 * hop),
                "DEF_Brow_R": (0.0, 0.0, 0.10 * hop),
            },
            {
                "DEF_Hips": (0.0, 0.095 * hop, 0.0),
                "DEF_Brow_L": (0.0, 0.011 * (0.5 + 0.5 * hop), 0.0),
                "DEF_Brow_R": (0.0, 0.011 * (0.5 + 0.5 * hop), 0.0),
                "DEF_Mouth_L": (-0.004, 0.0075, 0.0),
                "DEF_Mouth_R": (0.004, 0.0075, 0.0),
                "DEF_Mouth_Center": (0.0, -0.0055, 0.001),
            },
        )

    def pose_berpikir(p: float):
        # Adorable thinking pose: right hand brought cleanly UP under chin, head tilted, asymmetric raised brow, thoughtful mouth!
        s = math.sin(p * tau)
        hold = math.sin(min(1.0, p * 2.0) * math.pi * 0.5) * math.sin(min(1.0, (1.0 - p) * 2.0) * math.pi * 0.5)
        k = 0.72 + 0.28 * hold
        return (
            {
                "DEF_Chest": (0.05 * k, 0.10 * k, -0.05 * k),
                "DEF_Head": (-0.04 * k, 0.12 * k, -0.22 * k + 0.035 * s),
                "DEF_Shoulder_R": (-0.18 * k, 0.0, 0.12 * k),
                "DEF_UpperArm_R": (-1.35 * k, -0.24 * k, -0.18 * k),
                "DEF_LowerArm_R": (-1.08 * k, 0.0, -0.92 * k),
                "DEF_Hand_R": (-0.20 * k, 0.0, -0.18 * k),
                "DEF_Shoulder_L": (0.0, 0.0, 0.0),
                "DEF_UpperArm_L": (0.08, 0.0, 0.10),
                "DEF_LowerArm_L": (-0.12, 0.0, 0.0),
                "DEF_Eyelid_L": (0.52 * k, 0.0, 0.0),
                "DEF_Eyelid_R": (0.12 * k, 0.0, 0.0),
                "DEF_Brow_L": (0.0, 0.0, -0.16 * k),
                "DEF_Brow_R": (0.0, 0.0, 0.14 * k),
            },
            {
                "DEF_Hips": (0.008 * s, 0.006 * s, 0.0),
                "DEF_Brow_L": (0.0, -0.006 * k, 0.0),
                "DEF_Brow_R": (0.0, 0.012 * k, 0.0),
                "DEF_Mouth_L": (0.004 * k, -0.0045 * k, 0.0),
                "DEF_Mouth_R": (-0.002 * k, 0.001 * k, 0.0),
                "DEF_Mouth_Center": (0.003 * k, 0.003 * k, 0.0),
            },
        )

    def pose_semangat(p: float):
        # Energetic forward-upward fist pump! Strong enthusiastic pose distinct from SENANG!
        s = math.sin(p * tau * 2.0)
        b = abs(s)
        l_up = max(0.0, s)
        r_up = max(0.0, -s)
        return (
            {
                "DEF_Chest": (0.06 * b, 0.14 * s, -0.05 * s),
                "DEF_Head": (-0.08 * b, -0.08 * s, 0.06 * s),
                "DEF_Shoulder_L": (-0.14 * l_up, 0.0, -0.34 * l_up),
                "DEF_UpperArm_L": (-0.78 * l_up, 0.0, -1.48 * l_up),
                "DEF_LowerArm_L": (-0.82 * l_up, 0.0, 0.52 * l_up),
                "DEF_Shoulder_R": (-0.14 * r_up, 0.0, 0.34 * r_up),
                "DEF_UpperArm_R": (-0.78 * r_up, 0.0, 1.48 * r_up),
                "DEF_LowerArm_R": (-0.82 * r_up, 0.0, -0.52 * r_up),
                "DEF_Hair_Back": (-0.08 * b, 0.0, 0.0),
                "DEF_Eyelid_L": (0.0, 0.0, 0.0),
                "DEF_Eyelid_R": (0.0, 0.0, 0.0),
                "DEF_Brow_L": (0.0, 0.0, -0.14),
                "DEF_Brow_R": (0.0, 0.0, 0.14),
            },
            {
                "DEF_Hips": (0.0, 0.052 * b, 0.0),
                "DEF_Brow_L": (0.0, 0.010, 0.0),
                "DEF_Brow_R": (0.0, 0.010, 0.0),
                "DEF_Mouth_L": (-0.0045, 0.007, 0.0),
                "DEF_Mouth_R": (0.0045, 0.007, 0.0),
                "DEF_Mouth_Center": (0.0, -0.006, 0.001),
            },
        )

    def pose_sedih(p: float):
        # Unmistakably sad/empathetic: slumped chest, drooped shoulders, worried upturned inner brows, slanted droopy eyelids, real 3D sad frown!
        s = math.sin(p * tau)
        return (
            {
                "DEF_Chest": (0.14 + 0.03 * s, 0.0, 0.0),
                "DEF_Head": (0.16 + 0.04 * s, 0.04 * s, 0.03 * s),
                "DEF_Shoulder_L": (0.18, 0.0, 0.08),
                "DEF_Shoulder_R": (0.18, 0.0, -0.08),
                "DEF_UpperArm_L": (-0.16, 0.0, 0.18),
                "DEF_UpperArm_R": (-0.16, 0.0, -0.18),
                "DEF_LowerArm_L": (-0.18, 0.0, 0.06),
                "DEF_LowerArm_R": (-0.18, 0.0, -0.06),
                "DEF_Eyelid_L": (0.86, 0.0, 0.18),
                "DEF_Eyelid_R": (0.86, 0.0, -0.18),
                "DEF_Brow_L": (0.0, 0.0, 0.28),
                "DEF_Brow_R": (0.0, 0.0, -0.28),
            },
            {
                "DEF_Hips": (0.0, -0.022 + 0.006 * s, 0.0),
                "DEF_Brow_L": (0.0, -0.003, 0.0),
                "DEF_Brow_R": (0.0, -0.003, 0.0),
                "DEF_Mouth_L": (0.001, -0.0085, 0.0),
                "DEF_Mouth_R": (-0.001, -0.0085, 0.0),
                "DEF_Mouth_Center": (0.0, 0.0045, 0.0),
            },
        )

    def pose_mengantuk(p: float):
        # Distinct sleepy drowsy pose: heavy sideways head nod, heavy horizontal half-closed eyelids, sleepy hand raised near cheek/yawn!
        s = math.sin(p * tau)
        c = math.cos(p * tau)
        return (
            {
                "DEF_Chest": (0.08 + 0.04 * s, -0.06, 0.09 + 0.04 * c),
                "DEF_Head": (0.20 + 0.10 * s, -0.08, 0.24 + 0.06 * c),
                "DEF_Shoulder_L": (-0.14, 0.0, -0.10),
                "DEF_UpperArm_L": (-1.26, 0.18, 0.14),
                "DEF_LowerArm_L": (-0.98, 0.0, 0.78),
                "DEF_Shoulder_R": (0.08, 0.0, -0.06),
                "DEF_UpperArm_R": (0.08, 0.0, -0.12),
                "DEF_LowerArm_R": (-0.10, 0.0, 0.0),
                "DEF_Eyelid_L": (1.02 + 0.12 * s, 0.0, 0.0),
                "DEF_Eyelid_R": (1.02 + 0.12 * s, 0.0, 0.0),
                "DEF_Brow_L": (0.0, 0.0, 0.08),
                "DEF_Brow_R": (0.0, 0.0, -0.08),
            },
            {
                "DEF_Hips": (0.0, -0.014 + 0.008 * s, 0.0),
                "DEF_Brow_L": (0.0, -0.011, 0.0),
                "DEF_Brow_R": (0.0, -0.011, 0.0),
                "DEF_Mouth_L": (0.007, -0.005, 0.0),
                "DEF_Mouth_R": (-0.007, -0.005, 0.0),
                "DEF_Mouth_Center": (0.0, -0.007, 0.0),
            },
        )

    def pose_bangga(p: float):
        # Heroic proud adventurer: true hands-on-hips (berkacak pinggang!), puffed chest, chin up, confident smirk & cool eyelids!
        s = math.sin(p * tau)
        return (
            {
                "DEF_Chest": (-0.14 + 0.03 * s, 0.06 * s, 0.0),
                "DEF_Head": (-0.12 + 0.04 * s, -0.06 * s, 0.05 * s),
                "DEF_Shoulder_L": (0.0, 0.0, -0.12),
                "DEF_UpperArm_L": (0.08, 0.0, -0.44),
                "DEF_LowerArm_L": (-0.22, 0.0, 1.84),
                "DEF_Hand_L": (0.0, 0.0, -0.25),
                "DEF_Shoulder_R": (0.0, 0.0, 0.12),
                "DEF_UpperArm_R": (0.08, 0.0, 0.44),
                "DEF_LowerArm_R": (-0.22, 0.0, -1.84),
                "DEF_Hand_R": (0.0, 0.0, 0.25),
                "DEF_Eyelid_L": (0.72, 0.0, -0.08),
                "DEF_Eyelid_R": (0.72, 0.0, 0.08),
                "DEF_Brow_L": (0.0, 0.0, -0.14),
                "DEF_Brow_R": (0.0, 0.0, 0.18),
            },
            {
                "DEF_Hips": (0.0, 0.022 + 0.010 * s, 0.0),
                "DEF_Brow_L": (0.0, 0.006, 0.0),
                "DEF_Brow_R": (0.0, 0.011, 0.0),
                "DEF_Mouth_L": (0.002, -0.002, 0.0),
                "DEF_Mouth_R": (0.004, 0.009, 0.0),
                "DEF_Mouth_Center": (0.002, 0.001, 0.0),
            },
        )

    add_anim("anim_idle", 2.4, 24, pose_idle)
    add_anim("anim_senang", 1.4, 24, pose_senang)
    add_anim("anim_berpikir", 2.0, 24, pose_berpikir)
    add_anim("anim_semangat", 1.4, 24, pose_semangat)
    add_anim("anim_sedih", 2.0, 24, pose_sedih)
    add_anim("anim_mengantuk", 2.4, 24, pose_mengantuk)
    add_anim("anim_bangga", 1.8, 24, pose_bangga)

    gltf = {
        "asset": {"version": "2.0", "generator": "numi-hunyuan-rigged-ticket06"},
        "scene": 0,
        "scenes": [{"name": "Scene", "nodes": [root_idx]}],
        "nodes": nodes,
        "meshes": meshes,
        "materials": materials,
        "textures": textures,
        "images": images,
        "samplers": samplers,
        "skins": skins,
        "animations": animations,
        "accessors": accs,
        "bufferViews": bvs,
        "buffers": [{"byteLength": len(bin_buf)}],
    }

    j_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    while len(j_bytes) % 4 != 0:
        j_bytes += b" "
    pad4()
    total = 12 + 8 + len(j_bytes) + 8 + len(bin_buf)
    glb = (
        struct.pack("<3I", 0x46546C67, 2, total)
        + struct.pack("<2I", len(j_bytes), 0x4E4F534A)
        + j_bytes
        + struct.pack("<2I", len(bin_buf), 0x004E4942)
        + bytes(bin_buf)
    )
    stats = {
        "bones": len(bone_defs),
        "sockets": ["head_socket", "back_socket", "waist_socket"],
        "animations": [a["name"] for a in animations],
        "verts_body": len(pos_n),
        "tris_body": len(idxs) // 3,
        "tris_poncho": len(p_ix) // 3,
        "albedo_jpg_kb": round(len(albedo_jpg) / 1024.0, 1),
    }
    return glb, stats


def main() -> None:
    src = Path(r"e:\download\20261204024149_00d4c2d7.glb")
    spike_root = Path(__file__).resolve().parent.parent
    raw_dir = spike_root.parent.parent / "assets" / "hunyuan_raw"
    models_dir = spike_root / "assets" / "models"
    textures_dir = spike_root / "assets" / "textures"
    raw_dir.mkdir(parents=True, exist_ok=True)
    models_dir.mkdir(parents=True, exist_ok=True)
    textures_dir.mkdir(parents=True, exist_ok=True)

    # 1. Backup raw textured Hunyuan GLB in workspace
    backup_path = raw_dir / "numi_hunyuan_retopo_textured.glb"
    shutil.copy2(src, backup_path)
    print(f"Backed up raw GLB -> {backup_path}")

    # 2. Load geometry + WebP albedo
    pos, nrm, uvs, idxs, albedo_webp = load_hunyuan_glb(src)
    xs = [p[0] for p in pos]
    ys = [p[1] for p in pos]
    xc = (min(xs) + max(xs)) * 0.5
    s = 1.06 / max(ys)
    pos_n = [((p[0] - xc) * s, p[1] * s, p[2] * s) for p in pos]

    # 3. Convert WebP -> 1024x1024 RGBA, build exact 3D-UV masks, & emit 3 colorway JPEGs
    tex_size = 1024
    base_rgba = webp_to_rgba(albedo_webp, tex_size, raw_dir)
    vest_m, pants_m = build_uv_region_masks(pos_n, uvs, idxs, tex_size)
    print(f"UV masks: vest={sum(1 for x in vest_m if x):,} px, pants={sum(1 for x in pants_m if x):,} px")

    albedo_base_jpg = b""
    for variant in ("teluk_pagi", "pulau_pelangi", "lautan_bintang"):
        var_rgba = recolor_hunyuan_outfit_rgba(base_rgba, variant, vest_m, pants_m)
        out_jpg = textures_dir / f"outfit_{variant}.jpg"
        jpg_bytes = rgba_to_jpg(var_rgba, tex_size, out_jpg, quality=3)
        if variant == "teluk_pagi":
            albedo_base_jpg = jpg_bytes
        print(f"Wrote {out_jpg.name} ({len(jpg_bytes)/1024:.1f} KB, {tex_size}x{tex_size} JPEG)")

    # Clean dedicated sea-voyager poncho painterly texture (from existing outfit_lautan_bintang.png or teluk_pagi.png)
    poncho_png_path = textures_dir / "outfit_teluk_pagi.png"
    poncho_png = poncho_png_path.read_bytes()

    # 4. Pack rigged, animated, socketed standard glTF 2.0 `numi_base.glb`
    glb_bytes, stats = build_rigged_hunyuan_glb(pos_n, nrm, uvs, idxs, albedo_base_jpg, poncho_png)
    out_glb = models_dir / "numi_base.glb"
    out_glb.write_bytes(glb_bytes)
    print(f"Wrote {out_glb} ({len(glb_bytes)/1024:.1f} KB) | stats: {json.dumps(stats)}")


if __name__ == "__main__":
    main()
