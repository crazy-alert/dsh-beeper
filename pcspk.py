#!/usr/bin/env python3
"""Drive the motherboard PC speaker through InpOutx64.

The script programs PIT channel 2 (ports 0x42/0x43) and the speaker gate in
port 0x61. The InpOutx64 driver must be installed and running; the matching
user-mode DLL must sit next to this file.

Usage:
    python pcspk.py test
    python pcspk.py notify
    python pcspk.py tone <frequency_hz> <duration_ms>
    python pcspk.py sos
    python pcspk.py off
"""
import ctypes
import sys
import time
from pathlib import Path

BASE_FREQ = 1193182
HERE = Path(__file__).resolve().parent
DLL = HERE / "inpoutx64.dll"


class PcSpeaker:
    def __init__(self):
        if not DLL.exists():
            raise RuntimeError(f"Missing {DLL.name}; it must sit next to pcspk.py.")
        self.dll = ctypes.WinDLL(str(DLL))
        self.dll.IsInpOutDriverOpen.restype = ctypes.c_int
        self.Out32 = self.dll.Out32
        self.Out32.argtypes = [ctypes.c_short, ctypes.c_short]
        self.Out32.restype = None
        self.Inp32 = self.dll.Inp32
        self.Inp32.argtypes = [ctypes.c_short]
        self.Inp32.restype = ctypes.c_short
        if not self.dll.IsInpOutDriverOpen():
            raise RuntimeError("The InpOutx64 driver is not open. Is it installed and running?")

    def _write(self, port, value):
        self.Out32(port, value & 0xFF)

    def _read(self, port):
        return self.Inp32(port) & 0xFF

    def tone(self, freq, duration_ms):
        """Play one tone through PIT channel 2."""
        if not (1 <= freq <= 20000):
            raise ValueError("Frequency must be between 1 and 20000 Hz")
        divisor = int(round(BASE_FREQ / freq))
        if not (1 <= divisor <= 65535):
            raise ValueError("Frequency is outside the PIT range")
        # Channel 2, mode 3 (square wave), low byte then high byte, binary.
        self._write(0x43, 0xB6)
        self._write(0x42, divisor & 0xFF)
        self._write(0x42, (divisor >> 8) & 0xFF)
        old = self._read(0x61)
        self._write(0x61, old | 0x03)  # gate (bit 0) + data enable (bit 1)
        try:
            time.sleep(duration_ms / 1000.0)
        finally:
            # Always clear the gate. Never restore the previously read value:
            # another beep may have started after we read `old`, and restoring
            # its "speaker on" bits would leave the PC speaker latched on
            # forever once every process has exited.
            self._write(0x61, old & ~0x03)

    def off(self):
        self._write(0x61, self._read(0x61) & ~0x03)

    def melody(self, notes, gap_ms=50):
        for freq, ms in notes:
            if freq <= 0:
                time.sleep(ms / 1000.0)
            else:
                self.tone(freq, ms)
            if gap_ms:
                time.sleep(gap_ms / 1000.0)


USAGE = """Usage:
  pcspk.py test
  pcspk.py notify
  pcspk.py tone <frequency_hz> <duration_ms>
  pcspk.py sos
  pcspk.py off
"""


def main(argv):
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    if len(argv) < 2:
        print(USAGE)
        return 2
    cmd = argv[1].lower()
    try:
        sp = PcSpeaker()
        if cmd == "test":
            print("PC speaker: three short beeps and one long one...")
            for _ in range(3):
                sp.tone(1000, 150)
                time.sleep(0.1)
            time.sleep(0.15)
            sp.tone(1500, 400)
            print("OK")
        elif cmd == "notify":
            sp.melody([(1200, 110), (0, 70), (1200, 110), (0, 70), (1600, 260)], gap_ms=0)
            print("OK: notify")
        elif cmd == "tone":
            if len(argv) != 4:
                print(USAGE)
                return 2
            freq, ms = int(argv[2]), int(argv[3])
            sp.tone(freq, ms)
            print(f"OK: {freq} Hz, {ms} ms")
        elif cmd == "sos":
            short, long_ = 120, 360
            notes = []
            for pattern in (short, long_, short):
                for _ in range(3):
                    notes.append((1200, pattern))
                    notes.append((0, 120))
                notes.append((0, 240))
            sp.melody(notes, gap_ms=0)
            print("OK: SOS")
        elif cmd == "off":
            sp.off()
            print("OK: off")
        else:
            print(USAGE)
            return 2
    except Exception as exc:  # noqa: BLE001 - CLI
        print(f"Error: {exc}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
