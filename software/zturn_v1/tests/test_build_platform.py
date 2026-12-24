import sys
import tempfile
import unittest
from pathlib import Path
from zipfile import ZipFile

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import build_platform as platform

class Tests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.hardware = self.root / "hw"
        self.hardware.mkdir()
        self.workspace = self.root / "workspace"
        (self.hardware / "zturn_hdmi.bit").write_bytes(b"BIT")
        (self.hardware / "video-mode.txt").write_text(
            "1920x1200 / pixel clock 154.000 MHz / routed period 6.494 ns\n")
        self.hwh = b"""<SYSTEM><MODULES>
            <MODULE INSTANCE="clk_wiz_0"><PARAMETERS>
            <PARAMETER NAME="CLKOUT1_REQUESTED_OUT_FREQ" VALUE="154.000"/>
            </PARAMETERS></MODULE>
            <MODULE INSTANCE="processing_system7_0"><PARAMETERS>
            <PARAMETER NAME="PCW_EN_I2C0" VALUE="1"/>
            <PARAMETER NAME="PCW_EN_EMIO_I2C0" VALUE="1"/>
            </PARAMETERS></MODULE></MODULES></SYSTEM>"""
        with ZipFile(self.hardware / "zturn_hdmi.xsa", "w") as z:
            for n, data in {"hdmi_ps.hwh": self.hwh, "ps7_init.c": b"C",
                            "ps7_init.tcl": b"TCL", "impl.bit": b"BIT"}.items():
                z.writestr(n, data)

    def build_client(self, status=0, accepted=True, artifact=True):
        outer = self
        class Mock:
            def set_workspace(self, path):
                self.workspace = Path(path)
                return accepted
            def create_platform_component(self, **kwargs):
                outer.assertEqual(kwargs["cpu"], "ps7_cortexa9_0")
                outer.assertEqual(kwargs["domain_name"], "standalone_cpu0")
                outer.assertEqual(kwargs["name"], platform.NAME)
                outer.assertEqual(kwargs["hw_design"], str(outer.hardware/"zturn_hdmi.xsa"))
                outer.assertNotIn("architecture", kwargs)
                return self
            def build(self):
                component = self.workspace / platform.NAME
                if artifact:
                    bsp = platform.bsp_path(component)
                    files = [bsp / n for n in ("include/xparameters.h", "include/xiicps.h",
                        "include/xiltimer.h", "include/xcortexa9_config.h",
                        "Xilinx.spec", "lib/libxil.a",
                        "lib/libxilstandalone.a", "lib/libxiltimer.a")]
                    files.append(component / "zynq_fsbl/lscript.ld")
                    for f in files:
                        f.parent.mkdir(parents=True, exist_ok=True)
                        f.write_text("fake")
                return status
        return Mock

    def test_valid_manifest_and_build(self):
        manifest = platform.inspect_hardware(self.hardware)
        self.assertEqual(manifest["mode"], "1920x1200")
        result = platform.build(self.build_client(), self.hardware, self.workspace)
        self.assertTrue((result / "hdmi-hardware.json").is_file())
        self.assertFalse((platform.bsp_path(result) / "include/xtime_l.h").exists())
        with self.assertRaises(RuntimeError):
            platform.build(self.build_client(), self.hardware, self.workspace)

    def test_missing_sdt_timer_headers(self):
        result = platform.build(self.build_client(), self.hardware, self.workspace)
        bsp = platform.bsp_path(result)
        for name in ("xiltimer.h", "xcortexa9_config.h"):
            with self.subTest(header=name):
                header = bsp / "include" / name
                header.unlink()
                with self.assertRaisesRegex(RuntimeError, name):
                    platform.verify_platform(result)
                header.write_text("fake")

    def test_bit_mismatch(self):
        (self.hardware / "zturn_hdmi.bit").write_bytes(b"WRONG")
        with self.assertRaisesRegex(RuntimeError, "differs"):
            platform.inspect_hardware(self.hardware)

    def test_mode_mismatch(self):
        (self.hardware / "video-mode.txt").write_text(
            "1080p60 / pixel clock 154.000 MHz / routed period 6.494 ns")
        with self.assertRaisesRegex(RuntimeError, "wrong pixel clock"):
            platform.inspect_hardware(self.hardware)

    def test_mislabeled_mode_report(self):
        (self.hardware / "video-mode.txt").write_text(
            "1080p60 / pixel clock 148.500 MHz / routed period 6.734 ns")
        with self.assertRaisesRegex(RuntimeError, "HWH pixel clock"):
            platform.inspect_hardware(self.hardware)

    def test_missing_xsa_member(self):
        with ZipFile(self.hardware / "zturn_hdmi.xsa", "w") as z:
            z.writestr("zturn_ps.hwh", "PS only")
        with self.assertRaisesRegex(RuntimeError, "Missing"):
            platform.inspect_hardware(self.hardware)

    def test_failed_build(self):
        with self.assertRaisesRegex(RuntimeError, "Vitis failed"):
            platform.build(self.build_client(status=1, artifact=False), self.hardware, self.workspace)

    def test_missing_artifact(self):
        with self.assertRaisesRegex(RuntimeError, "Missing"):
            platform.build(self.build_client(artifact=False), self.hardware, self.workspace)

    def test_rejected_workspace(self):
        with self.assertRaisesRegex(RuntimeError, "rejected"):
            platform.build(self.build_client(accepted=False), self.hardware, self.workspace)

if __name__ == "__main__":
    unittest.main()
