import math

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

#plot
if __name__ == "__main__":
    i_a, q_a = generate_signal(1000, 1000, 1_000_000)  # radio A
    print(len(i_a), i_a[0], i_a[500])

    data = [0, 2, 1, 3]
    print(data_phase(0, data, 4))
    print(data_phase(5, data, 4))
    print(data_phase(11, data, 4))

    i_d, q_d = generate_qpsk(data, 4, 0, 1_000_000)  # no offset
    print(len(i_d), i_d[0], q_d[0], i_d[5], q_d[5])