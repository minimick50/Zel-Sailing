"""Splits the universal macOS zip into an Apple Silicon one and an Intel one, as `lipo -thin` would."""
import copy
import os
import struct
import sys
import zipfile

CPUS = {0x0100000C: "AppleSilicon", 0x01000007: "Intel"}


def slices(data):
    magic, count = struct.unpack(">II", data[:8])
    assert magic == 0xCAFEBABE, "not a universal binary"
    for i in range(count):
        cpu, _sub, offset, size, _align = struct.unpack(">IIIII", data[8 + i * 20:28 + i * 20])
        yield CPUS[cpu], data[offset:offset + size]


def main(path):
    src = zipfile.ZipFile(path)
    files = [(i, src.read(i)) for i in src.infolist()]
    exe = next(n for n in src.namelist() if "/Contents/MacOS/" in n and not n.endswith("/"))
    for name, body in slices(dict((i.filename, b) for i, b in files)[exe]):
        assert body[:4] == b"\xcf\xfa\xed\xfe"
        out = "%s-%s.zip" % (os.path.splitext(path)[0], name)
        with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as dst:
            for info, data in files:
                dst.writestr(copy.copy(info), body if info.filename == exe else data, zipfile.ZIP_DEFLATED, 9)
        print(out, os.path.getsize(out))
    src.close()
    os.remove(path)


main(sys.argv[1])
