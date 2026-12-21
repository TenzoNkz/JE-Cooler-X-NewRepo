#!/usr/bin/env python3
"""Decode the recorded release keystore and write the Gradle signing environment."""
import base64
import json
import pathlib
import sys


def main() -> int:
    record = pathlib.Path(sys.argv[1])
    out = pathlib.Path(sys.argv[2])
    data = json.loads(record.read_text())
    (out / "release.p12").write_bytes(base64.b64decode(data["keystoreBase64"]))
    lines = [
        f'JE_STORE_FILE={out / "release.p12"}',
        f'JE_STORE_PASSWORD={data["storePassword"]}',
        f'JE_KEY_ALIAS={data["keyAlias"]}',
        f'JE_KEY_PASSWORD={data["keyPassword"]}',
    ]
    (out / "signing.env").write_text("\n".join(lines) + "\n")
    print(f'signing identity materialised for {data["applicationId"]}')
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
