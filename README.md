# FPGA RF Fingerprinting Classifier

This repository holds my Verilog design that works out which radio sent a signal, using the small hardware flaws that make each transmitter different. It targets the Sipeed Tang Nano 20K, a low-cost FPGA board, and is checked against a Python model I wrote first.

**Status (December 2026):** the full classifier runs on the board. It takes signals in over UART, and its answers match the Python model exactly.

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

The design knows 30 simulated radios, and the `NUM_RADIOS` setting picks how many of them it compares with (5 by default). Two of the first five share the same frequency offset on purpose, so CFO alone can't tell them apart. The other 25 have random flaws and are the first 25 I drew, with none picked by hand.

## Results with 5, 15 and 30 radios

![Accuracy with 5, 15 and 30 radios](results/accuracy_vs_radios.png)

*Accuracy of the whole-number Python model, with 300 signals per point.*

| Known radios | 12 dB | 13 dB | 15 dB | 17 dB | 20 dB |
|---|---:|---:|---:|---:|---:|
| 5 | 72.7% | 94.7% | 100% | 100% | 100% |
| 15 | 48.3% | 67.0% | 98.3% | 99.7% | 100% |
| 30 | 40.3% | 62.3% | 94.0% | 99.7% | 99.7% |

With more radios, some are nearly alike, so the signal has to be cleaner to tell them apart. Checking a radio takes one clock tick, so going from 5 to 30 adds 25 ticks, or about 1 microsecond.

## Progress

| Part | Written | Tested in simulation | Running on the board |
|---|:---:|:---:|:---:|
| Python model, decimals | ✅ | ✅ | n/a |
| Python model, 16-bit whole numbers | ✅ | ✅ | n/a |
| UART transmitter and receiver | ✅ | ✅ | ✅ |
| CORDIC (angle and rotate) | ✅ | ✅ | ✅ |
| Stage 1: measure the CFO | ✅ | ✅ | ✅ |
| Stage 2: undo the rotation | ✅ | ✅ | ✅ |
| Stage 3: measure the DC offset | ✅ | ✅ | ✅ |
| Stage 4: pick the closest radio | ✅ | ✅ | ✅ |
| Full classifier, samples in over UART | ✅ | ✅ | ✅ |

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
| `tb_pick_radio` | 1,574 picks against Python with 5, 15 and 30 known radios, including the most extreme inputs |
| `tb_top` | The full chip: all five signals in over UART, answers out over UART, and recovery from a half-sent signal |

### On the board

I sent simulated signals from my laptop to the Tang Nano 20K with `host/classify.py`:

| Known radios | Test | Radios named correctly | Answers identical to Python |
|---:|---|---:|---:|
| 5 | The five saved test signals | 5 of 5 | 5 of 5 |
| 5 | 30 random signals at 20 dB | 30 of 30 | 30 of 30 |
| 5 | 30 random signals at 15 dB | 30 of 30 | 30 of 30 |
| 5 | 25 random signals at 11 dB | 16 of 25 | 25 of 25 |
| 15 | 30 random signals at 20 dB | 30 of 30 | 30 of 30 |
| 15 | 30 random signals at 15 dB | 30 of 30 | 30 of 30 |
| 30 | 30 random signals at 20 dB | 30 of 30 | 30 of 30 |
| 30 | 30 random signals at 15 dB | 30 of 30 | 30 of 30 |

These runs are small, so the Python results above are the better measure of accuracy. What the board runs show is that the chip gives the same answers as Python, including its mistakes: the misses at 11 dB are the same ones the model makes. An earlier 15-radio build got 43 of 45 at 15 dB, again with every answer matching.

The chip also ignored a signal cut off halfway and answered the next one correctly. Each signal takes about 0.85 s, almost all of it spent sending samples over UART.

## Resource use

Full chip after place and route with nextpnr:

| Resource | Used | Available |
|---|---:|---:|
| LUTs | 2,136 | 20,736 |
| ALUs | 804 | 15,552 |
| Registers | 657 | 15,552 |
| Block memories | 5 | 46 |
| Multipliers | 2 | 48 |

These numbers are the same for 5, 15 and 30 radios, because the chip always stores all 30. Estimated top clock speed is about 72 MHz, and the board runs at 27 MHz. In simulation, the answer is ready about 38,400 ticks (1.4 ms) after the last sample arrives.

Main modules, from Yosys synthesis before place and route:

| Module | Logic (LUT + ALU) | Registers | Multipliers |
|---|---:|---:|---:|
| `cfo_estimate` (includes one CORDIC) | 587 | 211 | 0 |
| `cfo_remove` (includes one CORDIC) | 599 | 122 | 2 |
| `measure_dc` | 142 | 88 | 0 |
| `pick_radio` | 564 | 32 | 0 |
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
| `host/` | Python program that sends signals to the board and checks the answers |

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

Build the design and load it onto the board. This needs Yosys, nextpnr, Apicula and openFPGALoader, which all come in the [OSS CAD Suite](https://github.com/YosysHQ/oss-cad-suite-build):

```bash
yosys -p "read_verilog rtl/*.v; synth_gowin -top top -family gw2a -json build/top.json"
nextpnr-himbaechel --json build/top.json --write build/top_pnr.json \
    --device GW2AR-LV18QN88C8/I7 --vopt family=GW2A-18C \
    --vopt cst=constraints/tangnano20k.cst --freq 27
gowin_pack -d GW2A-18C -o build/top.fs build/top_pnr.json
openFPGALoader -b tangnano20k build/top.fs
```

To build for 15 or 30 radios, add `chparam -set NUM_RADIOS 30 top;` after `read_verilog rtl/*.v;` in the first command.

Send signals to the board:

```bash
python3 host/classify.py
python3 host/classify.py --random 30 --snr 20
python3 host/classify.py --random 30 --snr 20 --radios 30    # if the chip was built for 30
```

Rebuild the test vectors from the Python model:

```bash
cd model && python3 export_vectors.py
```

## Limits

- All signals are simulated. The design runs on a real FPGA but hasn't been tested on real radios.
- The simulated radios also have IQ imbalance, but the classifier doesn't use it yet.
- With 5 radios, accuracy drops quickly below about 13 dB, because the CFO measurement becomes unreliable. With a perfect CFO value, the model still picked all 100 test signals correctly at 10 dB, so this is the part to improve.

## Next steps

1. Measure the time per classification on the chip and compare it with Python.
2. Answer "unknown" when no stored radio is a close match.
