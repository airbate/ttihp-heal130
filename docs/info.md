## How it works

HEAL-130 is a zero-SRAM, zero-multiplier, cycle-deterministic Boolean streaming engine with on-chip stuck-at fault injection and a blind scan-chain self-healing cortex, built for IHP SG13G2 (130 nm, 5 metals) in a `4x2` tile footprint at 50 MHz.

- **Backbone** (`backbone_core.v`): a hardwired 2-input DiffLogic butterfly whose observable cone is pruned to the 1,028 gates that feed 160 tapped feature hubs (`hub_feat[159:0]`). No gates outside the observable cone are emitted.
- **Cortex** (`heal_cortex.v`): 640 four-state ternary synapses (1,280 edge-triggered DFF config bits behind an 80-bit staging register, zero latches) time-folded over 16 evaluation cycles into 8 signed 8-bit saturating counters, plus a combinational argmax producing `{alert, conf[2:0], class[3:0]}`.
- **Fault injection**: 128 stuck-at/invert hardware hooks (112 on backbone hub gates, 16 on the backbone-to-cortex hub wires). `fault_cfg[2:0]` selects 0/8/16/24/32 active hooks (0–25%); invalid modes 5–7 clamp to zero faults.
- **BIST**: a 16-bit LFSR streams two pseudo-random frames through the full datapath into a 16-bit MISR; `bist_pass` compares the result against a programmable 16-bit `expected_misr` trailer so the flag stays meaningful after the config chain is rewritten.
- **Hub probe**: holding `aux=1` in the result state streams all 160 hub bits out of `uo_out` in 20 cycles — the only information a blind post-silicon healer gets (it never sees `fault_cfg`).

A 32-byte frame is loaded in 32 cycles and evaluated in 16 cycles: **48 cycles = 0.96 us @ 50 MHz**. Everything is gated by `ena`: with `ena=0` no state changes, no counter accumulates, no scan bit shifts and no fault register is written. Configuration and fault operations are accepted only in the idle state, so mode-pin glitches mid-evaluation cannot corrupt state.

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

The testbench drives only the top-level pins and checks four scenarios against bit-exact golden vectors from the reference Python model: factory BIST pass (signature `0x3AD2`) with full 1,280-bit scan loopback, four 48-cycle streaming frames with 20-cycle hub probes, hostile `ena=0` / mode-glitch stress, and the full fault-injection -> blind-healing -> BIST-restored lifecycle.

On hardware: apply 50 MHz to `clk`, release `rst_n`, then drive the mode pins as above. To inject faults write `fault_cfg` in FAULT mode (`go` strobes the low byte, `aux` the high byte, e.g. `0x0024` for 25% hooks). Run BIST with a `go` pulse in BIST mode and read the two signature bytes; scan a new 1,280-bit configuration with SCAN_CFG.

## External hardware

None. The design uses only the 24 dedicated Tiny Tapeout pins and the on-chip clock.
