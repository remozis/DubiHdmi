"""Build unsigned, Golden-compatible DubiHdmi using the verified PS-only BSP.

The existing routed .bit and XSA remain untouched. No Vivado, Vitis or
BOOT.BIN regeneration, target programming, SD writes or signing is performed.
"""
import argparse
import hashlib
import json
from pathlib import Path
import runpy
import struct
import tempfile
from xml.etree import ElementTree
from zipfile import ZipFile

from build_platform import inspect_hardware, require_file

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
MAX_RAW = 4 * 1024 * 1024
MAX_ENCODED = 640 * 1024  # RX is 1 MiB; reserve room for the application
WORD = struct.Struct(">I")


def pcap_words(bit):
    # Xilinx .bit format: length-prefixed magic, key prefix, fields a-d
    # (16-bit lengths), then e with a 32-bit payload length.
    def take(n):
        nonlocal offset
        if n < 0 or offset+n > len(bit):
            raise ValueError("Truncated .bit")
        value = bit[offset:offset+n]
        offset += n
        return value
    def length(n):
        return int.from_bytes(take(n), "big")
    offset = 0
    if take(length(2)) != bytes.fromhex("0ff00ff00ff00ff000") or length(2) != 1:
        raise ValueError("Invalid Xilinx bit header")
    fields = {}
    for tag in b"abcd":
        if take(1) != bytes([tag]):
            raise ValueError("Invalid Xilinx bit field")
        fields[tag] = take(length(2))
        if not fields[tag].endswith(b"\0"):
            raise ValueError("Invalid Xilinx bit text")
    if fields[ord("b")].rstrip(b"\0").lower() not in (
            b"7z020clg400", b"xc7z020clg400", b"7z020clg400-1", b"xc7z020clg400-1"):
        raise ValueError("Unexpected FPGA part")
    if take(1) != b"e":
        raise ValueError("Missing bit payload")
    size = length(4)
    if not size or size % 4 or size > MAX_RAW or size != len(bit)-offset:
        raise ValueError("Invalid bit payload length or exceeds staging")
    raw = take(size)
    words = [word[0] for word in WORD.iter_unpack(raw)]
    if 0xaa995566 not in words[:256]:
        raise ValueError("Missing aligned configuration sync")
    # Parsed big-endian numerical words are stored as little-endian ARM
    # uint32_t, i.e. PCAP sync bytes 66 55 99 aa (not the .bit header).
    return words


def compress(words):
    result = []
    literals = []
    def flush():
        if literals:
            result.append(len(literals))
            result.extend(literals)
            literals.clear()
    i = 0
    while i < len(words):
        j = i+1
        while j < len(words) and words[j] == words[i]:
            j += 1
        if j-i >= 3:
            flush()
            result.extend((0x80000000 | (j-i), words[i]))
        else:
            literals.extend(words[i:j])
        i = j
    flush()
    return result


def expand(encoded, expected):
    # Independent round-trip verification; same bounded representation as
    # the C++ decoder, not a compressor-dependent checksum alone.
    result = []
    i = 0
    while i < len(encoded):
        control = encoded[i]
        i += 1
        count = control & 0x7fffffff
        if not count or count > expected-len(result):
            raise ValueError("Invalid expansion length")
        if control >> 31:
            if i == len(encoded):
                raise ValueError("Truncated repeated word")
            result.extend([encoded[i]]*count)
            i += 1
        else:
            if count > len(encoded)-i:
                raise ValueError("Truncated literal run")
            result.extend(encoded[i:i+count])
            i += count
    if len(result) != expected:
        raise ValueError("Incomplete expansion")
    return result


def clock_profile(xsa):
    with ZipFile(xsa) as z:
        root = ElementTree.fromstring(z.read("hdmi_ps.hwh"))
    modules = [m for m in root.iter("MODULE") if m.get("INSTANCE") == "processing_system7_0"]
    if len(modules) != 1:
        raise ValueError("Missing PS7")
    p = {q.get("NAME"): q.get("VALUE") for q in modules[0].iter("PARAMETER")}
    if (p.get("PCW_FCLK0_PERIPHERAL_CLKSRC") != "IO PLL" or
            abs(float(p["PCW_ACT_FPGA0_PERIPHERAL_FREQMHZ"])-100)>0.0001 or
            p.get("PCW_I2C0_I2C0_IO") != "EMIO" or
            p.get("PCW_EN_EMIO_I2C0") != "1" or p.get("PCW_EN_I2C0") != "1"):
        raise ValueError("Unsupported display PS profile")
    div0, div1, pll = [int(p[name]) for name in ("PCW_FCLK0_PERIPHERAL_DIVISOR0",
                                                "PCW_FCLK0_PERIPHERAL_DIVISOR1",
                                                "PCW_IOPLL_CTRL_FBDIV")]
    clock = round(float(p["PCW_I2C_PERIPHERAL_FREQMHZ"])*1e6)
    if not (1 <= div0 <= 63 and 1 <= div1 <= 63 and pll == 3*div0*div1
            and 111110000 <= clock <= 111112000):
        raise ValueError("Unsupported FCLK or I2C reference clock")
    return dict(div0=div0, div1=div1, ioMultiplier=pll, i2cClockHz=clock)


def build(hardware, platform, toolchain_bin, zynq_root, core_include, hardware_include,
          protocol_root, nanopb_source, golden_root, managed_public_key, monocypher_source,
          output, vid=0x1209, pid=1):
    hardware, output, zynq_root = (Path(p).resolve() for p in (hardware, output, zynq_root))
    if output.exists() or output.is_symlink():
        raise RuntimeError("Choose fresh output directory")
    manifest = inspect_hardware(hardware)
    profile = clock_profile(hardware/"zturn_hdmi.xsa")
    bit = require_file(hardware/"zturn_hdmi.bit").read_bytes()
    if hashlib.sha256(bit).hexdigest() != manifest["bit_sha256"]:
        raise RuntimeError("Bitstream changed")
    words = pcap_words(bit)
    encoded = compress(words)
    if len(encoded)*4 > MAX_ENCODED or expand(encoded,len(words)) != words:
        raise RuntimeError("Bitstream does not fit the signed RX budget or failed round trip")
    digest = hashlib.sha256(struct.pack("<"+"I"*len(words), *words)).digest()
    with tempfile.TemporaryDirectory(prefix="dubihdmi-managed-") as tmp:
        generated = Path(tmp)
        with (generated/"managed_bitstream.h").open("w") as f:
            f.write('#pragma once\n#include <cstdint>\n#include <array>\n#include "boot/interfaces/ISha256.h"\nnamespace hdmi::managed::bitstream {\n')
            f.write(f'inline constexpr bool mode1200={str(manifest["mode"]=="1920x1200").lower()};\n')
            for key, value in profile.items():
                f.write(f"inline constexpr std::uint32_t {key}={value};\n")
            f.write(f"inline constexpr std::uint32_t wordCount={len(words)};\n")
            f.write('inline constexpr boot::interfaces::Sha256Digest pcapDigest{{'+",".join(f"0x{b:02x}" for b in digest)+'}};\n')
            f.write(f'inline constexpr std::array<std::uint32_t,{len(encoded)}> encoded{{{{\n')
            for i in range(0,len(encoded),12):
                f.write(",".join(f"0x{x:08x}u" for x in encoded[i:i+12])+",\n")
            f.write('}};\n}\n')
        zynq = runpy.run_path(str(require_file(zynq_root/"software/zturn_v1/build_diagnostics.py")))
        application = zynq["StandaloneApplication"](
            HERE/"managed/main.cpp", (ROOT/"include", generated, zynq_root/"software/zturn_v1/include"),
            version="1.1.0", mailbox=("dubi_hdmi_result",52))
        elf = zynq["build"](platform,toolchain_bin,output,diagnostic="golden",vid=vid,pid=pid,
            core_include=core_include,hardware_include=hardware_include,protocol_root=protocol_root,
            nanopb_source=nanopb_source,golden_root=golden_root,managed_public_key=managed_public_key,
            monocypher_source=monocypher_source,standalone_app=True,external_application=application)
        if inspect_hardware(hardware) != manifest:
            raise RuntimeError("HDMI hardware changed during build")
        (output/"managed_bitstream.h").write_bytes((generated/"managed_bitstream.h").read_bytes())
    report = {**manifest, **profile, "pcap_bytes":len(words)*4, "encoded_bytes":len(encoded)*4,
              "pcap_sha256":digest.hex(), "elf_sha256":hashlib.sha256(elf.read_bytes()).hexdigest(),
              "execution_authorized":False}
    (output/"hdmi-managed.json").write_text(json.dumps(report,indent=2)+"\n")
    print(f"Unsigned DubiHdmi {manifest['mode']}: {output}")
    return elf


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("hardware","platform","toolchain-bin","zynq-root","core-include","hardware-include",
                 "protocol-root","nanopb-source","golden-root","managed-public-key","monocypher-source","output"):
        parser.add_argument("--"+name,type=Path,required=True)
    parser.add_argument("--vid",type=lambda s:int(s,0),default=0x1209)
    parser.add_argument("--pid",type=lambda s:int(s,0),default=1)
    build(**vars(parser.parse_args()))
