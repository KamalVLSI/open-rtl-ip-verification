# VLSI Reproduction Lab

Four small experiments using open-source silicon projects. The repository contains an original UART RTL example, two self-checking testbenches, an address-map checker, and a two-point ASIC flow setup. The upstream designs are fetched separately at pinned revisions.

| Experiment | What this repository adds | Result |
| --- | --- | --- |
| Tiny Tapeout SKY130 | An 8N1 UART transmitter and a wrapper that follows the Tiny Tapeout I/O interface | ModelSim passed all 256 byte values, 16 clock cycles per bit, busy input changes, input disable, and reset recovery |
| Ibex | A testbench for the upstream static branch predictor | ModelSim passed 6,405 cases for branch direction, jump targets, compressed offsets, and fetch-valid gating |
| Croc | A checker for the upstream crossbar and peripheral address tables | Node.js verified 12 non-overlapping ranges and 15 boundary and gap addresses |
| LibreLane | Two SKY130 configurations for the same UART and floorplan at 40 ns and 20 ns | Automation provided under [Actions](https://github.com/KamalVLSI/vlsi-reproduction-lab/actions). See the latest run for layout, timing, and area results |

## Tiny Tapeout UART

The UART sends one start bit, eight data bits in least-significant-bit-first order, and one stop bit. The payload is latched when `ready` and `valid` are high on a rising edge. Once accepted, the byte takes exactly 160 clocks to transmit with the default 16-clock divider. The wrapper takes payload on `ui_in[7:0]` and valid on `uio_in[0]`. It puts TX on `uo_out[0]` and ready on `uo_out[1]`.

From this repository with ModelSim or Questa on `PATH`:

```sh
vlib work
vlog -sv uart_tx.v tt_um_kamalvlsi_uart.v uart_tb.sv
vsim -c uart_tb -do 'run -all; quit -f'
```

The scoreboard checks TX and ready on every clock of every frame. You can pass `+WAVES` to `vsim` to generate `uart.vcd` for GTKWave. This is a simulation example for the [Tiny Tapeout SKY130 interface](https://github.com/TinyTapeout/ttsky-verilog-template/tree/9b7c4c5441c83268b3e53596b471a4e92a3e2ab5). No shuttle submission or fabrication is claimed.

## Ibex branch predictor

The testbench drives the unmodified upstream module with encoded BEQ, C.BEQZ, C.J, and JAL instructions. It exhausts aligned offsets for the first three instruction types and checks JAL at zero and both signed limits. For conditional branches, negative displacements are predicted taken. For jumps, the testbench checks the target irrespective of the offset sign.

```sh
git init ibex
git -C ibex fetch --depth 1 https://github.com/lowRISC/ibex.git 85b41d552f14f17c3ef7e45d49f92fa216289785
git -C ibex checkout --detach FETCH_HEAD
vlib work
vlog -sv +define+SYNTHESIS +incdir+ibex/vendor/lowrisc_ip/ip/prim/rtl ibex/rtl/ibex_pkg.sv ibex/rtl/ibex_branch_predict.sv ibex_branch_tb.sv
vsim -c ibex_branch_tb -do 'run -all; quit -f'
```

`SYNTHESIS` disables the upstream assertion macros for this directed run. The testbench checks module outputs independently. Test scope is the [Ibex branch predictor](https://github.com/lowRISC/ibex/blob/85b41d552f14f17c3ef7e45d49f92fa216289785/rtl/ibex_branch_predict.sv).

## Croc address map

The checker reads the actual RTL constants, validates half-open address ranges, and checks the SRAM bank boundary, UART and GPIO windows, and unmapped gaps. It checks the configured map statically. Bus transactions and whole-SoC simulation are outside the scope of this check.

```sh
git init croc
git -C croc fetch --depth 1 https://github.com/pulp-platform/croc.git 76a7693c3e3abbc258d88d06946af5549c982a4a
git -C croc checkout --detach FETCH_HEAD
node check-croc-map.mjs croc/rtl/croc_pkg.sv
```

For example, `0x100007ff` is the last address in SRAM bank 0, and `0x10000800` is the first in bank 1. The UART window ends before `0x03003000`. [Pinned Croc RTL](https://github.com/pulp-platform/croc/blob/76a7693c3e3abbc258d88d06946af5549c982a4a/rtl/croc_pkg.sv)

## LibreLane clock-period experiment

The two runs use the same RTL, 120 µm square die, and SKY130A PDK. The only configuration change is the target clock period. Compare worst setup slack, routed cell area, and the number of routing violations in the final metrics. Use the same timing corner for both runs. A 20 ns target alone establishes no achieved frequency.

```sh
python -m pip install 'librelane==3.0.19'
python -m librelane --dockerized --pdk sky130A --run-tag uart-40ns uart-librelane.json
python -m librelane --dockerized --pdk sky130A --run-tag uart-20ns uart-librelane-20ns.json
```

This requires a supported Docker setup. [LibreLane 3.0.19 provenance](https://pypi.org/project/librelane/3.0.19/)

## Local test record

- 22 December 2026 · ModelSim Intel FPGA Starter Edition 2020.1 compiled the UART wrapper and both testbenches. The UART and Ibex simulations reached their `PASS` assertions.
- 22 December 2026 · Node.js 26.13.0 ran the address-map checks against the pinned Croc revision.

The original experiment code and documentation were prepared with AI assistance. The upstream references above credit the respective maintainers and identify exactly which source revisions were used.
