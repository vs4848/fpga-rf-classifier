def estimate_cfo(phase_start, phase_end, num_steps, sample_rate_hz):
    """Return the frequency offset in Hz, from two phases in degrees."""
    degrees_per_sample = (phase_end - phase_start)/num_steps
    return degrees_per_sample * 1000000/360


if __name__ == "__main__":
    print(estimate_cfo(20, 92, 100, 1_000_000))  # radio C
    print(estimate_cfo(0, 90, 250, 1_000_000))   # radio A