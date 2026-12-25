import importlib.util
from pathlib import Path
import random
import struct
import sys
import tempfile
import unittest
from xml.etree import ElementTree as ET
from zipfile import ZipFile

HERE = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(HERE))
import build_managed as managed


def bit(words, part=b"7z020clg400"):
    header = bytes.fromhex("00090ff00ff00ff00ff0000001")
    for tag, value in zip(b"abcd", (b"design", part, b"date", b"time")):
        header += bytes([tag]) + struct.pack(">H", len(value)+1) + value + b"\0"
    return header + b"e" + struct.pack(">I", 4*len(words)) + struct.pack(">"+len(words)*"I", *words)


class ManagedBitstreamTests(unittest.TestCase):
    def test_parse_and_roundtrip(self):
        words = [0xffffffff]*16 + [0xaa995566] + [0,1,2]*20 + [0]*10000
        self.assertEqual(managed.pcap_words(bit(words)),words)
        encoded = managed.compress(words)
        self.assertLess(len(encoded),100)
        self.assertEqual(managed.expand(encoded,len(words)),words)
        self.assertEqual(struct.pack("<I",words[16]),bytes.fromhex("665599aa"))

    def test_reject_bad_header_and_payload(self):
        good = bit([0xaa995566,0])
        for bad in [good[:-1], good+b"x", b"x"+good[1:],bit([1,2]),
                    bit([0xaa995566],b"7z010clg400"), bit([0]*256+[0xaa995566])]:
            with self.subTest(bad=bad[:14]), self.assertRaises(ValueError):
                managed.pcap_words(bad)

    def test_compression_varied_runs(self):
        rng=random.Random(1234)
        for n in range(200):
            words=[rng.randrange(8) for _ in range(n)]
            self.assertEqual(managed.expand(managed.compress(words),n),words)

    def test_reject_broken_runs(self):
        for encoded, size in [([0],1),([2,1],2),([0x80000001],1),
                              ([0x80000002,7],1),([1,7],2),([1,7,1,9],1)]:
            with self.subTest(encoded=encoded),self.assertRaises(ValueError):
                managed.expand(encoded,size)

    def test_shared_reset_precedes_transmitter_configuration(self):
        # Composition-root ordering guard, not a hardware simulation.
        # USB PHY probing pulses the shared HDMI/USB reset on MIO51.
        source = (HERE/"managed/main.cpp").read_text()
        self.assertEqual(source.count("probeUsbPhy(phy,memory,result)"),1)
        reset = source.index("probeUsbPhy(phy,memory,result)")
        self.assertLess(source.index("managedBoot->adopt(frame)"),reset)
        self.assertLess(reset,source.index("displayPs.prepare("))
        self.assertLess(reset,source.index("programmer.program("))
        self.assertLess(reset,source.index("transmitter.begin("))
        self.assertLess(source.index("transmitter.begin("),source.index("connection.initialize()"))
        self.assertLess(source.index("connection.initialize()"),source.index("managedBoot->confirmReady()"))

    def test_clock_profile(self):
        params={"PCW_FCLK0_PERIPHERAL_CLKSRC":"IO PLL",
                "PCW_ACT_FPGA0_PERIPHERAL_FREQMHZ":"100.000000",
                "PCW_I2C0_I2C0_IO":"EMIO","PCW_EN_EMIO_I2C0":"1","PCW_EN_I2C0":"1",
                "PCW_FCLK0_PERIPHERAL_DIVISOR0":"4","PCW_FCLK0_PERIPHERAL_DIVISOR1":"4",
                "PCW_IOPLL_CTRL_FBDIV":"48","PCW_I2C_PERIPHERAL_FREQMHZ":"111.111115"}
        with tempfile.TemporaryDirectory() as d:
            path=Path(d)/"test.xsa"
            def write():
                root=ET.Element("HW")
                mod=ET.SubElement(root,"MODULE",INSTANCE="processing_system7_0")
                for k,v in params.items():
                    ET.SubElement(mod,"PARAMETER",NAME=k,VALUE=v)
                with ZipFile(path,"w") as z:
                    z.writestr("hdmi_ps.hwh",ET.tostring(root))
            write()
            self.assertEqual(managed.clock_profile(path),
                dict(div0=4,div1=4,ioMultiplier=48,i2cClockHz=111111115))
            params["PCW_IOPLL_CTRL_FBDIV"]="47"
            write()
            with self.assertRaises(ValueError):
                managed.clock_profile(path)


if __name__=="__main__":
    unittest.main()
