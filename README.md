![](../../workflows/gds/badge.svg) ![](../../workflows/docs/badge.svg) ![](../../workflows/test/badge.svg)

# HEAL-130: Fault-Tolerant Zero-SRAM Boolean Stream Engine

Tiny Tapeout `TTIHP27a` (`4x2` tiles, IHP SG13G2 130 nm, 40 MHz worst-corner signoff, 24 pins) submission by **airbate**.

- [Project datasheet](docs/info.md)
- [3D GDSII viewer](https://airbate.github.io/ttihp-heal130/) (deployed by the `gds` workflow)

## What it is

A cycle-deterministic 32-byte (256-bit) Boolean predicate streaming engine — zero SRAM, zero multipliers, zero ISA — built as a **DFT & post-silicon dependability test chip**:

- a hardwired observable-cone-pruned butterfly backbone (1,028 gates) feeding 160 feature hubs,
- a 640-synapse 4-state (2-bit) readout folded over 16 cycles into 8 signed 8-bit saturating counters + a 3-stage binary tournament argmax (48 cycles = 1.20 us per 32-byte frame @ 40 MHz = 213.3 Mbps),
- 128 on-chip stuck-at/invert fault hooks (0–25% hook rate),
- a 1,280-bit edge-triggered DFF scan chain (zero latches) that can be rewritten to retrain the readout around damaged gates,
- a 16-bit LFSR/MISR self-read BIST with a programmable `expected_misr` trailer (factory signature `0x3AD2 -> 0x133F -> 0xB8E5` across the factory, retrained and BIST-restored states),
- a 20-cycle 160-bit hub-probe readout for black-box post-silicon characterization.

Every sequential element is gated by `ena`, and configuration/fault operations are accepted only in the idle state.

## Timing & area signoff

- **Worst-corner signoff clock**: 40 MHz (`nom_slow_1p08V_125C`), 48 cycles = 1.20 us per frame (213.3 Mbps).
- **Post-route Fmax**: 59.55 MHz slow (`1.08V/125C`), 94.62 MHz typical (`1.20V/25C`), 142.78 MHz fast (`1.32V/-40C`).
- **Zero-SRAM DFF + Hold-Buffer Wall**: 1,767 DFFs (`86,563 um^2`) plus 3,428 timing-repair (hold) buffers (`47,124 um^2`) inside `206,936 um^2` = 79.64% of the `4x2` core. Scan reload is 1,313 protocol cycles vs 48-cycle inference, a 27.4x reconfig ratio — disclosed as the honest cost of zero-SRAM reconfigurability. Signoff caveat: 12 slow-corner max-slew violations remain (limit 2.5074 ns, worst 3.343 ns; 0 DRC/LVS/antenna/max-cap/max-fanout/setup/hold).

## Verification

`test/test.py` (cocotb 2.1.0, top-level pins only) runs on both RTL and the post-route gate-level netlist: factory BIST (`0x3AD2`), scan-chain loopback, 4 golden streaming frames + hub probes, hostile `ena=0`/mode-glitch stress, and fault-inject -> retrain -> BIST-restore. RTL is proven bit-exact against the Python Boolean model with Yosys SAT (`equiv_simple`), and clean under `verilator --lint-only -Wall`.

```sh
cd test && pip install -r requirements.txt && make
```
