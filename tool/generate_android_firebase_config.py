#!/usr/bin/env python3
"""Recreate native Firebase public configuration for clean CI checkouts.

Firebase client options are already included in lib/firebase_options.dart.
This does not create credentials, signing keys, or grant database access.
The real google-services.json stays ignored and is never overwritten.
"""

import argparse
import json
from pathlib import Path
import re


def main():
    root = Path(__file__).resolve().parent.parent
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--output", type=Path, default=root / "android/app/google-services.json"
    )
    args = parser.parse_args()
    if args.output.exists():
        parser.error("Output already exists; refusing to overwrite Firebase configuration.")

    source = (root / "lib/firebase_options.dart").read_text()
    android = re.search(
        r"static\s+const\s+FirebaseOptions\s+android\s*=\s*FirebaseOptions\((.*?)\);",
        source,
        re.DOTALL,
    )
    if android is None:
        parser.error("Cannot find Android options in lib/firebase_options.dart.")
    options = dict(re.findall(r"(\w+)\s*:\s*'([^']*)'", android.group(1)))
    required = {"appId", "apiKey", "projectId", "messagingSenderId", "storageBucket"}
    if not required.issubset(options):
        parser.error("Android Firebase options are incomplete.")
    gradle = (root / "android/app/build.gradle.kts").read_text()
    package = re.search(r'applicationId\s*=\s*"([^"]+)"', gradle)
    if package is None:
        parser.error("Cannot find the Android application ID.")

    config = {
        "project_info": {
            "project_number": options["messagingSenderId"],
            "project_id": options["projectId"],
            "storage_bucket": options["storageBucket"],
        },
        "client": [{
            "client_info": {
                "mobilesdk_app_id": options["appId"],
                "android_client_info": {"package_name": package.group(1)},
            },
            "oauth_client": [],
            "api_key": [{"current_key": options["apiKey"]}],
            "services": {"appinvite_service": {"other_platform_oauth_client": []}},
        }],
        "configuration_version": "1",
    }
    args.output.parent.mkdir(parents=True, exist_ok=True)
    with args.output.open("x") as output:
        json.dump(config, output, indent=2)
        output.write("\n")
    print("Generated native Firebase public configuration.")


if __name__ == "__main__":
    main()
