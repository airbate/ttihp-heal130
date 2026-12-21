# SPDX-FileCopyrightText: © 2026 airbate
# SPDX-License-Identifier: Apache-2.0
"""HEAL-130 (tt_um_airbate_heal130) cocotb 2.1.0 testbench.

Runs the full post-silicon self-healing lifecycle on the RTL and (with
`GATES=yes`) on the post-route gate-level netlist.  All golden vectors are
bit-exact outputs of the afterlearn v2.1 Python folded Boolean model,
cross-verified against the cycle-accurate Verilator harness
(afterlearn/test/tb_tt_um_heal130.cpp, 100% frame match over 200 frames).

The test drives and observes ONLY the top-level Tiny Tapeout ports
(clk, rst_n, ena, ui_in, uio_in, uo_out, uio_out, uio_oe) so it runs
unchanged in gate-level simulation.

Test cases:
  1. reset + factory bitstream scan-in (1,280-bit loopback readback) +
     16-bit expected-MISR trailer + factory BIST pass (signature 0x3AD2)
  2. healthy 48-cycle streaming evaluation on 4 golden vectors + the
     20-cycle blind 160-bit hub probe (bit-for-bit vs the Python model)
  3. hostile ena=0 mid-eval stall (1/3/7 cycles, wild pins) and mid-eval
     mode-pin glitches to SCAN/FAULT/BIST: results bit-identical, the
     1,280-bit config chain and fault_cfg echo 100% uncorrupted
  4. stuck-at fault injection (25% hook rate) -> BIST fails (0x133F) ->
     blind-compiled healing bitstream scan-in (loopback verified) ->
     chip reads its own new BIST signature off uo_out (0xB8E5) and loads
     it as the expected-MISR trailer -> BIST pass restored -> healed
     frame outputs match the Python model bit-for-bit
"""

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, FallingEdge, RisingEdge, Timer

# ---- mode / opcode encodings (see src/project.v header comment) ----
M_STREAM, M_SCAN, M_FAULT, M_BIST = 0, 1, 2, 3
FAULT_CFG_25PCT = 0x0024  # mode 4 = 25% hook rate, seed 4 (afterlearn manifest)

# ---- golden bitstreams (afterlearn/experiments/bitstreams_v2) ----
FACTORY_BITS = "00110100000000000111010000111110000001000000011000010000010000001011110000000001001100110010100000100111000000010011111100000100000111000101000011001101001000100011100100000000000101000000100001111111000100100011011101000000011111110100000001111011000101000011111011000000001110110000110001010000100000100110010011000000011100110001011100111111110000000011000000000100000000010000000001000001000000000000010000111000001101001011110000110000001100000011100011110000001111010001000000000001000000000000010010000101000111111100000011000100101111000000011100000000011110101111000001000000000000110011101111000000001101010000110001000100000000100000000010000010000111011100000000000001000000100001000000011100011100000010000000110101001000001011101100111100001100000011110001000001110000001100000011000000000001000000001011001101000011000011111100001000001101010000001100010101000000110011000000000010000101010000001100011001000001000000000000111001010100000010010001010000000000110001011100000011001100000000001001010100000000110011011011110011000001110000000011100100000100001001000001000011000010110000001101110000000011111100000000000011111000000000000011110001000011001101000000001000001101001000001100011111011111000011111100000011110000000000001101001101000011000001010100001000"
FACTORY_TRAILER = "0011101011010010"  # 0x3AD2 factory BIST signature
HEALED_BITS = "00110100000000000111010100110111000000000000010000000000000000000111110000000001001100110001100000000001000000110011100100000100001011000100000011001110000000000011110101000000010101010000110000111111000000000011101101000000011111110100000001110111000101000011110111000000000000000000000010010000010011000101000011000000010000100001011100111111110000000011100000000100000101010000000000110001000000000000000000111100000000000001110000110000000010110101010111110000101111110001000000100111000000000000010010001111000111111100000000110001011111000000011000000000100010010000110101000000000000110000010011000000000100000000110101000100000000100000000000111100000111010011111100000000010101010000000000111100011100001100010000110100000100000111000000111100011101100001110001010101110000001100000011000000000000000000001001001101000001000101010100000100010101010000001100100101000000010000000000000010000101010000001100011001000001000000000000000000010000000011111001000000000000110001011100111100100001010000000000111111000000110101010101010001001001110000000011010100000100000000000001000011000010110100001101100000000011011100000000000011111000000100000000000000000011000101010100000101000000000000001100011111001101000011111100000011110100000101010101001111000011000010000000001100"

# ---- 4 golden stimulus frames (Workload A, 32 bytes each) ----
FRAMES = [
    "ff00a0ffff0008fdfe0800ff770200ffdf4008fffd8042ffff0014feff0000ff",
    "11ff7c0001effe0021fffe0001fffe0001fffc0009fffe0001dffe0009fffe40",
    "fff1000fdff2008fbff0000fffec001ffff0040dfff2000dfff0010ffff4000d",
    "800fff70200ffff0000fffe0010ddfb0010ffff2080ffff0000dff70028ffff0",
]

# ---- golden uo_out results: {alert, conf[2:0], class[3:0]} ----
GOLDEN_CLEAN = [0x10, 0xF0, 0xF0, 0xF0]    # healthy factory bitstream
GOLDEN_DAMAGED = [0x04, 0x20, 0x10, 0x30]  # factory bitstream + fault_cfg 0x0024
GOLDEN_HEALED = [0x00, 0xD0, 0xD0, 0xF0]  # blind-compiled healing bitstream

# ---- golden healthy 160-bit hub-probe readouts (20 bytes x 8 bits) ----
GOLDEN_PROBE = [
    "0001100000100100000000101000010010000010001101011011000000010000001000010101001000110011001100011001011000000000001000110100000011101010001000110011001010010001",
    "1011101010111000101010111010101000101110000100111010100000000101010100000111010100100001110000001000000000000111000000100011100001011010010100000011010101110000",
    "0010111000101000101000101010100010100111110101111111101001110000000100100111101110000001000000100000001001000101001101110110010000101010000000110011001010110100",
    "1000101010100000001010111000001010111010001111011011000010110101011100000110011111100111011110000000000000000010001000111010000011001010000001000010101101011010",
]

BIST_SIG_CLEAN = 0x3AD2
BIST_SIG_DAMAGED = 0x133F
BIST_SIG_HEALED = 0xB8E5

LFSR_MUL = 1664525
LFSR_ADD = 1013904223


def parse_frame(hexstr):
    assert len(hexstr) == 64
    return [int(hexstr[2 * i:2 * i + 2], 16) for i in range(32)]


def sig_bits16(sig):
    return "".join("1" if (sig >> (15 - b)) & 1 else "0" for b in range(16))


class Harness:
    """Cycle-exact cocotb port of afterlearn/test/tb_tt_um_heal130.cpp.

    Invariant: every helper returns positioned just AFTER a falling clock
    edge, so inputs set at the start of a helper are stable through the
    next rising edge (the edge that samples them).
    """

    def __init__(self, dut):
        self.dut = dut

    # ---- primitives ----
    async def tick(self):
        await RisingEdge(self.dut.clk)
        await FallingEdge(self.dut.clk)

    async def settle(self):
        # let combinational outputs settle (no clock edge consumed)
        await Timer(1, unit="ns")

    def ctrl(self, mode, go, aux):
        self.dut.uio_in.value = ((mode & 3) | ((go & 1) << 2) | ((aux & 1) << 3))

    def ui(self, v):
        self.dut.ui_in.value = v & 0xFF

    def uo(self):
        return self.dut.uo_out.value.integer & 0xFF

    def uio(self):
        return self.dut.uio_out.value.integer & 0xFF

    async def setup(self):
        d = self.dut
        d.ena.value = 1
        d.ui_in.value = 0
        d.uio_in.value = 0
        d.rst_n.value = 0
        await ClockCycles(d.clk, 5)
        d.rst_n.value = 1
        await ClockCycles(d.clk, 1)
        await FallingEdge(d.clk)
        assert (d.uio_oe.value.integer & 0xFF) == 0xF0, "uio_oe must be 8'hF0"

    async def goto_idle(self):
        self.ctrl(M_STREAM, 0, 0)
        self.ui(0)
        await self.tick()

    # ---- SCAN_CFG: 16 chunks x (80 shift-in ticks + 1 load tick) ----
    async def scan_load(self, bits):
        assert len(bits) == 1280
        for chunk in range(16):
            for b in range(80):
                self.ui(1 if bits[chunk * 80 + b] == "1" else 0)  # tsel = 0
                self.ctrl(M_SCAN, 1, 0)  # shift-in
                await self.tick()
            self.ui(0)
            self.ctrl(M_SCAN, 0, 1)  # load: cfg_sr <= {cfg_sr[1199:0], st}
            await self.tick()
        await self.goto_idle()

    # ---- non-destructive readback: 16 x (rotate+capture, 80 shift-outs) ----
    async def scan_readback(self):
        out = []
        for chunk in range(16):
            self.ui(0)
            self.ctrl(M_SCAN, 1, 1)  # rotate + capture
            await self.tick()
            for b in range(80):
                self.ctrl(M_SCAN, 0, 0)  # shift-out
                await self.settle()
                out.append("1" if (self.uio() >> 4) & 1 else "0")
                await self.tick()
        await self.goto_idle()
        return "".join(out)

    # ---- 16-bit expected-MISR trailer ops (tsel = ui_in[1] = 1) ----
    async def scan_trailer_load(self, bits16):
        assert len(bits16) == 16
        for b in range(16):
            self.ui((1 if bits16[b] == "1" else 0) | 0x02)
            self.ctrl(M_SCAN, 1, 0)  # shift-in (staging)
            await self.tick()
        self.ui(0x02)
        self.ctrl(M_SCAN, 0, 1)  # trailer load: expected_misr <= st[15:0]
        await self.tick()
        await self.goto_idle()

    async def scan_trailer_readback(self):
        out = []
        self.ui(0x02)
        self.ctrl(M_SCAN, 1, 1)  # trailer capture: st <= {expected_misr, 64'd0}
        await self.tick()
        for b in range(16):
            self.ui(0)
            self.ctrl(M_SCAN, 0, 0)  # shift-out
            await self.settle()
            out.append("1" if (self.uio() >> 4) & 1 else "0")
            await self.tick()
        await self.goto_idle()
        return "".join(out)

    # ---- fault injection (accepted only in S_IDLE) ----
    async def fault_inject(self, cfg):
        self.ui(cfg & 0xFF)
        self.ctrl(M_FAULT, 1, 0)  # fault_cfg[7:0] strobe
        await self.tick()
        self.ui((cfg >> 8) & 0xFF)
        self.ctrl(M_FAULT, 0, 1)  # fault_cfg[15:8] strobe
        await self.tick()
        await self.goto_idle()

    async def fault_echo(self):
        self.ctrl(M_FAULT, 0, 0)  # uo_out = fault_cfg[7:0] in FAULT mode
        await self.settle()
        return self.uo()

    # ---- BIST: 2 LFSR frames, 96 cycles; returns (signature, pass) ----
    async def run_bist(self):
        await self.goto_idle()
        self.ui(0)
        self.ctrl(M_BIST, 1, 0)  # start pulse
        await self.tick()
        self.ctrl(M_BIST, 0, 0)
        guard = 0
        while ((self.uio() >> 5) & 1) == 0 and guard < 400:
            await self.tick()
            guard += 1
        assert guard < 400, "BIST never reached the result state"
        lo = self.uo()
        passed = (self.uio() >> 7) & 1
        await self.tick()  # bist_hi toggles -> high byte
        hi = self.uo()
        await self.goto_idle()
        return (hi << 8) | lo, passed

    # ---- healthy 48-cycle streaming evaluation ----
    async def stream_frame(self, frame):
        self.ui(0)
        self.ctrl(M_STREAM, 1, 0)  # start pulse
        await self.tick()
        for k in range(32):  # load cycles
            self.ui(frame[k])
            self.ctrl(M_STREAM, 0, 0)
            await self.tick()
        self.ui(0)
        for _ in range(16):  # evaluation cycles
            await self.tick()
        await self.settle()
        assert (self.uio() >> 5) & 1, "stream evaluation did not reach S_RESULT"
        return self.uo()

    # ---- 20-cycle blind 160-bit hub probe (aux=1 holds S_RESULT) ----
    async def probe_frame(self, frame):
        await self.stream_frame(frame)
        self.ctrl(M_STREAM, 0, 1)  # aux = 1: hold result + hub probe
        self.ui(0)
        await self.settle()
        bits = []
        for p in range(20):
            if p > 0:
                await self.tick()
                await self.settle()
            byte = self.uo()
            for b in range(8):
                bits.append("1" if (byte >> b) & 1 else "0")
        await self.goto_idle()  # aux = 0 releases S_RESULT -> S_IDLE
        return "".join(bits)

    # ---- hostile stress A: ena=0 for glitch_len cycles mid-eval, wild pins ----
    async def stream_frame_ena_glitch(self, frame, glitch_len):
        self.ui(0)
        self.ctrl(M_STREAM, 1, 0)
        await self.tick()
        for k in range(32):
            self.ui(frame[k])
            self.ctrl(M_STREAM, 0, 0)
            await self.tick()
        for _ in range(4):  # 4 of 16 eval slices done
            await self.tick()
        self.dut.ena.value = 0
        lfsr = 0xBEEF ^ glitch_len
        for _ in range(glitch_len):  # wild pin toggles while disabled
            lfsr = (lfsr * LFSR_MUL + LFSR_ADD) & 0xFFFFFFFF
            self.dut.ui_in.value = (lfsr >> 24) & 0xFF
            self.dut.uio_in.value = (lfsr >> 16) & 0xFF
            await self.tick()
        self.dut.ena.value = 1
        self.ui(0)
        self.ctrl(M_STREAM, 0, 0)
        for _ in range(12):  # remaining 12 eval slices
            await self.tick()
        await self.settle()
        assert (self.uio() >> 5) & 1, "ena-glitch run did not reach S_RESULT"
        return self.uo()

    # ---- hostile stress B: mode glitches to SCAN/FAULT/BIST mid-eval ----
    async def stream_frame_mode_glitch(self, frame):
        self.ui(0)
        self.ctrl(M_STREAM, 1, 0)
        await self.tick()
        for k in range(32):
            self.ui(frame[k])
            self.ctrl(M_STREAM, 0, 0)
            await self.tick()
        for _ in range(4):
            await self.tick()
        lfsr = 0x1234
        for _ in range(3):  # SCAN shift-in with random bits (ignored: not S_IDLE)
            lfsr = (lfsr * LFSR_MUL + LFSR_ADD) & 0xFFFFFFFF
            self.ui((lfsr >> 24) & 0xFF)
            self.ctrl(M_SCAN, 1, 0)
            await self.tick()
        lfsr = (lfsr * LFSR_MUL + LFSR_ADD) & 0xFFFFFFFF  # FAULT strobes (ignored)
        self.ui((lfsr >> 24) & 0xFF)
        self.ctrl(M_FAULT, 1, 0)
        await self.tick()
        lfsr = (lfsr * LFSR_MUL + LFSR_ADD) & 0xFFFFFFFF
        self.ui((lfsr >> 24) & 0xFF)
        self.ctrl(M_FAULT, 0, 1)
        await self.tick()
        self.ui(0)  # BIST start pulse mid-eval (ignored: not S_IDLE/S_RESULT)
        self.ctrl(M_BIST, 1, 0)
        await self.tick()
        self.ui(0)  # the 6 glitch ticks were legitimate eval cycles
        self.ctrl(M_STREAM, 0, 0)
        for _ in range(6):  # remaining 6 eval slices
            await self.tick()
        await self.settle()
        assert (self.uio() >> 5) & 1, "mode-glitch run did not reach S_RESULT"
        return self.uo()


async def healthy_factory_chip(dut, h, verify=True):
    """Reset and load the factory bitstream + 0x3AD2 trailer (shared setup).

    With verify=True (test 1 only) the full 1,280-bit chain and the 16-bit
    trailer are also read back through the scan-out loopback; the other
    tests skip the extra ~2,700 loopback cycles to keep the total
    gate-level simulation cycle count low.
    """
    clock = Clock(dut.clk, 20, unit="ns")  # 50 MHz
    cocotb.start_soon(clock.start())
    await h.setup()
    await h.scan_load(FACTORY_BITS)
    if verify:
        rb = await h.scan_readback()
        assert rb == FACTORY_BITS, "factory 1,280-bit scan loopback mismatch"
    await h.scan_trailer_load(FACTORY_TRAILER)
    if verify:
        rbt = await h.scan_trailer_readback()
        assert rbt == FACTORY_TRAILER, "trailer scan loopback mismatch"


@cocotb.test()
async def test_1_reset_and_factory_bist(dut):
    """Reset, factory bitstream scan-in with loopback, BIST pass (0x3AD2)."""
    h = Harness(dut)
    await healthy_factory_chip(dut, h)
    sig, passed = await h.run_bist()
    dut._log.info(f"factory BIST: signature 0x{sig:04X} pass={passed}")
    assert sig == BIST_SIG_CLEAN, f"factory BIST signature 0x{sig:04X} != 0x{BIST_SIG_CLEAN:04X}"
    assert passed == 1, "factory BIST must pass"


@cocotb.test()
async def test_2_healthy_stream_and_hub_probe(dut):
    """Healthy 48-cycle evaluations + 20-cycle blind 160-bit hub probes."""
    h = Harness(dut)
    await healthy_factory_chip(dut, h, verify=False)
    for i, frame_hex in enumerate(FRAMES):
        frame = parse_frame(frame_hex)
        result = await h.stream_frame(frame)
        await h.tick()  # S_RESULT -> S_IDLE between frames
        dut._log.info(f"frame {i}: uo_out=0x{result:02X} (expected 0x{GOLDEN_CLEAN[i]:02X})")
        assert result == GOLDEN_CLEAN[i], (
            f"frame {i} result 0x{result:02X} != golden 0x{GOLDEN_CLEAN[i]:02X}")
        probe = await h.probe_frame(frame)
        assert probe == GOLDEN_PROBE[i], f"frame {i} 160-bit hub probe mismatch"
    dut._log.info("all 4 golden frames and hub probes matched bit-for-bit")


@cocotb.test()
async def test_3_hostile_stress_immunity(dut):
    """ena=0 mid-eval stalls + mid-eval mode glitches leave state uncorrupted."""
    h = Harness(dut)
    await healthy_factory_chip(dut, h, verify=False)
    frame = parse_frame(FRAMES[0])
    ref = await h.stream_frame(frame)
    await h.tick()
    assert ref == GOLDEN_CLEAN[0]
    for glitch_len in (1, 3, 7):
        r = await h.stream_frame_ena_glitch(frame, glitch_len)
        await h.tick()
        assert r == ref, (
            f"ena=0 for {glitch_len} cycles changed the result: "
            f"0x{r:02X} != 0x{ref:02X}")
    rg = await h.stream_frame_mode_glitch(frame)
    await h.tick()
    assert rg == ref, f"mode glitch changed the result: 0x{rg:02X} != 0x{ref:02X}"
    rb = await h.scan_readback()
    assert rb == FACTORY_BITS, "1,280-bit config chain corrupted by mode glitches"
    echo = await h.fault_echo()
    assert echo == 0x00, "fault_cfg corrupted by mode glitches"
    await h.goto_idle()
    dut._log.info("hostile stress suite passed: results bit-identical, state clean")


@cocotb.test()
async def test_4_fault_inject_blind_heal(dut):
    """25% stuck-at faults -> BIST fail -> blind healing -> BIST pass restored."""
    h = Harness(dut)
    await healthy_factory_chip(dut, h, verify=False)
    # inject faults and confirm the factory chip breaks (BIST-visible)
    await h.fault_inject(FAULT_CFG_25PCT)
    assert await h.fault_echo() == FAULT_CFG_25PCT & 0xFF
    await h.goto_idle()
    sig_d, pass_d = await h.run_bist()
    dut._log.info(f"damaged BIST: signature 0x{sig_d:04X} pass={pass_d}")
    assert sig_d == BIST_SIG_DAMAGED and pass_d == 0, "damaged chip must fail BIST"
    for i, frame_hex in enumerate(FRAMES):
        r = await h.stream_frame(parse_frame(frame_hex))
        await h.tick()
        assert r == GOLDEN_DAMAGED[i], f"damaged frame {i}: 0x{r:02X} != 0x{GOLDEN_DAMAGED[i]:02X}"
    # blind healing bitstream (compiled from chip probe outputs ONLY)
    await h.scan_load(HEALED_BITS)
    rb = await h.scan_readback()
    assert rb == HEALED_BITS, "healed 1,280-bit scan loopback mismatch"
    # the chip reads its OWN new signature off uo_out and loads it as trailer
    sig_h, pass_h = await h.run_bist()
    dut._log.info(f"healed BIST (old trailer): signature 0x{sig_h:04X} pass={pass_h}")
    assert sig_h == BIST_SIG_HEALED and pass_h == 0, "healed signature must differ from factory trailer"
    await h.scan_trailer_load(sig_bits16(BIST_SIG_HEALED))
    rbt = await h.scan_trailer_readback()
    assert rbt == sig_bits16(BIST_SIG_HEALED), "new trailer scan loopback mismatch"
    sig_h2, pass_h2 = await h.run_bist()
    dut._log.info(f"healed BIST (self-loaded trailer): signature 0x{sig_h2:04X} pass={pass_h2}")
    assert sig_h2 == BIST_SIG_HEALED and pass_h2 == 1, "BIST pass must be restored"
    # healed frame outputs match the Python model bit-for-bit
    for i, frame_hex in enumerate(FRAMES):
        r = await h.stream_frame(parse_frame(frame_hex))
        await h.tick()
        assert r == GOLDEN_HEALED[i], f"healed frame {i}: 0x{r:02X} != 0x{GOLDEN_HEALED[i]:02X}"
    dut._log.info("blind self-healing lifecycle passed end-to-end")
