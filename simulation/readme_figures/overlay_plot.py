"""Plots cell5.csv / cell1.csv from overlay_data.m into assets/overlay.png.

Usage (from this folder):  python overlay_plot.py
(Recovered from the removed rapor/betikler/grafik.py, second figure only.)
"""
import os
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "assets", "overlay.png")
B, OR, AQ = "#2a78d6", "#eb6834", "#1baf7a"
INK, MUT = "#0b0b0b", "#52514e"
plt.rcParams.update({"font.family": "Segoe UI", "font.size": 9, "axes.edgecolor": "#c9c8c2",
    "axes.labelcolor": INK, "xtick.color": MUT, "ytick.color": MUT, "axes.spines.top": False,
    "axes.spines.right": False, "axes.grid": True, "grid.color": "#ecebe7", "grid.linewidth": .6,
    "figure.facecolor": "white", "axes.facecolor": "#fcfcfb", "legend.frameon": False})

fig, axs = plt.subplots(2, 2, figsize=(9, 4.6), gridspec_kw={"height_ratios": [2.2, 1]}, sharex="col")
for j, (k, title, ac) in enumerate([(5, "Cell 5: 90°, r_gs 0.95, initial 5° → sustained limit cycle", 90),
                                    (1, "Cell 1: 90°, r_gs 1.20, initial 1° → irregular oscillation", 90)]):
    M = np.loadtxt(os.path.join(HERE, f"cell{k}.csv"), delimiter=",")
    s = M[:, 0] <= 2.0
    t = M[s, 0]
    a = axs[0, j]
    a.plot(t, M[s, 1] - ac, "-", lw=2.4, color=B, label="arm_sim.m (script)")
    a.plot(t, M[s, 2] - ac, "--", lw=1.3, color=OR, label="arm_model.slx (Simulink)")
    a.plot(t, M[s, 3] - ac, ":", lw=1.5, color=AQ, label="sm_arm_model.slx (Simscape)")
    a.set_title(title, loc="left", fontsize=9, color=INK)
    a.set_ylabel("θ − θ₀ [°]" if j == 0 else "")
    b = axs[1, j]
    e1 = np.abs(M[:, 2] - M[:, 1])
    e2 = np.abs(M[:, 3] - M[:, 1])
    b.semilogy(M[s, 0], np.maximum(e2[s], 1e-9), "-", lw=1.2, color=AQ)
    b.set_ylim(1e-7, 3)
    b.set_xlabel("t [s]")
    tsec = M[-1, 0]
    slx = "exactly zero" if e1.max() == 0 else f"max {e1.max():.2g}°"
    b.text(.02, .9, f"Simulink − script: {slx} (over {tsec:.0f} s)\nSimscape − script, max: {e2.max():.2g}° ({tsec:.0f} s)",
           transform=b.transAxes, va="top", fontsize=7.5, color=MUT, bbox=dict(fc="white", ec="none", alpha=.85, pad=2))
    if j == 0:
        b.set_ylabel("|difference| [°]")
h, l = axs[0, 0].get_legend_handles_labels()
fig.legend(h, l, loc="upper center", ncol=3, bbox_to_anchor=(.5, 1.01), fontsize=8.5)
fig.tight_layout(rect=(0, 0, 1, .93))
fig.savefig(OUT, dpi=200)
plt.close(fig)
print("wrote", os.path.normpath(OUT))
