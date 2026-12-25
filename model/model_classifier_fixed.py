"""The classifier in whole numbers only, the way the FPGA will compute it."""
from model_fixedpoint import to_fixed
from model_CORDIC import cordic_angle, cordic_rotate
from model_radios import RADIOS

INPUT_GAIN = 0.5      # shrink samples before storing them, so noise does not clip at 1.0
GAP = 8               # samples between the two phases in a CFO measurement
PAIRS_BITS = 11       # use 2^11 = 2048 pairs
DOT_BITS = 8          # average the first 2^8 = 256 samples in each QPSK dot


def wrap16(angle):
    """Keep an angle in 16 bits. A 16-bit register does this for free."""
    return (angle + 32768) % 65536 - 32768


def quantize(values, gain=INPUT_GAIN):
    """Turn received decimals into Q1.15 integers."""
    return [to_fixed(v * gain) for v in values]


def estimate_step(i_values, q_values):
    """Return the CFO as a phase step per sample, where 2^32 is one full turn."""
    phase4 = [wrap16(cordic_angle(i, q) << 2) for i, q in zip(i_values, q_values)]
    total = 0
    for n in range(1 << PAIRS_BITS):
        total = total + wrap16(phase4[n + GAP] - phase4[n])
    # total / 2048 pairs / 8 samples / 4 (from the times 4) = total / 2^16 angle units,
    # and one angle unit is 2^16 of these steps, so the two cancel. No divide needed.
    return total


def remove_step(i_values, q_values, step):
    """Turn every sample back by the CFO spin."""
    fixed_i, fixed_q = [], []
    phase = 0
    for i, q in zip(i_values, q_values):
        i, q = cordic_rotate(i, q, wrap16(-(phase >> 16)))
        fixed_i.append(i)
        fixed_q.append(q)
        phase = phase + step
    return fixed_i, fixed_q


def measure_dc(i_values, q_values):
    """Return the center of the 4 QPSK dots, as Q1.15 integers."""
    sum_i, sum_q, count = [0] * 4, [0] * 4, [0] * 4
    for i, q in zip(i_values, q_values):
        k = 2 * (i < 0) + (q < 0)
        if count[k] < 1 << DOT_BITS:
            sum_i[k] += i
            sum_q[k] += q
            count[k] += 1
    return sum(sum_i) >> (DOT_BITS + 2), sum(sum_q) >> (DOT_BITS + 2)


def radio_constants(sample_rate_hz, gain=INPUT_GAIN, radios=RADIOS):
    """Each radio's flaws in chip units. On the FPGA these are stored constants."""
    return [(r["name"], round(r["cfo_hz"] * 2**32 / sample_rate_hz),
             to_fixed(r["dc_i"] * gain), to_fixed(r["dc_q"] * gain)) for r in radios]


def pick(step, dc_i, dc_q, constants):
    """Nearest radio. The shift by 14 scales CFO to match DC (2000 Hz is 524, 0.03 is 492)."""
    def distance(c):
        return (abs(step - c[1]) >> 14) + abs(dc_i - c[2]) + abs(dc_q - c[3])
    return min(constants, key=distance)[0]


def classify_fixed(i_values, q_values, sample_rate_hz, gain=INPUT_GAIN):
    """Take received decimals, do everything else in integers, return the radio's name."""
    i_values, q_values = quantize(i_values, gain), quantize(q_values, gain)
    step = estimate_step(i_values, q_values)
    dc_i, dc_q = measure_dc(*remove_step(i_values, q_values, step))
    return pick(step, dc_i, dc_q, radio_constants(sample_rate_hz, gain))
