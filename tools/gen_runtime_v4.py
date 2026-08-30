import os
import struct

from PIL import Image

master_dir = r"D:\projectGame\assets\units\engineer\master"
raw_dir = r"D:\projectGame\assets\units\engineer\raw"
os.makedirs(raw_dir, exist_ok=True)

OUT = 384

for f in ["00", "01", "02", "03"]:
    src = os.path.join(master_dir, f"engineer_move_{f}_master.png")
    img = Image.open(src).convert("RGBA")
    resized = img.resize((OUT, OUT), Image.LANCZOS)
    raw_data = resized.tobytes()

    # Use LITTLE-ENDIAN for Godot compatibility
    header = struct.pack("<II", OUT, OUT)

    raw_path = os.path.join(raw_dir, f"engineer_move_{f}.raw")
    with open(raw_path, "wb") as fh:
        fh.write(header + raw_data)

    print(f"{f}: OK raw_size={len(raw_data)}")

print("Done")
