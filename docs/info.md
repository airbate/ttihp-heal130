## How it works

HEAL-130 is a zero-SRAM, zero-multiplier, cycle-deterministic Boolean streaming engine with on-chip stuck-at fault injection and a scan-retrainable readout — a **DFT & post-silicon dependability test chip** for IHP SG13G2 (130 nm, 5 metals) in a `4x2` tile footprint, signed off at 40 MHz worst corner.

- **Backbone** (`backbone_core.v`): a hardwired 2-input DiffLogic butterfly whose observable cone is pruned to the 1,028 gates that feed 160 tapped feature hubs (`hub_feat[159:0]`). No gates outside the observable cone are emitted.
- **Readout cortex** (`heal_cortex.v`): 640 four-state (2-bit) synapses (1,280 edge-triggered DFF config bits behind an 80-bit staging register, zero latches) time-folded over 16 evaluation cycles into 8 signed 8-bit saturating counters, plus a 3-stage binary-tournament argmax producing `{alert, conf[2:0], class[3:0]}` (proven bit-exact against the reference sequential model by Yosys SAT over all 2^64 counter states).
- **Fault injection (DFT)**: 128 stuck-at/invert hardware hooks (112 on backbone hub gates, 16 on the backbone-to-cortex hub wires). `fault_cfg[2:0]` selects 0/8/16/24/32 active hooks (0–25%); invalid modes 5–7 clamp to zero faults.
- **Self-read BIST**: a 16-bit LFSR streams two pseudo-random frames through the full datapath into a 16-bit MISR; `bist_pass` compares the result against a programmable 16-bit `expected_misr` trailer. After the config chain is rewritten the chip reads its own new signature off `uo_out` and reloads the trailer, walking the expected signature `0x3AD2 -> 0x133F -> 0xB8E5` across factory, retrained and BIST-restored states.
- **Hub probe**: holding `aux=1` in the result state streams all 160 hub bits out of `uo_out` in 20 cycles — a 20-cycle black-box observation port for post-silicon characterization (the external retraining compiler never sees `fault_cfg`).

A 32-byte frame is loaded in 32 cycles and evaluated in 16 cycles: **48 cycles = 1.20 us @ 40 MHz = 213.3 Mbps** (worst-corner signoff; post-route Fmax is 59.55 MHz slow `1.08V/125C`, 94.62 MHz typical `1.20V/25C`, 142.78 MHz fast `1.32V/-40C`). Everything is gated by `ena`: with `ena=0` no state changes, no counter accumulates, no scan bit shifts and no fault register is written. Configuration and fault operations are accepted only in the idle state, so mode-pin glitches mid-evaluation cannot corrupt state.

### Zero-SRAM DFF + Hold-Buffer Wall (honest area accounting)

Zero-SRAM configurability costs DFFs, not logic: the chip carries **1,767 DFFs = 86,563 um^2** plus **3,428 timing-repair (hold) buffers = 47,124 um^2**, together inside **206,936 um^2 = 79.64% of the `4x2` core**. Reloading the 1,280-bit configuration plus 16-bit `expected_misr` trailer takes **1,313 protocol cycles** (1,280 shifts + 16 chunk loads + 16 trailer shifts + 1 trailer load) versus 48 cycles of inference — a **27.4x reconfig ratio**. Disclosed caveat: 12 slow-corner max-slew violations remain (limit 2.5074 ns, worst 3.343 ns; 0 DRC/LVS/antenna/max-cap/max-fanout/setup/hold). This is the disclosed physical price of edge-triggered, latch-race-free scan retrainability at 130 nm.

### Pin protocol

- `ui_in[7:0]`: frame data / scan bit `ui_in[0]` / fault byte / BIST trailer select `ui_in[1]`.
- `uio_in[1:0]` mode: `00` STREAM_EVAL, `01` SCAN_CFG, `10` FAULT_INJECT, `11` BIST. `uio_in[2]` = `go`, `uio_in[3]` = `aux`.
- SCAN_CFG ops on `{aux, go}`: `00` shift-out, `01` shift-in (80-bit staging), `10` load (staging into config chain; with `ui_in[1]=1` loads `expected_misr`), `11` rotate+capture. With `ui_in[1]=1` the ops target the 16-bit trailer.
- `uo_out[7:0]`: STREAM result `{alert, conf[2:0], class[3:0]}`, hub-probe byte when `aux=1`, BIST MISR low/high byte, or `fault_cfg[7:0]` echo in FAULT mode.
- `uio_out[4]` scan readback bit, `uio_out[5]` done, `uio_out[6]` busy, `uio_out[7]` bist_pass. `uio_oe = 8'hF0`.

## How to test

With `cocotb` 2.1.0 and Icarus Verilog:

```sh
cd test
pip install -r requirements.txt
make            # RTL simulation
make GATES=yes  # gate-level simulation (netlist copied in by CI)
```

The testbench drives only the top-level pins and checks four scenarios against bit-exact golden vectors from the reference Python model: factory BIST pass (signature `0x3AD2`) with full 1,280-bit scan loopback, four 48-cycle streaming frames with 20-cycle hub probes, hostile `ena=0` / mode-glitch stress, and the full fault-injection -> scan-retrain -> BIST-restored lifecycle.

On hardware: apply 40 MHz to `clk`, release `rst_n`, then drive the mode pins as above. To inject faults write `fault_cfg` in FAULT mode (`go` strobes the low byte, `aux` the high byte, e.g. `0x0024` for 25% hooks). Run BIST with a `go` pulse in BIST mode and read the two signature bytes; scan a new 1,280-bit configuration with SCAN_CFG.

## External hardware

None. The design uses only the 24 dedicated Tiny Tapeout pins and the on-chip clock.
