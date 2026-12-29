from pathlib import Path
import matplotlib.pyplot as plt
import matplotlib.image as mpimg

ROOT = Path(__file__).resolve().parents[1]

FIGURES = ROOT / "outputs" / "figures"
OUTPUT = ROOT / "outputs" / "executive_dashboard.png"

charts = [
    ("Monthly Revenue", "01_monthly_revenue.png"),
    ("Order Volume", "02_order_volume.png"),
    ("Average Order Value", "03_average_order_value.png"),
    ("Customer Retention", "04_cohort_retention.png"),
    ("Customer Value Distribution", "05_customer_value_distribution.png"),
    ("Revenue Anomalies", "06_revenue_anomaly.png"),
]

fig, axes = plt.subplots(3, 2, figsize=(18, 20))

fig.suptitle(
    "Revenue, Retention & Customer Intelligence",
    fontsize=24,
    fontweight="bold"
)

for ax, (title, filename) in zip(axes.flat, charts):
    path = FIGURES / filename

    if not path.exists():
        raise FileNotFoundError(f"Missing chart: {path}")

    ax.imshow(mpimg.imread(path))
    ax.axis("off")

plt.tight_layout(rect=[0, 0, 1, 0.96])

plt.savefig(OUTPUT, dpi=200, bbox_inches="tight")
plt.close()

print(f"Dashboard created: {OUTPUT}")