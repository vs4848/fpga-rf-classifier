# Simulated radios, each with its own small hardware flaws (randomly chosen).
# B and E share a frequency offset on purpose, so CFO alone can't tell them apart.
ALL_RADIOS = [
    {"name": "A", "gain": 1.03, "skew": 1.5, "dc_i": 0.02, "dc_q": -0.01, "cfo_hz": 1000},
    {"name": "B", "gain": 0.982, "skew": -2.1, "dc_i": 0.015, "dc_q": -0.043, "cfo_hz": 1800},
    {"name": "C", "gain": 0.959, "skew": 0.5, "dc_i": 0.041, "dc_q": -0.029, "cfo_hz": -3900},
    {"name": "D", "gain": 0.993, "skew": -2.6, "dc_i": -0.041, "dc_q": -0.008, "cfo_hz": 2200},
    {"name": "E", "gain": 0.962, "skew": -1.7, "dc_i": 0.013, "dc_q": 0.045, "cfo_hz": 1800},
    # 25 more for the tests with 15 and 30 radios: the first 25 random draws, none picked by hand.
    {"name": "F", "gain": 1.047, "skew": -2.9, "dc_i": 0.021, "dc_q": -0.031, "cfo_hz": 3890},
    {"name": "G", "gain": 0.952, "skew": 2.3, "dc_i": 0.016, "dc_q": 0.032, "cfo_hz": 4000},
    {"name": "H", "gain": 0.974, "skew": -1.0, "dc_i": 0.019, "dc_q": -0.02, "cfo_hz": -1890},
    {"name": "I", "gain": 0.973, "skew": 2.1, "dc_i": 0.034, "dc_q": 0.027, "cfo_hz": -2210},
    {"name": "J", "gain": 1.042, "skew": 0.1, "dc_i": -0.024, "dc_q": -0.004, "cfo_hz": -640},
    {"name": "K", "gain": 0.958, "skew": 0.4, "dc_i": -0.013, "dc_q": 0.006, "cfo_hz": 3440},
    {"name": "L", "gain": 1.015, "skew": -0.6, "dc_i": 0.033, "dc_q": 0.045, "cfo_hz": -80},
    {"name": "M", "gain": 1.045, "skew": -2.9, "dc_i": -0.032, "dc_q": -0.03, "cfo_hz": 3500},
    {"name": "N", "gain": 1.019, "skew": 1.3, "dc_i": -0.019, "dc_q": 0.0, "cfo_hz": 3100},
    {"name": "O", "gain": 0.96, "skew": -2.3, "dc_i": -0.041, "dc_q": -0.003, "cfo_hz": 2720},
    {"name": "P", "gain": 1.005, "skew": -0.6, "dc_i": 0.0, "dc_q": -0.029, "cfo_hz": 3590},
    {"name": "Q", "gain": 0.985, "skew": -1.6, "dc_i": -0.017, "dc_q": 0.029, "cfo_hz": -1450},
    {"name": "R", "gain": 1.04, "skew": -1.0, "dc_i": -0.005, "dc_q": -0.038, "cfo_hz": 3260},
    {"name": "S", "gain": 1.03, "skew": -0.2, "dc_i": -0.035, "dc_q": -0.001, "cfo_hz": -990},
    {"name": "T", "gain": 1.034, "skew": 2.6, "dc_i": 0.022, "dc_q": -0.019, "cfo_hz": -3670},
    {"name": "U", "gain": 1.039, "skew": 2.7, "dc_i": -0.031, "dc_q": 0.0, "cfo_hz": -150},
    {"name": "V", "gain": 1.048, "skew": -2.7, "dc_i": -0.039, "dc_q": 0.031, "cfo_hz": 560},
    {"name": "W", "gain": 0.996, "skew": 1.7, "dc_i": 0.008, "dc_q": 0.017, "cfo_hz": -1950},
    {"name": "X", "gain": 0.958, "skew": -2.9, "dc_i": -0.015, "dc_q": 0.013, "cfo_hz": -960},
    {"name": "Y", "gain": 0.985, "skew": 0.7, "dc_i": 0.018, "dc_q": 0.009, "cfo_hz": -1510},
    {"name": "Z", "gain": 1.032, "skew": 1.8, "dc_i": 0.035, "dc_q": 0.035, "cfo_hz": -3880},
    {"name": "a", "gain": 1.017, "skew": -0.9, "dc_i": -0.01, "dc_q": 0.002, "cfo_hz": -2850},
    {"name": "b", "gain": 0.975, "skew": 2.9, "dc_i": -0.015, "dc_q": 0.037, "cfo_hz": 1480},
    {"name": "c", "gain": 0.981, "skew": -1.1, "dc_i": 0.009, "dc_q": 0.018, "cfo_hz": -1280},
    {"name": "d", "gain": 0.956, "skew": -2.0, "dc_i": 0.032, "dc_q": 0.021, "cfo_hz": -3130},
]

RADIOS = ALL_RADIOS[:5]      # the set used unless a test asks for more
