import matplotlib.pyplot as plt
from transmitter import generate_signal

SAMPLE_RATE = 1_000_000

i_a, q_a = generate_signal(1000, 1000, sample_rate_hz=1000000, start_degrees=0)   # radio A: 1000 samples, 1000 Hz offset
i_b, q_b = generate_signal(1000, 3000, sample_rate_hz=1000000, start_degrees=0)    # radio B: 1000 samples, 3000 Hz offset

plt.plot(i_a, label="Radio A, 1000 Hz offset")
plt.plot(i_b, label="Radio B, 3000 Hz offset")
plt.xlabel("Sample number")
plt.ylabel("I value")
plt.legend()
plt.show()