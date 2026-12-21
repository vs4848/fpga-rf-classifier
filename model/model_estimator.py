import math
import random
from transmitter import transmit, receive, rotate, phase_at_sample
from model_radios import RADIOS

def wrap_degrees(change):
    """Bring a phase change back into the range -180 to 180."""
    if change < -180:
        change = change + 360
    elif change > 180:
        change = change - 360
    return change

def estimate_cfo(phase_start, phase_end, num_steps, sample_rate_hz):
    """Return the frequency offset in Hz, from two phases in degrees."""
    degrees_per_sample = wrap_degrees(phase_end-phase_start)/num_steps
    return degrees_per_sample * sample_rate_hz/360

def phase_without_data(i, q):
    """Return 4 times the phase, 0 to 360 degrees, so QPSK data cancels."""
    phase = math.degrees(math.atan2(q, i))        # angle of this sample in degrees, from i and q
    return (4*phase)%360         # 4 times that, with full turns removed

def estimate_cfo_qpsk(i_values, q_values, gap, sample_rate_hz):
    """Return the CFO in Hz of a QPSK signal, averaged over many pairs."""
    total = 0
    count = len(i_values) - gap
    for n in range(count):
        start = phase_without_data(i_values[n], q_values[n])
        end = phase_without_data(i_values[n+gap], q_values[n+gap])                  # same thing, gap samples later
        total = total + estimate_cfo(start, end, gap, sample_rate_hz)
    average = total / count
    return average/4                     # undo the times 4

def remove_cfo(i_values, q_values, cfo_hz, sample_rate_hz):
    """Return the I and Q lists with the CFO spin undone."""
    fixed_i = []
    fixed_q = []
    for n in range(len(i_values)):
        spin = phase_at_sample(n, cfo_hz, sample_rate_hz, start_degrees=0)          # how far the CFO has turned sample n, in degrees
        i, q = rotate(i_values[n], q_values[n], -spin)          # turn sample n back by that much
        fixed_i.append(i)
        fixed_q.append(q)
    return fixed_i, fixed_q

if __name__ == "__main__":
    print(estimate_cfo(20, 92, 100, 1_000_000))  # radio C
    print(estimate_cfo(0, 90, 250, 1_000_000))   # radio A

    print(estimate_cfo(108, -144, 100, 1_000_000))   # radio B, wrapped
    print(estimate_cfo(-108, 144, 100, 1_000_000))   # spinning backward

    print(phase_without_data(0.7, 0.7))     # 45 degrees
    print(phase_without_data(-0.7, 0.7))    # 135 degrees
    print(phase_without_data(-0.7, -0.7))   # 225 degrees

    symbols = [random.randrange(4) for _ in range(300)]
    for radio in RADIOS:
        i, q = receive(*transmit(symbols, 8, 1_000_000, radio), 30)
        print(radio["name"], radio["cfo_hz"], estimate_cfo_qpsk(i, q, 8, 1_000_000))

    # remove_cfo test: radio C, the same symbol four times, no noise
    i, q = transmit([0, 0, 0, 0], 8, 1_000_000, RADIOS[2])
    fixed_i, fixed_q = remove_cfo(i, q, -3900, 1_000_000)
    print("before:", round(i[0], 3), round(q[0], 3), "|", round(i[31], 3), round(q[31], 3))
    print("after: ", round(fixed_i[0], 3), round(fixed_q[0], 3), "|", round(fixed_i[31], 3), round(fixed_q[31], 3))