"""Build the isolated CPU0 ELF; package only matching volatile JTAG artifacts."""
import argparse
import json
from pathlib import Path
import runpy
import subprocess
from zipfile import ZipFile

from build_platform import inspect_hardware, verify_platform, bsp_path, require_file, digest

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]


def build(platform, toolchain_bin, zynq_root, core_include, hardware_include, output):
    platform, toolchain_bin, zynq_root, core_include, hardware_include, output = (
        Path(p).resolve() for p in (platform, toolchain_bin, zynq_root, core_include, hardware_include, output))
    if output.exists() or output.is_symlink():
        raise RuntimeError("Choose a fresh output directory")
    manifest = json.loads(require_file(platform / "hdmi-hardware.json").read_text())
    hardware = Path(manifest["hardware"])
    if inspect_hardware(hardware) != manifest:
        raise RuntimeError("Hardware no longer matches Vitis platform")
    verify_platform(platform)
    bsp = bsp_path(platform)
    zynq_sw = zynq_root / "software/zturn_v1"
    zynq_include = zynq_sw / "include"
    for header in (zynq_include / "zynq/i2c/implementations/ZynqI2cMasterHw.h",
                   core_include / "exec/interfaces/IExecutor.h",
                   hardware_include / "i2c/implementations/I2cMasterController.hpp"):
        require_file(header)
    # Use the already exercised DubiZynq ELF placement verifier; this bench
    # deliberately uses its 40-byte diagnostic mailbox placement contract.
    verifier = runpy.run_path(str(require_file(zynq_sw / "build_diagnostics.py")))
    gpp, nm, readelf = (require_file(toolchain_bin / n) for n in
                         ("arm-none-eabi-g++", "arm-none-eabi-nm", "arm-none-eabi-readelf"))
    output.mkdir(parents=True)
    elf = output / "hdmi.partial.elf"
    flags = [
        "-DSDT", "-DDUBIHDMI_MODE_1200=" + str(int(manifest["mode"] == "1920x1200")),
        "-mcpu=cortex-a9", "-mfpu=vfpv3", "-mfloat-abi=hard", "-marm", "-std=c++20",
        "-Os", "-g", "-ffunction-sections", "-fdata-sections", "-fno-exceptions",
        "-fno-rtti", "-Wall", "-Wextra", "-specs=" + str(bsp / "Xilinx.spec"),
    ]
    includes = [bsp / "include", ROOT / "include", zynq_include, core_include, hardware_include]
    cmd = [str(gpp), *flags, *("-I" + str(p) for p in includes), str(HERE / "main.cpp"),
           "-T", str(platform / "zynq_fsbl/lscript.ld"), "-L" + str(bsp / "lib"),
           "-Wl,-n,--gc-sections,-u,_vector_table,-u,_exit,-u,_sbrk",
           *(f"-Wl,--require-defined={s}" for s in ("_close","_lseek","_read","_write","_fstat","_isatty")),
           "-Wl,-Map," + str(output / "hdmi.map"), "-Wl,--start-group",
           "-lxiltimer", "-lxil", "-lxilstandalone", "-lstdc++", "-lsupc++",
           "-lgcc", "-lc", "-Wl,--end-group", "-o", str(elf)]
    subprocess.run(cmd, check=True)
    symbols = subprocess.check_output([str(nm), "-P", "--defined-only", str(elf)], text=True)
    (output / "symbols.txt").write_text(symbols)
    (output / "elf-layout.txt").write_text(subprocess.check_output(
        [str(readelf), "-h", "-l", "-S", "-W", str(elf)], text=True))
    mailbox = verifier["verify_elf"](elf.read_bytes(), verifier["parse_symbols"](symbols), 40)
    if inspect_hardware(hardware) != manifest:
        raise RuntimeError("Hardware changed during ELF build")
    with ZipFile(hardware / "zturn_hdmi.xsa") as archive:
        init = archive.read("ps7_init.tcl")
    bit = (hardware / "zturn_hdmi.bit").read_bytes()
    if digest(init) != manifest["ps_init_sha256"] or digest(bit) != manifest["bit_sha256"]:
        raise RuntimeError("JTAG artifacts changed")
    (output / "ps7_init.tcl").write_bytes(init)
    (output / "zturn_hdmi.bit").write_bytes(bit)
    (output / "mailbox.tcl").write_text(f"set dubi_mailbox 0x{mailbox:08x}\n")
    elf.rename(output / "hdmi.elf")
    manifest["elf_sha256"] = digest((output / "hdmi.elf").read_bytes())
    (output / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    with (output / "SHA256SUMS").open("w") as f:
        for name in ("hdmi.elf", "zturn_hdmi.bit", "ps7_init.tcl", "mailbox.tcl", "manifest.json"):
            f.write(f"{digest((output / name).read_bytes())}  {name}\n")
    print(f"JTAG-only HDMI bench ({manifest['mode']}): {output}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("platform", "toolchain-bin", "zynq-root", "core-include", "hardware-include", "output"):
        parser.add_argument("--" + name, required=True, type=Path)
    build(**vars(parser.parse_args()))
