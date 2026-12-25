from pathlib import Path
import base64
import binascii

root = Path(__file__).resolve().parents[1] / "game" / "art"
for source in sorted(root.rglob("*.png.b64")):
    data = base64.b64decode("".join(source.read_text().split()), validate=True)
    if not data.startswith(b"\x89PNG\r\n\x1a\n"):
        raise ValueError(f"Invalid PNG: {source}")
    target = source.with_suffix("")
    target.write_bytes(data)
    print(f"Decoded {target.name}: {len(data)} bytes")
