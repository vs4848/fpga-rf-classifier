"""Write test vectors: inputs plus the exact outputs the Verilog has to match.

Every number is a 16-bit hex word (32-bit for the CFO step), negatives in
two's complement. One test per line, words separated by spaces.
"""
import math
import os
import random
from transmitter import transmit, receive
from model_radios import RADIOS, ALL_RADIOS
from model_CORDIC import cordic_angle, cordic_rotate
from model_classifier_fixed import (quantize, estimate_step, remove_step,
                                    measure_dc, classify_fixed,
                                    radio_constants, pick)

OUT_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "test_vectors")
SAMPLE_RATE_HZ = 1_000_000


def to_hex(value, bits=16):
    """Two's complement hex. Stops if the value does not fit."""
    if not -(1 << (bits - 1)) <= value < 1 << (bits - 1):
        raise ValueError(f"{value} does not fit in {bits} signed bits")
    return format(value & ((1 << bits) - 1), f"0{bits // 4}x")


def write(name, header, rows):
    with open(os.path.join(OUT_DIR, name), "w") as f:
        f.write(f"// {header}\n")
        for row in rows:
            f.write(" ".join(row) + "\n")
    print(name, len(rows), "lines")


def random_arrow():
    """Any direction, length up to 32000 so the rotated arrow still fits in 16 bits."""
    length = random.uniform(500, 32000)
    direction = random.uniform(-math.pi, math.pi)
    return round(length * math.cos(direction)), round(length * math.sin(direction))


if __name__ == "__main__":
    os.makedirs(OUT_DIR, exist_ok=True)
    random.seed(1)

    # Edge cases first: zero, straight along each axis, and the 16-bit limits.
    edges = [(0, 0), (16384, 0), (0, 16384), (-16384, 0), (0, -16384), (1, 1), (-1, -1),
             (32767, 32767), (-32768, 32767), (-32768, -32768), (32767, -32768)]
    arrows = edges + [random_arrow() for _ in range(500)]
    write("cordic_angle.hex", "i q angle",
          [[to_hex(v) for v in (i, q, cordic_angle(i, q))] for i, q in arrows])

    angles = [0, 1, -1, 8192, 16384, 16385, -16384, -16385, 32767, -32768]
    turns = [(16384, 0, a) for a in angles]
    turns += [(*random_arrow(), random.randint(-32768, 32767)) for _ in range(500)]
    write("cordic_rotate.hex", "i q angle out_i out_q",
          [[to_hex(v) for v in (i, q, a, *cordic_rotate(i, q, a))] for i, q, a in turns])

    # One full 20 dB signal per radio, and what each stage should produce from it.
    expected = []
    for radio in RADIOS:
        symbols = [random.randrange(4) for _ in range(300)]
        i, q = receive(*transmit(symbols, 8, SAMPLE_RATE_HZ, radio), 20)
        i_fixed, q_fixed = quantize(i), quantize(q)
        step = estimate_step(i_fixed, q_fixed)
        i_still, q_still = remove_step(i_fixed, q_fixed, step)
        dc_i, dc_q = measure_dc(i_still, q_still)
        picked = classify_fixed(i, q, SAMPLE_RATE_HZ)
        assert picked == radio["name"], f"radio {radio['name']} classified as {picked}"
        name = radio["name"]
        write(f"signal_{name}.hex", "i q",
              [[to_hex(a), to_hex(b)] for a, b in zip(i_fixed, q_fixed)])
        write(f"still_{name}.hex", "i q after undoing the spin",
              [[to_hex(a), to_hex(b)] for a, b in zip(i_still, q_still)])
        expected.append([to_hex(step, 32), to_hex(dc_i), to_hex(dc_q),
                         to_hex(ord(name) - ord("A"))])
    write("signal_expected.hex", "step(32 bit) dc_i dc_q radio(0=A), one line per radio A to E", expected)

    # Mystery radios for the last stage: some near a known radio, some anywhere at all.
    # One file for each number of known radios.
    names = [radio["name"] for radio in ALL_RADIOS]
    for count, filename in (5, "pick_radio.hex"), (15, "pick_radio_15.hex"), (30, "pick_radio_30.hex"):
        constants = radio_constants(SAMPLE_RATE_HZ, radios=ALL_RADIOS[:count])
        mysteries = [c[1:] for c in constants]
        for _ in range(500):
            _, step, dc_i, dc_q = random.choice(constants)
            mysteries.append((step + random.randint(-9_000_000, 9_000_000),
                              dc_i + random.randint(-900, 900), dc_q + random.randint(-900, 900)))
        limits = [-(1 << 31), (1 << 31) - 1], [-32768, 32767], [-32768, 32767]
        mysteries += [(a, b, c) for a in limits[0] for b in limits[1] for c in limits[2]]
        write(filename, "step(32 bit) dc_i dc_q radio(0=A)",
              [[to_hex(s, 32), to_hex(i), to_hex(q), to_hex(names.index(pick(s, i, q, constants)))]
               for s, i, q in mysteries])
