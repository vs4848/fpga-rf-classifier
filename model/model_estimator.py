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


if __name__ == "__main__":
    print(estimate_cfo(20, 92, 100, 1_000_000))  # radio C
    print(estimate_cfo(0, 90, 250, 1_000_000))   # radio A

    print(estimate_cfo(108, -144, 100, 1_000_000))   # radio B, wrapped
    print(estimate_cfo(-108, 144, 100, 1_000_000))   # spinning backward