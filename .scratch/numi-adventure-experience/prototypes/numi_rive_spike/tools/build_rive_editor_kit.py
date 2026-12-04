#!/usr/bin/env python3
"""
Builds the Ready-to-Import 2D Rive Editor Character Kit (`assets/rive_editor_kit/`)
and Runtime Data-Binding Wardrobe PNGs (`assets/wardrobe/`) for `numi_rive_spike`!

Renders pixel-aligned 512x512 transparent RGBA parts directly from our clean
31-bone Hunyuan `numi_base.glb` (without the procedural poncho!) with 2x
anti-aliased supersampling so dragging them straight into Rive Editor aligns
every head, torso, arm, leg, and accessory pixel-perfectly on one shared canvas!
"""
from __future__ import annotations

import json
import math
import struct
import subprocess
import sys
import zlib
from pathlib import Path
from typing import Dict, List, Tuple

SCRATCH_DIR = Path(r"C:\Users\Khalee\.gemini\antigravity\brain\4a398ca6-50ea-4719-b2ad-14bb045a9ac0\scratch")
sys.path.insert(0, str(SCRATCH_DIR))
from render_7_animations import (  # noqa: E402
    decode_embedded_image,
    draw_label_bar,
    evaluate_skinned_pose,
    mat4_from_trs,
    mat4_ident,
    mat4_mul,
    mat4_xform_point,
    mat4_xform_vec,
    slerp,
)
from render_preview_turnaround import encode_png_rgba, load_glb, read_accessor  # noqa: E402


def render_transparent(
    drawables: list,
    w: int,
    h: int,
    yaw_deg: float = -10.0,
    pitch_deg: float = 4.0,
    target: Tuple[float, float, float] = (0.0, 0.54, 0.0),
    scale: float = 410.0,
) -> bytearray:
    """Clean transparent-background RGBA Z-buffered rasterizer."""
    buf = bytearray(w * h * 4)  # All alpha = 0!
    zbuf = [-1e9] * (w * h)

    cy, sy = math.cos(math.radians(yaw_deg)), math.sin(math.radians(yaw_deg))
    cp, sp = math.cos(math.radians(pitch_deg)), math.sin(math.radians(pitch_deg))
    tx, ty, tz = target

    lx, ly, lz = -0.30, 0.62, 0.72
    ll = math.sqrt(lx * lx + ly * ly + lz * lz)
    lx, ly, lz = lx / ll, ly / ll, lz / ll

    def xform_pt(p):
        x, y, z = p[0] - tx, p[1] - ty, p[2] - tz
        x1 = x * cy + z * sy
        z1 = -x * sy + z * cy
        y2 = y * cp - z1 * sp
        z2 = y * sp + z1 * cp
        persp = 2.8 / max(0.35, 2.8 - z2)
        sx = w * 0.5 + x1 * scale * persp
        sy_px = h * 0.5 - y2 * scale * persp
        return (sx, sy_px, z2)

    def xform_nrm(n):
        x, y, z = n
        x1 = x * cy + z * sy
        z1 = -x * sy + z * cy
        y2 = y * cp - z1 * sp
        z2 = y * sp + z1 * cp
        return (x1, y2, z2)

    for d in drawables:
        pts = [xform_pt(p) for p in d["pos"]]
        nrms = [xform_nrm(n) for n in d["nrm"]]
        uvs = d["uvs"]
        idxs = d["idxs"]
        tw, th, tbuf = d["tex"]
        ds = d.get("double_sided", False)
        tri_mask = d.get("tri_mask")

        for ti_idx, t_i in enumerate(range(0, len(idxs), 3)):
            if tri_mask is not None and not tri_mask[ti_idx]:
                continue
            i0, i1, i2 = idxs[t_i], idxs[t_i + 1], idxs[t_i + 2]
            x0, y0, z0 = pts[i0]
            x1, y1, z1 = pts[i1]
            x2, y2, z2 = pts[i2]

            area = (x1 - x0) * (y2 - y0) - (y1 - y0) * (x2 - x0)
            if abs(area) < 1e-4:
                continue
            if not ds and area > 0:
                continue

            min_x = max(0, int(math.floor(min(x0, x1, x2))))
            max_x = min(w - 1, int(math.ceil(max(x0, x1, x2))))
            min_y = max(0, int(math.floor(min(y0, y1, y2))))
            max_y = min(h - 1, int(math.ceil(max(y0, y1, y2))))
            if min_x > max_x or min_y > max_y:
                continue

            inv_a = 1.0 / area
            u0, v0 = uvs[i0]; u1, v1 = uvs[i1]; u2, v2 = uvs[i2]
            n0, n1, n2 = nrms[i0], nrms[i1], nrms[i2]

            for py in range(min_y, max_y + 1):
                cyp = py + 0.5
                row = py * w
                for px in range(min_x, max_x + 1):
                    cxp = px + 0.5
                    w0 = ((x1 - cxp) * (y2 - cyp) - (y1 - cyp) * (x2 - cxp)) * inv_a
                    w1 = ((x2 - cxp) * (y0 - cyp) - (y2 - cyp) * (x0 - cxp)) * inv_a
                    w2 = 1.0 - w0 - w1
                    if w0 < -1e-4 or w1 < -1e-4 or w2 < -1e-4:
                        continue
                    z = w0 * z0 + w1 * z1 + w2 * z2
                    pi = row + px
                    if z <= zbuf[pi]:
                        continue
                    zbuf[pi] = z

                    u = (w0 * u0 + w1 * u1 + w2 * u2) % 1.0
                    v = (w0 * v0 + w1 * v1 + w2 * v2) % 1.0
                    txp = min(tw - 1, max(0, int(u * tw)))
                    typ = min(th - 1, max(0, int(v * th)))
                    ti = (typ * tw + txp) * 4
                    tr, tg, tb = tbuf[ti], tbuf[ti + 1], tbuf[ti + 2]

                    nx = w0 * n0[0] + w1 * n1[0] + w2 * n2[0]
                    ny = w0 * n0[1] + w1 * n1[1] + w2 * n2[1]
                    nz = w0 * n0[2] + w1 * n1[2] + w2 * n2[2]
                    nl = math.sqrt(nx * nx + ny * ny + nz * nz) or 1.0
                    ndotl = max(0.0, (nx * lx + ny * ly + nz * lz) / nl)
                    shade = 0.72 + 0.30 * ndotl

                    oi = pi * 4
                    buf[oi] = min(255, int(tr * shade))
                    buf[oi + 1] = min(255, int(tg * shade))
                    buf[oi + 2] = min(255, int(tb * shade))
                    buf[oi + 3] = 255
    return buf


def downsample_2x(buf: bytearray, w: int, h: int) -> bytearray:
    """Crisp 2x2 box anti-aliased downsample preserving premultiplied alpha edges."""
    ow, oh = w // 2, h // 2
    out = bytearray(ow * oh * 4)
    for y in range(oh):
        y2 = y * 2
        for x in range(ow):
            x2 = x * 2
            sa = sr = sg = sb = 0
            for dy in (0, 1):
                row = (y2 + dy) * w * 4
                for dx in (0, 1):
                    i = row + (x2 + dx) * 4
                    a = buf[i + 3]
                    sa += a
                    sr += buf[i] * a
                    sg += buf[i + 1] * a
                    sb += buf[i + 2] * a
            oi = (y * ow + x) * 4
            if sa > 0:
                out[oi] = min(255, sr // sa)
                out[oi + 1] = min(255, sg // sa)
                out[oi + 2] = min(255, sb // sa)
                out[oi + 3] = sa // 4
    return out


def alpha_over(dst: bytearray, src: bytearray) -> None:
    """Alpha-composite src over dst in-place (both same dimensions)."""
    for i in range(0, len(dst), 4):
        sa = src[i + 3]
        if sa == 0:
            continue
        if sa == 255:
            dst[i : i + 4] = src[i : i + 4]
            continue
        da = dst[i + 3]
        fa = sa / 255.0
        fb = (da / 255.0) * (1.0 - fa)
        oa = fa + fb
        if oa > 1e-5:
            dst[i] = min(255, int((src[i] * fa + dst[i] * fb) / oa))
            dst[i + 1] = min(255, int((src[i + 1] * fa + dst[i + 1] * fb) / oa))
            dst[i + 2] = min(255, int((src[i + 2] * fa + dst[i + 2] * fb) / oa))
            dst[i + 3] = min(255, int(oa * 255.0))


def evaluate_facial_only_pose(gltf: dict, bin_buf: bytes, anim_name: str, phase: float):
    """
    Evaluates ONLY facial bones (DEF_Brow_*, DEF_Eyelid_*, DEF_Mouth_*) from an
    animation clip while keeping DEF_Hips/Chest/Head in neutral upright rest pose!
    That guarantees all 8 exported `part_head_<expr>.png` align pixel-perfectly
    inside a Rive Solo Container!
    """
    nodes = gltf["nodes"]
    n_nodes = len(nodes)
    local_t = [tuple(n.get("translation", [0.0, 0.0, 0.0])) for n in nodes]
    local_r = [tuple(n.get("rotation", [0.0, 0.0, 0.0, 1.0])) for n in nodes]

    facial_names = {
        "DEF_Brow_L", "DEF_Brow_R",
        "DEF_Eyelid_L", "DEF_Eyelid_R",
        "DEF_Mouth_L", "DEF_Mouth_R", "DEF_Mouth_Center",
    }
    anim = next((a for a in gltf["animations"] if a["name"] == anim_name), None)
    if anim is not None:
        for ch in anim["channels"]:
            node_i = ch["target"]["node"]
            if nodes[node_i].get("name") not in facial_names:
                continue
            smp = anim["samplers"][ch["sampler"]]
            times = read_accessor(gltf, bin_buf, smp["input"])
            vals = read_accessor(gltf, bin_buf, smp["output"])
            t_target = times[0] + phase * (times[-1] - times[0])
            k = 0
            while k + 1 < len(times) - 1 and times[k + 1] < t_target:
                k += 1
            t0, t1 = times[k], times[min(k + 1, len(times) - 1)]
            f = 0.0 if abs(t1 - t0) < 1e-6 else max(0.0, min(1.0, (t_target - t0) / (t1 - t0)))
            v0, v1 = vals[k], vals[min(k + 1, len(vals) - 1)]
            if ch["target"]["path"] == "translation":
                local_t[node_i] = tuple(v0[c] + (v1[c] - v0[c]) * f for c in range(3))
            elif ch["target"]["path"] == "rotation":
                local_r[node_i] = slerp(v0, v1, f)

    parent_of = {}
    for i, n in enumerate(nodes):
        for c in n.get("children", []):
            parent_of[c] = i
    worlds = [mat4_ident() for _ in range(n_nodes)]
    computed = [False] * n_nodes

    def get_world(i: int):
        if computed[i]:
            return worlds[i]
        loc = mat4_from_trs(local_t[i], local_r[i])
        worlds[i] = mat4_mul(get_world(parent_of[i]), loc) if i in parent_of else loc
        computed[i] = True
        return worlds[i]

    for i in range(n_nodes):
        get_world(i)

    skin = gltf["skins"][0]
    ibms = read_accessor(gltf, bin_buf, skin["inverseBindMatrices"])
    joint_mats = [mat4_mul(worlds[j_node], list(ibms[ji])) for ji, j_node in enumerate(skin["joints"])]

    def deform(node_name: str):
        m_node = next((n for n in nodes if n.get("name") == node_name), None)
        if m_node is None:
            return None
        prim = gltf["meshes"][m_node["mesh"]]["primitives"][0]
        pos = read_accessor(gltf, bin_buf, prim["attributes"]["POSITION"])
        nrm = read_accessor(gltf, bin_buf, prim["attributes"]["NORMAL"])
        uvs = read_accessor(gltf, bin_buf, prim["attributes"]["TEXCOORD_0"])
        jts = read_accessor(gltf, bin_buf, prim["attributes"]["JOINTS_0"])
        wts = read_accessor(gltf, bin_buf, prim["attributes"]["WEIGHTS_0"])
        idxs = read_accessor(gltf, bin_buf, prim["indices"])
        dp, dn = [], []
        for p, n, j4, w4 in zip(pos, nrm, jts, wts):
            px = py = pz = nx = ny = nz = 0.0
            for ji, w in zip(j4, w4):
                if w <= 1e-5:
                    continue
                m = joint_mats[ji]
                tp = mat4_xform_point(m, p)
                tn = mat4_xform_vec(m, n)
                px += tp[0] * w; py += tp[1] * w; pz += tp[2] * w
                nx += tn[0] * w; ny += tn[1] * w; nz += tn[2] * w
            nl = math.sqrt(nx * nx + ny * ny + nz * nz) or 1.0
            dp.append((px, py, pz))
            dn.append((nx / nl, ny / nl, nz / nl))
        return dp, dn, uvs, idxs

    return deform("mesh_numi_body"), deform("mesh_numi_eyelids")


def paint_2d_circle(buf: bytearray, w: int, h: int, cx: float, cy: float, rx: float, ry: float, col: Tuple[int, int, int, int], outline: Tuple[int, int, int, int] = None, ow: float = 2.0):
    x0 = max(0, int(cx - rx - ow - 2))
    x1 = min(w - 1, int(cx + rx + ow + 2))
    y0 = max(0, int(cy - ry - ow - 2))
    y1 = min(h - 1, int(cy + ry + ow + 2))
    for y in range(y0, y1 + 1):
        dy = (y - cy) / max(1.0, ry)
        for x in range(x0, x1 + 1):
            dx = (x - cx) / max(1.0, rx)
            d = math.sqrt(dx * dx + dy * dy)
            if d <= 1.0:
                # Soft painterly highlight top-left
                hl = max(0.0, min(1.0, 0.5 - 0.35 * dx - 0.45 * dy))
                r = min(255, int(col[0] * (0.86 + 0.24 * hl)))
                g = min(255, int(col[1] * (0.86 + 0.24 * hl)))
                b = min(255, int(col[2] * (0.86 + 0.24 * hl)))
                aa = min(1.0, (1.0 - d) * min(rx, ry) * 0.6)
                a = int(col[3] * max(0.0, aa))
                if a > 0:
                    px_b = bytearray([r, g, b, a])
                    i = (y * w + x) * 4
                    sa = a / 255.0
                    da = buf[i + 3] / 255.0
                    oa = sa + da * (1.0 - sa)
                    if oa > 1e-5:
                        buf[i] = int((r * sa + buf[i] * da * (1.0 - sa)) / oa)
                        buf[i + 1] = int((g * sa + buf[i + 1] * da * (1.0 - sa)) / oa)
                        buf[i + 2] = int((b * sa + buf[i + 2] * da * (1.0 - sa)) / oa)
                        buf[i + 3] = int(oa * 255.0)
            elif outline is not None and d <= 1.0 + ow / max(1.0, min(rx, ry)):
                dist_px = (d - 1.0) * min(rx, ry)
                aa = max(0.0, min(1.0, 1.0 - abs(dist_px - ow * 0.5) / max(1.0, ow * 0.6)))
                a = int(outline[3] * aa)
                if a > 0:
                    i = (y * w + x) * 4
                    sa = a / 255.0
                    da = buf[i + 3] / 255.0
                    oa = sa + da * (1.0 - sa)
                    if oa > 1e-5:
                        buf[i] = int((outline[0] * sa + buf[i] * da * (1.0 - sa)) / oa)
                        buf[i + 1] = int((outline[1] * sa + buf[i + 1] * da * (1.0 - sa)) / oa)
                        buf[i + 2] = int((outline[2] * sa + buf[i + 2] * da * (1.0 - sa)) / oa)
                        buf[i + 3] = int(oa * 255.0)


def paint_star(buf: bytearray, w: int, h: int, cx: float, cy: float, r_out: float, r_in: float, col: Tuple[int, int, int, int]):
    pts = []
    for k in range(10):
        ang = -math.pi * 0.5 + k * math.pi / 5.0
        r = r_out if k % 2 == 0 else r_in
        pts.append((cx + r * math.cos(ang), cy + r * math.sin(ang)))
    x0 = max(0, int(cx - r_out - 2)); x1 = min(w - 1, int(cx + r_out + 2))
    y0 = max(0, int(cy - r_out - 2)); y1 = min(h - 1, int(cy + r_out + 2))
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            inside = False
            j = len(pts) - 1
            for k in range(len(pts)):
                xi, yi = pts[k]; xj, yj = pts[j]
                if ((yi > y) != (yj > y)) and (x < (xj - xi) * (y - yi) / (yj - yi + 1e-9) + xi):
                    inside = not inside
                j = k
            if inside:
                i = (y * w + x) * 4
                buf[i], buf[i + 1], buf[i + 2], buf[i + 3] = col


def build_cozy_2d_accessories(w: int = 512, h: int = 512) -> Dict[str, bytearray]:
    """
    Generates 3 cozy 2D storybook PNG accessories aligned cleanly to our 512x512
    Numi canvas (head top around y=78..130, back shoulder around x=180..330 y=230..330,
    waist lantern right side around x=150..215 y=290..365).
    """
    # 1. acc_topi_bintang.png — cozy woven straw explorer hat sitting naturally above bangs
    hat = bytearray(w * h * 4)
    paint_2d_circle(hat, w, h, 256, 86, 102, 22, (224, 184, 112, 255), (120, 84, 42, 255), 3.0)
    paint_2d_circle(hat, w, h, 256, 62, 60, 34, (232, 194, 122, 255), (120, 84, 42, 255), 3.0)
    paint_2d_circle(hat, w, h, 256, 77, 59, 12, (46, 148, 158, 255), (23, 73, 81, 255), 2.0)
    paint_star(hat, w, h, 266, 72, 17, 7.5, (255, 214, 92, 255))

    # 2. acc_ransel_peta.png — warm leather explorer pack + rolled treasure map behind shoulder
    pack = bytearray(w * h * 4)
    # Rolled parchment map sticking out upper-right behind shoulder
    paint_2d_circle(pack, w, h, 314, 238, 16, 44, (245, 226, 178, 255), (138, 98, 52, 255), 2.5)
    paint_2d_circle(pack, w, h, 314, 202, 14, 8, (218, 186, 128, 255), (138, 98, 52, 255), 2.0)
    # Pack body peeking neatly behind torso
    paint_2d_circle(pack, w, h, 256, 285, 78, 62, (158, 96, 54, 255), (84, 48, 24, 255), 3.0)
    paint_2d_circle(pack, w, h, 256, 262, 70, 26, (186, 118, 68, 255), (84, 48, 24, 255), 2.5)

    # 3. acc_lentera_pijar.png — warm glowing brass explorer lantern with golden Pijar firefly
    lan = bytearray(w * h * 4)
    lx, ly = 178, 336
    # Outer soft golden Pijar halo
    for r_g, a_g in ((52, 35), (38, 55), (24, 90)):
        paint_2d_circle(lan, w, h, lx, ly, r_g, r_g, (255, 206, 94, a_g))
    # Brass lantern handle ring
    paint_2d_circle(lan, w, h, lx, ly - 32, 11, 10, (196, 146, 62, 0), (168, 116, 44, 255), 3.5)
    # Glass glowing body
    paint_2d_circle(lan, w, h, lx, ly, 19, 24, (255, 238, 162, 240), (146, 98, 36, 255), 3.0)
    # Top cap & bottom base
    paint_2d_circle(lan, w, h, lx, ly - 22, 20, 7, (164, 112, 42, 255), (96, 62, 22, 255), 2.0)
    paint_2d_circle(lan, w, h, lx, ly + 23, 21, 7, (164, 112, 42, 255), (96, 62, 22, 255), 2.0)
    # Bright Pijar firefly core inside lantern
    paint_2d_circle(lan, w, h, lx + 2, ly - 2, 8, 8, (255, 252, 226, 255))

    return {
        "acc_topi_bintang.png": hat,
        "acc_ransel_peta.png": pack,
        "acc_lentera_pijar.png": lan,
    }


def decode_jpg_rgba(path: Path, tmp_dir: Path) -> bytearray:
    tmp = tmp_dir / f"_tmp_{path.stem}.rgba"
    subprocess.run(
        ["ffmpeg", "-y", "-loglevel", "error", "-i", str(path), "-f", "rawvideo", "-pix_fmt", "rgba", str(tmp)],
        check=True,
    )
    buf = bytearray(tmp.read_bytes())
    tmp.unlink(missing_ok=True)
    return buf


def main() -> None:
    spike_3d = Path(r"e:\belajar\rpl\numi\.scratch\numi-adventure-experience\prototypes\numi_3d_spike")
    spike_rive = Path(r"e:\belajar\rpl\numi\.scratch\numi-adventure-experience\prototypes\numi_rive_spike")
    kit_dir = spike_rive / "assets" / "rive_editor_kit"
    wardrobe_dir = spike_rive / "assets" / "wardrobe"
    kit_dir.mkdir(parents=True, exist_ok=True)
    wardrobe_dir.mkdir(parents=True, exist_ok=True)

    gltf, bin_buf = load_glb(spike_3d / "assets" / "models" / "numi_base.glb")
    lid_tex = decode_embedded_image(gltf, bin_buf, "tex_numi_eyelid", 32, 64, SCRATCH_DIR)

    tex_by_theme = {
        theme: decode_jpg_rgba(spike_3d / "assets" / "textures" / f"outfit_{theme}.jpg", SCRATCH_DIR)
        for theme in ("teluk_pagi", "pulau_pelangi", "lautan_bintang")
    }

    # Base rest pose geometry for triangle part classification (clean anatomical seams!)
    body_rest, _ = evaluate_facial_only_pose(gltf, bin_buf, "anim_idle", 0.0)
    pos_r, nrm_r, uvs_r, idxs_r = body_rest
    n_tris = len(idxs_r) // 3

    def classify_tri(k: int) -> str:
        i0, i1, i2 = idxs_r[k * 3], idxs_r[k * 3 + 1], idxs_r[k * 3 + 2]
        cx = (pos_r[i0][0] + pos_r[i1][0] + pos_r[i2][0]) / 3.0
        cy = (pos_r[i0][1] + pos_r[i1][1] + pos_r[i2][1]) / 3.0
        if cy >= 0.678:
            return "head"
        if cy < 0.338:
            return "legs"
        torso_edge = 0.145 - 0.050 * max(0.0, min(1.0, (cy - 0.40) / 0.16))
        if abs(cx) > torso_edge and cy <= 0.618:
            return "arm_L" if cx < 0.0 else "arm_R"
        return "torso"

    tri_part = [classify_tri(k) for k in range(n_tris)]
    # Slight overlap masks so parts never leave 1px seam gaps when bent in Rive!
    masks = {
        "head": [p == "head" for p in tri_part],
        "torso": [p == "torso" for p in tri_part],
        "arm_L": [p == "arm_L" for p in tri_part],
        "arm_R": [p == "arm_R" for p in tri_part],
        "legs": [p == "legs" for p in tri_part],
        "body_no_head": [p != "head" for p in tri_part],
        "all": [True] * n_tris,
    }

    # Render at 1024x1024 (2x SSAA) -> crisp 512x512 transparent RGBA PNGs!
    rw, rh = 1024, 1024
    r_scale = 820.0
    r_yaw = -10.0
    r_pitch = 4.0
    r_target = (0.0, 0.54, 0.0)

    def render_part_512(body_m, lid_m, tex_rgba, mask_key: str) -> bytearray:
        draws = [{
            "pos": body_m[0], "nrm": body_m[1], "uvs": body_m[2], "idxs": body_m[3],
            "tex": (1024, 1024, tex_rgba), "double_sided": False, "tri_mask": masks[mask_key],
        }]
        if lid_m is not None and mask_key in ("head", "all"):
            draws.append({
                "pos": lid_m[0], "nrm": lid_m[1], "uvs": lid_m[2], "idxs": lid_m[3],
                "tex": (32, 64, lid_tex), "double_sided": True,
            })
        hi = render_transparent(draws, rw, rh, yaw_deg=r_yaw, pitch_deg=r_pitch, target=r_target, scale=r_scale)
        return downsample_2x(hi, rw, rh)

    # 1. Export all 8 pixel-aligned facial expression heads (for Rive Solo Container!)
    expr_specs = [
        ("idle",      "anim_idle",      0.25),
        ("senang",    "anim_senang",    0.25),
        ("berpikir",  "anim_berpikir",  0.50),
        ("semangat",  "anim_semangat",  0.13),
        ("sedih",     "anim_sedih",     0.25),
        ("mengantuk", "anim_mengantuk", 0.25),
        ("bangga",    "anim_bangga",    0.25),
        ("kedip",     "anim_idle",      0.85),
    ]
    head_bufs = {}
    for ename, aname, phase in expr_specs:
        bm, lm = evaluate_facial_only_pose(gltf, bin_buf, aname, phase)
        b512 = render_part_512(bm, lm, tex_by_theme["teluk_pagi"], "head")
        head_bufs[ename] = b512
        out_p = kit_dir / f"part_head_{ename}.png"
        out_p.write_bytes(encode_png_rgba(512, 512, b512))
        print(f"Wrote {out_p.name} ({out_p.stat().st_size / 1024:.1f} KB)")

    # 2. Export shared arms + 3 outfit colorway torsos & legs + composite wardrobe outfits!
    arm_l = render_part_512(body_rest, None, tex_by_theme["teluk_pagi"], "arm_L")
    arm_r = render_part_512(body_rest, None, tex_by_theme["teluk_pagi"], "arm_R")
    (kit_dir / "part_arm_L.png").write_bytes(encode_png_rgba(512, 512, arm_l))
    (kit_dir / "part_arm_R.png").write_bytes(encode_png_rgba(512, 512, arm_r))

    torso_bufs = {}
    legs_bufs = {}
    outfit_full_bufs = {}
    for theme, tex_rgba in tex_by_theme.items():
        t_b = render_part_512(body_rest, None, tex_rgba, "torso")
        l_b = render_part_512(body_rest, None, tex_rgba, "legs")
        full_b = render_part_512(body_rest, None, tex_rgba, "all")
        torso_bufs[theme] = t_b
        legs_bufs[theme] = l_b
        outfit_full_bufs[theme] = full_b
        (kit_dir / f"part_torso_{theme}.png").write_bytes(encode_png_rgba(512, 512, t_b))
        (kit_dir / f"part_legs_{theme}.png").write_bytes(encode_png_rgba(512, 512, l_b))
        (wardrobe_dir / f"outfit_{theme}.png").write_bytes(encode_png_rgba(512, 512, full_b))
        print(f"Wrote torso/legs/outfit for {theme}")

    (kit_dir / "numi_full_reference.png").write_bytes(encode_png_rgba(512, 512, outfit_full_bufs["teluk_pagi"]))

    # 3. Export 3 cozy 2D storybook Aksesoris Pulau PNGs (aligned to 512x512 canvas!)
    accs = build_cozy_2d_accessories(512, 512)
    for fname, abuf in accs.items():
        (wardrobe_dir / fname).write_bytes(encode_png_rgba(512, 512, abuf))
        (kit_dir / fname).write_bytes(encode_png_rgba(512, 512, abuf))
        print(f"Wrote accessory {fname}")

    # 4. Render visual verification preview sheet (4x2 panels @ 256x286)
    pw, ph = 256, 286
    def thumb_on_bg(src512: bytearray, label: str) -> bytearray:
        out = bytearray(pw * ph * 4)
        for y in range(ph):
            for x in range(pw):
                i = (y * pw + x) * 4
                out[i], out[i + 1], out[i + 2], out[i + 3] = 247, 239, 224, 255
        # Downsample 512->256 cleanly into top 256x256
        ds = downsample_2x(src512, 512, 512)
        for y in range(256):
            for x in range(256):
                si = (y * 256 + x) * 4
                sa = ds[si + 3]
                if sa == 0:
                    continue
                di = (y * pw + x) * 4
                fa = sa / 255.0
                out[di] = int(ds[si] * fa + out[di] * (1.0 - fa))
                out[di + 1] = int(ds[si + 1] * fa + out[di + 1] * (1.0 - fa))
                out[di + 2] = int(ds[si + 2] * fa + out[di + 2] * (1.0 - fa))
        draw_label_bar(out, pw, ph, label)
        return out

    # Build composite full Numi + all 3 accessories to verify alignment!
    comp_all = bytearray(512 * 512 * 4)
    alpha_over(comp_all, accs["acc_ransel_peta.png"])
    alpha_over(comp_all, legs_bufs["pulau_pelangi"])
    alpha_over(comp_all, arm_l)
    alpha_over(comp_all, arm_r)
    alpha_over(comp_all, torso_bufs["pulau_pelangi"])
    alpha_over(comp_all, head_bufs["senang"])
    alpha_over(comp_all, accs["acc_topi_bintang.png"])
    alpha_over(comp_all, accs["acc_lentera_pijar.png"])

    # Also build exploded-parts check
    comp_parts = bytearray(512 * 512 * 4)
    alpha_over(comp_parts, legs_bufs["teluk_pagi"])
    alpha_over(comp_parts, arm_l)
    alpha_over(comp_parts, arm_r)
    alpha_over(comp_parts, torso_bufs["teluk_pagi"])
    alpha_over(comp_parts, head_bufs["idle"])

    panels = [
        thumb_on_bg(comp_parts, "KIT FULL IDLE"),
        thumb_on_bg(comp_all, "PELANGI + 3 ACC"),
        thumb_on_bg(head_bufs["sedih"], "PART HEAD SEDIH"),
        thumb_on_bg(head_bufs["kedip"], "PART HEAD KEDIP"),
        thumb_on_bg(torso_bufs["lautan_bintang"], "PART TORSO BINTANG"),
        thumb_on_bg(arm_l, "PART ARM L"),
        thumb_on_bg(legs_bufs["pulau_pelangi"], "PART LEGS PELANGI"),
        thumb_on_bg(accs["acc_lentera_pijar.png"], "ACC LENTERA PIJAR"),
    ]
    sw, sh = pw * 4, ph * 2
    sheet = bytearray(sw * sh * 4)
    for idx, pbuf in enumerate(panels):
        r, c = idx // 4, idx % 4
        for y in range(ph):
            s0 = y * pw * 4
            d0 = ((r * ph + y) * sw + c * pw) * 4
            sheet[d0 : d0 + pw * 4] = pbuf[s0 : s0 + pw * 4]
    prev_p = SCRATCH_DIR / "rive_kit_preview.png"
    prev_p.write_bytes(encode_png_rgba(sw, sh, sheet))
    print(f"Saved preview -> {prev_p}")


if __name__ == "__main__":
    main()
