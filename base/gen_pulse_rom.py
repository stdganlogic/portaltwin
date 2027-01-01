import math
import matplotlib.pyplot as plt
DEPTH = 256
PEDESTAL = 800
AMPLITUDE = 2800
N_START = 10
N_PEAK = 60
SIGMA_RISE = 12
SIGMA_FALL = 12
N_HANDOFF = 80
TAU_FALL_TAIL = 20
TAU_UNDER = 100
K_FACTOR = 0.60

values = []

g_raw_start = math.exp(-((N_START - N_PEAK)**2) / (2 * (SIGMA_RISE**2)))

handoff_ratio = math.exp(-((N_HANDOFF - N_PEAK)**2) / (2 * (SIGMA_FALL**2)))

for i in range(DEPTH):
    if 0 <= i < N_START:
        val = PEDESTAL

    elif N_START <= i <= N_PEAK:
        g_raw = math.exp(-((i - N_PEAK)**2) / (2 * (SIGMA_RISE**2)))
        g_norm = (g_raw - g_raw_start) / (1.0 - g_raw_start)
        val = PEDESTAL + (AMPLITUDE * g_norm)

    elif N_PEAK < i <= N_HANDOFF:
        g_raw = math.exp(-((i - N_PEAK)**2) / (2 * (SIGMA_FALL**2)))
        val = PEDESTAL + (AMPLITUDE * g_raw)

    else:
        t = i - N_HANDOFF
        fast_term = math.exp(-t / TAU_FALL_TAIL)
        slow_term = K_FACTOR * math.exp(-t / TAU_UNDER)
        decay_term = (fast_term - slow_term) / (1.0 - K_FACTOR)
        val = PEDESTAL + (AMPLITUDE * handoff_ratio * decay_term)

    val = max(0, min(4095, int(round(val))))
    values.append(val)

plt.figure(figsize=(12, 5))
plt.plot(values, color='blue', linewidth=2, label='Continuous Dual-Gaussian Pulse')
plt.axhline(y=PEDESTAL, color='red', linestyle='--', label='Baseline (800)')
plt.axvline(x=N_START, color='purple', linestyle=':', label=f'Start (n={N_START})')
plt.axvline(x=N_PEAK, color='green', linestyle=':', label=f'Peak (n={N_PEAK})')
plt.axvline(x=N_HANDOFF, color='orange', linestyle=':', label=f'Tail Handoff (n={N_HANDOFF})')
plt.title('Discontinuity-Free Digital Twin: 300ns Rise, 1µs Fall, Deep Undershoot')
plt.xlabel('Sample Index n (10 ns / step)')
plt.ylabel('Digital Code (12-bit)')
plt.legend()
plt.grid(True)
plt.show()

print("\n--- COPY AND PASTE INTO VHDL ROM INITIALIZATION ---")
vhdl_hex = [f'x"{v:03X}"' for v in values]
for j in range(0, len(vhdl_hex), 8):
    print("        " + ", ".join(vhdl_hex[j:j+8]) + ",")

F_BITS = 12
alpha = 1.0 - math.exp(-1.0 / TAU_UNDER)
best = None
for k1 in range(1, F_BITS + 1):
    cands = [(k1, 0, 0)] + [(k1, k2, s) for k2 in range(k1 + 1, F_BITS + 1)
                            for s in (1, -1)]
    for c in cands:
        a = 2.0 ** -c[0] + c[2] * 2.0 ** -c[1] if c[2] else 2.0 ** -c[0]
        err = abs(a - alpha) / alpha
        if best is None or err < best[0]:
            best = (err, c, a)
err, (K1, K2, S2), a = best
print("\n--- GENERICS FOR iir_pulse_gen ---")
print(f"-- TAU_UNDER = {TAU_UNDER} samples, alpha = {alpha:.6f}, "
      f"approximation {a:.6f} (error {100 * err:.2f} %)")
print(f"generic map (BASELINE => {PEDESTAL}, F => {F_BITS}, "
      f"K1 => {K1}, K2 => {K2}, S2 => {S2})")
