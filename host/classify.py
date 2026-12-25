"""Send signals to the classifier on the board and check its answers. macOS or Linux.

    python3 host/classify.py                       the five saved test signals
    python3 host/classify.py --random 50 --snr 20  50 new signals, checked against the Python model

If the chip was built for 15 or 30 radios, add --radios 15 or --radios 30.
"""
import argparse
import glob
import os
import random
import select
import struct
import sys
import termios
import time
import tty

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, os.path.join(ROOT, "model"))
SAMPLES = 2400
SAMPLE_RATE_HZ = 1_000_000


def open_port(path):
    port = os.open(path, os.O_RDWR | os.O_NOCTTY | os.O_NONBLOCK)
    tty.setraw(port)
    settings = termios.tcgetattr(port)
    settings[2] |= termios.CLOCAL | termios.CREAD
    settings[4] = settings[5] = termios.B115200
    termios.tcsetattr(port, termios.TCSANOW, settings)
    time.sleep(0.3)                     # longer than the chip's 0.1 s timeout
    termios.tcflush(port, termios.TCIOFLUSH)
    return port


def ask_chip(port, i, q, timeout=3.0):
    """Send one signal. Returns (letter, step, dc_i, dc_q, seconds)."""
    data = b"".join(struct.pack("<hh", a, b) for a, b in zip(i, q))
    start = last = time.time()
    sent, reply = 0, b""
    while len(reply) < 9:
        if time.time() - last > timeout:
            sys.exit(f"No answer from the chip: got {len(reply)} of 9 bytes. Is the design loaded?")
        writers = [port] if sent < len(data) else []
        readable, writable, _ = select.select([port], writers, [], 0.1)
        if writable:
            sent += os.write(port, data[sent:sent + 1024])
            last = time.time()
        if readable:
            reply += os.read(port, 64)
            last = time.time()
    letter, step, dc_i, dc_q = struct.unpack("<cihh", reply[:9])
    return letter.decode("latin-1"), step, dc_i, dc_q, time.time() - start


def signed(word):
    value = int(word, 16)
    return value - (1 << 4 * len(word)) if value >> (4 * len(word) - 1) else value


def read_hex(name):
    with open(os.path.join(ROOT, "test_vectors", name)) as f:
        return [[signed(w) for w in line.split()] for line in f if not line.startswith("//")]


def saved_signals():
    for letter, (step, dc_i, dc_q, radio) in zip("ABCDE", read_hex("signal_expected.hex")):
        i, q = zip(*read_hex(f"signal_{letter}.hex"))
        yield letter, i, q, (chr(65 + radio), step, dc_i, dc_q)


def random_signals(count, snr_db, seed, num_radios):
    from transmitter import transmit, receive
    from model_radios import ALL_RADIOS
    from model_classifier_fixed import quantize, estimate_step, remove_step, measure_dc, pick, radio_constants
    random.seed(seed)
    radios = ALL_RADIOS[:num_radios]
    constants = radio_constants(SAMPLE_RATE_HZ, radios=radios)
    for n in range(count):
        radio = radios[n % num_radios]          # take turns, so every radio gets tested
        symbols = [random.randrange(4) for _ in range(SAMPLES // 8)]
        i, q = receive(*transmit(symbols, 8, SAMPLE_RATE_HZ, radio), snr_db)
        i, q = quantize(i), quantize(q)
        step = estimate_step(i, q)
        dc_i, dc_q = measure_dc(*remove_step(i, q, step))
        yield radio["name"], i, q, (pick(step, dc_i, dc_q, constants), step, dc_i, dc_q)


def main():
    parser = argparse.ArgumentParser(description="Test the classifier on the board.")
    parser.add_argument("--port", help="serial port (found automatically if left out)")
    parser.add_argument("--random", type=int, default=0, metavar="N", help="send N new signals")
    parser.add_argument("--snr", type=float, default=20, help="signal quality in dB for --random")
    parser.add_argument("--radios", type=int, default=5, choices=range(1, 31), metavar="N",
                        help="how many radios the chip was built for (default 5)")
    parser.add_argument("--seed", type=int, default=1)
    args = parser.parse_args()

    found = sorted(glob.glob("/dev/cu.usbserial-*") or glob.glob("/dev/ttyUSB*"))
    if not args.port and not found:
        sys.exit("No board found. Is it plugged in?")
    port = open_port(args.port or found[-1])    # the board shows up twice; the second one is the UART

    signals = random_signals(args.random, args.snr, args.seed, args.radios) if args.random else saved_signals()
    total = right = matches = 0
    for sent, i, q, expected in signals:
        *answer, seconds = ask_chip(port, i, q)
        total += 1
        right += answer[0] == sent
        matches += tuple(answer) == expected
        note = "matches Python" if tuple(answer) == expected else f"PYTHON GOT {expected}"
        print(f"sent radio {sent}, chip answered {answer[0]}   "
              f"spin {answer[1]:>10}, shift {answer[2]:>5}, {answer[3]:>5}   {seconds:.2f} s   {note}")
    print(f"{right}/{total} radios named correctly, {matches}/{total} answers identical to Python")
    sys.exit(matches != total)


if __name__ == "__main__":
    main()
