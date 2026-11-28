#!/usr/bin/env python3
"""Procedural generator for HLFx Masters 3D models (.obj), textures (.png), icons, and WAV audio."""

from __future__ import annotations

import json
import math
import pathlib
import struct
import wave
from dataclasses import dataclass, field

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = pathlib.Path(__file__).resolve().parent.parent
MODELS_DIR = ROOT / "Resources" / "Models"
TEXTURES_DIR = ROOT / "Resources" / "Textures"
AUDIO_DIR = ROOT / "Resources" / "Audio"
ASSETS_DIR = ROOT / "Sources" / "App" / "Assets.xcassets"


# ---------------------------------------------------------------------------
# 1. 3D OBJ Mesh Builder
# ---------------------------------------------------------------------------


@dataclass
class ObjMesh:
    vertices: list[tuple[float, float, float]] = field(default_factory=list)
    uvs: list[tuple[float, float]] = field(default_factory=list)
    normals: list[tuple[float, float, float]] = field(default_factory=list)
    faces: list[tuple[tuple[int, int, int], tuple[int, int, int], tuple[int, int, int]]] = field(
        default_factory=list
    )

    def add_triangle(
        self,
        p0: tuple[float, float, float],
        p1: tuple[float, float, float],
        p2: tuple[float, float, float],
        uv0: tuple[float, float] = (0.0, 0.0),
        uv1: tuple[float, float] = (1.0, 0.0),
        uv2: tuple[float, float] = (0.5, 1.0),
    ) -> None:
        v0 = np.array(p0, dtype=np.float64)
        v1 = np.array(p1, dtype=np.float64)
        v2 = np.array(p2, dtype=np.float64)
        cross = np.cross(v1 - v0, v2 - v0)
        norm = np.linalg.norm(cross)
        if norm < 1e-8:
            return
        n = cross / norm

        base_v = len(self.vertices) + 1
        base_vt = len(self.uvs) + 1
        base_vn = len(self.normals) + 1

        self.vertices.extend([p0, p1, p2])
        self.uvs.extend([uv0, uv1, uv2])
        self.normals.append((float(n[0]), float(n[1]), float(n[2])))

        self.faces.append(
            (
                (base_v, base_vt, base_vn),
                (base_v + 1, base_vt + 1, base_vn),
                (base_v + 2, base_vt + 2, base_vn),
            )
        )

    def add_quad(
        self,
        p0: tuple[float, float, float],
        p1: tuple[float, float, float],
        p2: tuple[float, float, float],
        p3: tuple[float, float, float],
    ) -> None:
        self.add_triangle(p0, p1, p2, (0.0, 0.0), (1.0, 0.0), (1.0, 1.0))
        self.add_triangle(p0, p2, p3, (0.0, 0.0), (1.0, 1.0), (0.0, 1.0))

    def add_box(
        self,
        cx: float,
        cy: float,
        cz: float,
        sx: float,
        sy: float,
        sz: float,
        taper_top: float = 1.0,
    ) -> None:
        hx, hy, hz = sx * 0.5, sy * 0.5, sz * 0.5
        tx, tz = hx * taper_top, hz * taper_top
        # Bottom corners (y - hy), Top corners (y + hy)
        b0 = (cx - hx, cy - hy, cz + hz)
        b1 = (cx + hx, cy - hy, cz + hz)
        b2 = (cx + hx, cy - hy, cz - hz)
        b3 = (cx - hx, cy - hy, cz - hz)
        t0 = (cx - tx, cy + hy, cz + tz)
        t1 = (cx + tx, cy + hy, cz + tz)
        t2 = (cx + tx, cy + hy, cz - tz)
        t3 = (cx - tx, cy + hy, cz - tz)

        self.add_quad(b0, b1, t1, t0)  # +Z
        self.add_quad(b1, b2, t2, t1)  # +X
        self.add_quad(b2, b3, t3, t2)  # -Z
        self.add_quad(b3, b0, t0, t3)  # -X
        self.add_quad(t0, t1, t2, t3)  # +Y
        self.add_quad(b3, b2, b1, b0)  # -Y

    def add_cylinder(
        self,
        cx: float,
        cy: float,
        cz: float,
        radius_bottom: float,
        radius_top: float,
        height: float,
        segments: int = 16,
        axis: str = "y",
    ) -> None:
        h2 = height * 0.5

        def pt(r: float, theta: float, d: float) -> tuple[float, float, float]:
            c = r * math.cos(theta)
            s = r * math.sin(theta)
            if axis == "y":
                return (cx + c, cy + d, cz + s)
            if axis == "z":
                return (cx + c, cy + s, cz + d)
            return (cx + d, cy + c, cz + s)

        top_center = pt(0.0, 0.0, h2)
        bot_center = pt(0.0, 0.0, -h2)

        for i in range(segments):
            a0 = 2.0 * math.pi * i / segments
            a1 = 2.0 * math.pi * ((i + 1) % segments) / segments
            b0 = pt(radius_bottom, a0, -h2)
            b1 = pt(radius_bottom, a1, -h2)
            t0 = pt(radius_top, a0, h2)
            t1 = pt(radius_top, a1, h2)
            # Outward winding depends on axis orientation
            if axis == "y":
                self.add_quad(b1, b0, t0, t1)
                if radius_top > 1e-6:
                    self.add_triangle(top_center, t1, t0)
                if radius_bottom > 1e-6:
                    self.add_triangle(bot_center, b0, b1)
            else:
                self.add_quad(b0, b1, t1, t0)
                if radius_top > 1e-6:
                    self.add_triangle(top_center, t0, t1)
                if radius_bottom > 1e-6:
                    self.add_triangle(bot_center, b1, b0)

    def add_dome(
        self,
        cx: float,
        cy: float,
        cz: float,
        rx: float,
        ry: float,
        rz: float,
        rings: int = 8,
        segments: int = 16,
        full_sphere: bool = False,
    ) -> None:
        phi_start = -math.pi * 0.5 if full_sphere else 0.0
        phi_end = math.pi * 0.5

        def spt(phi: float, theta: float) -> tuple[float, float, float]:
            cp = math.cos(phi)
            return (
                cx + rx * cp * math.cos(theta),
                cy + ry * math.sin(phi),
                cz + rz * cp * math.sin(theta),
            )

        for r in range(rings):
            p0 = phi_start + (phi_end - phi_start) * (r / rings)
            p1 = phi_start + (phi_end - phi_start) * ((r + 1) / rings)
            for s in range(segments):
                t0 = 2.0 * math.pi * s / segments
                t1 = 2.0 * math.pi * ((s + 1) % segments) / segments
                v00 = spt(p0, t0)
                v10 = spt(p0, t1)
                v11 = spt(p1, t1)
                v01 = spt(p1, t0)
                self.add_triangle(v10, v00, v01)
                self.add_triangle(v10, v01, v11)

        if not full_sphere:
            center = (cx, cy, cz)
            for s in range(segments):
                t0 = 2.0 * math.pi * s / segments
                t1 = 2.0 * math.pi * ((s + 1) % segments) / segments
                self.add_triangle(center, spt(0.0, t0), spt(0.0, t1))

    def write(self, path: pathlib.Path, object_name: str) -> None:
        lines = [f"# HLFx Masters 3D Asset: {object_name}", f"o {object_name}"]
        for x, y, z in self.vertices:
            lines.append(f"v {x:.5f} {y:.5f} {z:.5f}")
        for u, v in self.uvs:
            lines.append(f"vt {u:.5f} {v:.5f}")
        for nx, ny, nz in self.normals:
            lines.append(f"vn {nx:.5f} {ny:.5f} {nz:.5f}")
        for a, b, c in self.faces:
            lines.append(f"f {a[0]}/{a[1]}/{a[2]} {b[0]}/{b[1]}/{b[2]} {c[0]}/{c[1]}/{c[2]}")
        path.write_text("\n".join(lines) + "\n", encoding="utf-8")


def generate_models() -> None:
    MODELS_DIR.mkdir(parents=True, exist_ok=True)

    # 1. Warrior Helmet (dome + brow ridge + spartan crest + cheek guards)
    m = ObjMesh()
    m.add_dome(0.0, 0.04, 0.0, 0.24, 0.25, 0.26, rings=7, segments=16)
    m.add_box(0.0, 0.02, 0.22, 0.34, 0.08, 0.12, taper_top=0.85)  # visor brow
    m.add_box(0.0, 0.27, -0.02, 0.07, 0.14, 0.36, taper_top=0.75)  # top mohawk crest
    m.add_box(-0.18, -0.06, 0.11, 0.08, 0.18, 0.16, taper_top=0.9)  # left cheek
    m.add_box(0.18, -0.06, 0.11, 0.08, 0.18, 0.16, taper_top=0.9)  # right cheek
    m.write(MODELS_DIR / "warrior_helmet.obj", "warrior_helmet")

    # 2. Warrior Sword (handle + pommel + crossguard + tapered blade)
    m = ObjMesh()
    m.add_cylinder(0.0, -0.14, 0.0, 0.032, 0.032, 0.22, segments=10, axis="y")  # grip
    m.add_dome(0.0, -0.26, 0.0, 0.05, 0.045, 0.05, rings=4, segments=10, full_sphere=True)  # pommel
    m.add_box(0.0, -0.02, 0.0, 0.24, 0.045, 0.07, taper_top=1.0)  # guard
    m.add_box(0.0, 0.32, 0.0, 0.085, 0.64, 0.028, taper_top=0.55)  # main blade
    m.add_cylinder(0.0, 0.70, 0.0, 0.035, 0.002, 0.14, segments=4, axis="y")  # tip
    m.write(MODELS_DIR / "warrior_sword.obj", "warrior_sword")

    # 3. Warrior Shield (beveled kite shield + boss)
    m = ObjMesh()
    m.add_box(0.0, 0.05, 0.0, 0.34, 0.38, 0.055, taper_top=1.06)
    m.add_box(0.0, -0.22, 0.0, 0.34, 0.20, 0.055, taper_top=0.35)
    m.add_dome(0.0, 0.05, 0.03, 0.09, 0.09, 0.06, rings=5, segments=12)
    m.write(MODELS_DIR / "warrior_shield.obj", "warrior_shield")

    # 4. Boss Horned Crown Helmet
    m = ObjMesh()
    m.add_dome(0.0, 0.05, 0.0, 0.34, 0.36, 0.36, rings=8, segments=18)
    m.add_box(0.0, 0.04, 0.30, 0.48, 0.12, 0.16, taper_top=0.85)  # menacing brow
    m.add_box(0.0, 0.36, 0.0, 0.24, 0.14, 0.24, taper_top=1.18)  # crown plate
    # Horns
    for side in (-1.0, 1.0):
        m.add_box(side * 0.36, 0.22, 0.02, 0.18, 0.12, 0.12, taper_top=0.8)
        m.add_cylinder(side * 0.48, 0.42, 0.02, 0.075, 0.01, 0.36, segments=10, axis="y")
    m.write(MODELS_DIR / "boss_helmet.obj", "boss_helmet")

    # 5. Boss Colossal Double-Bladed Axe
    m = ObjMesh()
    m.add_cylinder(0.0, 0.0, 0.0, 0.045, 0.05, 1.45, segments=12, axis="y")  # shaft
    m.add_box(0.0, 0.50, 0.0, 0.22, 0.22, 0.16, taper_top=1.0)  # hub
    for side in (-1.0, 1.0):
        m.add_box(side * 0.30, 0.50, 0.0, 0.38, 0.42, 0.055, taper_top=1.22)  # blade flare
        m.add_box(side * 0.50, 0.50, 0.0, 0.08, 0.50, 0.022, taper_top=1.0)  # cutting edge
    m.add_cylinder(0.0, 0.79, 0.0, 0.06, 0.005, 0.22, segments=6, axis="y")  # top spike
    m.write(MODELS_DIR / "boss_axe.obj", "boss_axe")

    # 6. Spinning Saw Blade (12 teeth + center hub)
    m = ObjMesh()
    m.add_cylinder(0.0, 0.0, 0.0, 0.92, 0.92, 0.08, segments=24, axis="y")  # disc
    m.add_cylinder(0.0, 0.0, 0.0, 0.28, 0.24, 0.18, segments=16, axis="y")  # center hub
    teeth = 12
    for i in range(teeth):
        a0 = 2.0 * math.pi * i / teeth
        a1 = a0 + (2.0 * math.pi / teeth) * 0.55
        am = a0 + (2.0 * math.pi / teeth) * 0.72
        r_in = 0.88
        r_out = 1.24
        y_top, y_bot = 0.032, -0.032
        p0_t = (r_in * math.cos(a0), y_top, r_in * math.sin(a0))
        p1_t = (r_in * math.cos(a1), y_top, r_in * math.sin(a1))
        pt_t = (r_out * math.cos(am), y_top * 0.5, r_out * math.sin(am))
        p0_b = (r_in * math.cos(a0), y_bot, r_in * math.sin(a0))
        p1_b = (r_in * math.cos(a1), y_bot, r_in * math.sin(a1))
        pt_b = (r_out * math.cos(am), y_bot * 0.5, r_out * math.sin(am))
        m.add_triangle(p0_t, pt_t, p1_t)
        m.add_triangle(p0_b, p1_b, pt_b)
        m.add_quad(p0_b, p0_t, pt_t, pt_b)
        m.add_quad(pt_b, pt_t, p1_t, p1_b)
    m.write(MODELS_DIR / "saw_blade.obj", "saw_blade")

    # 7. Pendulum Warhammer Head
    m = ObjMesh()
    m.add_box(0.0, 0.0, 0.0, 0.96, 0.56, 0.56, taper_top=0.96)
    for side in (-1.0, 1.0):
        m.add_box(side * 0.54, 0.0, 0.0, 0.14, 0.66, 0.66, taper_top=0.92)
    m.add_cylinder(0.0, 0.45, 0.0, 0.09, 0.09, 0.40, segments=12, axis="y")
    m.write(MODELS_DIR / "warhammer.obj", "warhammer")

    # 8. Coin Medallion (beveled cylinder + inner rim)
    m = ObjMesh()
    m.add_cylinder(0.0, 0.0, 0.0, 0.42, 0.42, 0.11, segments=20, axis="z")
    m.add_cylinder(0.0, 0.0, 0.06, 0.34, 0.30, 0.03, segments=20, axis="z")
    m.add_cylinder(0.0, 0.0, -0.06, 0.30, 0.34, 0.03, segments=20, axis="z")
    m.write(MODELS_DIR / "coin_medallion.obj", "coin_medallion")

    # 9. Castle Gate Archway (for finish line / boss fortress)
    m = ObjMesh()
    for sx in (-2.4, 2.4):
        m.add_box(sx, 1.9, 0.0, 1.25, 3.8, 1.35, taper_top=0.94)  # twin towers
        m.add_box(sx, 3.95, 0.0, 1.45, 0.35, 1.55, taper_top=1.05)  # tower cap
        for bx in (-0.45, 0.45):
            for bz in (-0.50, 0.50):
                m.add_box(sx + bx, 4.30, bz, 0.34, 0.42, 0.34)  # crenellations
    m.add_box(0.0, 3.25, 0.0, 3.8, 1.05, 1.1)  # arch bridge
    for cx in (-1.2, -0.4, 0.4, 1.2):
        m.add_box(cx, 3.96, 0.42, 0.42, 0.40, 0.25)
        m.add_box(cx, 3.96, -0.42, 0.42, 0.40, 0.25)
    m.write(MODELS_DIR / "castle_gate.obj", "castle_gate")


# ---------------------------------------------------------------------------
# 2. Textures & App Icons
# ---------------------------------------------------------------------------


def generate_textures() -> None:
    TEXTURES_DIR.mkdir(parents=True, exist_ok=True)

    # Track albedo (clean bright modern lane surface with dashed lines and side rails)
    w, h = 1024, 1024
    arr = np.zeros((h, w, 3), dtype=np.uint8)
    x_norm = np.linspace(-1.0, 1.0, w)[None, :]
    # Subtle center highlight
    base_r = np.clip(236 - 18 * (x_norm**2), 200, 248)
    base_g = np.clip(242 - 14 * (x_norm**2), 208, 250)
    base_b = np.clip(252 - 8 * (x_norm**2), 220, 255)
    arr[:, :, 0] = base_r.astype(np.uint8)
    arr[:, :, 1] = base_g.astype(np.uint8)
    arr[:, :, 2] = base_b.astype(np.uint8)

    img = Image.fromarray(arr, mode="RGB")
    draw = ImageDraw.Draw(img)
    # Subtle grid lines
    for gx in range(0, w, 128):
        draw.line([(gx, 0), (gx, h)], fill=(215, 224, 242), width=2)
    for gy in range(0, h, 128):
        draw.line([(0, gy), (w, gy)], fill=(215, 224, 242), width=2)
    # Glowing side edge strips
    draw.rectangle([0, 0, 34, h], fill=(32, 168, 255))
    draw.rectangle([w - 34, 0, w, h], fill=(32, 168, 255))
    # Dashed lane dividers at 1/3 and 2/3
    for lx in (w // 3, (2 * w) // 3):
        for y in range(24, h, 128):
            draw.rounded_rectangle([lx - 6, y, lx + 6, y + 64], radius=4, fill=(195, 209, 234))
    img.save(TEXTURES_DIR / "track_albedo.png")

    # Finish checker
    chk = Image.new("RGB", (512, 512), (255, 255, 255))
    cdraw = ImageDraw.Draw(chk)
    sq = 64
    for r in range(8):
        for c in range(8):
            col = (24, 28, 42) if (r + c) % 2 == 0 else (248, 250, 255)
            cdraw.rectangle([c * sq, r * sq, (c + 1) * sq, (r + 1) * sq], fill=col)
    cdraw.rectangle([0, 0, 512, 18], fill=(255, 200, 40))
    cdraw.rectangle([0, 494, 512, 512], fill=(255, 200, 40))
    chk.save(TEXTURES_DIR / "finish_checker.png")

    # Hazard diagonal stripes
    hz = Image.new("RGB", (512, 512), (250, 188, 20))
    hdraw = ImageDraw.Draw(hz)
    for offset in range(-512, 1024, 96):
        hdraw.polygon(
            [(offset, 0), (offset + 48, 0), (offset - 464, 512), (offset - 512, 512)],
            fill=(28, 30, 38),
        )
    hz.save(TEXTURES_DIR / "hazard_stripes.png")

    # Coin gold emblem
    coin = Image.new("RGB", (512, 512), (255, 202, 42))
    cd = ImageDraw.Draw(coin)
    cd.ellipse([24, 24, 488, 488], fill=(255, 218, 72), outline=(218, 140, 12), width=22)
    cd.ellipse([64, 64, 448, 448], fill=(250, 184, 28), outline=(255, 236, 130), width=10)
    # Embossed H monogram
    cd.rounded_rectangle([168, 148, 212, 364], radius=12, fill=(255, 242, 168))
    cd.rounded_rectangle([300, 148, 344, 364], radius=12, fill=(255, 242, 168))
    cd.rounded_rectangle([168, 234, 344, 278], radius=10, fill=(255, 242, 168))
    coin.save(TEXTURES_DIR / "coin_gold.png")


def render_app_icon(size: int) -> Image.Image:
    # Radial deep royal blue to vibrant cyan backdrop
    y_idx, x_idx = np.mgrid[0:size, 0:size]
    nx = (x_idx - size * 0.5) / (size * 0.5)
    ny = (y_idx - size * 0.45) / (size * 0.5)
    dist = np.clip(np.sqrt(nx * nx + ny * ny), 0.0, 1.35)
    r = np.clip(18 + (1.2 - dist) * 38, 10, 80).astype(np.uint8)
    g = np.clip(35 + (1.2 - dist) * 145, 22, 210).astype(np.uint8)
    b = np.clip(95 + (1.2 - dist) * 150, 68, 255).astype(np.uint8)
    base = Image.fromarray(np.stack([r, g, b], axis=-1), mode="RGB").convert("RGBA")

    overlay = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(overlay)
    s = size / 1024.0

    # Perspective neon runner track
    d.polygon(
        [
            (320 * s, 440 * s),
            (704 * s, 440 * s),
            (940 * s, 1024 * s),
            (84 * s, 1024 * s),
        ],
        fill=(22, 48, 118, 230),
    )
    d.line([(320 * s, 440 * s), (84 * s, 1024 * s)], fill=(0, 235, 255, 255), width=max(2, int(14 * s)))
    d.line([(704 * s, 440 * s), (940 * s, 1024 * s)], fill=(0, 235, 255, 255), width=max(2, int(14 * s)))

    # Glowing multiplier gate arch
    d.rounded_rectangle(
        [200 * s, 210 * s, 824 * s, 500 * s],
        radius=max(6, int(44 * s)),
        fill=(0, 220, 255, 85),
        outline=(110, 250, 255, 255),
        width=max(2, int(18 * s)),
    )

    # Stylized squad silhouettes in foreground (3 warriors + leader)
    warriors = [
        (330, 740, 0.72, (46, 175, 255, 255)),
        (694, 740, 0.72, (46, 175, 255, 255)),
        (420, 815, 0.85, (0, 210, 255, 255)),
        (604, 815, 0.85, (0, 210, 255, 255)),
        (512, 790, 1.08, (255, 210, 48, 255)),  # Golden champion leader
    ]
    for wx, wy, sc, col in warriors:
        hx, hy = wx * s, (wy - 95 * sc) * s
        hr = 48 * sc * s
        # Body capsule
        d.rounded_rectangle(
            [(wx - 50 * sc) * s, (wy - 45 * sc) * s, (wx + 50 * sc) * s, (wy + 98 * sc) * s],
            radius=max(4, int(36 * sc * s)),
            fill=col,
            outline=(10, 24, 56, 220),
            width=max(1, int(6 * s)),
        )
        # Helmet head
        d.ellipse(
            [hx - hr, hy - hr, hx + hr, hy + hr],
            fill=col,
            outline=(10, 24, 56, 220),
            width=max(1, int(6 * s)),
        )
        # Visor slit
        d.rounded_rectangle(
            [hx - hr * 0.62, hy - hr * 0.15, hx + hr * 0.62, hy + hr * 0.25],
            radius=max(2, int(8 * s)),
            fill=(16, 28, 56, 245),
        )

    # Bold "x3" badge inside gate
    try:
        font = ImageFont.truetype("arialbd.ttf", int(150 * s))
        sub_font = ImageFont.truetype("arialbd.ttf", int(76 * s))
    except OSError:
        font = ImageFont.load_default()
        sub_font = ImageFont.load_default()

    d.text((512 * s, 345 * s), "×3", fill=(255, 255, 255, 255), font=font, anchor="mm")
    d.text((512 * s, 125 * s), "HLFx", fill=(255, 220, 74, 255), font=sub_font, anchor="mm")

    composed = Image.alpha_composite(base, overlay)
    return composed.convert("RGB")


def generate_asset_catalog() -> None:
    appicon_dir = ASSETS_DIR / "AppIcon.appiconset"
    accent_dir = ASSETS_DIR / "AccentColor.colorset"
    launch_dir = ASSETS_DIR / "LaunchBackground.colorset"
    for p in (ASSETS_DIR, appicon_dir, accent_dir, launch_dir):
        p.mkdir(parents=True, exist_ok=True)

    (ASSETS_DIR / "Contents.json").write_text(
        json.dumps({"info": {"author": "xcode", "version": 1}}, indent=2) + "\n",
        encoding="utf-8",
    )

    (accent_dir / "Contents.json").write_text(
        json.dumps(
            {
                "colors": [
                    {
                        "color": {
                            "color-space": "srgb",
                            "components": {"alpha": "1.000", "blue": "1.000", "green": "0.847", "red": "0.000"},
                        },
                        "idiom": "universal",
                    }
                ],
                "info": {"author": "xcode", "version": 1},
            },
            indent=2,
        )
        + "\n",
        encoding="utf-8",
    )

    (launch_dir / "Contents.json").write_text(
        json.dumps(
            {
                "colors": [
                    {
                        "color": {
                            "color-space": "srgb",
                            "components": {"alpha": "1.000", "blue": "0.180", "green": "0.075", "red": "0.047"},
                        },
                        "idiom": "universal",
                    }
                ],
                "info": {"author": "xcode", "version": 1},
            },
            indent=2,
        )
        + "\n",
        encoding="utf-8",
    )

    master_icon = render_app_icon(1024)
    master_icon.save(appicon_dir / "Icon-1024.png")
    for px in (180, 120, 167, 152):
        resized = master_icon.resize((px, px), Image.Resampling.LANCZOS)
        resized.save(appicon_dir / f"Icon-{px}.png")

    appicon_contents = {
        "images": [
            {"filename": "Icon-120.png", "idiom": "iphone", "scale": "2x", "size": "60x60"},
            {"filename": "Icon-180.png", "idiom": "iphone", "scale": "3x", "size": "60x60"},
            {"filename": "Icon-152.png", "idiom": "ipad", "scale": "2x", "size": "76x76"},
            {"filename": "Icon-167.png", "idiom": "ipad", "scale": "2x", "size": "83.5x83.5"},
            {"filename": "Icon-1024.png", "idiom": "ios-marketing", "scale": "1x", "size": "1024x1024"},
        ],
        "info": {"author": "xcode", "version": 1},
    }
    (appicon_dir / "Contents.json").write_text(json.dumps(appicon_contents, indent=2) + "\n", encoding="utf-8")


# ---------------------------------------------------------------------------
# 3. Synthesized WAV Sound Effects & Loopable BGM
# ---------------------------------------------------------------------------

SR = 44100


def write_wav(path: pathlib.Path, samples: np.ndarray) -> None:
    clipped = np.clip(samples, -0.98, 0.98)
    pcm = (clipped * 32767.0).astype(np.int16)
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())


def synth_note(freq: float, dur: float, wave_type: str = "sine", decay: float = 6.0) -> np.ndarray:
    t = np.linspace(0.0, dur, int(SR * dur), endpoint=False)
    env = np.exp(-decay * t) * np.minimum(1.0, t / 0.006)
    if wave_type == "sine":
        sig = np.sin(2.0 * np.pi * freq * t)
    elif wave_type == "tri":
        sig = 2.0 * np.abs(2.0 * ((t * freq) % 1.0) - 1.0) - 1.0
    elif wave_type == "saw":
        sig = 2.0 * ((t * freq) % 1.0) - 1.0
    elif wave_type == "square":
        sig = np.sign(np.sin(2.0 * np.pi * freq * t))
    else:
        sig = np.sin(2.0 * np.pi * freq * t)
    return sig * env


def generate_audio() -> None:
    AUDIO_DIR.mkdir(parents=True, exist_ok=True)
    rng = np.random.default_rng(42)

    # 1. button_tap.wav
    tap = synth_note(880.0, 0.065, "sine", 42.0) * 0.45 + synth_note(1320.0, 0.065, "tri", 55.0) * 0.25
    write_wav(AUDIO_DIR / "button_tap.wav", tap)

    # 2. coin_pickup.wav
    n1 = synth_note(1318.5, 0.09, "sine", 22.0)
    n2 = synth_note(1975.5, 0.19, "sine", 14.0)
    coin = np.zeros(int(SR * 0.24))
    coin[: len(n1)] += n1 * 0.48
    coin[int(SR * 0.05) : int(SR * 0.05) + len(n2)] += n2 * 0.55
    write_wav(AUDIO_DIR / "coin_pickup.wav", coin)

    # 3. gate_good.wav (sparkling ascending C5-E5-G5-C6)
    gate_good = np.zeros(int(SR * 0.36))
    for i, f in enumerate((523.25, 659.25, 783.99, 1046.50)):
        seg = synth_note(f, 0.20, "tri", 12.0) * 0.36 + synth_note(f * 2.0, 0.20, "sine", 16.0) * 0.16
        off = int(i * 0.042 * SR)
        gate_good[off : off + len(seg)] += seg
    write_wav(AUDIO_DIR / "gate_good.wav", gate_good)

    # 4. gate_bad.wav (low descending saw buzz)
    t = np.linspace(0.0, 0.28, int(SR * 0.28), endpoint=False)
    freq = np.linspace(240.0, 110.0, len(t))
    phase = np.cumsum(2.0 * np.pi * freq / SR)
    bad = (np.sin(phase) * 0.45 + np.sign(np.sin(phase)) * 0.22) * np.exp(-6.5 * t)
    write_wav(AUDIO_DIR / "gate_bad.wav", bad)

    # 5. hit_clash.wav (punchy impact)
    t_hit = np.linspace(0.0, 0.12, int(SR * 0.12), endpoint=False)
    thump = np.sin(2.0 * np.pi * np.linspace(180.0, 55.0, len(t_hit)) * t_hit) * np.exp(-26.0 * t_hit)
    noise = rng.normal(0.0, 1.0, len(t_hit)) * np.exp(-42.0 * t_hit) * 0.28
    write_wav(AUDIO_DIR / "hit_clash.wav", thump * 0.65 + noise)

    # 6. soldier_pop.wav
    t_pop = np.linspace(0.0, 0.08, int(SR * 0.08), endpoint=False)
    pop_freq = np.linspace(540.0, 210.0, len(t_pop))
    pop = np.sin(np.cumsum(2.0 * np.pi * pop_freq / SR)) * np.exp(-32.0 * t_pop) * 0.5
    write_wav(AUDIO_DIR / "soldier_pop.wav", pop)

    # 7. boss_slam.wav
    t_slam = np.linspace(0.0, 0.55, int(SR * 0.55), endpoint=False)
    sub = np.sin(np.cumsum(2.0 * np.pi * np.linspace(130.0, 36.0, len(t_slam)) / SR)) * np.exp(-5.0 * t_slam)
    clang = synth_note(220.0, 0.42, "saw", 8.0) * 0.28
    rumble = rng.normal(0.0, 1.0, len(t_slam)) * np.exp(-9.0 * t_slam) * 0.32
    slam = np.zeros_like(t_slam)
    slam += sub * 0.72 + rumble
    slam[: len(clang)] += clang
    write_wav(AUDIO_DIR / "boss_slam.wav", slam)

    # 8. upgrade_buy.wav
    upg = np.zeros(int(SR * 0.34))
    for i, f in enumerate((440.0, 554.37, 659.25, 880.0)):
        seg = synth_note(f, 0.18, "sine", 14.0) * 0.40
        off = int(i * 0.05 * SR)
        upg[off : off + len(seg)] += seg
    write_wav(AUDIO_DIR / "upgrade_buy.wav", upg)

    # 9. victory_fanfare.wav
    fanfare = np.zeros(int(SR * 1.15))
    notes = [(523.25, 0.0, 0.16), (659.25, 0.12, 0.16), (783.99, 0.24, 0.16), (1046.5, 0.38, 0.72)]
    for freq, start, dur in notes:
        seg = synth_note(freq, dur, "tri", 4.5) * 0.45 + synth_note(freq * 1.5, dur, "sine", 5.5) * 0.2
        off = int(start * SR)
        fanfare[off : off + len(seg)] += seg
    write_wav(AUDIO_DIR / "victory_fanfare.wav", fanfare)

    # 10. defeat_sting.wav
    defeat = np.zeros(int(SR * 0.85))
    for i, f in enumerate((392.0, 349.23, 311.13, 261.63)):
        seg = synth_note(f, 0.26, "saw", 7.5) * 0.28 + synth_note(f * 0.5, 0.26, "sine", 6.0) * 0.32
        off = int(i * 0.16 * SR)
        defeat[off : off + len(seg)] += seg
    write_wav(AUDIO_DIR / "defeat_sting.wav", defeat)

    # 11. bgm_loop.wav (seamless 8-second upbeat electronic loop at 120 BPM)
    loop_dur = 8.0
    total = int(SR * loop_dur)
    bgm = np.zeros(total)
    step_dur = 0.25  # 16th/8th feel at 120 BPM
    bass_pattern = [
        130.81, 130.81, 196.00, 130.81, 164.81, 164.81, 196.00, 146.83,
        110.00, 110.00, 164.81, 110.00, 146.83, 146.83, 174.61, 196.00,
    ] * 2
    lead_pattern = [
        523.25, 0.0, 659.25, 783.99, 659.25, 0.0, 587.33, 523.25,
        440.00, 0.0, 523.25, 659.25, 587.33, 0.0, 659.25, 783.99,
    ] * 2

    for idx, bf in enumerate(bass_pattern):
        off = int(idx * step_dur * SR)
        b_seg = synth_note(bf, step_dur * 0.9, "tri", 10.0) * 0.16
        end = min(total, off + len(b_seg))
        bgm[off:end] += b_seg[: end - off]

        lf = lead_pattern[idx]
        if lf > 0.0:
            l_seg = synth_note(lf, step_dur * 0.85, "sine", 9.0) * 0.11
            end_l = min(total, off + len(l_seg))
            bgm[off:end_l] += l_seg[: end_l - off]

        # Subtle kick every 2 steps, hi-hat every step
        if idx % 2 == 0:
            kt = np.linspace(0.0, 0.12, int(SR * 0.12), endpoint=False)
            kick = np.sin(np.cumsum(2.0 * np.pi * np.linspace(135.0, 48.0, len(kt)) / SR)) * np.exp(-24.0 * kt) * 0.18
            end_k = min(total, off + len(kick))
            bgm[off:end_k] += kick[: end_k - off]
        ht = np.linspace(0.0, 0.04, int(SR * 0.04), endpoint=False)
        hat = rng.normal(0.0, 1.0, len(ht)) * np.exp(-80.0 * ht) * 0.04
        end_h = min(total, off + len(hat))
        bgm[off:end_h] += hat[: end_h - off]

    # Smooth boundary crossfade for seamless loop
    fade = int(0.015 * SR)
    bgm[:fade] *= np.linspace(0.0, 1.0, fade)
    bgm[-fade:] *= np.linspace(1.0, 0.0, fade)
    write_wav(AUDIO_DIR / "bgm_loop.wav", bgm)


def main() -> None:
    generate_models()
    generate_textures()
    generate_asset_catalog()
    generate_audio()
    print("Tous les assets 3D (.obj), textures, icones iOS et sons WAV ont ete generes.")


if __name__ == "__main__":
    main()
