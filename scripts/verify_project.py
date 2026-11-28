#!/usr/bin/env python3
"""Static and asset verification suite for HLFx Masters on Windows/macOS/Linux."""

from __future__ import annotations

import json
import pathlib
import plistlib
import re
import wave
import xml.etree.ElementTree as ET

from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parent.parent


def check_plist(path: pathlib.Path) -> dict:
    with path.open("rb") as fh:
        return plistlib.load(fh)


def check_obj(path: pathlib.Path) -> tuple[int, int]:
    v_count = 0
    vt_count = 0
    vn_count = 0
    f_count = 0
    for line in path.read_text(encoding="utf-8").splitlines():
        if line.startswith("v "):
            parts = line.split()[1:]
            assert len(parts) == 3, f"Bad vertex in {path}"
            for p in parts:
                val = float(p)
                assert val == val, f"NaN in {path}"
            v_count += 1
        elif line.startswith("vt "):
            vt_count += 1
        elif line.startswith("vn "):
            vn_count += 1
        elif line.startswith("f "):
            verts = line.split()[1:]
            assert len(verts) == 3, f"Non-triangle face in {path}"
            for tok in verts:
                vi, vti, vni = [int(x) for x in tok.split("/")]
                assert 1 <= vi <= v_count
                assert 1 <= vti <= vt_count
                assert 1 <= vni <= vn_count
            f_count += 1
    assert v_count > 0 and f_count > 0, f"Empty mesh {path}"
    return v_count, f_count


def check_wav(path: pathlib.Path) -> float:
    with wave.open(str(path), "rb") as wf:
        assert wf.getnchannels() == 1
        assert wf.getsampwidth() == 2
        assert wf.getframerate() == 44100
        frames = wf.getnframes()
        assert frames > 0
        return frames / 44100.0


def check_swift_syntax_balance(path: pathlib.Path) -> None:
    src = path.read_text(encoding="utf-8")
    assert "TODO" not in src and "FIXME" not in src, f"Unfinished marker in {path}"
    # Strip string literals & comments naively for brace/paren balance check
    cleaned = re.sub(r"//.*", "", src)
    cleaned = re.sub(r"/\*.*?\*/", "", cleaned, flags=re.S)
    cleaned = re.sub(r'"(?:\\.|[^"\\])*"', '""', cleaned)
    stack = []
    pairs = {")": "(", "}": "{", "]": "["}
    for ch in cleaned:
        if ch in "({[":
            stack.append(ch)
        elif ch in ")}]":
            assert stack and stack[-1] == pairs[ch], f"Unbalanced {ch} in {path}"
            stack.pop()
    assert not stack, f"Unclosed delimiters {stack} in {path}"


def verify_all() -> None:
    # 1. Plists & XML
    info = check_plist(ROOT / "Sources" / "App" / "Info.plist")
    assert info["CFBundleDisplayName"] == "HLFx Masters"
    assert "arm64" in info["UIRequiredDeviceCapabilities"]
    assert "metal" in info["UIRequiredDeviceCapabilities"]
    assert info["CADisableMinimumFrameDurationOnPhone"] is True

    ent = check_plist(ROOT / "Sources" / "App" / "HLFxMasters.entitlements")
    assert ent == {}

    exp = check_plist(ROOT / "ExportOptions.plist")
    assert exp["compileBitcode"] is False

    scheme_tree = ET.parse(ROOT / "HLFxMasters.xcodeproj" / "xcshareddata" / "xcschemes" / "HLFxMasters.xcscheme")
    assert scheme_tree.getroot().tag == "Scheme"

    # 2. 3D Models
    expected_models = [
        "warrior_helmet.obj", "warrior_sword.obj", "warrior_shield.obj",
        "boss_helmet.obj", "boss_axe.obj", "saw_blade.obj",
        "warhammer.obj", "coin_medallion.obj", "castle_gate.obj",
    ]
    for name in expected_models:
        v, f = check_obj(ROOT / "Resources" / "Models" / name)
        print(f"OBJ OK: {name} ({v} vertices, {f} triangles)")

    # 3. Textures & Icons
    for tex in ("track_albedo.png", "finish_checker.png", "hazard_stripes.png", "coin_gold.png"):
        with Image.open(ROOT / "Resources" / "Textures" / tex) as img:
            assert img.width >= 512 and img.height >= 512
            print(f"PNG OK: {tex} ({img.size[0]}x{img.size[1]})")

    appicon_dir = ROOT / "Sources" / "App" / "Assets.xcassets" / "AppIcon.appiconset"
    contents = json.loads((appicon_dir / "Contents.json").read_text(encoding="utf-8"))
    for entry in contents["images"]:
        p = appicon_dir / entry["filename"]
        assert p.exists(), f"Missing icon {p}"
        with Image.open(p) as icon:
            assert icon.width == icon.height
    print("Assets.xcassets AppIcon OK")

    # 4. Audio
    expected_audio = [
        "bgm_loop.wav", "button_tap.wav", "coin_pickup.wav", "gate_good.wav",
        "gate_bad.wav", "hit_clash.wav", "soldier_pop.wav", "boss_slam.wav",
        "upgrade_buy.wav", "victory_fanfare.wav", "defeat_sting.wav",
    ]
    for wav in expected_audio:
        dur = check_wav(ROOT / "Resources" / "Audio" / wav)
        print(f"WAV OK: {wav} ({dur:.2f}s)")

    # 5. Swift files balance + Xcode project references
    pbx = (ROOT / "HLFxMasters.xcodeproj" / "project.pbxproj").read_text(encoding="utf-8")
    swift_files = list((ROOT / "Sources").rglob("*.swift")) + list((ROOT / "Tests").rglob("*.swift"))
    assert len(swift_files) >= 20
    for sf in swift_files:
        check_swift_syntax_balance(sf)
        rel = sf.relative_to(ROOT).as_posix()
        assert rel in pbx, f"Swift file missing from pbxproj: {rel}"
    for res in expected_models + ["track_albedo.png", "finish_checker.png", "hazard_stripes.png", "coin_gold.png"] + expected_audio:
        assert res in pbx, f"Resource missing from pbxproj: {res}"

    print(f"Verification complete: {len(swift_files)} Swift files, all 3D models, textures, audio, and pbxproj verified.")


if __name__ == "__main__":
    verify_all()
