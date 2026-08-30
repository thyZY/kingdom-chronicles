"""
Quick test: load both images and check pixel access works.
"""

from PIL import Image

# Test terrain layer
img = Image.open("assets/art_reference/manual_map/terrain_layer.png")
print(f"terrain_layer: {img.format} {img.mode} {img.size}")

# Use load() for pixel access
px = img.load()
print(f"Pixel (0,0): {px[0, 0]}")
print(f"Pixel (100,100): {px[100, 100]}")
print(f"Pixel (2000,2000): {px[2000, 2000]}")

# Test marked layer
img2 = Image.open("assets/art_reference/manual_map/marked_layer.png")
print(f"marked_layer: {img2.format} {img2.mode} {img2.size}")
px2 = img2.load()
print(f"Pixel (0,0): {px2[0, 0]}")
print(f"Pixel (100,100): {px2[100, 100]}")

print("ALL OK")
