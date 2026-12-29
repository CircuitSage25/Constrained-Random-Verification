# Reproducible constrained-random ALU verification

[![Verification](https://github.com/CircuitSage25/Constrained-Random-Verification/actions/workflows/verify.yml/badge.svg?branch=main)](https://github.com/CircuitSage25/Constrained-Random-Verification/actions/workflows/verify.yml) · [Design](rtl/alu.sv) · [Testbench](tb/bench.sv) · [Simulation log](results/summary.txt)

Compare an eight-bit ALU against an independent arithmetic model. Save every stimulus and result so a mismatch can be replayed from its seed and transaction index.

## Simulation Results (Required)

The annotated reference below pairs the test requirements with the original simulation output. The console also records the faults injected to test the checker.

For opcode 2, the ALU must compute a bitwise AND. The operands `7A` and `4B` should yield `4A` with all five flags clear.

![Annotated reference for ALU – random stimulus](results/simulation.png)

## Simulation Results (Observed)

Native GTKWave 3.3.121 capture from the Verilator simulation. Marker times are in nanoseconds and bus values are hexadecimal.

**578.5 ns** · The seeded transaction shows `op=2`, `a=7A`, `b=4B` and `result=4A`. All five flags are low.

![GTKWave capture of ALU – random stimulus](results/gtkwave.png)

<details>
<summary>Reopen this waveform in GTKWave</summary>

After installing the project dependencies and GTKWave, run `make verify` from the repository root. Open the generated trace with the saved signal layout and marker.

```sh
gtkwave -6 -r results/gtkwave.rc build/trace.vcd results/gtkwave.gtkw
```

</details>

## Architecture

```mermaid
flowchart TD
C[Class constraints and Z3] --> T[Random transactions]
B[Boundary vectors] --> D[ALU and reference]
T --> D
D --> F[Result and five flags]
F --> L[CSV replay check]
```

The DUT is the [parameterized Verilog ALU](https://github.com/CircuitSage25/ALU32-RTL-Design/blob/362eaf02e4c0e642ff5c858146813b0167704a07/rtl/design.v) compiled here as SystemVerilog with `W=8`. The test uses signed integer ranges for overflow and an unsigned comparison for subtraction carry. Carry set after subtraction means no borrow.

The directed set crosses `00 01 7F 80 FE FF` on both operands with all 16 opcodes. It covers equal operands, wrapped shift counts and reserved opcodes. The generator then restricts opcodes to 0–11, operands to unequal values and shifts to 0–7. The first 12 solves require one case per opcode to prevent narrow shift constraints from starving coverage. The remaining 500 let the solver choose the opcode. Every returned transaction is rechecked for legality and every legal opcode must occur.

`build/seed42.csv` and `build/seed73.csv` store the index, opcode, operands, result and packed carry, overflow, negative, zero and illegal flags. Run `build/obj/Vbench +verilator+seed+42` for a single replay.

## Reproduce the run

Use Linux with Git, Perl, GNU Make, a C++20 compiler (g++ 12 or later) and Python 3.12. From a fresh checkout, install the [pinned simulator dependencies](requirements.txt) in a virtual environment.

```sh
python3 -m venv .venv
. .venv/bin/activate
python -m pip install -r requirements.txt
make verify
python scripts/check.py
```

The [compiler launcher](scripts/simulator.py) uses the pinned Python wheel even when an older Verilator is on the system PATH. Check the active version with `python3 scripts/simulator.py --version`.

The [runner](scripts/verify.py) writes logs and a GTKWave-compatible `build/trace.vcd`. To regenerate the annotated reference locally, install Playwright with `python -m pip install playwright`, run `python -m playwright install chromium` and use `make capture`. The [workflow](.github/workflows/verify.yml) compares a fresh summary with the published result.

## Verification results

The runner compares two complete seed-42 CSV streams byte for byte and checks that the seed-73 random segment differs. A separate test flips the observed overflow flag. The waveform shows the final seed-42 run.

```text
DETECTED +CORRUPT | ALU mismatch
REPLAY seed 42 twice, identical CSV | seed 73 differs
TRACE index=576 op=0 a=bd b=27 result=e4
TRACE index=577 op=1 a=63 b=73 result=f0
TRACE index=578 op=2 a=7a b=4b result=4a
PASS 576 directed | 512 constrained | 12 random opcodes | 5 flags checked
```

## Generic synthesis

With Yosys 0.52 on your PATH, run `make synth`. The [synthesis report](results/synthesis.txt) records the mapped logic for `alu` and the structural check. The testbench is excluded. The netlist in `build/netlist.v` has no device timing model. The functional tests above exercise the SystemVerilog source.

## Scope and next experiment

The test targets one parameter width. Exact stimulus ordering depends on simulator and solver versions. A larger seed sweep could measure opcode and operand distributions.

## Interview questions

- Why do constrained tests still need directed inputs?
- How do you distinguish carry from signed overflow?

[IEEE 1800 SystemVerilog](https://standards.ieee.org/ieee/1800/7743/) · [Verilator manual](https://verilator.org/guide/latest/) · [MIT license](LICENSE)

[Portfolio](https://github.com/CircuitSage25/ECE-Engineering-Portfolio) · [Related lab · FIFO coverage](https://github.com/CircuitSage25/Functional-Coverage-Lab)
