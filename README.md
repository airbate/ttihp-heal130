![](../../workflows/gds/badge.svg) ![](../../workflows/docs/badge.svg) ![](../../workflows/test/badge.svg)

# HEAL-130: Self-Healing Zero-SRAM Boolean Streaming Engine

Tiny Tapeout `TTIHP27a` (`4x2` tiles, IHP SG13G2 130 nm, 50 MHz, 24 pins) submission by **airbate**.

- [Project datasheet](docs/info.md)
- [3D GDSII viewer](https://airbate.github.io/ttihp-heal130/) (deployed by the `gds` workflow)

## What it is

A cycle-deterministic 32-byte (256-bit) streaming Boolean engine — zero SRAM, zero multipliers, zero ISA — with:

- a hardwired observable-cone-pruned butterfly backbone (1,028 gates) feeding 160 feature hubs,
- a 640-synapse ternary cortex folded over 16 cycles into 8 signed 8-bit saturating counters + combinational argmax (48 cycles = 0.96 us per 32-byte frame @ 50 MHz),
- 128 on-chip stuck-at/invert fault-injection hooks (0–25% hook rate),
- a 1,280-bit edge-triggered DFF scan chain (zero latches) that can be rewritten to heal the damaged chip,
- 16-bit LFSR/MISR BIST with a programmable expected-MISR trailer,
- a 20-cycle 160-bit hub-probe readout for blind black-box post-silicon healing.

Every sequential element is gated by `ena`, and configuration/fault operations are accepted only in the idle state.

## Verification

`test/test.py` (cocotb 2.1.0, top-level pins only) runs on both RTL and the post-route gate-level netlist: factory BIST (`0x3AD2`), scan-chain loopback, 4 golden streaming frames + hub probes, hostile `ena=0`/mode-glitch stress, and fault-inject → blind-heal → BIST-restore.

```sh
cd test && pip install -r requirements.txt && make
```
