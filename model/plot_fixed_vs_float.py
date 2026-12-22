# Accuracy of the decimal classifier vs the whole-number (FPGA) classifier.
# Both get exactly the same received signals.
import random
import matplotlib.pyplot as plt
from transmitter import transmit, receive
from model_radios import RADIOS
from model_estimator import classify
from model_classifier_fixed import classify_fixed

SNRS_DB = [0, 5, 8, 10, 11, 12, 13, 14, 15, 20, 25, 30]
TRIALS = 40
SAMPLE_RATE_HZ = 1_000_000

random.seed(1)
float_accuracy = []
fixed_accuracy = []
for snr in SNRS_DB:
    float_correct = 0
    fixed_correct = 0
    for radio in RADIOS:
        for trial in range(TRIALS):
            symbols = [random.randrange(4) for _ in range(300)]
            i, q = receive(*transmit(symbols, 8, SAMPLE_RATE_HZ, radio), snr)
            float_correct += classify(i, q, SAMPLE_RATE_HZ) == radio["name"]
            fixed_correct += classify_fixed(i, q, SAMPLE_RATE_HZ) == radio["name"]
    total = TRIALS * len(RADIOS)
    float_accuracy.append(100 * float_correct / total)
    fixed_accuracy.append(100 * fixed_correct / total)
    print(snr, "dB:  float", float_accuracy[-1], "%   fixed", fixed_accuracy[-1], "%")

plt.figure(figsize=(8, 5))
plt.plot(SNRS_DB, float_accuracy, marker="o", linewidth=2, label="decimals (Python float)")
plt.plot(SNRS_DB, fixed_accuracy, marker="s", linewidth=2, label="whole numbers (16-bit, CORDIC)")
plt.axhline(20, color="gray", linestyle="--", linewidth=1)
plt.text(SNRS_DB[-1], 22, "random guess (1 in 5)", ha="right", color="gray")
plt.xlabel("SNR (dB)   (higher = less noise)")
plt.ylabel("correct (%)")
plt.title("Classifier accuracy: decimals vs whole numbers")
plt.ylim(0, 105)
plt.grid(alpha=0.3)
plt.legend(loc="center right")
plt.tight_layout()
plt.savefig("../results/fixed_vs_float.png", dpi=130)
