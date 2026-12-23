# FPGA RF Fingerprinting Classifier

This repository holds my Verilog design that works out which radio sent a signal, using the small hardware flaws that make each transmitter different. It targets the Sipeed Tang Nano 20K, a low-cost FPGA board, and is checked against a Python model I wrote first.

**Status (December 2026):** the full classifier works in simulation, from UART bytes in to an answer out, and matches the Python model exactly. Testing on the board is next.

![Classifier accuracy vs signal quality](results/fixed_vs_float.png)

*Accuracy of the Python models on simulated signals, with 200 signals at each noise level. The whole-number version, which the Verilog copies, gets every signal right at 15 dB and above.*

## Overview

Two radios of the same model, sending the same data, still produce slightly different signals. This design measures two of those differences:

- **Carrier frequency offset (CFO):** the radio's clock runs slightly fast or slow, so its signal slowly rotates.
- **DC offset:** the whole signal sits slightly off center.

The classifier has four stages:

```mermaid
flowchart LR
    A[I/Q samples] --> B[1. Measure<br/>the CFO]
    B --> C[2. Undo<br/>the rotation]
    C --> D[3. Measure<br/>the DC offset]
    D --> E[4. Pick the<br/>closest radio]
```

There are five simulated radios. Two of them share the same frequency offset on purpose, so CFO alone can't tell them apart.

## Progress

| Part | Written | Tested in simulation | Running on the board |
|---|:---:|:---:|:---:|
| Python model, decimals | ✅ | ✅ | n/a |
| Python model, 16-bit whole numbers | ✅ | ✅ | n/a |
| UART transmitter and receiver | ✅ | ✅ | ❌ |
| CORDIC (angle and rotate) | ✅ | ✅ | ❌ |
| Stage 1: measure the CFO | ✅ | ✅ | ❌ |
| Stage 2: undo the rotation | ✅ | ✅ | ❌ |
| Stage 3: measure the DC offset | ✅ | ✅ | ❌ |
| Stage 4: pick the closest radio | ✅ | ✅ | ❌ |
| Full classifier, samples in over UART | ✅ | ✅ | ❌ |

## Design notes

- **Record, then play back.** Stage 2 needs the CFO before it can fix the first sample, but stage 1 needs about 2,000 samples to measure it. So the chip saves all 2,400 samples in block memory while stage 1 runs, then plays them back.
- **No divider.** The number of samples averaged and the angle units were chosen so every divide becomes a bit shift or cancels out.
- **Few multipliers.** CORDIC finds angles and rotates samples using only shifts and adds. All four stages together use 2 of the chip's 48 multipliers.
- **18-bit CORDIC registers.** CORDIC makes values grow by about 1.65 times. With 16-bit registers the values overflow, and 207 of 511 test angles come out wrong.
- **Safe input.** The incoming UART line passes through two registers before use, because it can change at any point in the clock cycle.

## Verification

The Python model writes out test inputs and the exact answers it expects. Each Verilog module has to reproduce those answers bit for bit.

| Testbench | What it checks |
|---|---|
| `tb_uart_tx` | The output line on every clock tick |
| `tb_uart_rx` | Back-to-back bytes, a sender clock about 4% fast or slow, noise blips, bad stop bits |
| `tb_uart_loopback` | All 256 byte values, transmitter into receiver |
| `tb_cordic` | 511 angles and 510 rotations against Python |
| `tb_cfo_estimate` | The CFO of all five radios against Python |
| `tb_cfo_remove` | All 12,000 corrected samples against Python |
| `tb_measure_dc` | The DC offset of all five radios against Python |
| `tb_pick_radio` | 513 picks against Python, including the most extreme inputs |
| `tb_top` | The full chip: all five signals in over UART, answers out over UART, and recovery from a half-sent signal |

## Resource use

Full chip after place and route with nextpnr:

| Resource | Used | Available |
|---|---:|---:|
| LUTs | 2,065 | 20,736 |
| ALUs | 796 | 15,552 |
| Registers | 653 | 15,552 |
| Block memories | 5 | 46 |
| Multipliers | 2 | 48 |

Estimated top clock speed is 74 MHz, and the board runs at 27 MHz. In simulation, the answer is ready about 38,400 ticks (1.4 ms) after the last sample arrives.

Main modules, from Yosys synthesis before place and route:

| Module | Logic (LUT + ALU) | Registers | Multipliers |
|---|---:|---:|---:|
| `cfo_estimate` (includes one CORDIC) | 587 | 211 | 0 |
| `cfo_remove` (includes one CORDIC) | 599 | 122 | 2 |
| `measure_dc` | 142 | 88 | 0 |
| `pick_radio` | 500 | 28 | 0 |
| `uart_rx` | 48 | 23 | 0 |
| `uart_tx` | 29 | 21 | 0 |

## Folder structure

| Folder | Contents |
|---|---|
| `model/` | Python: simulated radios, both versions of the classifier, test vector export, plots |
| `rtl/` | Verilog modules |
| `tb/` | Verilog testbenches |
| `test_vectors/` | Inputs and expected answers written by the Python model |
| `results/` | Accuracy plots |
| `constraints/` | Pin assignments for the Tang Nano 20K |

## Running it

You need [Icarus Verilog](https://github.com/steveicarus/iverilog) for the tests. The plots also need Python 3 with matplotlib.

Run every testbench from the main folder:

```bash
mkdir -p build
for t in tb/tb_*.v; do
    n=$(basename "$t" .v)
    iverilog -g2012 -s "$n" -o "build/$n" "$t" rtl/*.v && vvp "build/$n"
done
```

Rebuild the test vectors from the Python model:

```bash
cd model && python3 export_vectors.py
```

## Limits

- All signals are simulated. The design hasn't been tested on real radios.
- The simulated radios also have IQ imbalance, but the classifier doesn't use it yet.
- Below about 13 dB, the CFO measurement becomes unreliable and accuracy drops quickly. With a perfect CFO value, the model still picked all 100 test signals correctly at 10 dB, so this is the part to improve.

## Next steps

1. Run it on the board, sending samples over UART.
2. Measure the time per classification on the chip and compare it with Python.
3. Answer "unknown" when no stored radio is a close match.
