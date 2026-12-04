#!/usr/bin/env python3
"""
ACNH-traced sculpted low-poly chibi 3D generator for Numi (Ticket 06 prototype).

Builds spec-compliant glTF 2.0 (.glb) assets following Ticket 03 & Ticket 06:
  - assets/models/numi_base.glb:
      * ACNH-traced ~2.45-head chibi proportions matching `numi-turnaround-v1.jpg`
      * Organic sculpted head with puffy cheeks, tapered chin, subtle integrated
        3D ACNH button nose, and concave sculpted chibi ears
      * Single seamless continuous arm-to-palm mesh per side + articulated angled
        thumb + 4 plump sculpted curled chibi fingers (ZERO wrist seam or ball hand!)
      * Organic pear/bell torso, smooth shoulder/hip junctions, continuous legs,
        chunky cuffed explorer boots
      * Layered fluffy sculpted hair (fitted cap + 16 curved cozy 3D hair locks
        revealing expressive eyebrows + prominent 3D 5-pointed golden star clip)
      * Tailored modular outfits (`outfit_vest_explorer` with seamless rolled
        sleeves/cuffs, V-neck collar, 3D knotted neckerchief, brass buttons, front
        utility pocket + wooden ruler & compass, crossbody strap, baggy cropped
        pants; `outfit_coat_poncho` with draped scalloped cape hem & cowl)
      * 24 deform bones (DEF_Hips .. DEF_Foot_R, incl. Hair_Back & Fingers L/R)
        + 3 empty sockets (`head_socket`, `back_socket`, `waist_socket`)
      * 7 skeletal animations with finger/hair secondary motion
      * Optimized ~3,800-4,300 active tris for smooth Android API 26 RAM 2 GB
  - assets/models/acc_head_star_hat.glb       (sculpted explorer hat + 3D star)
  - assets/models/acc_back_map_pack.glb       (snug leather satchel + rolled map)
  - assets/models/acc_waist_lantern_pijar.glb (sculpted brass cage lantern + Pijar)
  - assets/textures/outfit_*.png              (3x 512x512 multi-zone painterly atlases)

Pure Python stdlib only (no Blender / Pillow / numpy required).
"""

from __future__ import annotations

import json
import math
import struct
import zlib
from pathlib import Path
from typing import Callable, Dict, List, Optional, Sequence, Tuple

Vec3 = Tuple[float, float, float]
Vec2 = Tuple[float, float]
Joint4 = Tuple[int, int, int, int]
Weight4 = Tuple[float, float, float, float]


# ---------------------------------------------------------------------------
# Vector math helpers
# ---------------------------------------------------------------------------

def _vadd(a: Vec3, b: Vec3) -> Vec3:
    return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


def _vsub(a: Vec3, b: Vec3) -> Vec3:
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def _vmul(a: Vec3, s: float) -> Vec3:
    return (a[0] * s, a[1] * s, a[2] * s)


def _vdot(a: Vec3, b: Vec3) -> float:
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def _vcross(a: Vec3, b: Vec3) -> Vec3:
    return (
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    )


def _vlen(a: Vec3) -> float:
    return math.sqrt(a[0] * a[0] + a[1] * a[1] + a[2] * a[2])


def _vnorm(a: Vec3) -> Vec3:
    ln = _vlen(a)
    if ln < 1e-8:
        return (0.0, 1.0, 0.0)
    return (a[0] / ln, a[1] / ln, a[2] / ln)


def _vlerp(a: Vec3, b: Vec3, t: float) -> Vec3:
    return (
        a[0] + (b[0] - a[0]) * t,
        a[1] + (b[1] - a[1]) * t,
        a[2] + (b[2] - a[2]) * t,
    )


def _bezier3(p0: Vec3, p1: Vec3, p2: Vec3, p3: Vec3, t: float) -> Vec3:
    u = 1.0 - t
    u2 = u * u
    t2 = t * t
    return (
        u2 * u * p0[0] + 3 * u2 * t * p1[0] + 3 * u * t2 * p2[0] + t2 * t * p3[0],
        u2 * u * p0[1] + 3 * u2 * t * p1[1] + 3 * u * t2 * p2[1] + t2 * t * p3[1],
        u2 * u * p0[2] + 3 * u2 * t * p1[2] + 3 * u * t2 * p2[2] + t2 * t * p3[2],
    )


def _smoothstep(edge0: float, edge1: float, x: float) -> float:
    if abs(edge1 - edge0) < 1e-6:
        return 1.0 if x >= edge1 else 0.0
    t = max(0.0, min(1.0, (x - edge0) / (edge1 - edge0)))
    return t * t * (3.0 - 2.0 * t)


# ---------------------------------------------------------------------------
# Pure-Python PNG encoder + painterly 2D canvas
# ---------------------------------------------------------------------------

def _png_chunk(chunk_type: bytes, data: bytes) -> bytes:
    crc = zlib.crc32(chunk_type + data) & 0xFFFFFFFF
    return struct.pack(">I", len(data)) + chunk_type + data + struct.pack(">I", crc)


def encode_png_rgba(width: int, height: int, rgba: bytearray) -> bytes:
    raw = bytearray()
    stride = width * 4
    for y in range(height):
        raw.append(0)
        start = y * stride
        raw.extend(rgba[start : start + stride])
    compressed = zlib.compress(bytes(raw), level=6)
    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    return (
        b"\x89PNG\r\n\x1a\n"
        + _png_chunk(b"IHDR", ihdr)
        + _png_chunk(b"IDAT", compressed)
        + _png_chunk(b"IEND", b"")
    )


def _hash_noise(x: int, y: int, seed: int = 1337) -> float:
    n = (x * 374761393 + y * 668265263 + seed * 1442695041) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    n = n ^ (n >> 16)
    return (n & 0xFFFF) / 65535.0


class CanvasRGBA:
    def __init__(self, w: int, h: int, fill: Tuple[int, int, int, int] = (0, 0, 0, 0)):
        self.w = w
        self.h = h
        self.buf = bytearray(bytes(fill) * (w * h))

    def blend_pixel(self, x: int, y: int, r: int, g: int, b: int, a: int) -> None:
        if x < 0 or y < 0 or x >= self.w or y >= self.h or a <= 0:
            return
        idx = (y * self.w + x) * 4
        if a >= 255:
            self.buf[idx] = r
            self.buf[idx + 1] = g
            self.buf[idx + 2] = b
            self.buf[idx + 3] = 255
            return
        sa = a / 255.0
        da = self.buf[idx + 3] / 255.0
        out_a = sa + da * (1.0 - sa)
        if out_a <= 1e-6:
            return
        self.buf[idx] = int((r * sa + self.buf[idx] * da * (1.0 - sa)) / out_a)
        self.buf[idx + 1] = int((g * sa + self.buf[idx + 1] * da * (1.0 - sa)) / out_a)
        self.buf[idx + 2] = int((b * sa + self.buf[idx + 2] * da * (1.0 - sa)) / out_a)
        self.buf[idx + 3] = int(out_a * 255.0)

    def fill_painterly_rect(
        self,
        x0: int,
        y0: int,
        x1: int,
        y1: int,
        top_rgb: Tuple[int, int, int],
        bot_rgb: Tuple[int, int, int],
        grain: float = 10.0,
        seed: int = 1,
        ao_strength: float = 0.14,
    ) -> None:
        x0, x1 = max(0, x0), min(self.w, x1)
        y0, y1 = max(0, y0), min(self.h, y1)
        h_span = max(1, y1 - y0 - 1)
        for y in range(y0, y1):
            t = (y - y0) / h_span
            ao = 1.0 - ao_strength * (t * t)
            br = (top_rgb[0] * (1 - t) + bot_rgb[0] * t) * ao
            bg = (top_rgb[1] * (1 - t) + bot_rgb[1] * t) * ao
            bb = (top_rgb[2] * (1 - t) + bot_rgb[2] * t) * ao
            row_off = y * self.w * 4
            for x in range(x0, x1):
                n = (_hash_noise(x // 2, y // 2, seed) - 0.5) * grain
                n += (_hash_noise(x, y, seed + 17) - 0.5) * (grain * 0.45)
                idx = row_off + x * 4
                self.buf[idx] = max(0, min(255, int(br + n)))
                self.buf[idx + 1] = max(0, min(255, int(bg + n)))
                self.buf[idx + 2] = max(0, min(255, int(bb + n)))
                self.buf[idx + 3] = 255

    def fill_rect(
        self, x0: int, y0: int, x1: int, y1: int, col: Tuple[int, int, int, int]
    ) -> None:
        r, g, b, a = col
        for y in range(max(0, y0), min(self.h, y1)):
            for x in range(max(0, x0), min(self.w, x1)):
                self.blend_pixel(x, y, r, g, b, a)

    def fill_ellipse(
        self,
        cx: float,
        cy: float,
        rx: float,
        ry: float,
        col: Tuple[int, int, int, int],
        softness: float = 0.65,
    ) -> None:
        r, g, b, a = col
        x0 = max(0, int(cx - rx - 2))
        x1 = min(self.w - 1, int(cx + rx + 2))
        y0 = max(0, int(cy - ry - 2))
        y1 = min(self.h - 1, int(cy + ry + 2))
        for y in range(y0, y1 + 1):
            dy = (y - cy) / max(1e-3, ry)
            for x in range(x0, x1 + 1):
                dx = (x - cx) / max(1e-3, rx)
                d = math.hypot(dx, dy)
                if d <= 1.0:
                    edge = min(1.0, (1.0 - d) * min(rx, ry) * softness)
                    self.blend_pixel(x, y, r, g, b, int(a * max(0.0, edge)))

    def draw_arc(
        self,
        cx: float,
        cy: float,
        rx: float,
        ry: float,
        a0: float,
        a1: float,
        thickness: float,
        col: Tuple[int, int, int, int],
    ) -> None:
        steps = max(28, int(abs(a1 - a0) * max(rx, ry) * 1.6))
        for i in range(steps + 1):
            ang = a0 + (a1 - a0) * (i / steps)
            px = cx + math.cos(ang) * rx
            py = cy + math.sin(ang) * ry
            self.fill_ellipse(px, py, thickness, thickness, col)

    def draw_line(
        self,
        x0: float,
        y0: float,
        x1: float,
        y1: float,
        thickness: float,
        col: Tuple[int, int, int, int],
    ) -> None:
        dist = math.hypot(x1 - x0, y1 - y0)
        steps = max(10, int(dist * 1.4))
        for i in range(steps + 1):
            t = i / steps
            self.fill_ellipse(
                x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, thickness, thickness, col
            )

    def to_png(self) -> bytes:
        return encode_png_rgba(self.w, self.h, self.buf)


# ---------------------------------------------------------------------------
# Painterly Textures (Concept-Art Matched to numi-turnaround-v1.jpg!)
# ---------------------------------------------------------------------------

def make_face_atlas_png() -> bytes:
    """
    512x512 (2 cols x 4 rows) warm storybook Numi face expression atlas
    closely proportioned to `numi-turnaround-v1.jpg`:
      - LARGE expressive warm chestnut-amber eyes with outer ivory sclera corner
      - Thick softly arched warm-brown eyebrows sitting cleanly right above eyes
      - Generous rosy-coral cheek blush under outer eyes
      - Sweet expressive mouth sitting snugly below the delicate 3D button nose
    """
    c = CanvasRGBA(512, 512, (0, 0, 0, 0))
    espresso = (58, 34, 24, 255)
    iris_mid = (128, 74, 36, 255)
    iris_warm = (206, 142, 62, 255)
    brow_col = (68, 42, 30, 255)
    sclera = (255, 249, 240, 245)
    white = (255, 253, 247, 255)
    blush = (232, 124, 100, 145)
    blush_stroke = (214, 98, 76, 125)
    tongue = (238, 124, 114, 255)

    specs = [
        (0, 0, "senang"),
        (1, 0, "berpikir"),
        (0, 1, "semangat"),
        (1, 1, "sedih"),
        (0, 2, "mengantuk"),
        (1, 2, "bangga"),
        (0, 3, "kedip"),
        (1, 3, "bicara"),
    ]

    for col, row, name in specs:
        ox = col * 256
        oy = row * 128
        cx = ox + 128
        # Big storybook eyes filling the mid-lower face (matches concept art!)
        eye_y = oy + 62
        eye_dx = 54
        mouth_y = oy + 104

        # Soft coral cheek blush positioned right below outer eye corners
        for side in (-1, 1):
            bx = cx + side * 80
            by = oy + 88
            c.fill_ellipse(bx, by, 26, 12, blush, softness=0.14)
            c.draw_line(bx - 7, by + 2, bx - 2, by - 3, 1.5, blush_stroke)
            c.draw_line(bx + 2, by + 2, bx + 7, by - 3, 1.5, blush_stroke)

        for side in (-1, 1):
            ex = cx + side * eye_dx
            if name == "bangga":
                c.draw_arc(ex, eye_y + 7, 24, 16, math.pi + 0.14, 2 * math.pi - 0.14, 5.2, espresso)
            elif name in ("mengantuk", "kedip"):
                c.draw_arc(ex, eye_y + 2, 24, 11, 0.12, math.pi - 0.12, 5.0, espresso)
            else:
                # Generous large storybook chibi eyes (~30% bigger than v2!)
                rx = 24.5 if name == "semangat" else 22.5
                ry = 26.5 if name == "semangat" else 24.5
                # Visible warm-ivory outer sclera crescent (exact numi-turnaround-v1.jpg look!)
                c.fill_ellipse(ex + side * 4.5, eye_y + 2.0, rx + 3.0, ry * 0.92, sclera)
                # Rich dark espresso eye body
                c.fill_ellipse(ex - side * 1.0, eye_y, rx, ry, espresso)
                # Chestnut mid-iris
                c.fill_ellipse(ex - side * 1.0, eye_y + 4.0, rx * 0.80, ry * 0.74, iris_mid)
                # Warm golden-amber lower iris crescent
                c.fill_ellipse(ex - side * 1.0, eye_y + 9.5, rx * 0.60, ry * 0.44, iris_warm)
                # Deep espresso pupil
                c.fill_ellipse(ex - side * 1.5, eye_y - 1.5, rx * 0.45, ry * 0.46, espresso)
                # Plush upper lash line arching softly over top of eye
                c.draw_arc(ex, eye_y - 1.5, rx + 2.5, ry + 0.5, math.pi + 0.18, 2 * math.pi - 0.18, 3.8, espresso)
                # Crisp dual white catchlights (big upper highlight + warm lower sparkle)
                gx = -7.0 if name != "berpikir" else 6.5
                gy = -8.0 if name != "berpikir" else -8.5
                c.fill_ellipse(ex + gx, eye_y + gy, 6.8, 6.8, white)
                c.fill_ellipse(ex - gx * 0.72, eye_y + 9.5, 3.2, 3.2, white)
                if name == "semangat":
                    c.fill_ellipse(ex + gx * 0.1, eye_y - 14.0, 3.0, 3.0, white)

            # Thick warm expressive eyebrows sitting neatly above the large eyes
            if name in ("senang", "kedip", "bicara"):
                c.draw_arc(ex, eye_y - 29, 20, 8, math.pi + 0.22, 2 * math.pi - 0.22, 5.0, brow_col)
            elif name in ("semangat", "bangga"):
                c.draw_arc(ex, eye_y - 33, 21, 10, math.pi + 0.18, 2 * math.pi - 0.18, 5.0, brow_col)
            elif name == "sedih":
                c.draw_line(ex - side * 18, eye_y - 34, ex + side * 16, eye_y - 25, 5.0, brow_col)
            elif name == "berpikir":
                if side == -1:
                    c.draw_line(ex - 18, eye_y - 30, ex + 17, eye_y - 33, 5.0, brow_col)
                else:
                    c.draw_arc(ex, eye_y - 35, 19, 9, math.pi + 0.22, 2 * math.pi - 0.22, 5.0, brow_col)
            elif name == "mengantuk":
                c.draw_arc(ex, eye_y - 25, 19, 6, math.pi + 0.25, 2 * math.pi - 0.25, 4.5, brow_col)

        # Sweet cozy storybook mouth positioned neatly below nose
        if name in ("senang", "kedip"):
            c.draw_arc(cx, mouth_y - 6, 20, 10, 0.20, math.pi - 0.20, 3.4, espresso)
        elif name in ("semangat", "bangga"):
            c.fill_ellipse(cx, mouth_y, 19, 11, espresso)
            c.fill_rect(cx - 24, mouth_y - 14, cx + 24, mouth_y - 2, (0, 0, 0, 0))
            c.fill_ellipse(cx, mouth_y + 5, 10.5, 5.2, tongue)
            c.draw_arc(cx, mouth_y - 2, 20, 11, 0.08, math.pi - 0.08, 3.0, espresso)
        elif name == "berpikir":
            c.draw_arc(cx + 6, mouth_y + 1, 11, 5, math.pi + 0.2, 2 * math.pi - 0.2, 3.2, espresso)
        elif name == "sedih":
            c.draw_arc(cx, mouth_y + 8, 16, 8.5, math.pi + 0.25, 2 * math.pi - 0.25, 3.4, espresso)
        elif name == "mengantuk":
            c.fill_ellipse(cx, mouth_y + 1, 8.0, 9.5, espresso)
            c.fill_ellipse(cx, mouth_y + 4, 4.8, 4.0, tongue)
        elif name == "bicara":
            c.fill_ellipse(cx, mouth_y, 13.0, 10.0, espresso)
            c.fill_ellipse(cx, mouth_y + 4, 7.2, 4.5, tongue)

    return c.to_png()


def make_skin_png() -> bytes:
    """
    256x256 seamless warm storybook skin gradient (NO abrupt seams at wrists!):
      v in [0.00..0.78]: continuous smooth warm tan-peach skin gently warming
                         toward soft peachy fingertips at v~0.76
      v in [0.80..1.00]: warm shaded inner-ear hollow tone
    """
    c = CanvasRGBA(256, 256)
    # Continuous smooth skin gradient from crown/upper limb (v=0) -> fingertips (v=0.78)
    c.fill_painterly_rect(0, 0, 256, 156, (240, 194, 154), (232, 180, 138), grain=7.5, seed=11, ao_strength=0.04)
    c.fill_painterly_rect(0, 156, 256, 204, (232, 180, 138), (228, 166, 128), grain=7.0, seed=13, ao_strength=0.04)
    # Soft crown highlight
    c.fill_ellipse(128, 30, 112, 28, (248, 210, 174, 60), softness=0.08)
    # Inner ear hollow tone (v >= 0.82)
    c.fill_painterly_rect(0, 204, 256, 256, (192, 132, 96), (162, 106, 76), grain=8.0, seed=15, ao_strength=0.10)
    return c.to_png()


def make_boots_png() -> bytes:
    c = CanvasRGBA(256, 256)
    c.fill_painterly_rect(0, 0, 256, 76, (128, 92, 66), (104, 72, 50), grain=12.0, seed=19, ao_strength=0.12)
    c.fill_painterly_rect(0, 76, 256, 200, (108, 74, 52), (82, 54, 38), grain=13.0, seed=21, ao_strength=0.14)
    for x in range(8, 256, 18):
        c.fill_ellipse(x, 74, 3.0, 2.2, (192, 148, 102, 200))
        c.fill_ellipse(x, 194, 3.0, 2.2, (168, 126, 86, 185))
    for y in (106, 124, 142):
        c.draw_line(110, y, 146, y, 3.0, (176, 132, 88, 225))
    c.fill_painterly_rect(0, 200, 256, 256, (66, 46, 36), (48, 32, 24), grain=10.0, seed=25, ao_strength=0.10)
    return c.to_png()


def make_hair_png() -> bytes:
    c = CanvasRGBA(256, 256)
    c.fill_painterly_rect(0, 0, 256, 215, (86, 56, 44), (56, 36, 28), grain=11.0, seed=23, ao_strength=0.14)
    for x in range(12, 256, 22):
        c.fill_ellipse(x, 68, 7, 50, (122, 82, 64, 75), softness=0.25)
    c.fill_rect(0, 178, 256, 215, (42, 26, 22, 90))
    # Bright warm golden 3D star clip zone (v in [0.84..1.00])
    c.fill_painterly_rect(0, 215, 256, 256, (255, 204, 88), (234, 158, 44), grain=6.0, seed=27, ao_strength=0.05)
    return c.to_png()


def make_outfit_png(variant: str) -> bytes:
    """
    512x512 multi-zone painterly outfit atlas:
      Zone A (v: 0.00..0.44): Vest / poncho fabric
      Zone B (v: 0.44..0.60): Cream striped rolled-sleeve shirt & collar
      Zone C (v: 0.60..0.72): Ochre neckerchief + brass buttons
      Zone D (v: 0.72..0.84): Left half leather strap | Right half pocket canvas
      Zone E (v: 0.84..1.00): Baggy cropped explorer pants
    """
    c = CanvasRGBA(512, 512)
    if variant == "teluk_pagi":
        c.fill_painterly_rect(0, 0, 512, 225, (108, 152, 148), (74, 114, 114), grain=12.0, seed=31, ao_strength=0.14)
        for x in range(10, 512, 20):
            c.fill_ellipse(x, 210, 3.0, 2.5, (164, 198, 190, 180))
        c.fill_painterly_rect(0, 225, 512, 307, (248, 238, 216), (228, 214, 188), grain=9.0, seed=33, ao_strength=0.10)
        for x in range(0, 512, 18):
            c.fill_rect(x, 225, x + 5, 307, (214, 196, 166, 90))
        c.fill_rect(0, 286, 512, 307, (206, 188, 158, 110))
        c.fill_painterly_rect(0, 307, 512, 368, (232, 176, 80), (190, 134, 52), grain=9.0, seed=35, ao_strength=0.11)
        c.fill_painterly_rect(0, 368, 256, 430, (134, 88, 58), (98, 62, 40), grain=12.0, seed=37, ao_strength=0.12)
        c.fill_painterly_rect(256, 368, 512, 430, (92, 136, 132), (68, 106, 104), grain=12.0, seed=38, ao_strength=0.14)
        for x in range(266, 506, 18):
            c.fill_ellipse(x, 376, 2.5, 2.5, (166, 202, 194, 180))
        c.fill_painterly_rect(0, 430, 512, 512, (152, 146, 104), (118, 112, 78), grain=12.0, seed=39, ao_strength=0.15)
        for x in range(12, 512, 22):
            c.fill_ellipse(x, 498, 3.0, 2.2, (186, 180, 138, 165))
    elif variant == "pulau_pelangi":
        c.fill_painterly_rect(0, 0, 512, 225, (236, 116, 92), (196, 78, 68), grain=12.0, seed=41, ao_strength=0.14)
        for y_band, col in [
            (118, (252, 208, 96, 225)),
            (148, (88, 194, 232, 220)),
            (178, (64, 186, 142, 220)),
        ]:
            c.fill_rect(0, y_band, 512, y_band + 22, col)
        c.fill_painterly_rect(0, 225, 512, 307, (254, 244, 222), (236, 220, 192), grain=9.0, seed=43, ao_strength=0.10)
        for x in range(0, 512, 18):
            c.fill_rect(x, 225, x + 5, 307, (242, 186, 146, 85))
        c.fill_painterly_rect(0, 307, 512, 368, (64, 184, 188), (40, 138, 146), grain=9.0, seed=45, ao_strength=0.11)
        c.fill_painterly_rect(0, 368, 256, 430, (152, 98, 60), (112, 68, 40), grain=12.0, seed=47, ao_strength=0.12)
        c.fill_painterly_rect(256, 368, 512, 430, (218, 96, 78), (180, 68, 58), grain=12.0, seed=48, ao_strength=0.14)
        c.fill_painterly_rect(0, 430, 512, 512, (64, 136, 148), (42, 98, 112), grain=12.0, seed=49, ao_strength=0.15)
    else:
        c.fill_painterly_rect(0, 0, 512, 225, (52, 70, 136), (30, 42, 94), grain=12.0, seed=51, ao_strength=0.14)
        for i in range(30):
            sx = int(_hash_noise(i, 3, 99) * 484) + 14
            sy = int(_hash_noise(i, 9, 99) * 185) + 16
            c.fill_ellipse(sx, sy, 6.5, 6.5, (255, 222, 126, 225))
            c.fill_ellipse(sx, sy, 3.0, 3.0, (255, 252, 232, 255))
        c.fill_rect(0, 198, 512, 214, (242, 188, 90, 225))
        c.fill_painterly_rect(0, 225, 512, 307, (244, 240, 228), (222, 218, 204), grain=9.0, seed=53, ao_strength=0.10)
        for x in range(0, 512, 18):
            c.fill_rect(x, 225, x + 5, 307, (176, 188, 218, 85))
        c.fill_painterly_rect(0, 307, 512, 368, (246, 192, 92), (206, 146, 52), grain=9.0, seed=55, ao_strength=0.11)
        c.fill_painterly_rect(0, 368, 256, 430, (112, 74, 52), (78, 50, 34), grain=12.0, seed=57, ao_strength=0.12)
        c.fill_painterly_rect(256, 368, 512, 430, (44, 58, 118), (28, 38, 84), grain=12.0, seed=58, ao_strength=0.14)
        c.fill_painterly_rect(0, 430, 512, 512, (56, 68, 108), (38, 46, 78), grain=12.0, seed=59, ao_strength=0.15)
    return c.to_png()


def make_prop_png(kind: str) -> bytes:
    c = CanvasRGBA(256, 256)
    if kind == "star_hat":
        c.fill_painterly_rect(0, 0, 256, 142, (226, 174, 96), (184, 132, 64), grain=14.0, seed=61)
        c.fill_painterly_rect(0, 142, 256, 200, (56, 148, 152), (38, 108, 114), grain=10.0, seed=62)
        c.fill_painterly_rect(0, 200, 256, 256, (255, 212, 96), (228, 162, 48), grain=8.0, seed=63)
    elif kind == "map_pack":
        c.fill_painterly_rect(0, 0, 256, 88, (248, 234, 198), (222, 202, 160), grain=11.0, seed=71)
        c.draw_line(16, 44, 240, 44, 2.0, (176, 142, 98, 160))
        c.fill_painterly_rect(0, 88, 256, 210, (148, 96, 62), (104, 64, 42), grain=15.0, seed=72)
        for x in range(10, 256, 20):
            c.fill_ellipse(x, 198, 2.5, 2.0, (206, 162, 112, 185))
        c.fill_painterly_rect(0, 210, 256, 256, (238, 180, 82), (176, 124, 46), grain=9.0, seed=73)
    else:  # lantern_pijar
        c.fill_painterly_rect(0, 0, 256, 78, (154, 110, 54), (108, 74, 34), grain=11.0, seed=81)
        c.fill_painterly_rect(0, 78, 256, 192, (255, 232, 134), (242, 174, 64), grain=7.0, seed=82, ao_strength=0.06)
        c.fill_ellipse(128, 135, 86, 46, (255, 248, 196, 170), softness=0.06)
        c.fill_painterly_rect(0, 192, 256, 256, (255, 255, 232), (255, 236, 148), grain=4.0, seed=83, ao_strength=0.02)
    return c.to_png()


# ---------------------------------------------------------------------------
# Organic Low-Poly Mesh Builder (Spline Lofts + Smooth Normals + Auto-Winding)
# ---------------------------------------------------------------------------

class MeshBuilder:
    def __init__(self, skinned: bool = True):
        self.skinned = skinned
        self.positions: List[Vec3] = []
        self.normals: List[Vec3] = []
        self.uvs: List[Vec2] = []
        self.joints: List[Joint4] = []
        self.weights: List[Weight4] = []
        self.indices: List[int] = []

    def add_vert(
        self,
        p: Vec3,
        n: Vec3,
        uv: Vec2,
        j: Joint4 = (0, 0, 0, 0),
        w: Weight4 = (1.0, 0.0, 0.0, 0.0),
    ) -> int:
        idx = len(self.positions)
        self.positions.append(p)
        self.normals.append(_vnorm(n))
        self.uvs.append(uv)
        if self.skinned:
            self.joints.append(j)
            s = sum(w) or 1.0
            self.weights.append((w[0] / s, w[1] / s, w[2] / s, w[3] / s))
        return idx

    def _add_tri_oriented(self, i0: int, i1: int, i2: int) -> None:
        p0, p1, p2 = self.positions[i0], self.positions[i1], self.positions[i2]
        fn = _vcross(_vsub(p1, p0), _vsub(p2, p0))
        if _vlen(fn) < 1e-11:
            return
        avg_n = _vadd(_vadd(self.normals[i0], self.normals[i1]), self.normals[i2])
        if _vdot(fn, avg_n) >= 0.0:
            self.indices.extend([i0, i1, i2])
        else:
            self.indices.extend([i0, i2, i1])

    def add_grid_surface(
        self,
        grid_pts: List[List[Vec3]],
        grid_uvs: List[List[Vec2]],
        joint_fn: Callable[[float, float, float], Tuple[Joint4, Weight4]],
        wrap_u: bool = True,
        cap_start: bool = False,
        cap_end: bool = False,
        outward_ref: Optional[List[Vec3]] = None,
    ) -> None:
        nv = len(grid_pts)
        nu = len(grid_pts[0])
        if nv < 2 or nu < 3:
            return

        ring_centers = outward_ref or [
            (
                sum(p[0] for p in row[:-1]) / max(1, nu - 1) if wrap_u else sum(p[0] for p in row) / nu,
                sum(p[1] for p in row[:-1]) / max(1, nu - 1) if wrap_u else sum(p[1] for p in row) / nu,
                sum(p[2] for p in row[:-1]) / max(1, nu - 1) if wrap_u else sum(p[2] for p in row) / nu,
            )
            for row in grid_pts
        ]

        normals: List[List[Vec3]] = []
        for iv in range(nv):
            row_n: List[Vec3] = []
            for iu in range(nu):
                p = grid_pts[iv][iu]
                if wrap_u:
                    pu_prev = grid_pts[iv][(iu - 1) % (nu - 1)]
                    pu_next = grid_pts[iv][(iu + 1) % (nu - 1)]
                else:
                    pu_prev = grid_pts[iv][max(0, iu - 1)]
                    pu_next = grid_pts[iv][min(nu - 1, iu + 1)]
                tu = _vsub(pu_next, pu_prev)
                pv_prev = grid_pts[max(0, iv - 1)][iu]
                pv_next = grid_pts[min(nv - 1, iv + 1)][iu]
                tv = _vsub(pv_next, pv_prev)

                n = _vcross(tv, tu)
                rad = _vsub(p, ring_centers[iv])
                if _vlen(n) < 1e-7:
                    n = rad if _vlen(rad) > 1e-7 else (0.0, 1.0, 0.0)
                elif _vlen(rad) > 1e-6 and _vdot(n, rad) < 0.0:
                    n = _vmul(n, -1.0)
                row_n.append(_vnorm(n))
            normals.append(row_n)

        base = len(self.positions)
        for iv in range(nv):
            for iu in range(nu):
                p = grid_pts[iv][iu]
                j, w = joint_fn(p[0], p[1], p[2])
                self.add_vert(p, normals[iv][iu], grid_uvs[iv][iu], j, w)

        for iv in range(nv - 1):
            for iu in range(nu - 1):
                a = base + iv * nu + iu
                b = a + 1
                c = a + nu
                d = c + 1
                self._add_tri_oriented(a, c, b)
                self._add_tri_oriented(b, c, d)

        if cap_start:
            c0 = ring_centers[0]
            axis = _vnorm(_vsub(ring_centers[0], ring_centers[1]))
            j, w = joint_fn(*c0)
            uv_mid = ((grid_uvs[0][0][0] + grid_uvs[0][-1][0]) * 0.5, grid_uvs[0][0][1])
            c_idx = self.add_vert(c0, axis, uv_mid, j, w)
            for iu in range(nu - 1):
                self._add_tri_oriented(c_idx, base + iu, base + iu + 1)

        if cap_end:
            c1 = ring_centers[-1]
            axis = _vnorm(_vsub(ring_centers[-1], ring_centers[-2]))
            j, w = joint_fn(*c1)
            uv_mid = ((grid_uvs[-1][0][0] + grid_uvs[-1][-1][0]) * 0.5, grid_uvs[-1][0][1])
            c_idx = self.add_vert(c1, axis, uv_mid, j, w)
            last_row = base + (nv - 1) * nu
            for iu in range(nu - 1):
                self._add_tri_oriented(c_idx, last_row + iu, last_row + iu + 1)

    def add_spline_tube(
        self,
        centers: List[Vec3],
        rx_list: List[float],
        rz_list: List[float],
        segs_u: int,
        joint_fn: Callable[[float, float, float], Tuple[Joint4, Weight4]],
        uv_box: Tuple[float, float, float, float] = (0.0, 0.0, 1.0, 1.0),
        cap_start: bool = True,
        cap_end: bool = True,
        profile_fn: Optional[Callable[[float, float], Tuple[float, float]]] = None,
        ref_up: Vec3 = (0.0, 0.0, 1.0),
    ) -> None:
        n_rings = len(centers)
        u0, v0, u1, v1 = uv_box

        tangents: List[Vec3] = []
        for i in range(n_rings):
            if i == 0:
                t = _vnorm(_vsub(centers[1], centers[0]))
            elif i == n_rings - 1:
                t = _vnorm(_vsub(centers[-1], centers[-2]))
            else:
                t = _vnorm(_vsub(centers[i + 1], centers[i - 1]))
            tangents.append(t)

        t0 = tangents[0]
        ref = ref_up if abs(_vdot(t0, ref_up)) < 0.92 else (1.0, 0.0, 0.0)
        right = _vnorm(_vcross(ref, t0))
        fwd = _vnorm(_vcross(t0, right))

        grid_pts: List[List[Vec3]] = []
        grid_uvs: List[List[Vec2]] = []

        for i in range(n_rings):
            ti = tangents[i]
            if i > 0:
                proj = _vsub(right, _vmul(ti, _vdot(right, ti)))
                if _vlen(proj) > 1e-5:
                    right = _vnorm(proj)
                fwd = _vnorm(_vcross(ti, right))

            c = centers[i]
            rx = rx_list[i]
            rz = rz_list[i]
            tv = i / max(1, n_rings - 1)
            row_pts: List[Vec3] = []
            row_uvs: List[Vec2] = []
            for iu in range(segs_u + 1):
                tu = iu / segs_u
                ang = tu * 2.0 * math.pi
                if profile_fn is not None:
                    lx, lz = profile_fn(ang, tv)
                else:
                    lx, lz = math.cos(ang), math.sin(ang)
                p = _vadd(c, _vadd(_vmul(right, lx * rx), _vmul(fwd, lz * rz)))
                row_pts.append(p)
                row_uvs.append((u0 + tu * (u1 - u0), v0 + tv * (v1 - v0)))
            grid_pts.append(row_pts)
            grid_uvs.append(row_uvs)

        self.add_grid_surface(
            grid_pts,
            grid_uvs,
            joint_fn,
            wrap_u=True,
            cap_start=cap_start,
            cap_end=cap_end,
            outward_ref=centers,
        )

    def add_ellipsoid(
        self,
        center: Vec3,
        radii: Vec3,
        segs_u: int,
        segs_v: int,
        joint_fn: Callable[[float, float, float], Tuple[Joint4, Weight4]],
        uv_box: Tuple[float, float, float, float] = (0.0, 0.0, 1.0, 1.0),
    ) -> None:
        u0, v0, u1, v1 = uv_box
        cx, cy, cz = center
        rx, ry, rz = radii
        base = len(self.positions)
        for iv in range(segs_v + 1):
            tv = iv / segs_v
            phi = tv * math.pi
            sp, cp = math.sin(phi), math.cos(phi)
            for iu in range(segs_u + 1):
                tu = iu / segs_u
                theta = tu * 2.0 * math.pi
                st, ct = math.sin(theta), math.cos(theta)
                nx, ny, nz = sp * st, cp, sp * ct
                px, py, pz = cx + rx * nx, cy + ry * ny, cz + rz * nz
                j, w = joint_fn(px, py, pz)
                self.add_vert(
                    (px, py, pz),
                    (nx / max(1e-4, rx), ny / max(1e-4, ry), nz / max(1e-4, rz)),
                    (u0 + tu * (u1 - u0), v0 + tv * (v1 - v0)),
                    j,
                    w,
                )
        stride = segs_u + 1
        for iv in range(segs_v):
            for iu in range(segs_u):
                a = base + iv * stride + iu
                b = a + 1
                c = a + stride
                d = c + 1
                self.indices.extend([a, c, b, b, c, d])

    def add_star_prism(
        self,
        center: Vec3,
        right: Vec3,
        up: Vec3,
        fwd: Vec3,
        r_outer: float,
        r_inner: float,
        half_depth: float,
        joint_fn: Callable[[float, float, float], Tuple[Joint4, Weight4]],
        uv_box: Tuple[float, float, float, float],
    ) -> None:
        u0, v0, u1, v1 = uv_box
        um, vm = (u0 + u1) * 0.5, (v0 + v1) * 0.5
        right, up, fwd = _vnorm(right), _vnorm(up), _vnorm(fwd)

        p_fc = _vadd(center, _vmul(fwd, half_depth * 1.45))
        p_bc = _vadd(center, _vmul(fwd, -half_depth * 1.25))
        jf, wf = joint_fn(*p_fc)
        jb, wb = joint_fn(*p_bc)
        idx_fc = self.add_vert(p_fc, fwd, (um, vm), jf, wf)
        idx_bc = self.add_vert(p_bc, _vmul(fwd, -1.0), (um, vm), jb, wb)

        n_pts = 10
        f_ring: List[int] = []
        b_ring: List[int] = []
        for k in range(n_pts):
            ang = math.pi * 0.5 + k * (math.pi / 5.0)
            r = r_outer if k % 2 == 0 else r_inner
            rad_dir = _vadd(_vmul(right, math.cos(ang)), _vmul(up, math.sin(ang)))
            pf = _vadd(center, _vadd(_vmul(rad_dir, r), _vmul(fwd, half_depth * 0.45)))
            pb = _vadd(center, _vadd(_vmul(rad_dir, r), _vmul(fwd, -half_depth * 0.45)))
            uv = (u0 + (0.5 + 0.45 * math.cos(ang)) * (u1 - u0), v0 + (0.5 - 0.45 * math.sin(ang)) * (v1 - v0))
            j1, w1 = joint_fn(*pf)
            j2, w2 = joint_fn(*pb)
            f_ring.append(self.add_vert(pf, _vnorm(_vadd(rad_dir, _vmul(fwd, 0.8))), uv, j1, w1))
            b_ring.append(self.add_vert(pb, _vnorm(_vadd(rad_dir, _vmul(fwd, -0.8))), uv, j2, w2))

        for k in range(n_pts):
            kn = (k + 1) % n_pts
            self._add_tri_oriented(idx_fc, f_ring[k], f_ring[kn])
            self._add_tri_oriented(idx_bc, b_ring[kn], b_ring[k])
            self._add_tri_oriented(f_ring[k], b_ring[k], f_ring[kn])
            self._add_tri_oriented(f_ring[kn], b_ring[k], b_ring[kn])


# ---------------------------------------------------------------------------
# ACNH-Traced + Numi Concept Sculpt Functions (Refined v3 — Head/Hair Match)
# ---------------------------------------------------------------------------

HEAD_CENTER: Vec3 = (0.0, 0.785, 0.0)


def acnh_head_surface(phi: float, theta: float, include_nose: bool = True) -> Vec3:
    """
    Parametric ACNH-traced wide squishy chibi head matching `numi-turnaround-v1.jpg`:
      - Wide cozy cushion cranium (rx=0.204, ry=0.162, rz=0.188 => 1.26:1 ratio!)
      - Seated snugly onto collar/neck (chin at y~0.623, no long neck gap)
      - Puffy lower ACNH cheeks & short soft rounded chin
      - Delicate high-perched 3D ACNH button nose (0.0115 protrusion)
    """
    sp, cp = math.sin(phi), math.cos(phi)
    st, ct = math.sin(theta), math.cos(theta)

    rx, ry, rz = 0.204, 0.162, 0.188

    # Puffy lower ACNH cheeks (classic chubby soft chibi cheek width!)
    cheek_band = math.exp(-((phi - math.radians(104.0)) / math.radians(28.0)) ** 2)
    rx *= 1.0 + 0.095 * cheek_band
    front_cheek = max(0.0, ct) * cheek_band * (abs(st) ** 0.65)
    rz *= 1.0 + 0.050 * front_cheek

    # Soft crown rounding & short cozy chin taper
    crown_band = math.exp(-((phi - math.radians(44.0)) / math.radians(28.0)) ** 2)
    rx *= 1.0 - 0.025 * crown_band
    chin_t = _smoothstep(math.radians(134.0), math.radians(174.0), phi)
    rx *= 1.0 - 0.14 * chin_t
    rz *= 1.0 - 0.10 * chin_t

    # Gentle face-plane flattening so big eyes sit naturally without bulging
    d_face = math.hypot((phi - math.radians(96.0)) / math.radians(34.0), theta / math.radians(52.0))
    if d_face < 1.0 and ct > 0.2:
        flat = (1.0 - d_face * d_face) ** 2
        rz -= 0.007 * flat

    px = HEAD_CENTER[0] + rx * sp * st
    py = HEAD_CENTER[1] + ry * cp
    pz = HEAD_CENTER[2] + rz * sp * ct

    # Delicate petite 3D ACNH button nose right between lower inner eyes!
    if include_nose and ct > 0.55:
        d_phi = (phi - math.radians(101.0)) / math.radians(7.2)
        d_th = theta / math.radians(7.8)
        if d_phi > 0:
            d_th *= 0.86
        d2 = d_phi * d_phi + d_th * d_th
        if d2 < 2.2:
            bump = math.exp(-d2 * 1.7) * 0.0115
            pz += bump
            py += bump * 0.08

    return (px, py, pz)


def build_acnh_head_and_ears(
    body: MeshBuilder,
    head_joint_fn: Callable[[float, float, float], Tuple[Joint4, Weight4]],
    neck_head_blend_fn: Callable[[float, float, float], Tuple[Joint4, Weight4]],
) -> None:
    segs_u = 20
    segs_v = 13
    grid_pts: List[List[Vec3]] = []
    grid_uvs: List[List[Vec2]] = []
    outward_ref: List[Vec3] = []

    for iv in range(segs_v + 1):
        tv = iv / segs_v
        phi = math.radians(3.0 + tv * 174.0)
        row_pts: List[Vec3] = []
        row_uvs: List[Vec2] = []
        for iu in range(segs_u + 1):
            tu = iu / segs_u
            theta = (tu - 0.5) * 2.0 * math.pi
            p = acnh_head_surface(phi, theta, include_nose=True)
            row_pts.append(p)
            row_uvs.append((tu, tv * 0.55))
        grid_pts.append(row_pts)
        grid_uvs.append(row_uvs)
        outward_ref.append(HEAD_CENTER)

    body.add_grid_surface(
        grid_pts, grid_uvs, neck_head_blend_fn,
        wrap_u=True, cap_start=True, cap_end=True, outward_ref=outward_ref,
    )

    # Chunky cozy ACNH rounded-D ears at lower cheek/eye level (matches concept!)
    for side in (-1.0, 1.0):
        ear_base = (side * 0.198, 0.748, 0.002)
        ear_out = _vnorm((side * 0.96, 0.06, -0.16))
        ear_up = _vnorm((-side * 0.06, 0.99, 0.04))
        ear_fwd = _vnorm(_vcross(ear_up, _vmul(ear_out, side)))

        ring_specs = [
            (0.000, 0.030, 0.044, 0.000, 0.40),
            (0.024, 0.038, 0.052, 0.002, 0.32),
            (0.040, 0.034, 0.046, 0.003, 0.28),
            (0.043, 0.022, 0.032, -0.002, 0.86),
            (0.028, 0.014, 0.020, -0.008, 0.94),
        ]
        e_pts, e_uvs, e_ref = [], [], []
        eu = 8
        for d_out, rf, ru, zc, v_uv in ring_specs:
            rc = _vadd(ear_base, _vmul(ear_out, d_out))
            rp, ru_l = [], []
            for iu in range(eu + 1):
                tu = iu / eu
                ang = tu * 2.0 * math.pi
                ca, sa = math.cos(ang), math.sin(ang)
                lobe = 1.0 + 0.10 * sa
                pt = _vadd(rc, _vadd(_vmul(ear_fwd, ca * rf * lobe + zc), _vmul(ear_up, sa * ru)))
                rp.append(pt)
                use_v = v_uv if (ca > -0.1 or v_uv < 0.8) else 0.40
                ru_l.append((tu, use_v))
            e_pts.append(rp)
            e_uvs.append(ru_l)
            e_ref.append(_vadd(ear_base, _vmul(ear_out, d_out * 0.6)))

        body.add_grid_surface(
            e_pts, e_uvs, head_joint_fn,
            wrap_u=True, cap_start=False, cap_end=True, outward_ref=e_ref,
        )


def build_face_decal_patch(
    face: MeshBuilder,
    head_joint_idx: int,
    segs_u: int = 12,
    segs_v: int = 7,
) -> None:
    """Generous wide face patch matching big chibi eyes + short cozy chin."""
    base = len(face.positions)
    for iv in range(segs_v + 1):
        tv = iv / segs_v
        # Spans warmly from eyebrows (phi=69 deg) down close to cozy chin (phi=137 deg)
        phi = math.radians(69.0 + tv * 68.0)
        for iu in range(segs_u + 1):
            tu = iu / segs_u
            # Wide horizontal sweep across cheeks (-54..+54 deg)
            theta = math.radians(-54.0 + tu * 108.0)
            p_base = acnh_head_surface(phi, theta, include_nose=False)
            n = _vnorm(_vsub(p_base, HEAD_CENTER))
            p = _vadd(p_base, _vmul(n, 0.0055))
            face.add_vert(p, n, (tu * 0.5, tv * 0.25), (head_joint_idx, 0, 0, 0), (1.0, 0.0, 0.0, 0.0))
    stride = segs_u + 1
    for iv in range(segs_v):
        for iu in range(segs_u):
            a = base + iv * stride + iu
            b, c, d = a + 1, a + stride, a + stride + 1
            face._add_tri_oriented(a, c, b)
            face._add_tri_oriented(b, c, d)


def build_organic_arm_and_sculpted_hand(
    body: MeshBuilder,
    side: float,
    sfx: str,
    bone_joint_idx: Dict[str, int],
) -> None:
    """
    SINGLE seamless continuous grid from shoulder socket -> deltoid -> elbow ->
    forearm -> wrist -> sculpted flattened palm (ZERO wrist seam!), plus
    articulated angled thumb + 4 plump sculpted curled chibi fingers!
    """
    j_chest = bone_joint_idx["DEF_Chest"]
    j_sh = bone_joint_idx[f"DEF_Shoulder_{sfx}"]
    j_ua = bone_joint_idx[f"DEF_UpperArm_{sfx}"]
    j_la = bone_joint_idx[f"DEF_LowerArm_{sfx}"]
    j_ha = bone_joint_idx[f"DEF_Hand_{sfx}"]
    j_fi = bone_joint_idx[f"DEF_Fingers_{sfx}"]

    # Deeper shoulder root inside ribcage -> zero shoulder notch!
    p_sh_in = (side * 0.072, 0.564, -0.004)
    p_sh = (side * 0.136, 0.556, -0.002)
    p_el = (side * 0.210, 0.448, 0.008)
    p_wr = (side * 0.258, 0.358, 0.024)
    p_palm = (side * 0.274, 0.322, 0.030)

    # Local anatomical hand frame
    h_down = _vnorm(_vsub(p_palm, p_wr))
    h_palm_in = _vnorm((-side * 0.88, -0.10, 0.46))
    h_thumb_fwd = _vnorm(_vcross(h_palm_in, h_down))
    if h_thumb_fwd[2] < 0.0:
        h_thumb_fwd = _vmul(h_thumb_fwd, -1.0)
    h_palm_in = _vnorm(_vcross(h_down, h_thumb_fwd))
    if h_palm_in[0] * (-side) < 0.0:
        h_palm_in = _vmul(h_palm_in, -1.0)

    def arm_palm_weight(x: float, y: float, z: float) -> Tuple[Joint4, Weight4]:
        if y >= 0.545:
            t = _smoothstep(0.08, 0.155, abs(x))
            return ((j_chest, j_sh, j_ua, 0), ((1.0 - t) * 0.65, 0.35, t * 0.65, 0.0))
        if y >= 0.465:
            t = _smoothstep(0.545, 0.465, y)
            return ((j_sh, j_ua, 0, 0), (0.28 * (1.0 - t), 0.72 + 0.28 * t, 0.0, 0.0))
        if y >= 0.422:
            t = _smoothstep(0.465, 0.422, y)
            return ((j_ua, j_la, 0, 0), (1.0 - t, t, 0.0, 0.0))
        if y >= 0.370:
            return ((j_la, 0, 0, 0), (1.0, 0.0, 0.0, 0.0))
        if y >= 0.342:
            t = _smoothstep(0.370, 0.342, y)
            return ((j_la, j_ha, 0, 0), (1.0 - t, t, 0.0, 0.0))
        return ((j_ha, 0, 0, 0), (1.0, 0.0, 0.0, 0.0))

    # Build ONE unified 13-ring grid from shoulder -> elbow -> wrist -> sculpted palm!
    # Every ring uses consistent angular parameterization around (h_thumb_fwd, h_palm_in)
    # projected perpendicular to the local bone axis so ZERO twist & ZERO wrist seam!
    palm_c1 = _vadd(p_wr, _vmul(h_down, 0.013))
    palm_c2 = _vadd(p_wr, _vadd(_vmul(h_down, 0.027), _vmul(h_palm_in, 0.002)))
    palm_c3 = _vadd(p_wr, _vadd(_vmul(h_down, 0.041), _vmul(h_palm_in, 0.004)))
    palm_c4 = _vadd(p_wr, _vadd(_vmul(h_down, 0.051), _vmul(h_palm_in, 0.006)))

    ring_specs = [
        # (center, half_width_z, half_thick_in, cup_amt, v_uv)
        (p_sh_in,                  0.046, 0.046, 0.000, 0.20),
        (p_sh,                     0.043, 0.042, 0.000, 0.24),
        (_vlerp(p_sh, p_el, 0.45), 0.039, 0.038, 0.000, 0.32),
        (_vlerp(p_sh, p_el, 0.85), 0.036, 0.035, 0.000, 0.39),
        (p_el,                     0.035, 0.034, 0.000, 0.42),
        (_vlerp(p_el, p_wr, 0.18), 0.035, 0.034, 0.000, 0.45),
        (_vlerp(p_el, p_wr, 0.62), 0.032, 0.030, 0.000, 0.51),
        (p_wr,                     0.025, 0.023, 0.000, 0.56),  # smooth wrist
        (palm_c1,                  0.030, 0.022, 0.001, 0.59),  # seamless palm flare
        (palm_c2,                  0.036, 0.021, 0.003, 0.63),  # plump palm + thumb base
        (palm_c3,                  0.035, 0.019, 0.003, 0.66),  # knuckle line
        (palm_c4,                  0.028, 0.014, 0.002, 0.69),  # soft knuckle pad
    ]
    centers_all = [r[0] for r in ring_specs]
    su = 8
    grid_pts: List[List[Vec3]] = []
    grid_uvs: List[List[Vec2]] = []

    for i, (c_pt, hw, ht, cup_amt, v_uv) in enumerate(ring_specs):
        if i == 0:
            tang = _vnorm(_vsub(centers_all[1], centers_all[0]))
        elif i == len(ring_specs) - 1:
            tang = h_down
        else:
            tang = _vnorm(_vsub(centers_all[i + 1], centers_all[i - 1]))

        # Project h_thumb_fwd cleanly perpendicular to local arm tangent
        f_proj = _vsub(h_thumb_fwd, _vmul(tang, _vdot(h_thumb_fwd, tang)))
        ax_w = _vnorm(f_proj) if _vlen(f_proj) > 1e-4 else h_thumb_fwd
        ax_t = _vnorm(_vcross(tang, ax_w))
        if _vdot(ax_t, h_palm_in) < 0.0:
            ax_t = _vmul(ax_t, -1.0)

        rp, ru = [], []
        for iu in range(su + 1):
            tu = iu / su
            ang = tu * 2.0 * math.pi
            ca, sa = math.cos(ang), math.sin(ang)
            cup = cup_amt * (1.0 - ca * ca) if sa > 0 else 0.0
            pt = _vadd(c_pt, _vadd(_vmul(ax_w, ca * hw), _vmul(ax_t, sa * ht - cup)))
            rp.append(pt)
            ru.append((tu, v_uv))
        grid_pts.append(rp)
        grid_uvs.append(ru)

    body.add_grid_surface(
        grid_pts, grid_uvs, arm_palm_weight,
        wrap_u=True, cap_start=True, cap_end=True, outward_ref=centers_all,
    )

    # Articulated cozy chibi thumb merging deeply into palm base
    thumb_base = _vadd(palm_c1, _vadd(_vmul(h_thumb_fwd, 0.017), _vmul(h_palm_in, 0.005)))
    thumb_dir = _vnorm(_vadd(_vadd(_vmul(h_down, 0.62), _vmul(h_thumb_fwd, 0.68)), _vmul(h_palm_in, 0.36)))
    thumb_curl = _vnorm(_vadd(thumb_dir, _vmul(h_palm_in, 0.32)))
    thumb_pts = [
        thumb_base,
        _vadd(thumb_base, _vmul(thumb_dir, 0.017)),
        _vadd(thumb_base, _vadd(_vmul(thumb_dir, 0.032), _vmul(thumb_curl, 0.008))),
        _vadd(thumb_base, _vadd(_vmul(thumb_dir, 0.041), _vmul(thumb_curl, 0.016))),
    ]
    thumb_r = [0.016, 0.0135, 0.0118, 0.0072]

    def thumb_weight(x: float, y: float, z: float) -> Tuple[Joint4, Weight4]:
        d = _vlen(_vsub((x, y, z), thumb_base))
        t = _smoothstep(0.014, 0.040, d)
        return ((j_ha, j_fi, 0, 0), (1.0 - 0.55 * t, 0.55 * t, 0.0, 0.0))

    body.add_spline_tube(
        thumb_pts, thumb_r, [r * 0.92 for r in thumb_r],
        segs_u=6, joint_fn=thumb_weight, uv_box=(0.0, 0.60, 1.0, 0.74),
        cap_start=False, cap_end=True, ref_up=h_palm_in,
    )

    # 4 plump cozy chibi fingers (graduated lengths + gentle natural curl!)
    finger_specs = [
        (0.023, 0.039, 0.0106, 0.13, 0.20),   # Index
        (0.0075, 0.043, 0.0108, 0.04, 0.26),  # Middle
        (-0.008, 0.039, 0.0102, -0.05, 0.31), # Ring
        (-0.023, 0.031, 0.0092, -0.13, 0.36), # Pinky
    ]
    for w_off, f_len, f_rad, splay, curl in finger_specs:
        arch_drop = 0.004 * (1.0 - (w_off / 0.026) ** 2)
        f_base = _vadd(
            palm_c3,
            _vadd(_vmul(h_thumb_fwd, w_off), _vadd(_vmul(h_down, 0.004 + arch_drop), _vmul(h_palm_in, 0.001))),
        )
        f_dir0 = _vnorm(_vadd(h_down, _vmul(h_thumb_fwd, splay)))
        f_dir1 = _vnorm(_vadd(f_dir0, _vmul(h_palm_in, curl)))
        f_dir2 = _vnorm(_vadd(f_dir0, _vmul(h_palm_in, curl * 1.70)))
        f_pts = [
            f_base,
            _vadd(f_base, _vmul(f_dir0, f_len * 0.38)),
            _vadd(f_base, _vadd(_vmul(f_dir0, f_len * 0.54), _vmul(f_dir1, f_len * 0.26))),
            _vadd(f_base, _vadd(_vmul(f_dir0, f_len * 0.58), _vmul(f_dir2, f_len * 0.42))),
        ]
        f_radii = [f_rad, f_rad * 0.94, f_rad * 0.82, f_rad * 0.52]

        def make_fw(origin: Vec3, total_len: float):
            def _fw(x: float, y: float, z: float) -> Tuple[Joint4, Weight4]:
                d = _vlen(_vsub((x, y, z), origin))
                t = _smoothstep(total_len * 0.15, total_len * 0.72, d)
                return ((j_ha, j_fi, 0, 0), (1.0 - t, t, 0.0, 0.0))
            return _fw

        body.add_spline_tube(
            f_pts, f_radii, [r * 0.90 for r in f_radii],
            segs_u=5, joint_fn=make_fw(f_base, f_len), uv_box=(0.0, 0.63, 1.0, 0.75),
            cap_start=False, cap_end=True, ref_up=h_palm_in,
        )


def build_organic_torso_legs_and_boots(
    body: MeshBuilder,
    boots: MeshBuilder,
    bone_joint_idx: Dict[str, int],
    torso_weight: Callable[[float, float, float], Tuple[Joint4, Weight4]],
) -> None:
    j_hips = bone_joint_idx["DEF_Hips"]
    j_neck = bone_joint_idx["DEF_Neck"]
    j_chest = bone_joint_idx["DEF_Chest"]
    j_head = bone_joint_idx["DEF_Head"]

    def neck_torso_weight(x: float, y: float, z: float) -> Tuple[Joint4, Weight4]:
        if y >= 0.635:
            t = _smoothstep(0.635, 0.675, y)
            return ((j_neck, j_head, 0, 0), (1.0 - t * 0.5, t * 0.5, 0.0, 0.0))
        if y >= 0.585:
            t = _smoothstep(0.585, 0.635, y)
            return ((j_chest, j_neck, 0, 0), (1.0 - t, t, 0.0, 0.0))
        return torso_weight(x, y, z)

    # Organic ACNH pear/bell torso with wider smooth shoulder & pelvis blend!
    torso_rings = [
        (0.290, 0.106, 0.088, 0.000, 0.54),  # smooth hip base merging legs
        (0.340, 0.132, 0.106, 0.002, 0.48),  # rounded ACNH hips
        (0.410, 0.134, 0.108, 0.006, 0.40),  # cozy pear belly
        (0.485, 0.128, 0.102, 0.004, 0.32),  # mid chest
        (0.555, 0.126, 0.096, 0.000, 0.24),  # smooth deltoid shoulder transition
        (0.592, 0.102, 0.080, -0.002, 0.18), # soft sloped collar
        (0.616, 0.058, 0.054, -0.002, 0.15), # snug neck base
        (0.638, 0.054, 0.052, -0.002, 0.13), # short cozy neck mid
        (0.662, 0.058, 0.055, -0.002, 0.11), # inside head base
    ]
    tu_segs = 12
    t_pts, t_uvs, t_ref = [], [], []
    for y, rx, rz, z_off, v_uv in torso_rings:
        rp, ru = [], []
        for iu in range(tu_segs + 1):
            tu = iu / tu_segs
            ang = tu * 2.0 * math.pi
            rp.append((math.sin(ang) * rx, y, z_off + math.cos(ang) * rz))
            ru.append((tu, v_uv))
        t_pts.append(rp)
        t_uvs.append(ru)
        t_ref.append((0.0, y, z_off))

    body.add_grid_surface(
        t_pts, t_uvs, neck_torso_weight,
        wrap_u=True, cap_start=True, cap_end=True, outward_ref=t_ref,
    )

    for side, sfx in ((-1.0, "L"), (1.0, "R")):
        j_ul = bone_joint_idx[f"DEF_UpperLeg_{sfx}"]
        j_ll = bone_joint_idx[f"DEF_LowerLeg_{sfx}"]
        j_ft = bone_joint_idx[f"DEF_Foot_{sfx}"]

        def make_leg_weight(jul: int, jll: int, jft: int):
            def _lw(x: float, y: float, z: float) -> Tuple[Joint4, Weight4]:
                if y >= 0.295:
                    t = _smoothstep(0.335, 0.295, y)
                    return ((j_hips, jul, 0, 0), (1.0 - t, t, 0.0, 0.0))
                if y >= 0.205:
                    return ((jul, 0, 0, 0), (1.0, 0.0, 0.0, 0.0))
                if y >= 0.155:
                    t = _smoothstep(0.205, 0.155, y)
                    return ((jul, jll, 0, 0), (1.0 - t, t, 0.0, 0.0))
                if y >= 0.105:
                    return ((jll, 0, 0, 0), (1.0, 0.0, 0.0, 0.0))
                t = _smoothstep(0.105, 0.070, y)
                return ((jll, jft, 0, 0), (1.0 - t, t, 0.0, 0.0))
            return _lw

        cx = side * 0.070
        leg_centers = [
            (cx, 0.330, 0.000),
            (cx, 0.255, 0.002),
            (cx, 0.198, 0.005),
            (cx, 0.178, 0.006),
            (cx, 0.156, 0.004),
            (cx, 0.125, -0.002),
            (cx, 0.095, 0.000),
        ]
        leg_rx = [0.058, 0.053, 0.047, 0.045, 0.046, 0.044, 0.038]
        leg_rz = [0.056, 0.051, 0.046, 0.045, 0.045, 0.044, 0.038]
        body.add_spline_tube(
            leg_centers, leg_rx, leg_rz,
            segs_u=8, joint_fn=make_leg_weight(j_ul, j_ll, j_ft),
            uv_box=(0.0, 0.24, 1.0, 0.56), cap_start=True, cap_end=False, ref_up=(0.0, 0.0, 1.0),
        )

        # Chunky cuffed explorer boots
        def make_boot_weight(jll: int, jft: int):
            def _bw(x: float, y: float, z: float) -> Tuple[Joint4, Weight4]:
                if y >= 0.115:
                    return ((jll, jft, 0, 0), (0.75, 0.25, 0.0, 0.0))
                if y >= 0.078:
                    t = _smoothstep(0.115, 0.078, y)
                    return ((jll, jft, 0, 0), (0.75 * (1.0 - t), 0.25 + 0.75 * t, 0.0, 0.0))
                return ((jft, 0, 0, 0), (1.0, 0.0, 0.0, 0.0))
            return _bw

        boot_rings = [
            (0.000, 0.056, -0.050, 0.098, 0.96),
            (0.018, 0.062, -0.054, 0.106, 0.86),
            (0.025, 0.059, -0.051, 0.102, 0.76),
            (0.052, 0.060, -0.050, 0.100, 0.62),
            (0.078, 0.055, -0.048, 0.074, 0.46),
            (0.102, 0.052, -0.046, 0.052, 0.34),
            (0.126, 0.062, -0.056, 0.058, 0.16),
            (0.144, 0.058, -0.052, 0.054, 0.08),
            (0.136, 0.043, -0.040, 0.042, 0.04),
        ]
        bu = 10
        b_pts, b_uvs, b_ref = [], [], []
        for y, rx, zb, zf, v_uv in boot_rings:
            cz = (zb + zf) * 0.5
            rz = (zf - zb) * 0.5
            rp, ru = [], []
            for iu in range(bu + 1):
                tu = iu / bu
                ang = tu * 2.0 * math.pi
                sa, ca = math.sin(ang), -math.cos(ang)
                squircle = 1.0 + 0.06 * abs(sa * ca)
                rp.append((cx + sa * rx * squircle, y, cz + ca * rz * squircle))
                ru.append((tu, v_uv))
            b_pts.append(rp)
            b_uvs.append(ru)
            b_ref.append((cx, y, cz))

        boots.add_grid_surface(
            b_pts, b_uvs, make_boot_weight(j_ll, j_ft),
            wrap_u=True, cap_start=True, cap_end=False, outward_ref=b_ref,
        )


def build_sculpted_hair_and_star_clip(
    hair: MeshBuilder,
    bone_joint_idx: Dict[str, int],
) -> None:
    """
    Lush cozy ACNH-style sculpted messy bob matching `numi-turnaround-v1.jpg`:
      1. Voluminous continuous sculpted scalloped bob shell wrapping crown, sides,
         and back cleanly (ZERO lumpy back spikes!) with flared wavy nape hem.
      2. Broad flat-ribbon curved front bangs framing right above the big eyebrows,
         cozy flared side cheek curls framing the ears, and fluffy crown waves.
      3. Prominent 3D golden 5-pointed star hair clip cleanly on the right-temple lock.
    """
    j_head = bone_joint_idx["DEF_Head"]
    j_hl = bone_joint_idx["DEF_Hair_L"]
    j_hr = bone_joint_idx["DEF_Hair_R"]
    j_hb = bone_joint_idx["DEF_Hair_Back"]

    def head_only(x: float, y: float, z: float) -> Tuple[Joint4, Weight4]:
        return ((j_head, 0, 0, 0), (1.0, 0.0, 0.0, 0.0))

    def bob_shell_weight(x: float, y: float, z: float) -> Tuple[Joint4, Weight4]:
        # Lower back & side bob hem gets gentle bounce!
        low_t = _smoothstep(0.76, 0.64, y)
        if low_t <= 0.01:
            return ((j_head, 0, 0, 0), (1.0, 0.0, 0.0, 0.0))
        if z < -0.08:
            wt = 0.55 * low_t
            return ((j_head, j_hb, 0, 0), (1.0 - wt, wt, 0.0, 0.0))
        bj = j_hl if x < 0.0 else j_hr
        wt = 0.45 * low_t
        return ((j_head, bj, 0, 0), (1.0 - wt, wt, 0.0, 0.0))

    # 1. Lush continuous sculpted scalloped bob shell (crown + full fluffy back + sides!)
    segs_u = 24
    segs_v = 10
    cap_pts, cap_uvs, cap_ref = [], [], []
    for iv in range(segs_v + 1):
        tv = iv / segs_v
        rp, ru = [], []
        for iu in range(segs_u + 1):
            tu = iu / segs_u
            theta = (tu - 0.5) * 2.0 * math.pi  # 0 = +Z front, +-pi = -Z back
            front_fac = max(0.0, math.cos(theta)) ** 1.35
            # Scalloped wavy bob hem along sides & back (classic ACNH hair charm!)
            hem_scallop = math.radians(6.5) * math.cos(theta * 7.0) * (1.0 - front_fac)
            # Front hairline comes down neatly to phi~60 deg (right behind bangs);
            # back bob wraps snugly down to nape (phi~134 deg)!
            max_phi = math.radians(134.0 - 74.0 * front_fac) + hem_scallop
            phi = math.radians(4.0) + tv * (max_phi - math.radians(4.0))
            base_p = acnh_head_surface(phi, theta, include_nose=False)
            out = _vnorm(_vsub(base_p, HEAD_CENTER))

            # Plush storybook hair volume: rounded dome crown (no flat top!), full cozy back!
            crown_lift = 0.048 * (max(0.0, math.cos(phi)) ** 1.25)
            back_fluff = 0.028 * (1.0 - front_fac) * math.sin(tv * math.pi * 0.82)
            hem_flare = 0.022 * (tv ** 2.2) * (1.0 - front_fac) * (0.78 + 0.30 * math.cos(theta * 5.0))
            wave_sculpt = 0.007 * math.sin(theta * 6.0 + tv * 2.2) * math.sin(tv * math.pi)
            vol = 0.024 + crown_lift + back_fluff + hem_flare + wave_sculpt
            # Tuck very front edge cleanly inward so bangs blend smoothly
            if front_fac > 0.55 and tv > 0.78:
                vol *= 1.0 - 0.35 * ((tv - 0.78) / 0.22) * front_fac

            p = _vadd(base_p, _vmul(out, vol))
            p = (p[0], p[1] + 0.012, p[2] - 0.006)
            rp.append(p)
            ru.append((tu, tv * 0.78))
        cap_pts.append(rp)
        cap_uvs.append(ru)
        cap_ref.append(HEAD_CENTER)

    hair.add_grid_surface(
        cap_pts, cap_uvs, bob_shell_weight,
        wrap_u=True, cap_start=True, cap_end=True, outward_ref=cap_ref,
    )

    def add_hair_ribbon(
        p0: Vec3, p1: Vec3, p2: Vec3, p3: Vec3,
        w_base: float, t_base: float,
        bounce_joint: int, bounce_strength: float = 0.55, steps: int = 4,
    ) -> None:
        """Broad flat-ribbon curved storybook hair lock (cozy waves, never skinny spikes!)."""
        pts = [_bezier3(p0, p1, p2, p3, i / steps) for i in range(steps + 1)]
        rx_l, rz_l = [], []
        for i in range(steps + 1):
            t = i / steps
            s = math.sin((1.0 - t * 0.85) * math.pi * 0.64)
            if i == steps:
                s = 0.22
            rx_l.append(w_base * s)
            rz_l.append(t_base * s)

        def lock_weight(x: float, y: float, z: float) -> Tuple[Joint4, Weight4]:
            if bounce_joint == j_head or bounce_strength <= 0.0:
                return ((j_head, 0, 0, 0), (1.0, 0.0, 0.0, 0.0))
            d_root = _vlen(_vsub((x, y, z), p0))
            d_tot = max(0.05, _vlen(_vsub(p3, p0)))
            wt = _smoothstep(0.25, 0.95, d_root / d_tot) * bounce_strength
            return ((j_head, bounce_joint, 0, 0), (1.0 - wt, wt, 0.0, 0.0))

        hair.add_spline_tube(
            pts, rx_l, rz_l, segs_u=6, joint_fn=lock_weight,
            uv_box=(0.0, 0.04, 1.0, 0.80), cap_start=False, cap_end=True,
            ref_up=_vnorm(_vsub(p0, HEAD_CENTER)),
        )

    # 2. Lush overlapping parted front bangs draping right down to eyebrows!
    # Left temple sweep
    add_hair_ribbon(
        (-0.04, 0.955, 0.095), (-0.125, 0.925, 0.175), (-0.180, 0.862, 0.175), (-0.212, 0.802, 0.138),
        0.054, 0.024, j_hl, 0.30,
    )
    # Center-left broad curved bang sweeping over left brow
    add_hair_ribbon(
        (0.015, 0.968, 0.095), (-0.032, 0.938, 0.185), (-0.072, 0.885, 0.200), (-0.118, 0.840, 0.184),
        0.056, 0.025, j_head, 0.0,
    )
    # Center-right broad bang (signature parted cowlick matching numi-turnaround-v1.jpg!)
    add_hair_ribbon(
        (0.025, 0.968, 0.095), (0.078, 0.938, 0.185), (0.112, 0.888, 0.198), (0.075, 0.842, 0.194),
        0.056, 0.025, j_head, 0.0,
    )
    # Right temple sweep (carries the golden star clip!)
    add_hair_ribbon(
        (0.075, 0.955, 0.090), (0.155, 0.922, 0.168), (0.200, 0.858, 0.168), (0.224, 0.798, 0.130),
        0.054, 0.024, j_hr, 0.30,
    )

    # 3. Cozy flared messy bob side waves framing the ears cleanly (no spikes across ears!)
    for side, bj in ((-1.0, j_hl), (1.0, j_hr)):
        # Upper fluffy outward wave right above ear
        add_hair_ribbon(
            (side * 0.135, 0.920, 0.015), (side * 0.215, 0.880, 0.035),
            (side * 0.252, 0.828, 0.025), (side * 0.268, 0.802, -0.005),
            0.048, 0.028, bj, 0.55,
        )
        # Lower behind-ear curved bob curl hugging jaw behind ear!
        add_hair_ribbon(
            (side * 0.150, 0.820, -0.070), (side * 0.220, 0.758, -0.072),
            (side * 0.244, 0.702, -0.062), (side * 0.256, 0.684, -0.040),
            0.052, 0.030, bj, 0.75,
        )

    # 4. Playful tousled crown arch tufts (smooth rounded silhouette from front & side!)
    add_hair_ribbon(
        (0.00, 0.995, 0.02), (-0.065, 1.032, 0.01), (-0.132, 1.018, -0.015), (-0.175, 0.975, -0.035),
        0.046, 0.024, j_head, 0.0,
    )
    add_hair_ribbon(
        (0.01, 0.995, 0.01), (0.075, 1.030, 0.00), (0.140, 1.014, -0.020), (0.182, 0.970, -0.040),
        0.046, 0.024, j_head, 0.0,
    )
    add_hair_ribbon(
        (-0.01, 0.992, -0.04), (0.02, 1.028, -0.08), (0.04, 1.010, -0.145), (0.03, 0.960, -0.190),
        0.052, 0.026, j_head, 0.0,
    )

    # 5. Prominent 3D 5-pointed golden star hair clip nestled on right-temple bang!
    star_fwd = _vnorm((0.52, 0.22, 0.82))
    star_up = _vnorm((-0.12, 0.97, -0.18))
    star_right = _vnorm(_vcross(star_up, star_fwd))
    star_pos = (0.172, 0.884, 0.178)
    hair.add_star_prism(
        star_pos, star_right, star_up, star_fwd,
        r_outer=0.040, r_inner=0.018, half_depth=0.011,
        joint_fn=head_only, uv_box=(0.1, 0.86, 0.9, 0.98),
    )


def build_tailored_outfits(
    vest: MeshBuilder,
    poncho: MeshBuilder,
    bone_joint_idx: Dict[str, int],
    torso_weight: Callable[[float, float, float], Tuple[Joint4, Weight4]],
) -> None:
    j_hips = bone_joint_idx["DEF_Hips"]
    j_chest = bone_joint_idx["DEF_Chest"]

    def chest_only(x: float, y: float, z: float) -> Tuple[Joint4, Weight4]:
        return ((j_chest, 0, 0, 0), (1.0, 0.0, 0.0, 0.0))

    def add_baggy_explorer_pants(target: MeshBuilder) -> None:
        wb_rings = [
            (0.352, 0.138, 0.114, 0.86),
            (0.315, 0.142, 0.116, 0.90),
            (0.280, 0.132, 0.108, 0.94),
        ]
        p_pts, p_uvs, p_ref = [], [], []
        for y, rx, rz, v_uv in wb_rings:
            rp, ru = [], []
            for iu in range(11):
                tu = iu / 10
                ang = tu * 2.0 * math.pi
                rp.append((math.sin(ang) * rx, y, math.cos(ang) * rz))
                ru.append((tu, v_uv))
            p_pts.append(rp)
            p_uvs.append(ru)
            p_ref.append((0.0, y, 0.0))
        target.add_grid_surface(
            p_pts, p_uvs, lambda x, y, z: ((j_hips, 0, 0, 0), (1.0, 0.0, 0.0, 0.0)),
            wrap_u=True, cap_start=False, cap_end=True, outward_ref=p_ref,
        )

        for side, sfx in ((-1.0, "L"), (1.0, "R")):
            j_ul = bone_joint_idx[f"DEF_UpperLeg_{sfx}"]
            j_ll = bone_joint_idx[f"DEF_LowerLeg_{sfx}"]

            def make_pant_w(jul: int, jll: int):
                def _pw(x: float, y: float, z: float) -> Tuple[Joint4, Weight4]:
                    if y >= 0.295:
                        t = _smoothstep(0.330, 0.290, y)
                        return ((j_hips, jul, 0, 0), (1.0 - t, t, 0.0, 0.0))
                    if y >= 0.205:
                        return ((jul, 0, 0, 0), (1.0, 0.0, 0.0, 0.0))
                    t = _smoothstep(0.205, 0.165, y)
                    return ((jul, jll, 0, 0), (1.0 - t, t, 0.0, 0.0))
                return _pw

            cx = side * 0.070
            leg_rings = [
                (0.325, 0.068, 0.066, 0.86),
                (0.265, 0.075, 0.073, 0.90),
                (0.210, 0.076, 0.074, 0.93),
                (0.175, 0.068, 0.066, 0.96),
                (0.166, 0.070, 0.068, 0.98),
                (0.170, 0.052, 0.050, 0.98),
            ]
            lp, lu, lr = [], [], []
            for y, rx, rz, v_uv in leg_rings:
                rp, ru = [], []
                for iu in range(9):
                    tu = iu / 8
                    ang = tu * 2.0 * math.pi
                    rp.append((cx + math.sin(ang) * rx, y, math.cos(ang) * rz))
                    ru.append((tu, v_uv))
                lp.append(rp)
                lu.append(ru)
                lr.append((cx, y, 0.0))
            target.add_grid_surface(
                lp, lu, make_pant_w(j_ul, j_ll),
                wrap_u=True, cap_start=False, cap_end=False, outward_ref=lr,
            )

    # =======================================================================
    # OUTFIT 1: `outfit_vest_explorer` (zero shoulder gap + full concept details!)
    # =======================================================================
    vest_rings = [
        (0.604, 0.118, 0.092, -0.002, 0.03),  # full shoulder coverage
        (0.558, 0.136, 0.106, 0.002, 0.10),
        (0.490, 0.140, 0.114, 0.006, 0.19),
        (0.420, 0.150, 0.122, 0.008, 0.29),
        (0.345, 0.162, 0.130, 0.008, 0.39),
        (0.326, 0.165, 0.132, 0.008, 0.42),
        (0.332, 0.142, 0.114, 0.005, 0.42),
    ]
    vp, vu, vr = [], [], []
    for y, rx, rz, z_off, v_uv in vest_rings:
        rp, ru = [], []
        for iu in range(13):
            tu = iu / 12
            ang = tu * 2.0 * math.pi
            hem_f = _smoothstep(0.45, 0.33, y)
            wave = 1.0 + 0.020 * math.cos(ang * 4.0) * hem_f
            rp.append((math.sin(ang) * rx * wave, y, z_off + math.cos(ang) * rz * wave))
            ru.append((tu, v_uv))
        vp.append(rp)
        vu.append(ru)
        vr.append((0.0, y, z_off))
    vest.add_grid_surface(vp, vu, torso_weight, wrap_u=True, cap_start=True, cap_end=False, outward_ref=vr)

    # Cream shirt collar
    collar_rings = [
        (0.626, 0.070, 0.066, 0.46),
        (0.606, 0.104, 0.092, 0.50),
        (0.582, 0.118, 0.100, 0.55),
    ]
    cp, cu, cr = [], [], []
    for y, rx, rz, v_uv in collar_rings:
        rp, ru = [], []
        for iu in range(11):
            tu = iu / 10
            ang = tu * 2.0 * math.pi
            front_v = max(0.0, math.cos(ang)) ** 2
            rp.append((math.sin(ang) * rx, y - 0.015 * front_v, math.cos(ang) * rz + 0.005 * front_v))
            ru.append((tu, v_uv))
        cp.append(rp)
        cu.append(ru)
        cr.append((0.0, y, 0.0))
    vest.add_grid_surface(cp, cu, chest_only, wrap_u=True, cap_start=False, cap_end=False, outward_ref=cr)

    # Seamless puffy cream sleeves tucked cleanly inside vest armholes!
    for side, sfx in ((-1.0, "L"), (1.0, "R")):
        j_sh = bone_joint_idx[f"DEF_Shoulder_{sfx}"]
        j_ua = bone_joint_idx[f"DEF_UpperArm_{sfx}"]
        j_la = bone_joint_idx[f"DEF_LowerArm_{sfx}"]

        def make_sleeve_w(jsh: int, jua: int, jla: int):
            def _sw(x: float, y: float, z: float) -> Tuple[Joint4, Weight4]:
                if y >= 0.545:
                    t = _smoothstep(0.08, 0.155, abs(x))
                    return ((j_chest, jsh, jua, 0), ((1.0 - t) * 0.65, 0.35, t * 0.65, 0.0))
                if y >= 0.465:
                    t = _smoothstep(0.545, 0.465, y)
                    return ((jsh, jua, 0, 0), (0.28 * (1.0 - t), 0.72 + 0.28 * t, 0.0, 0.0))
                t = _smoothstep(0.465, 0.422, y)
                return ((jua, jla, 0, 0), (1.0 - t, t, 0.0, 0.0))
            return _sw

        p_sh_in = (side * 0.092, 0.576, -0.002)
        p_sh = (side * 0.136, 0.556, -0.002)
        p_el = (side * 0.210, 0.448, 0.008)
        sl_centers = [
            p_sh_in,
            p_sh,
            _vlerp(p_sh, p_el, 0.42),
            _vlerp(p_sh, p_el, 0.74),
            _vlerp(p_sh, p_el, 0.86),  # thick rolled cuff bulge!
            _vlerp(p_sh, p_el, 0.95),
            _vlerp(p_sh, p_el, 0.90),
        ]
        sl_r = [0.056, 0.058, 0.053, 0.049, 0.057, 0.053, 0.038]
        vest.add_spline_tube(
            sl_centers, sl_r, [r * 0.96 for r in sl_r],
            segs_u=8, joint_fn=make_sleeve_w(j_sh, j_ua, j_la),
            uv_box=(0.0, 0.45, 1.0, 0.59), cap_start=True, cap_end=False, ref_up=(0.0, 0.0, 1.0),
        )

    # 3D Knotted Ochre Neckerchief + 2 tails
    scarf_pts = [
        (
            math.sin(k / 10.0 * 2 * math.pi) * 0.090,
            0.608 - 0.022 * (max(0.0, math.cos(k / 10.0 * 2 * math.pi)) ** 1.5),
            math.cos(k / 10.0 * 2 * math.pi) * 0.084 + 0.012 * (max(0.0, math.cos(k / 10.0 * 2 * math.pi)) ** 1.5),
        )
        for k in range(11)
    ]
    vest.add_spline_tube(
        scarf_pts, [0.018] * len(scarf_pts), [0.015] * len(scarf_pts),
        segs_u=5, joint_fn=chest_only, uv_box=(0.0, 0.62, 1.0, 0.70),
        cap_start=False, cap_end=False, ref_up=(0.0, 1.0, 0.0),
    )
    vest.add_ellipsoid((0.0, 0.578, 0.100), (0.024, 0.020, 0.018), 7, 4, chest_only, (0.0, 0.62, 1.0, 0.70))
    for s_tail, dz_tail in ((-1.0, 0.0), (1.0, 0.004)):
        vest.add_spline_tube(
            [(s_tail * 0.008, 0.572, 0.102), (s_tail * 0.024, 0.542, 0.116 + dz_tail), (s_tail * 0.036, 0.506, 0.120 + dz_tail)],
            [0.014, 0.017, 0.008], [0.007, 0.008, 0.004],
            segs_u=5, joint_fn=chest_only, uv_box=(0.0, 0.62, 1.0, 0.70),
            cap_start=False, cap_end=True, ref_up=(0.0, 0.0, 1.0),
        )

    # 2 Brass buttons + sculpted front utility pocket + wooden ruler & compass
    vest.add_ellipsoid((0.0, 0.506, 0.118), (0.011, 0.011, 0.007), 6, 4, torso_weight, (0.1, 0.63, 0.9, 0.69))
    vest.add_ellipsoid((0.0, 0.460, 0.123), (0.011, 0.011, 0.007), 6, 4, torso_weight, (0.1, 0.63, 0.9, 0.69))
    vest.add_spline_tube(
        [(0.0, 0.422, 0.129), (0.0, 0.392, 0.136), (0.0, 0.362, 0.138)],
        [0.064, 0.066, 0.056], [0.014, 0.016, 0.013],
        segs_u=6, joint_fn=torso_weight, uv_box=(0.54, 0.74, 0.96, 0.82),
        cap_start=True, cap_end=True, ref_up=(0.0, 0.0, 1.0),
    )
    vest.add_spline_tube(
        [(-0.028, 0.415, 0.131), (-0.034, 0.454, 0.127)],
        [0.010, 0.010], [0.004, 0.004],
        segs_u=5, joint_fn=torso_weight, uv_box=(0.1, 0.63, 0.9, 0.69),
        cap_start=False, cap_end=True, ref_up=(0.0, 0.0, 1.0),
    )
    vest.add_ellipsoid((0.026, 0.432, 0.130), (0.016, 0.016, 0.008), 6, 4, torso_weight, (0.1, 0.46, 0.9, 0.56))

    # Diagonal leather crossbody strap -> leads straight to waist_socket lantern!
    strap_pts: List[Vec3] = []
    for k in range(9):
        t = k / 8.0
        ang = math.radians(60.0 - t * 155.0)
        y = 0.594 - t * 0.228
        rx = 0.128 + 0.042 * t
        rz = 0.104 + 0.035 * t
        strap_pts.append((math.sin(ang) * rx, y, 0.008 + math.cos(ang) * rz))
    for k in range(1, 9):
        t = k / 8.0
        ang = math.radians(-95.0 - t * 205.0)
        y = 0.366 + t * 0.228
        rx = 0.170 - 0.042 * t
        rz = 0.139 - 0.035 * t
        strap_pts.append((math.sin(ang) * rx, y, 0.004 + math.cos(ang) * rz))
    vest.add_spline_tube(
        strap_pts, [0.014] * len(strap_pts), [0.006] * len(strap_pts),
        segs_u=5, joint_fn=torso_weight, uv_box=(0.04, 0.74, 0.46, 0.82),
        cap_start=False, cap_end=False, ref_up=(0.0, 1.0, 0.0),
    )

    add_baggy_explorer_pants(vest)

    # =======================================================================
    # OUTFIT 2: `outfit_coat_poncho`
    # =======================================================================
    poncho_rings = [
        (0.605, 0.108, 0.094, 0.02),
        (0.555, 0.160, 0.132, 0.10),
        (0.485, 0.198, 0.162, 0.20),
        (0.405, 0.226, 0.184, 0.31),
        (0.320, 0.246, 0.198, 0.40),
        (0.295, 0.252, 0.202, 0.43),
        (0.305, 0.225, 0.180, 0.43),
    ]
    pp, pu_uv, pr = [], [], []
    for y, rx, rz, v_uv in poncho_rings:
        rp, ru = [], []
        flare_f = _smoothstep(0.56, 0.30, y)
        for iu in range(17):
            tu = iu / 16
            ang = tu * 2.0 * math.pi
            drape_r = 1.0 + 0.045 * math.cos(ang * 6.0) * flare_f
            drape_y = -0.014 * math.cos(ang * 2.0) * flare_f
            rp.append((math.sin(ang) * rx * drape_r, y + drape_y, math.cos(ang) * rz * drape_r))
            ru.append((tu, v_uv))
        pp.append(rp)
        pu_uv.append(ru)
        pr.append((0.0, y, 0.0))
    poncho.add_grid_surface(pp, pu_uv, torso_weight, wrap_u=True, cap_start=True, cap_end=False, outward_ref=pr)

    cowl_pts = [
        (
            math.sin(k / 12.0 * 2 * math.pi) * 0.118,
            0.606 - 0.012 * max(0.0, math.cos(k / 12.0 * 2 * math.pi)),
            math.cos(k / 12.0 * 2 * math.pi) * 0.106,
        )
        for k in range(13)
    ]
    poncho.add_spline_tube(
        cowl_pts, [0.028] * len(cowl_pts), [0.024] * len(cowl_pts),
        segs_u=6, joint_fn=chest_only, uv_box=(0.0, 0.62, 1.0, 0.70),
        cap_start=False, cap_end=False, ref_up=(0.0, 1.0, 0.0),
    )
    poncho.add_ellipsoid((0.0, 0.562, 0.135), (0.024, 0.013, 0.012), 7, 4, chest_only, (0.1, 0.63, 0.9, 0.69))
    add_baggy_explorer_pants(poncho)


# ---------------------------------------------------------------------------
# glTF 2.0 binary (.glb) packager
# ---------------------------------------------------------------------------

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


class GlbWriter:
    def __init__(self) -> None:
        self.bin = bytearray()
        self.buffer_views: List[dict] = []
        self.accessors: List[dict] = []
        self.images: List[dict] = []
        self.textures: List[dict] = []
        self.materials: List[dict] = []
        self.meshes: List[dict] = []
        self.nodes: List[dict] = []
        self.skins: List[dict] = []
        self.animations: List[dict] = []
        self.samplers = [{"magFilter": 9729, "minFilter": 9987, "wrapS": 10497, "wrapT": 10497}]

    def _pad4(self) -> None:
        while len(self.bin) % 4 != 0:
            self.bin.append(0)

    def add_buffer_view(self, data: bytes, target: Optional[int] = None) -> int:
        self._pad4()
        offset = len(self.bin)
        self.bin.extend(data)
        self._pad4()
        bv: Dict[str, int] = {"buffer": 0, "byteOffset": offset, "byteLength": len(data)}
        if target is not None:
            bv["target"] = target
        idx = len(self.buffer_views)
        self.buffer_views.append(bv)
        return idx

    def add_accessor(
        self, data: bytes, component_type: int, count: int, acc_type: str,
        target: Optional[int] = None, min_vals: Optional[List[float]] = None, max_vals: Optional[List[float]] = None,
    ) -> int:
        bv = self.add_buffer_view(data, target=target)
        acc: dict = {"bufferView": bv, "componentType": component_type, "count": count, "type": acc_type}
        if min_vals is not None:
            acc["min"] = min_vals
        if max_vals is not None:
            acc["max"] = max_vals
        idx = len(self.accessors)
        self.accessors.append(acc)
        return idx

    def add_png_texture(self, png_bytes: bytes, name: str) -> int:
        bv = self.add_buffer_view(png_bytes)
        img_idx = len(self.images)
        self.images.append({"name": name, "bufferView": bv, "mimeType": "image/png"})
        tex_idx = len(self.textures)
        self.textures.append({"sampler": 0, "source": img_idx, "name": name})
        return tex_idx

    def add_material(
        self, name: str, tex_idx: int, alpha_mode: str = "OPAQUE",
        double_sided: bool = False, unlit: bool = False, emissive: Optional[List[float]] = None,
    ) -> int:
        mat: dict = {
            "name": name,
            "pbrMetallicRoughness": {
                "baseColorTexture": {"index": tex_idx},
                "metallicFactor": 0.0,
                "roughnessFactor": 0.92,
            },
            "alphaMode": alpha_mode,
            "doubleSided": double_sided,
        }
        if emissive is not None:
            mat["emissiveFactor"] = emissive
        if unlit:
            mat["extensions"] = {"KHR_materials_unlit": {}}
        idx = len(self.materials)
        self.materials.append(mat)
        return idx

    def _pack_primitive(self, builder: MeshBuilder, material_idx: int) -> dict:
        n_verts = len(builder.positions)
        pos_bytes = b"".join(struct.pack("<3f", *p) for p in builder.positions)
        nrm_bytes = b"".join(struct.pack("<3f", *n) for n in builder.normals)
        uv_bytes = b"".join(struct.pack("<2f", *uv) for uv in builder.uvs)
        idx_bytes = b"".join(struct.pack("<H", i) for i in builder.indices)
        min_p = [min(p[k] for p in builder.positions) for k in range(3)]
        max_p = [max(p[k] for p in builder.positions) for k in range(3)]
        attrs: Dict[str, int] = {
            "POSITION": self.add_accessor(pos_bytes, 5126, n_verts, "VEC3", 34962, min_p, max_p),
            "NORMAL": self.add_accessor(nrm_bytes, 5126, n_verts, "VEC3", 34962),
            "TEXCOORD_0": self.add_accessor(uv_bytes, 5126, n_verts, "VEC2", 34962),
        }
        if builder.skinned:
            j_bytes = b"".join(struct.pack("<4B", *j) for j in builder.joints)
            w_bytes = b"".join(struct.pack("<4f", *w) for w in builder.weights)
            attrs["JOINTS_0"] = self.add_accessor(j_bytes, 5121, n_verts, "VEC4", 34962)
            attrs["WEIGHTS_0"] = self.add_accessor(w_bytes, 5126, n_verts, "VEC4", 34962)
        idx_acc = self.add_accessor(idx_bytes, 5123, len(builder.indices), "SCALAR", 34963)
        return {"attributes": attrs, "indices": idx_acc, "material": material_idx}

    def add_mesh(self, name: str, builder: MeshBuilder, material_idx: int) -> int:
        return self.add_mesh_primitives(name, [(builder, material_idx)])

    def add_mesh_primitives(self, name: str, parts: Sequence[Tuple[MeshBuilder, int]]) -> int:
        prims = [self._pack_primitive(b, m) for b, m in parts if len(b.indices) > 0]
        mesh_idx = len(self.meshes)
        self.meshes.append({"name": name, "primitives": prims})
        return mesh_idx

    def add_node(self, node: dict) -> int:
        idx = len(self.nodes)
        self.nodes.append(node)
        return idx

    def build_glb(self, root_nodes: List[int], extensions_used: Optional[List[str]] = None) -> bytes:
        gltf: dict = {
            "asset": {"version": "2.0", "generator": "numi-ticket06-acnh-traced-glb-v2"},
            "scene": 0,
            "scenes": [{"name": "Scene", "nodes": root_nodes}],
            "nodes": self.nodes,
            "meshes": self.meshes,
            "materials": self.materials,
            "textures": self.textures,
            "images": self.images,
            "samplers": self.samplers,
            "accessors": self.accessors,
            "bufferViews": self.buffer_views,
            "buffers": [{"byteLength": len(self.bin)}],
        }
        if self.skins:
            gltf["skins"] = self.skins
        if self.animations:
            gltf["animations"] = self.animations
        if extensions_used:
            gltf["extensionsUsed"] = extensions_used

        json_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
        while len(json_bytes) % 4 != 0:
            json_bytes += b" "
        self._pad4()
        total_len = 12 + 8 + len(json_bytes) + 8 + len(self.bin)
        header = struct.pack("<3I", 0x46546C67, 2, total_len)
        json_chunk = struct.pack("<2I", len(json_bytes), 0x4E4F534A) + json_bytes
        bin_chunk = struct.pack("<2I", len(self.bin), 0x004E4942) + bytes(self.bin)
        return header + json_chunk + bin_chunk


# ---------------------------------------------------------------------------
# Numi Base Model
# ---------------------------------------------------------------------------

def build_numi_base_glb() -> Tuple[bytes, dict]:
    w = GlbWriter()

    tex_skin = w.add_png_texture(make_skin_png(), "tex_numi_skin")
    tex_boots = w.add_png_texture(make_boots_png(), "tex_numi_boots")
    tex_hair = w.add_png_texture(make_hair_png(), "tex_numi_hair")
    tex_face = w.add_png_texture(make_face_atlas_png(), "tex_numi_face_atlas")
    tex_outfit = w.add_png_texture(make_outfit_png("teluk_pagi"), "tex_numi_outfit")

    mat_skin = w.add_material("mat_numi_skin", tex_skin)
    mat_boots = w.add_material("mat_numi_boots", tex_boots)
    mat_hair = w.add_material("mat_numi_hair", tex_hair)
    mat_face = w.add_material("mat_numi_face", tex_face, alpha_mode="BLEND")
    mat_outfit = w.add_material("mat_numi_outfit", tex_outfit, double_sided=True)

    bone_defs: List[Tuple[str, Optional[str], Vec3]] = [
        ("DEF_Hips", None, (0.0, 0.340, 0.0)),
        ("DEF_Spine", "DEF_Hips", (0.0, 0.430, 0.0)),
        ("DEF_Chest", "DEF_Spine", (0.0, 0.535, 0.0)),
        ("DEF_Neck", "DEF_Chest", (0.0, 0.616, 0.0)),
        ("DEF_Head", "DEF_Neck", (0.0, 0.665, 0.0)),
        ("DEF_Hair_L", "DEF_Head", (-0.180, 0.765, 0.005)),
        ("DEF_Hair_R", "DEF_Head", (0.180, 0.765, 0.005)),
        ("DEF_Hair_Back", "DEF_Head", (0.0, 0.755, -0.185)),
        ("DEF_Shoulder_L", "DEF_Chest", (-0.088, 0.568, -0.002)),
        ("DEF_UpperArm_L", "DEF_Shoulder_L", (-0.136, 0.556, -0.002)),
        ("DEF_LowerArm_L", "DEF_UpperArm_L", (-0.210, 0.448, 0.008)),
        ("DEF_Hand_L", "DEF_LowerArm_L", (-0.258, 0.358, 0.024)),
        ("DEF_Fingers_L", "DEF_Hand_L", (-0.276, 0.312, 0.030)),
        ("DEF_Shoulder_R", "DEF_Chest", (0.088, 0.568, -0.002)),
        ("DEF_UpperArm_R", "DEF_Shoulder_R", (0.136, 0.556, -0.002)),
        ("DEF_LowerArm_R", "DEF_UpperArm_R", (0.210, 0.448, 0.008)),
        ("DEF_Hand_R", "DEF_LowerArm_R", (0.258, 0.358, 0.024)),
        ("DEF_Fingers_R", "DEF_Hand_R", (0.276, 0.312, 0.030)),
        ("DEF_UpperLeg_L", "DEF_Hips", (-0.070, 0.310, 0.0)),
        ("DEF_LowerLeg_L", "DEF_UpperLeg_L", (-0.070, 0.178, 0.006)),
        ("DEF_Foot_L", "DEF_LowerLeg_L", (-0.070, 0.068, 0.015)),
        ("DEF_UpperLeg_R", "DEF_Hips", (0.070, 0.310, 0.0)),
        ("DEF_LowerLeg_R", "DEF_UpperLeg_R", (0.070, 0.178, 0.006)),
        ("DEF_Foot_R", "DEF_LowerLeg_R", (0.070, 0.068, 0.015)),
    ]

    bone_world: Dict[str, Vec3] = {n: pos for n, _, pos in bone_defs}
    bone_parent: Dict[str, Optional[str]] = {n: p for n, p, _ in bone_defs}
    bone_joint_idx: Dict[str, int] = {n: i for i, (n, _, _) in enumerate(bone_defs)}

    bone_node_idx: Dict[str, int] = {}
    children_map: Dict[str, List[int]] = {n: [] for n, _, _ in bone_defs}

    for name, parent, world in bone_defs:
        rel = world if parent is None else _vsub(world, bone_world[parent])
        n_idx = w.add_node({"name": name, "translation": [rel[0], rel[1], rel[2]]})
        bone_node_idx[name] = n_idx
        if parent is not None:
            children_map[parent].append(n_idx)

    # Snug socket alignments!
    head_socket_idx = w.add_node({"name": "head_socket", "translation": [0.0, 0.308, -0.010]})
    back_socket_idx = w.add_node({"name": "back_socket", "translation": [0.0, -0.042, -0.088]})
    waist_socket_idx = w.add_node({"name": "waist_socket", "translation": [-0.158, 0.022, 0.026]})

    children_map["DEF_Head"].append(head_socket_idx)
    children_map["DEF_Chest"].append(back_socket_idx)
    children_map["DEF_Hips"].append(waist_socket_idx)

    for name, ch in children_map.items():
        if ch:
            w.nodes[bone_node_idx[name]]["children"] = ch

    armature_idx = w.add_node({"name": "numi_armature", "children": [bone_node_idx["DEF_Hips"]]})

    ibm_bytes = bytearray()
    for _, _, (wx, wy, wz) in bone_defs:
        mat = [1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, -wx, -wy, -wz, 1.0]
        ibm_bytes.extend(struct.pack("<16f", *mat))
    ibm_acc = w.add_accessor(bytes(ibm_bytes), 5126, len(bone_defs), "MAT4")

    skin_idx = len(w.skins)
    w.skins.append({
        "name": "numi_skin",
        "inverseBindMatrices": ibm_acc,
        "skeleton": bone_node_idx["DEF_Hips"],
        "joints": [bone_node_idx[n] for n, _, _ in bone_defs],
    })

    j_hips = bone_joint_idx["DEF_Hips"]
    j_spine = bone_joint_idx["DEF_Spine"]
    j_chest = bone_joint_idx["DEF_Chest"]
    j_neck = bone_joint_idx["DEF_Neck"]
    j_head = bone_joint_idx["DEF_Head"]

    def head_only(x: float, y: float, z: float) -> Tuple[Joint4, Weight4]:
        return ((j_head, 0, 0, 0), (1.0, 0.0, 0.0, 0.0))

    def neck_head_blend(x: float, y: float, z: float) -> Tuple[Joint4, Weight4]:
        if y < 0.654:
            t = _smoothstep(0.620, 0.654, y)
            return ((j_neck, j_head, 0, 0), (0.35 * (1.0 - t), 0.65 + 0.35 * t, 0.0, 0.0))
        return ((j_head, 0, 0, 0), (1.0, 0.0, 0.0, 0.0))

    def torso_weight(x: float, y: float, z: float) -> Tuple[Joint4, Weight4]:
        if y < 0.390:
            t = _smoothstep(0.320, 0.390, y)
            return ((j_hips, j_spine, 0, 0), (1.0 - 0.35 * t, 0.35 * t, 0.0, 0.0))
        if y < 0.495:
            t = _smoothstep(0.390, 0.495, y)
            return ((j_spine, j_chest, 0, 0), (1.0 - t, t, 0.0, 0.0))
        return ((j_chest, j_spine, 0, 0), (0.88, 0.12, 0.0, 0.0))

    body_skin = MeshBuilder(skinned=True)
    body_boots = MeshBuilder(skinned=True)
    hair = MeshBuilder(skinned=True)
    face = MeshBuilder(skinned=True)
    vest = MeshBuilder(skinned=True)
    poncho = MeshBuilder(skinned=True)

    build_acnh_head_and_ears(body_skin, head_only, neck_head_blend)
    build_organic_torso_legs_and_boots(body_skin, body_boots, bone_joint_idx, torso_weight)
    for side, sfx in ((-1.0, "L"), (1.0, "R")):
        build_organic_arm_and_sculpted_hand(body_skin, side, sfx, bone_joint_idx)
    build_sculpted_hair_and_star_clip(hair, bone_joint_idx)
    build_face_decal_patch(face, j_head)
    build_tailored_outfits(vest, poncho, bone_joint_idx, torso_weight)

    m_body = w.add_mesh_primitives("mesh_numi_body", [(body_skin, mat_skin), (body_boots, mat_boots)])
    m_hair = w.add_mesh("mesh_numi_hair", hair, mat_hair)
    m_face = w.add_mesh("mesh_numi_face", face, mat_face)
    m_vest = w.add_mesh("outfit_vest_explorer", vest, mat_outfit)
    m_poncho = w.add_mesh("outfit_coat_poncho", poncho, mat_outfit)

    n_body = w.add_node({"name": "mesh_numi_body", "mesh": m_body, "skin": skin_idx})
    n_hair = w.add_node({"name": "mesh_numi_hair", "mesh": m_hair, "skin": skin_idx})
    n_face = w.add_node({"name": "mesh_numi_face", "mesh": m_face, "skin": skin_idx})
    n_vest = w.add_node({"name": "outfit_vest_explorer", "mesh": m_vest, "skin": skin_idx})
    n_poncho = w.add_node({"name": "outfit_coat_poncho", "mesh": m_poncho, "skin": skin_idx})

    root_idx = w.add_node({
        "name": "numi_root",
        "children": [armature_idx, n_body, n_hair, n_face, n_vest, n_poncho],
    })

    # 7 Skeletal Animations
    def add_anim(name: str, duration: float, fps: int, pose_fn) -> None:
        n_frames = max(2, int(round(duration * fps)) + 1)
        times = [duration * (i / (n_frames - 1)) for i in range(n_frames)]
        t_bytes = b"".join(struct.pack("<f", t) for t in times)
        t_acc = w.add_accessor(t_bytes, 5126, n_frames, "SCALAR", min_vals=[times[0]], max_vals=[times[-1]])

        rot_tracks: Dict[str, List[Tuple[float, float, float, float]]] = {}
        pos_tracks: Dict[str, List[Vec3]] = {}

        for i in range(n_frames):
            phase = i / (n_frames - 1)
            rots, deltas = pose_fn(phase)
            for bname, euler in rots.items():
                rot_tracks.setdefault(bname, []).append(_euler_xyz_to_quat(*euler))
            for bname, dp in deltas.items():
                parent_n = bone_parent[bname]
                base_p = bone_world[bname] if parent_n is None else _vsub(bone_world[bname], bone_world[parent_n])
                pos_tracks.setdefault(bname, []).append(_vadd(base_p, dp))

        samplers, channels = [], []
        for bname, quats in rot_tracks.items():
            q_bytes = b"".join(struct.pack("<4f", *q) for q in quats)
            q_acc = w.add_accessor(q_bytes, 5126, n_frames, "VEC4")
            s_idx = len(samplers)
            samplers.append({"input": t_acc, "interpolation": "LINEAR", "output": q_acc})
            channels.append({"sampler": s_idx, "target": {"node": bone_node_idx[bname], "path": "rotation"}})
        for bname, pts in pos_tracks.items():
            p_bytes = b"".join(struct.pack("<3f", *p) for p in pts)
            p_acc = w.add_accessor(p_bytes, 5126, n_frames, "VEC3")
            s_idx = len(samplers)
            samplers.append({"input": t_acc, "interpolation": "LINEAR", "output": p_acc})
            channels.append({"sampler": s_idx, "target": {"node": bone_node_idx[bname], "path": "translation"}})
        w.animations.append({"name": name, "samplers": samplers, "channels": channels})

    tau = 2.0 * math.pi

    def pose_idle(p: float):
        s, c = math.sin(p * tau), math.cos(p * tau)
        return (
            {
                "DEF_Chest": (0.035 * s, 0.045 * c, 0.02 * s),
                "DEF_Head": (0.04 * s, 0.08 * math.sin(p * tau * 0.5), 0.05 * c),
                "DEF_UpperArm_L": (0.05 * s, 0.0, 0.06 + 0.04 * s),
                "DEF_UpperArm_R": (-0.05 * s, 0.0, -0.06 - 0.04 * s),
                "DEF_LowerArm_L": (-0.08 - 0.04 * s, 0.0, 0.0),
                "DEF_LowerArm_R": (-0.08 + 0.04 * s, 0.0, 0.0),
                "DEF_Fingers_L": (0.0, 0.0, -0.10 - 0.06 * s),
                "DEF_Fingers_R": (0.0, 0.0, 0.10 + 0.06 * s),
                "DEF_Hair_L": (0.0, 0.0, 0.05 * s),
                "DEF_Hair_R": (0.0, 0.0, -0.05 * s),
                "DEF_Hair_Back": (0.04 * s, 0.0, 0.0),
            },
            {"DEF_Hips": (0.0, 0.016 * s, 0.0)},
        )

    def pose_senang(p: float):
        hop, s = abs(math.sin(p * tau)), math.sin(p * tau * 2.0)
        return (
            {
                "DEF_Chest": (-0.06 * hop, 0.0, 0.07 * s),
                "DEF_Head": (-0.11 * hop, 0.0, 0.09 * s),
                "DEF_UpperArm_L": (-0.28 * hop, 0.0, -1.55 * hop),
                "DEF_UpperArm_R": (-0.28 * hop, 0.0, 1.55 * hop),
                "DEF_LowerArm_L": (-0.20 * hop, 0.0, -0.15 * s),
                "DEF_LowerArm_R": (-0.20 * hop, 0.0, 0.15 * s),
                "DEF_Fingers_L": (0.0, 0.0, 0.18 * hop),
                "DEF_Fingers_R": (0.0, 0.0, -0.18 * hop),
                "DEF_UpperLeg_L": (0.22 * hop, 0.0, 0.0),
                "DEF_UpperLeg_R": (0.22 * hop, 0.0, 0.0),
                "DEF_Hair_L": (0.0, 0.0, -0.16 * hop),
                "DEF_Hair_R": (0.0, 0.0, 0.16 * hop),
                "DEF_Hair_Back": (-0.14 * hop, 0.0, 0.0),
            },
            {"DEF_Hips": (0.0, 0.10 * hop, 0.0)},
        )

    def pose_berpikir(p: float):
        s = math.sin(p * tau)
        hold = math.sin(min(1.0, p * 2.0) * math.pi * 0.5) * math.sin(min(1.0, (1.0 - p) * 2.0) * math.pi * 0.5)
        k = 0.65 + 0.35 * hold
        return (
            {
                "DEF_Chest": (0.05 * k, 0.11 * k, -0.05 * k),
                "DEF_Head": (-0.05 * k, 0.14 * k, -0.24 * k + 0.04 * s),
                "DEF_UpperArm_R": (-0.88 * k, 0.22 * k, 0.48 * k),
                "DEF_LowerArm_R": (-0.80 * k, 0.0, 0.52 * k),
                "DEF_Hand_R": (0.0, 0.0, 0.20 * k),
                "DEF_Fingers_R": (0.0, 0.0, 0.32 * k),
                "DEF_UpperArm_L": (0.10, 0.0, 0.12),
                "DEF_Hair_L": (0.0, 0.0, 0.07 * s),
                "DEF_Hair_R": (0.0, 0.0, -0.07 * s),
            },
            {"DEF_Hips": (0.012 * s, 0.008 * s, 0.0)},
        )

    def pose_semangat(p: float):
        s = math.sin(p * tau * 2.0)
        b = abs(s)
        return (
            {
                "DEF_Chest": (0.07 * b, 0.12 * s, 0.0),
                "DEF_Head": (-0.07 * b, -0.07 * s, 0.05 * s),
                "DEF_UpperArm_L": (-1.15 * max(0.0, s), 0.0, -0.75 * max(0.0, s)),
                "DEF_UpperArm_R": (-1.15 * max(0.0, -s), 0.0, 0.75 * max(0.0, -s)),
                "DEF_LowerArm_L": (-0.55 * max(0.0, s), 0.0, 0.0),
                "DEF_LowerArm_R": (-0.55 * max(0.0, -s), 0.0, 0.0),
                "DEF_Fingers_L": (0.0, 0.0, -0.35 * max(0.0, s)),
                "DEF_Fingers_R": (0.0, 0.0, 0.35 * max(0.0, -s)),
                "DEF_Hair_L": (0.0, 0.0, 0.10 * s),
                "DEF_Hair_R": (0.0, 0.0, -0.10 * s),
                "DEF_Hair_Back": (-0.08 * b, 0.0, 0.0),
            },
            {"DEF_Hips": (0.0, 0.05 * b, 0.0)},
        )

    def pose_sedih(p: float):
        s = math.sin(p * tau)
        return (
            {
                "DEF_Chest": (0.15 + 0.03 * s, 0.0, 0.0),
                "DEF_Head": (0.25 + 0.04 * s, 0.05 * s, 0.04 * s),
                "DEF_UpperArm_L": (0.14, 0.0, 0.18),
                "DEF_UpperArm_R": (0.14, 0.0, -0.18),
                "DEF_Fingers_L": (0.0, 0.0, -0.18),
                "DEF_Fingers_R": (0.0, 0.0, 0.18),
            },
            {"DEF_Hips": (0.0, -0.022 + 0.008 * s, 0.0)},
        )

    def pose_mengantuk(p: float):
        s = math.sin(p * tau)
        return (
            {
                "DEF_Chest": (0.08 + 0.04 * s, 0.0, 0.04 * math.cos(p * tau)),
                "DEF_Head": (0.22 + 0.14 * s, 0.0, 0.09 * math.cos(p * tau)),
                "DEF_UpperArm_L": (0.08, 0.0, 0.10),
                "DEF_UpperArm_R": (0.08, 0.0, -0.10),
            },
            {"DEF_Hips": (0.0, -0.014 + 0.009 * s, 0.0)},
        )

    def pose_bangga(p: float):
        s = math.sin(p * tau)
        return (
            {
                "DEF_Chest": (-0.14 + 0.04 * s, 0.07 * s, 0.0),
                "DEF_Head": (-0.09 + 0.05 * s, -0.07 * s, 0.04 * s),
                "DEF_UpperArm_L": (0.10, 0.0, -0.50),
                "DEF_LowerArm_L": (0.0, 0.0, 0.88),
                "DEF_Fingers_L": (0.0, 0.0, -0.35),
                "DEF_UpperArm_R": (0.10, 0.0, 0.50),
                "DEF_LowerArm_R": (0.0, 0.0, -0.88),
                "DEF_Fingers_R": (0.0, 0.0, 0.35),
            },
            {"DEF_Hips": (0.0, 0.028 + 0.014 * s, 0.0)},
        )

    add_anim("anim_idle", 2.4, 24, pose_idle)
    add_anim("anim_senang", 1.4, 24, pose_senang)
    add_anim("anim_berpikir", 2.0, 24, pose_berpikir)
    add_anim("anim_semangat", 1.4, 24, pose_semangat)
    add_anim("anim_sedih", 2.0, 24, pose_sedih)
    add_anim("anim_mengantuk", 2.4, 24, pose_mengantuk)
    add_anim("anim_bangga", 1.8, 24, pose_bangga)

    stats = {
        "bones": len(bone_defs),
        "sockets": ["head_socket", "back_socket", "waist_socket"],
        "animations": [a["name"] for a in w.animations],
        "tris": {
            "mesh_numi_body_skin": len(body_skin.indices) // 3,
            "mesh_numi_body_boots": len(body_boots.indices) // 3,
            "mesh_numi_hair": len(hair.indices) // 3,
            "mesh_numi_face": len(face.indices) // 3,
            "outfit_vest_explorer": len(vest.indices) // 3,
            "outfit_coat_poncho": len(poncho.indices) // 3,
        },
    }
    stats["tris_total"] = sum(stats["tris"].values())
    stats["tris_active_single_outfit"] = stats["tris_total"] - stats["tris"]["outfit_coat_poncho"]
    return w.build_glb([root_idx]), stats


# ---------------------------------------------------------------------------
# Sculpted Modular Rigid Accessories (.glb)
# ---------------------------------------------------------------------------

def build_accessory_glb(kind: str) -> Tuple[bytes, int]:
    w = GlbWriter()
    tex = w.add_png_texture(make_prop_png(kind), f"tex_acc_{kind}")
    mat_name = "mat_prop_lantern_glow" if kind == "lantern_pijar" else f"mat_acc_{kind}"
    emissive = [0.45, 0.34, 0.12] if kind == "lantern_pijar" else None
    mat = w.add_material(mat_name, tex, emissive=emissive)

    mb = MeshBuilder(skinned=False)
    no_joint = lambda x, y, z: ((0, 0, 0, 0), (1.0, 0.0, 0.0, 0.0))

    if kind == "star_hat":
        hat_rings = [
            (-0.018, 0.258, 0.248, 0.016, 0.18),
            (-0.004, 0.212, 0.204, 0.008, 0.34),
            (0.008, 0.156, 0.152, 0.000, 0.52),
            (0.012, 0.158, 0.154, 0.000, 0.60),
            (0.046, 0.152, 0.148, 0.000, 0.74),
            (0.088, 0.132, 0.132, 0.000, 0.30),
            (0.116, 0.086, 0.092, 0.000, 0.14),
            (0.108, 0.036, 0.044, 0.000, 0.08),
        ]
        hp, hu, hr = [], [], []
        for y, rx, rz, bw, v_uv in hat_rings:
            rp, ru = [], []
            for iu in range(15):
                tu = iu / 14
                ang = tu * 2.0 * math.pi
                wy = bw * (-math.cos(ang * 2.0))
                rp.append((math.sin(ang) * rx, y + wy, math.cos(ang) * rz))
                ru.append((tu, v_uv))
            hp.append(rp)
            hu.append(ru)
            hr.append((0.0, y, 0.0))
        mb.add_grid_surface(hp, hu, no_joint, wrap_u=True, cap_start=False, cap_end=True, outward_ref=hr)
        mb.add_star_prism(
            (0.0, 0.046, 0.158), (1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0),
            r_outer=0.044, r_inner=0.020, half_depth=0.011,
            joint_fn=no_joint, uv_box=(0.1, 0.80, 0.9, 0.98),
        )

    elif kind == "map_pack":
        # Snug leather explorer satchel hugging back_socket cleanly!
        def box_profile(ang: float, tv: float) -> Tuple[float, float]:
            ca, sa = math.cos(ang), math.sin(ang)
            return ((1.0 if ca >= 0 else -1.0) * (abs(ca) ** 0.72), (1.0 if sa >= 0 else -1.0) * (abs(sa) ** 0.72))

        bag_centers = [
            (0.0, -0.108, -0.044),
            (0.0, -0.064, -0.052),
            (0.0, 0.004, -0.050),
            (0.0, 0.070, -0.044),
            (0.0, 0.096, -0.036),
        ]
        mb.add_spline_tube(
            bag_centers, [0.094, 0.112, 0.110, 0.100, 0.086], [0.048, 0.058, 0.056, 0.050, 0.042],
            segs_u=10, joint_fn=no_joint, uv_box=(0.0, 0.36, 1.0, 0.80),
            cap_start=True, cap_end=True, profile_fn=box_profile, ref_up=(0.0, 0.0, 1.0),
        )
        mb.add_spline_tube(
            [(0.0, 0.098, -0.038), (0.0, 0.056, -0.086), (0.0, 0.010, -0.108)],
            [0.088, 0.104, 0.096], [0.020, 0.016, 0.011],
            segs_u=8, joint_fn=no_joint, uv_box=(0.0, 0.38, 1.0, 0.72),
            cap_start=True, cap_end=True, ref_up=(0.0, 0.0, 1.0),
        )
        for sx in (-0.044, 0.044):
            mb.add_spline_tube(
                [(sx, 0.072, -0.088), (sx, -0.010, -0.112), (sx, -0.074, -0.108)],
                [0.012, 0.012, 0.012], [0.006, 0.006, 0.006],
                segs_u=5, joint_fn=no_joint, uv_box=(0.1, 0.84, 0.9, 0.98),
                cap_start=True, cap_end=True, ref_up=(0.0, 0.0, 1.0),
            )
        # Rolled parchment map scroll protruding diagonally
        mb.add_spline_tube(
            [(-0.072, 0.068, -0.026), (0.006, 0.098, -0.034), (0.088, 0.132, -0.044), (0.110, 0.142, -0.047)],
            [0.027, 0.028, 0.031, 0.023], [0.027, 0.028, 0.031, 0.023],
            segs_u=8, joint_fn=no_joint, uv_box=(0.0, 0.02, 1.0, 0.32),
            cap_start=True, cap_end=True, ref_up=(0.0, 1.0, 0.0),
        )

    else:  # lantern_pijar
        bail = [
            (math.cos(k / 6.0 * math.pi) * 0.026, 0.068 + math.sin(k / 6.0 * math.pi) * 0.026, 0.0)
            for k in range(7)
        ]
        mb.add_spline_tube(
            bail, [0.005] * len(bail), [0.005] * len(bail),
            segs_u=5, joint_fn=no_joint, uv_box=(0.05, 0.04, 0.95, 0.26),
            cap_start=True, cap_end=True, ref_up=(0.0, 0.0, 1.0),
        )
        mb.add_spline_tube(
            [(0.0, 0.072, 0.0), (0.0, 0.056, 0.0), (0.0, 0.038, 0.0), (0.0, 0.030, 0.0)],
            [0.018, 0.040, 0.058, 0.052], [0.018, 0.040, 0.058, 0.052],
            segs_u=8, joint_fn=no_joint, uv_box=(0.05, 0.04, 0.95, 0.26),
            cap_start=True, cap_end=True, ref_up=(0.0, 0.0, 1.0),
        )
        mb.add_spline_tube(
            [(0.0, 0.030, 0.0), (0.0, -0.015, 0.0), (0.0, -0.058, 0.0)],
            [0.044, 0.048, 0.042], [0.044, 0.048, 0.042],
            segs_u=8, joint_fn=no_joint, uv_box=(0.05, 0.34, 0.95, 0.72),
            cap_start=False, cap_end=False, ref_up=(0.0, 0.0, 1.0),
        )
        for k in range(4):
            ang = math.radians(45.0 + k * 90.0)
            cx, cz = math.cos(ang) * 0.050, math.sin(ang) * 0.050
            mb.add_spline_tube(
                [(cx, 0.034, cz), (cx * 1.04, -0.014, cz * 1.04), (cx * 0.96, -0.060, cz * 0.96)],
                [0.0055, 0.0055, 0.0055], [0.0055, 0.0055, 0.0055],
                segs_u=4, joint_fn=no_joint, uv_box=(0.05, 0.04, 0.95, 0.26),
                cap_start=False, cap_end=False, ref_up=(0.0, 0.0, 1.0),
            )
        mb.add_spline_tube(
            [(0.0, -0.056, 0.0), (0.0, -0.072, 0.0), (0.0, -0.086, 0.0)],
            [0.054, 0.058, 0.044], [0.054, 0.058, 0.044],
            segs_u=8, joint_fn=no_joint, uv_box=(0.05, 0.04, 0.95, 0.26),
            cap_start=True, cap_end=True, ref_up=(0.0, 0.0, 1.0),
        )
        mb.add_ellipsoid(
            (0.0, -0.012, 0.0), (0.022, 0.020, 0.022), 6, 5, no_joint, (0.1, 0.78, 0.9, 0.98)
        )

    m_idx = w.add_mesh(f"mesh_acc_{kind}", mb, mat)
    n_idx = w.add_node({"name": f"acc_{kind}", "mesh": m_idx})
    return w.build_glb([n_idx]), len(mb.indices) // 3


def main() -> None:
    root = Path(__file__).resolve().parent.parent
    models_dir = root / "assets" / "models"
    textures_dir = root / "assets" / "textures"
    models_dir.mkdir(parents=True, exist_ok=True)
    textures_dir.mkdir(parents=True, exist_ok=True)

    base_glb, stats = build_numi_base_glb()
    (models_dir / "numi_base.glb").write_bytes(base_glb)
    print(f"Wrote numi_base.glb ({len(base_glb)/1024:.1f} KB) | stats: {json.dumps(stats)}")

    for kind, fname in [
        ("star_hat", "acc_head_star_hat.glb"),
        ("map_pack", "acc_back_map_pack.glb"),
        ("lantern_pijar", "acc_waist_lantern_pijar.glb"),
    ]:
        data, tris = build_accessory_glb(kind)
        (models_dir / fname).write_bytes(data)
        print(f"Wrote {fname} ({len(data)/1024:.1f} KB, {tris} tris)")

    for variant in ("teluk_pagi", "pulau_pelangi", "lautan_bintang"):
        png = make_outfit_png(variant)
        (textures_dir / f"outfit_{variant}.png").write_bytes(png)
        print(f"Wrote outfit_{variant}.png ({len(png)/1024:.1f} KB)")

    face_png = make_face_atlas_png()
    (textures_dir / "numi_face_atlas.png").write_bytes(face_png)
    print(f"Wrote numi_face_atlas.png ({len(face_png)/1024:.1f} KB)")


if __name__ == "__main__":
    main()
