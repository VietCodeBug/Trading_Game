"""Read and extend a single-buffer GLB without re-exporting its skeleton."""

import json
import struct
from pathlib import Path

import numpy as np

TYPES = {5120: "i1", 5121: "u1", 5122: "<i2", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
WIDTH = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


class GLB:
    def __init__(self, path):
        data = Path(path).read_bytes()
        magic, version, size, n, tag = struct.unpack_from("<4sIII4s", data)
        if (magic, version, size, tag) != (b"glTF", 2, len(data), b"JSON"):
            raise ValueError("Invalid GLB header")
        self.doc = json.loads(data[20 : 20 + n])
        if len(self.doc["buffers"]) != 1 or data[24 + n : 28 + n] != b"BIN\0":
            raise ValueError("Expected one embedded BIN chunk")
        self.bin = data[28 + n : 28 + n + self.doc["buffers"][0]["byteLength"]]

    def view(self, i):
        view = self.doc["bufferViews"][i]
        start = view.get("byteOffset", 0)
        return memoryview(self.bin)[start : start + view["byteLength"]]

    def read(self, i):
        a = self.doc["accessors"][i]
        if "sparse" in a:
            raise ValueError("Expected a dense accessor")
        v = a["bufferView"]
        d = np.dtype(TYPES[a["componentType"]])
        w = WIDTH[a["type"]]
        stride = self.doc["bufferViews"][v].get("byteStride", d.itemsize * w)
        arr = np.ndarray(
            (a["count"], w),
            dtype=d,
            buffer=self.view(v),
            offset=a.get("byteOffset", 0),
            strides=(stride, d.itemsize),
        )
        if a.get("normalized"):
            return np.maximum(-1, arr.astype("f") / np.iinfo(d).max)
        return arr

    def append_view(self, raw):
        self.bin += bytes(-len(self.bin) % 4)
        views = self.doc["bufferViews"]
        views.append({"buffer": 0, "byteOffset": len(self.bin), "byteLength": len(raw)})
        self.bin += raw
        return len(views) - 1

    def append(self, arr, kind, component=5126, bounds=False):
        arr = np.asarray(arr, dtype=TYPES[component]).reshape(-1, WIDTH[kind])
        if not np.isfinite(arr).all():
            raise ValueError("Nonfinite output")
        entry = {
            "bufferView": self.append_view(arr.tobytes()),
            "type": kind,
            "componentType": component,
            "count": len(arr),
        }
        if bounds:
            entry.update(min=arr.min(axis=0).tolist(), max=arr.max(axis=0).tolist())
        self.doc["accessors"].append(entry)
        return len(self.doc["accessors"]) - 1

    def save(self, path):
        self.doc["buffers"][0]["byteLength"] = len(self.bin)
        j = json.dumps(self.doc, separators=(",", ":"), allow_nan=False).encode()
        j += b" " * (-len(j) % 4)
        b = self.bin + bytes(-len(self.bin) % 4)
        Path(path).write_bytes(
            struct.pack("<4sIII4s", b"glTF", 2, len(j) + len(b) + 28, len(j), b"JSON")
            + j
            + struct.pack("<I4s", len(b), b"BIN\0")
            + b
        )
