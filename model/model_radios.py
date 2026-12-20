# Simulated radios, each with its own small hardware flaws (randomly chosen).
# B and E share a frequency offset on purpose, so CFO alone can't tell them apart.
RADIOS = [
    {"name": "A", "gain": 1.03, "skew": 1.5, "dc_i": 0.02, "dc_q": -0.01, "cfo_hz": 1000},
    {"name": "B", "gain": 0.982, "skew": -2.1, "dc_i": 0.015, "dc_q": -0.043, "cfo_hz": 1800},
    {"name": "C", "gain": 0.959, "skew": 0.5, "dc_i": 0.041, "dc_q": -0.029, "cfo_hz": -3900},
    {"name": "D", "gain": 0.993, "skew": -2.6, "dc_i": -0.041, "dc_q": -0.008, "cfo_hz": 2200},
    {"name": "E", "gain": 0.962, "skew": -1.7, "dc_i": 0.013, "dc_q": 0.045, "cfo_hz": 1800},
]
