# Accuracy of the whole-number (FPGA) classifier with 5, 15 and 30 known radios.
# Signals at different noise levels run in parallel. Takes about a minute.
import random
from multiprocessing import Pool
import matplotlib.pyplot as plt
from transmitter import transmit, receive
from model_radios import ALL_RADIOS
from model_classifier_fixed import quantize, estimate_step, remove_step, measure_dc, pick, radio_constants

COUNTS = [5, 15, 30]
SNRS_DB = [10, 11, 12, 13, 14, 15, 17, 20, 25]
SIGNALS = 300            # per point, shared equally between the radios
SAMPLE_RATE_HZ = 1_000_000


def accuracy(job):
    count, snr = job
    random.seed(1000 * count + snr)
    radios = ALL_RADIOS[:count]
    constants = radio_constants(SAMPLE_RATE_HZ, radios=radios)
    correct = 0
    for n in range(SIGNALS):
        radio = radios[n % count]
        symbols = [random.randrange(4) for _ in range(300)]
        i, q = receive(*transmit(symbols, 8, SAMPLE_RATE_HZ, radio), snr)
        i, q = quantize(i), quantize(q)
        step = estimate_step(i, q)
        dc_i, dc_q = measure_dc(*remove_step(i, q, step))
        correct += pick(step, dc_i, dc_q, constants) == radio["name"]
    return 100 * correct / SIGNALS


if __name__ == "__main__":
    jobs = [(count, snr) for count in COUNTS for snr in SNRS_DB]
    with Pool(6) as pool:
        results = dict(zip(jobs, pool.map(accuracy, jobs, chunksize=1)))

    plt.figure(figsize=(8, 5))
    for count, marker in zip(COUNTS, "os^"):
        line = [results[count, snr] for snr in SNRS_DB]
        print(count, "radios:", "  ".join(f"{snr} dB {a:.1f}%" for snr, a in zip(SNRS_DB, line)))
        plt.plot(SNRS_DB, line, marker=marker, linewidth=2, label=f"{count} radios")
    plt.xlabel("SNR (dB)   (higher = less noise)")
    plt.ylabel("correct (%)")
    plt.title("Classifier accuracy with more radios to choose from")
    plt.ylim(0, 105)
    plt.grid(alpha=0.3)
    plt.legend(loc="lower right")
    plt.tight_layout()
    plt.savefig("../results/accuracy_vs_radios.png", dpi=130)
