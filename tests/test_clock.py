"""Compile the actual upstream clock routine with fake register reads.
Usage: python3 tests/test_clock.py /path/to/patched/windows-drivers
Requires a C compiler; no Windows hardware is accessed.
"""
import pathlib
import re
import subprocess
import sys
import tempfile

root = pathlib.Path(sys.argv[1])
source = (root / 'drivers/sd/bcm2836/bcm2836sdhc/bcm2836sdhc.c').read_text()
start = source.index('USHORT\nSdhcCalcClockFrequency (')
end = source.index('} // SdhcCalcClockFrequency', start) + 1
routine = source[start:end]
header = (root / 'drivers/sd/bcm2836/bcm2836sdhc/bcm2836sdhc.h').read_text(encoding='utf-16')
names = ['SDHC_SPEC_VERSION_3', 'SDHC_MAX_CLOCK_DIVISOR', 'SDHC_MAX_CLOCK_DIVISOR_SPEC_3', 'SDHC_REG_SHIFT_UPPER_HALF_TO_LOWER']
constants = '\n'.join(re.search(r'^#define\s+' + n + r'\s+[^\r\n]+', header, re.M).group() for n in names)
stubs = r'''
#include <stdint.h>
#include <assert.h>
#include <stdio.h>
typedef uint32_t ULONG;
typedef uint16_t USHORT;
typedef ULONG *PULONG;
typedef struct { struct { ULONG BaseClockFrequencyKhz; } Capabilities; } EXT, *PSDHC_EXTENSION;
static ULONG version;
#define SDHC_SLOT_INFORMATION_VERSION 0
#define SdhcReadRegisterUlong(ext, reg) (version << 16)
#define NT_ASSERT assert
#define TRUE 1
#define TraceMessage(...) ((void)0)
'''
checks = r'''
int main(void) {
    EXT ext = {{250000}};
    ULONG actual;
    /* Legacy versions: only power-of-two divisors. 250MHz/8 <= 50MHz. */
    for (version = 0; version < 2; ++version) {
        USHORT reg = SdhcCalcClockFrequency(&ext, 50000, &actual);
        assert(reg == 0x0400 && actual == 31250);
    }
    /* Versions 3+ use the 10-bit even divisor: /6 and /626. */
    for (version = 2; version <= 4; ++version) {
        USHORT reg = SdhcCalcClockFrequency(&ext, 50000, &actual);
        assert(reg == 0x0300 && actual == 41666);
        reg = SdhcCalcClockFrequency(&ext, 400, &actual);
        assert(reg == 0x3940 && actual == 399);
        reg = SdhcCalcClockFrequency(&ext, 250000, &actual);
        assert(reg == 0 && actual == 250000);
        for (ULONG target = 123; target <= 250000; target += 137) {
            reg = SdhcCalcClockFrequency(&ext, target, &actual);
            ULONG encoded = ((reg >> 8) & 255) | ((reg & 0xc0) << 2);
            ULONG divisor = encoded ? 2 * encoded : 1;
            assert(actual == 250000 / divisor);
            assert(actual <= target);
            if (divisor > 2) assert(250000 > target * (divisor - 2));
        }
    }
    puts("Clock regression tests passed (real routine, fake register version).");
}
'''
with tempfile.TemporaryDirectory() as tmp:
    src = pathlib.Path(tmp) / 'clock.c'
    exe = pathlib.Path(tmp) / 'clock'
    src.write_text(stubs + constants + '\n' + routine + checks)
    subprocess.run(['cc', '-std=c11', '-Wall', '-Wextra', '-Werror', str(src), '-o', str(exe)], check=True)
    subprocess.run([str(exe)], check=True)
