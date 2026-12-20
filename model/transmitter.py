import math
import random


PERFECT = {"gain": 1.0, "skew": 0, "dc_i": 0, "dc_q": 0, "cfo_hz": 0}

PERFECT["gain"]  #ideal vals

def phase_step_degrees(cfo_hz, sample_rate_hz):
    return (cfo_hz / sample_rate_hz) * 360
def phase_at_sample(n, cfo_hz, sample_rate_hz, start_degrees=0):
    #Return the total phase in degrees at sample n.
    phase = start_degrees + n * phase_step_degrees(cfo_hz, sample_rate_hz)
    return phase
def iq_at_sample(n, cfo_hz, sample_rate_hz, start_degrees=0):
    """Return (I, Q) at sample n for a unit-length signal."""
    phase = phase_at_sample(n, cfo_hz, sample_rate_hz, start_degrees)
    angle = math.radians(phase)
    return math.cos(angle), math.sin(angle)

def generate_signal(num_samples, cfo_hz, sample_rate_hz, start_degrees=0):
    """Return two lists, all the I values and all the Q values."""
    i_values = []
    q_values = []
    for n in range(num_samples):
        i, q = iq_at_sample(n, cfo_hz, sample_rate_hz, start_degrees)
        i_values.append(i)
        q_values.append(q)
    return i_values, q_values

def data_phase(n, symbols, samples_per_symbol):
    """Return the QPSK direction in degrees at sample n."""
    position = n//samples_per_symbol                # which spot in the list sample n falls in
    symbol = symbols[position]
    return 45 + 90*(symbol)                    # turn symbol 0-3 into 45, 135, 225 or 315

def generate_qpsk(symbols, samples_per_symbol, cfo_hz, sample_rate_hz):
    """Return I and Q lists for a QPSK signal with a frequency offset."""
    num_samples = len(symbols)*samples_per_symbol
    i_values = []
    q_values = []
    for n in range(num_samples):
        direction = data_phase(n, symbols, samples_per_symbol)
        i, q = iq_at_sample(n, cfo_hz, sample_rate_hz, direction)
        i_values.append(i)
        q_values.append(q)
    return i_values, q_values

def add_dc_offset(i, q, dc_i, dc_q):
    """Shift one IQ sample by a constant amount."""
    return i + dc_i, q+dc_q

def add_iq_imbalance(i, q, gain, skew_degrees):
    """Apply a gain error on I, and leak some of I into Q."""
    skew = math.radians(skew_degrees)          # skew_degrees converted to radians
    new_i = i*gain         # I, made stronger by gain
    new_q = q * math.cos(skew) + i * math.sin(skew)
    return new_i, new_q

def rotate(i, q, degrees):
    """Turn one IQ sample counterclockwise by an angle in degrees."""
    angle = math.radians(degrees)
    new_i = i * math.cos(angle) - q*math.sin(angle)
    new_q = i*math.sin(angle) + q*math.cos(angle)
    return new_i, new_q

def transmit(symbols, samples_per_symbol, sample_rate_hz, radio):
    """Return I and Q lists for one radio, flaws included."""
    i_values = []
    q_values = []
    for n in range(len(symbols) * samples_per_symbol):
        direction = data_phase(n, symbols, samples_per_symbol)
        i, q = rotate(1, 0, direction)     # perfect QPSK point
        i, q = add_iq_imbalance(i, q, radio["gain"], radio["skew"])                         # IQ imbalance
        i, q = add_dc_offset(i, q, radio["dc_i"], radio["dc_q"])                         # DC offset
        spin = phase_at_sample(n, radio["cfo_hz"], sample_rate_hz)
        i, q = rotate(i, q, spin)                         # turn the point by spin
        i_values.append(i)
        q_values.append(q)
    return i_values, q_values

def add_noise(i, q, sigma):
    """Add random noise to one IQ sample."""
    noisy_i = random.gauss(i, sigma)
    noisy_q = random.gauss(q, sigma)
    return noisy_i, noisy_q

def sigma_from_snr(snr_db):
    """Return the noise sigma for a given SNR in dB (signal power 1)."""
    noise_power = 1/math.pow(10, snr_db/10)
    return math.sqrt(noise_power/2)

def receive(i_values, q_values, snr_db):
    """Return noisy copies of the I and Q lists."""
    sigma = sigma_from_snr(snr_db)                        # from snr_db
    noisy_i = []
    noisy_q = []
    for n in range(len(i_values)):               # once per sample
        i, q = add_noise(i_values[n], q_values[n], sigma)
        noisy_i.append(i)
        noisy_q.append(q)
    return noisy_i, noisy_q

if __name__ == "__main__":
    i_a, q_a = generate_signal(1000, 1000, 1_000_000)  # radio A
    print(len(i_a), i_a[0], i_a[500])

    data = [0, 2, 1, 3]
    print(data_phase(0, data, 4))
    print(data_phase(5, data, 4))
    print(data_phase(11, data, 4))

    i_d, q_d = generate_qpsk(data, 4, 0, 1_000_000)  # no offset
    print(len(i_d), i_d[0], q_d[0], i_d[5], q_d[5])

    print(add_dc_offset(0.7, 0.7, 0.1, -0.05))

    print(rotate(1, 0, 90))
    print(rotate(0, 1, 90))

    i_p, q_p = transmit(data, 4, 1_000_000, PERFECT)
    print(len(i_p), i_p[0], q_p[0], i_p[5], q_p[5])

    print(add_noise(0.7, 0.7, 0))      # no noise
    print(add_noise(0.7, 0.7, 0.05))   # a little noise
    print(add_noise(0.7, 0.7, 0.05))   # same inputs again

    print(sigma_from_snr(20))   # about 0.0707
    print(sigma_from_snr(0))    # about 0.707

    i_r, q_r = receive(i_p, q_p, 20)
    print(len(i_r), i_r[0], q_r[0])