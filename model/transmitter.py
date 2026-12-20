def phase_step_degrees(cfo_hz, sample_rate_hz):
    return (cfo_hz / sample_rate_hz) * 360


print(phase_step_degrees(1000, 1_000_000))  # radio A
print(phase_step_degrees(3000, 1_000_000))  # radio B