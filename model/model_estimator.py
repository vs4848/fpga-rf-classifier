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

def measure_dc_offset(i_values, q_values):
    """Return dc_i and dc_q: the center of the 4 QPSK dots, each dot counted once."""
    cluster_i = [[], [], [], []]      # I values for dot 0, 1, 2, 3
    cluster_q = [[], [], [], []]      # Q values for dot 0, 1, 2, 3
    for n in range(len(i_values)):
        i = i_values[n]
        q = q_values[n]
        if i >= 0 and q >= 0:
            k = 0                     # 45 degrees
        elif q>0 and i<0:
            k = 1                     # 135 degrees
        elif q<0 and i<0:
            k = 2                     # 225 degrees
        else:
            k = 3                     # 315 degrees
        cluster_i[k].append(i)
        cluster_q[k].append(q)
    center_i = []
    center_q = []
    for k in range(4):
        center_i.append(sum(cluster_i[k])/len(cluster_i[k]))          # average of the I values in dot k
        center_q.append(sum(cluster_q[k]) / len(cluster_q[k]))
    dc_i = sum(center_i)/4                        # average of the 4 dot centers
    dc_q = sum(center_q) / 4
    return dc_i, dc_q

CFO_SCALE = 2000      # typical spread of cfo_hz across the radios
DC_SCALE = 0.03       # typical spread of dc_i and dc_q across the radios

def pick_radio(cfo, dc_i, dc_q):
    """Return the name of the radio whose flaws are closest to what was measured."""
    best_name = None
    best_distance = None
    for radio in RADIOS:
        d_cfo = abs(cfo - radio["cfo_hz"]) / CFO_SCALE   # CFO difference, scaled
        d_i = abs(dc_i - radio["dc_i"]) / DC_SCALE    # dc_i difference, scaled
        d_q = abs(dc_q - radio["dc_q"]) / DC_SCALE    # dc_q difference, scaled
        distance = d_cfo + d_i + d_q                                # total of the three
        if best_distance is None or distance<best_distance:              
            best_distance = distance
            best_name = radio["name"]
    return best_name

def classify(i_values, q_values, sample_rate_hz):
    """Measure the three flaws in a received signal and return the closest radio's name."""
    cfo = estimate_cfo_qpsk(i_values, q_values, 8, sample_rate_hz)
    fixed_i, fixed_q = remove_cfo(i_values, q_values, cfo, sample_rate_hz)
    dc_i, dc_q = measure_dc_offset(fixed_i, fixed_q)
    return pick_radio(cfo, dc_i, dc_q)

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

    # measure_dc_offset test: estimate CFO, undo it, then find the center. 30 dB SNR.
    for radio in RADIOS:
        i, q = receive(*transmit(symbols, 8, 1_000_000, radio), 30)
        cfo = estimate_cfo_qpsk(i, q, 8, 1_000_000)
        fixed_i, fixed_q = remove_cfo(i, q, cfo, 1_000_000)
        dc_i, dc_q = measure_dc_offset(fixed_i, fixed_q)
        print(radio["name"], "true:", radio["dc_i"], radio["dc_q"], " measured:", round(dc_i, 3), round(dc_q, 3))
    # pick_radio test: 20 tries per radio at 30 dB, new random data each try
    for radio in RADIOS:
        correct = 0
        for trial in range(20):
            symbols = [random.randrange(4) for _ in range(300)]
            i, q = receive(*transmit(symbols, 8, 1_000_000, radio), 30)
            if classify(i, q, 1_000_000) == radio["name"]:
                correct = correct + 1
        print(radio["name"], "correct:", correct, "out of 20")
