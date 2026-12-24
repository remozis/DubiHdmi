"""Create an isolated standalone BSP from the matching implemented HDMI XSA."""
import hashlib
import json
import os
from pathlib import Path
import re
from zipfile import ZipFile
from xml.etree import ElementTree

HERE = Path(__file__).resolve().parent
NAME = "zturn_hdmi_platform"
MODE_PERIOD = {"1080p60": (148.5, 1000 / 148.5), "1920x1200": (154.0, 1000 / 154.0)}


def require_file(path):
    if not path.is_file() or not path.stat().st_size:
        raise RuntimeError(f"Missing or empty artifact: {path}")
    return path


def digest(data):
    return hashlib.sha256(data).hexdigest()


def inspect_hardware(hardware):
    hardware = Path(hardware).resolve()
    xsa = require_file(hardware / "zturn_hdmi.xsa")
    bit = require_file(hardware / "zturn_hdmi.bit").read_bytes()
    report = require_file(hardware / "video-mode.txt").read_text().strip()
    match = re.fullmatch(r"(1080p60|1920x1200) / pixel clock ([0-9.]+) MHz / routed period ([0-9.]+) ns", report)
    if not match:
        raise RuntimeError("Unrecognized mode report")
    mode = match[1]
    freq, period = MODE_PERIOD[mode]
    if float(match[2]) != freq or abs(float(match[3]) - period) > 0.002:
        raise RuntimeError("Mode report has wrong pixel clock")
    with ZipFile(xsa) as archive:
        names = archive.namelist()
        for name in ("hdmi_ps.hwh", "ps7_init.tcl", "ps7_init.c"):
            if names.count(name) != 1 or not archive.read(name):
                raise RuntimeError(f"Missing HDL/PS member {name}")
        # Independently confirm the clock and I2C route from the hardware
        # handoff, not only the sibling human-readable mode report.
        hwh = ElementTree.fromstring(archive.read("hdmi_ps.hwh"))
        def parameters(instance):
            modules = [m for m in hwh.iter("MODULE") if m.get("INSTANCE") == instance]
            if len(modules) != 1:
                raise RuntimeError(f"Missing or ambiguous HWH module: {instance}")
            return {p.get("NAME"): p.get("VALUE") for p in modules[0].iter("PARAMETER")}
        clock = parameters("clk_wiz_0")
        ps = parameters("processing_system7_0")
        if abs(float(clock.get("CLKOUT1_REQUESTED_OUT_FREQ", "0")) - freq) > 0.0001:
            raise RuntimeError("HWH pixel clock disagrees with mode report")
        if ps.get("PCW_EN_EMIO_I2C0") != "1" or ps.get("PCW_EN_I2C0") != "1":
            raise RuntimeError("HWH does not enable PS I2C0 via EMIO")
        bits = [n for n in names if n.endswith(".bit")]
        if len(bits) != 1 or archive.read(bits[0]) != bit:
            raise RuntimeError("XSA embedded bitstream differs from exported bitstream")
        init = archive.read("ps7_init.tcl")
    return {"mode": mode, "hardware": str(hardware),
            "xsa_sha256": digest(xsa.read_bytes()), "bit_sha256": digest(bit),
            "ps_init_sha256": digest(init), "mode_report": report}


def bsp_path(platform):
    return Path(platform) / "ps7_cortexa9_0/standalone_cpu0/bsp"


def verify_platform(platform):
    bsp = bsp_path(platform)
    # The SDT Cortex-A9 BSP exports XilTimer rather than legacy xtime_l.h.
    for file in ("include/xparameters.h", "include/xiicps.h",
                 "include/xiltimer.h", "include/xcortexa9_config.h", "Xilinx.spec",
                 "lib/libxil.a", "lib/libxilstandalone.a", "lib/libxiltimer.a"):
        require_file(bsp / file)
    require_file(Path(platform) / "zynq_fsbl/lscript.ld")


def build(create_client, hardware, workspace):
    manifest = inspect_hardware(hardware)
    workspace = Path(workspace).absolute()
    if workspace.exists() or workspace.is_symlink():
        raise RuntimeError(f"Choose a fresh Vitis workspace: {workspace}")
    workspace.parent.mkdir(parents=True, exist_ok=True)
    client = create_client()
    if client.set_workspace(path=str(workspace)) is not True:
        raise RuntimeError("Vitis workspace rejected")
    platform = client.create_platform_component(
        name=NAME, hw_design=str(Path(manifest["hardware"]) / "zturn_hdmi.xsa"),
        desc="DubiHdmi isolated Z-turn V1 display bench", os="standalone",
        cpu="ps7_cortexa9_0", domain_name="standalone_cpu0", no_boot_bsp=False,
        generate_dtb=False, compiler="gcc")
    status = platform.build()
    if type(status) is not int or status != 0:
        raise RuntimeError(f"Vitis failed: {status!r}")
    component = workspace / NAME
    verify_platform(component)
    if inspect_hardware(hardware) != manifest:
        raise RuntimeError("Hardware files changed during platform build")
    (component / "hdmi-hardware.json").write_text(json.dumps(manifest, indent=2) + "\n")
    print(f"HDMI platform ({manifest['mode']}): {component}")
    return component


if __name__ == "__main__":
    import vitis
    build(vitis.create_client,
          os.environ["DUBIHDMI_HARDWARE"], os.environ["DUBIHDMI_VITIS_WORKSPACE"])
