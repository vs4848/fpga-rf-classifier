# Accuracy of the classifier at different noise levels (SNR).
# For each SNR, every radio sends TRIALS new random signals, and we count
# how often classify() names the right radio.
import random
import matplotlib.pyplot as plt
from transmitter import transmit, receive
from model_radios import RADIOS
from model_estimator import classify

SNRS_DB = [0, 5, 10, 15, 20, 25, 30]
TRIALS = 20
SAMPLE_RATE_HZ = 1_000_000

random.seed(1)
overall = []
per_radio = {radio["name"]: [] for radio in RADIOS}
for snr in SNRS_DB:
    total_correct = 0
    for radio in RADIOS:
        correct = 0
        for trial in range(TRIALS):
            symbols = [random.randrange(4) for _ in range(300)]
            i, q = receive(*transmit(symbols, 8, SAMPLE_RATE_HZ, radio), snr)
            if classify(i, q, SAMPLE_RATE_HZ) == radio["name"]:
                correct = correct + 1
        per_radio[radio["name"]].append(100 * correct / TRIALS)
        total_correct = total_correct + correct
    overall.append(100 * total_correct / (TRIALS * len(RADIOS)))
    print(snr, "dB:", overall[-1], "%  ", {name: per_radio[name][-1] for name in per_radio})

plt.figure(figsize=(8, 5))
for name, values in per_radio.items():
    plt.plot(SNRS_DB, values, marker=".", linewidth=1, alpha=0.6, label="radio " + name)
plt.plot(SNRS_DB, overall, marker="o", linewidth=3, color="black", label="all radios")
plt.axhline(20, color="gray", linestyle="--", linewidth=1)
plt.text(SNRS_DB[-1], 22, "random guess (1 in 5)", ha="right", color="gray")
plt.xlabel("SNR (dB)   (higher = less noise)")
plt.ylabel("correct (%)")
plt.title("Radio fingerprint classifier: accuracy vs noise")
plt.ylim(0, 105)
plt.grid(alpha=0.3)
plt.legend(loc="center right")
plt.tight_layout()
plt.savefig("../results/accuracy_vs_snr.png", dpi=130)
