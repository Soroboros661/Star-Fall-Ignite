from pathlib import Path
import base64
import binascii
import hashlib

root = Path(__file__).resolve().parents[1] / "game" / "art"
for source in sorted(root.rglob("*.png.b64")):
    data = base64.b64decode("".join(source.read_text().split()), validate=True)
    if not data.startswith(b"\x89PNG\r\n\x1a\n"):
        raise ValueError(f"Invalid PNG: {source}")
    if source.name == "nysera_master.png.b64" and hashlib.sha256(data).hexdigest() != "701fec2dfb63338fddf35ed68a08247fbcbbe56df9991130568f37a6b6c76dcf":
        raise ValueError("Nysera master checksum mismatch")
    target = source.with_suffix("")
    target.write_bytes(data)
    print(f"Decoded {target.name}: {len(data)} bytes")
