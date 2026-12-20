import math

def phase_step_degrees(cfo_hz, sample_rate_hz):
    return (cfo_hz / sample_rate_hz) * 360
def phase_at_sample(n, cfo_hz, sample_rate_hz, start_degrees=0):
    """Return the total phase in degrees at sample n."""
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


i_a, q_a = generate_signal(1000, 1000, 1_000_000)  # radio A
print(len(i_a), i_a[0], i_a[500])
