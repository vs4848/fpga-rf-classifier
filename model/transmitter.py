def phase_step_degrees(cfo_hz, sample_rate_hz):
    return (cfo_hz / sample_rate_hz) * 360
def phase_at_sample(n, cfo_hz, sample_rate_hz, start_degrees=0):
    """Return the total phase in degrees at sample n."""
    phase = start_degrees + n * phase_step_degrees(cfo_hz, sample_rate_hz)
    return phase


print(phase_at_sample(100, 3000, 1_000_000))      # radio B, starts at 0
print(phase_at_sample(100, 3000, 1_000_000, 90))  # radio B, starts at 90
