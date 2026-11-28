#!/usr/bin/env python3
"""Customize Bundle Identifier, display name, and versions for HLFx Masters."""

import argparse
import pathlib
import plistlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent


def validate_bundle_id(bundle_id: str) -> None:
    pattern = r"^[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+$"
    if not re.match(pattern, bundle_id):
        raise ValueError(
            f"Bundle Identifier invalide: '{bundle_id}'. Exemple valide: com.votrecompte.hlfxmasters"
        )


def update_pbxproj(pbxproj_path: pathlib.Path, bundle_id: str, version: str | None, build_number: str | None) -> None:
    if not pbxproj_path.exists():
        return
    text = pbxproj_path.read_text(encoding="utf-8")

    # Replace main target and test target bundle IDs
    text = re.sub(
        r"(PRODUCT_BUNDLE_IDENTIFIER\s*=\s*)([^;]+?)(\.tests\s*;)",
        rf"\g<1>{bundle_id}\g<3>",
        text,
    )
    text = re.sub(
        r"(PRODUCT_BUNDLE_IDENTIFIER\s*=\s*)(?!.*\.tests\b)([^;]+)(;)",
        rf"\g<1>{bundle_id}\g<3>",
        text,
    )
    if version:
        text = re.sub(
            r"(MARKETING_VERSION\s*=\s*)([^;]+)(;)",
            rf"\g<1>{version}\g<3>",
            text,
        )
    if build_number:
        text = re.sub(
            r"(CURRENT_PROJECT_VERSION\s*=\s*)([^;]+)(;)",
            rf"\g<1>{build_number}\g<3>",
            text,
        )
    pbxproj_path.write_text(text, encoding="utf-8")


def update_project_yml(yml_path: pathlib.Path, bundle_id: str, version: str | None, build_number: str | None) -> None:
    if not yml_path.exists():
        return
    text = yml_path.read_text(encoding="utf-8")
    prefix = ".".join(bundle_id.split(".")[:-1]) or bundle_id
    text = re.sub(r"(bundleIdPrefix:\s*)([^\r\n]+)", rf"\g<1>{prefix}", text)
    text = re.sub(
        r"(PRODUCT_BUNDLE_IDENTIFIER:\s*)([^\r\n]+?)(\.tests)",
        rf"\g<1>{bundle_id}\g<3>",
        text,
    )
    text = re.sub(
        r"(PRODUCT_BUNDLE_IDENTIFIER:\s*)(?!.*\.tests\b)([^\r\n]+)",
        rf"\g<1>{bundle_id}",
        text,
    )
    if version:
        text = re.sub(r'(MARKETING_VERSION:\s*")([^"]+)(")', rf"\g<1>{version}\g<3>", text)
    if build_number:
        text = re.sub(r'(CURRENT_PROJECT_VERSION:\s*")([^"]+)(")', rf"\g<1>{build_number}\g<3>", text)
    yml_path.write_text(text, encoding="utf-8")


def update_info_plist(plist_path: pathlib.Path, display_name: str | None) -> None:
    if not plist_path.exists() or not display_name:
        return
    with plist_path.open("rb") as fh:
        data = plistlib.load(fh)
    data["CFBundleDisplayName"] = display_name
    with plist_path.open("wb") as fh:
        plistlib.dump(data, fh, sort_keys=True)


def main() -> int:
    parser = argparse.ArgumentParser(description="Customize HLFx Masters iOS Bundle ID and metadata.")
    parser.add_argument("--bundle-id", required=True, help="New bundle identifier (e.g. com.hlfx.masters)")
    parser.add_argument("--display-name", default=None, help="Optional iPhone home screen display name")
    parser.add_argument("--version", default=None, help="Optional marketing version (e.g. 1.0.0)")
    parser.add_argument("--build-number", default=None, help="Optional build number (e.g. 1)")
    args = parser.parse_args()

    try:
        validate_bundle_id(args.bundle_id)
    except ValueError as exc:
        print(f"Erreur: {exc}", file=sys.stderr)
        return 1

    update_pbxproj(
        ROOT / "HLFxMasters.xcodeproj" / "project.pbxproj",
        args.bundle_id,
        args.version,
        args.build_number,
    )
    update_project_yml(ROOT / "project.yml", args.bundle_id, args.version, args.build_number)
    update_info_plist(ROOT / "Sources" / "App" / "Info.plist", args.display_name)

    print(f"Bundle Identifier mis a jour vers: {args.bundle_id}")
    if args.display_name:
        print(f"Nom d'affichage mis a jour vers: {args.display_name}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
