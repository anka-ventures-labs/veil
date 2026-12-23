#!/usr/bin/env python3
"""sheet.py OUT.jpg COLUMNS IMAGE...  Puts pictures side by side."""
import sys
from PIL import Image
out, cols, files = sys.argv[1], int(sys.argv[2]), sys.argv[3:]
w = 1600 // cols
h = w * 9 // 16
sheet = Image.new("RGB", (w * cols, h * ((len(files) + cols - 1) // cols)))
for i, f in enumerate(files): sheet.paste(Image.open(f).convert("RGB").resize((w, h), Image.LANCZOS), (i % cols * w, i // cols * h))
sheet.save(out, quality=88)
