#!/usr/bin/env python3
"""Make the compiled ArcFace model from the official Glance release load on macOS 13.

Usage: convert_model.py path/to/ArcFace.mlmodelc   (edits it in place)
"""
import re
import struct
import sys

folder = sys.argv[1]
mil = folder + "/model.mil"
weights = open(folder + "/weights/weight.bin", "rb").read()
lines = open(mil).readlines()
alphas = {m.group(1) for line in lines for m in [re.search(r"prelu\(alpha = (\w+),", line)] if m}
converted = 0
out = []
for line in lines:
    m = re.match(r"(\s*)tensor<fp32, \[(\d+)\]> (\w+) = const\(\).*offset = tensor<uint64, \[\]>\((\d+)\)", line)
    if m and m.group(3) in alphas:
        pad, count, name, offset = m.group(1), int(m.group(2)), m.group(3), int(m.group(4))
        sentinel, _, size, data = struct.unpack_from("<IIQQ", weights, offset)
        assert sentinel == 0xDEADBEEF and size == count * 4, "unexpected weight layout"
        # ios16 PReLU needs fp16 slopes; values below the fp16 normal range become zero.
        values = ", ".join(repr(v if abs(v) >= 6.2e-5 else 0.0)
                           for v in struct.unpack_from(f"<{count}f", weights, data))
        line = (f'{pad}tensor<fp16, [{count}]> {name} = const()[name = tensor<string, []>("{name}"), '
                f"val = tensor<fp16, [{count}]>([{values}])];\n")
        converted += 1
    out.append(line.replace("ios17", "ios16"))
assert converted == len(alphas) and converted, "model did not match; is this Glance 1.3?"
open(mil, "w").writelines(out)

# Offset 4 holds the compiler major version: macOS 13 accepts up to 7.
with open(folder + "/coremldata.bin", "r+b") as f:
    f.seek(4)
    f.write(b"\x07")
print(f"converted {converted} PReLU slopes")
