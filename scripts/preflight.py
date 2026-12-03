#!/usr/bin/env python3
"""Check source manifests and, when supplied, an Xcode Release archive."""

import argparse
from pathlib import Path
import plistlib
import sys
from urllib.parse import urlsplit

ROOT = Path(__file__).resolve().parent.parent
DEFAULTS = "NSPrivacyAccessedAPICategoryUserDefaults"
KEYBOARDS = "NSPrivacyAccessedAPICategoryActiveKeyboards"
MANIFEST = "PrivacyInfo.xcprivacy"


def require(condition, message):
    if not condition:
        raise ValueError(message)


def plist(path):
    with path.open("rb") as file:
        return plistlib.load(file)


def verify_manifest(path, app):
    info = plist(path)
    expected = {DEFAULTS: ["1C8F.1"]}
    if app:
        expected[KEYBOARDS] = ["54BD.1"]
    entries = info.get("NSPrivacyAccessedAPITypes", [])
    actual = {item["NSPrivacyAccessedAPIType"]: item["NSPrivacyAccessedAPITypeReasons"] for item in entries}
    require(actual == expected and len(entries) == len(expected), f"{path}: incorrect required API reasons")
    require(info.get("NSPrivacyTracking") is False, f"{path}: tracking must be false")
    require(info.get("NSPrivacyTrackingDomains", []) == [], f"{path}: unexpected tracking domains")
    require(info.get("NSPrivacyCollectedDataTypes") == [], f"{path}: unexpected data collection")


def verify_archive(archive, release_links):
    apps = list((archive / "Products" / "Applications").glob("*.app"))
    require(len(apps) == 1, f"{archive}: expected exactly one archived app bundle")
    app = apps[0]
    extensions = list((app / "PlugIns").glob("*.appex"))
    require(len(extensions) == 1, f"{app}: expected exactly one embedded widget extension")
    widget = extensions[0]
    expected_manifests = {app / MANIFEST, widget / MANIFEST}
    actual_manifests = set(app.rglob(MANIFEST))
    require(actual_manifests == expected_manifests,
            f"{app}: missing manifests {expected_manifests - actual_manifests}, extras {actual_manifests - expected_manifests}")
    verify_manifest(app / MANIFEST, app=True)
    verify_manifest(widget / MANIFEST, app=False)
    docs = list(app.rglob("spec.md"))
    require(not docs, f"{app}: development specifications in release bundle: {docs}")
    if release_links:
        info = plist(app / "Info.plist")
        for key in ("PrivacyPolicyURL", "SupportURL"):
            url = urlsplit(info.get(key, ""))
            require(url.scheme == "https" and url.hostname and not url.username and not url.password,
                    f"{app}: missing public HTTPS {key}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", nargs="?", type=Path)
    parser.add_argument("--release-links", action="store_true")
    args = parser.parse_args()
    try:
        verify_manifest(ROOT / "App" / MANIFEST, app=True)
        verify_manifest(ROOT / "Widget" / MANIFEST, app=False)
        if args.archive:
            verify_archive(args.archive, args.release_links)
    except (OSError, ValueError, KeyError, TypeError) as error:
        sys.exit(f"Preflight failed: {error}")
    print("Preflight passed" + (f" for {args.archive}" if args.archive else " for source manifests"))


if __name__ == "__main__":
    main()
