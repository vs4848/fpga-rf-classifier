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


print(iq_at_sample(0, 1000, 1_000_000))    # radio A, sample 0
print(iq_at_sample(250, 1000, 1_000_000))  # radio A, sample 250    

