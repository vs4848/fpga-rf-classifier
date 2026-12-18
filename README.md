# FPGA RF Fingerprinting Classifier

Identifying which radio sent a signal, using the small hardware flaws that make each transmitter unique. The classifier will run on a $30 FPGA board, the Sipeed Tang Nano 20K.

**Status: in progress, started December 2026.** The FPGA build flow works through bitstream generation. The signal model and classifier are next.

## The idea

Two radios of the same model, sending the same data, still produce slightly different signals. Their oscillators, mixers and amplifiers all have small manufacturing errors. Those errors act as a fingerprint that a classifier can learn.

## Plan

1. **Python model:** simulate several transmitters with different hardware flaws (carrier frequency offset, IQ imbalance, DC offset, phase noise) at a range of noise levels. All data is simulated.
2. **Fixed-point model:** convert the math to the limited-precision numbers the FPGA will use, and measure the accuracy cost.
3. **Verilog classifier:** build it in hardware and check it against the Python model with automated tests.
4. **On the board:** send samples over UART, then measure accuracy, latency and resource use.

## Progress

- [x] Open-source FPGA toolchain running on macOS
- [x] Pin constraints taken from the board schematic
- [x] Toolchain tested from Verilog through to a bitstream
- [ ] Board bring-up
- [ ] Python transmitter model
- [ ] Fixed-point model
- [ ] Verilog classifier and testbenches
- [ ] Classifier running on the board

## Repository layout

| Folder | Contents |
|---|---|
| `constraints/` | Pin assignments for the Tang Nano 20K |
