"""Create a tiny MP4-shaped file for picker metadata smoke testing only.

This is deliberately not a playable video and must not be used for playback,
audio extraction, codec, or ASR validation.
"""

from pathlib import Path
import struct


def box(kind: bytes, payload: bytes) -> bytes:
    return struct.pack(">I4s", 8 + len(payload), kind) + payload


output = Path(__file__).with_name("apex-radio-import-smoke.mp4")
ftyp = box(b"ftyp", b"isom" + struct.pack(">I", 0x200) + b"isomiso2avc1mp41")
output.write_bytes(ftyp + box(b"mdat", bytes(32)))
print(f"{output.name}: {output.stat().st_size} bytes; metadata-only sample")
