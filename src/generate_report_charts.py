"""Generate executive BI charts from data/processed/ into reports/figures/."""

import warnings
warnings.filterwarnings("ignore")

from pathlib import Path
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import matplotlib.ticker as mtick
import pandas as pd


PROJECT_ROOT = Path(r"F:\data science\ecommerce-intelligence-hub")
PROCESSED_DIR = PROJECT_ROOT / "data" / "processed"
FIGURES_DIR = PROJECT_ROOT / "reports" / "figures"

PRIMARY_BLUE = "#1f4e78"
ACCENT_ORANGE = "#d95f02"
MUTED_GRAY = "#6c757d"
TEAL = "#1b9e77"


def _style_axis(ax, title: str, xlabel: str = "", ylabel: str = "") -> None:
    """Apply consistent clean styling across report figures."""
    ax.set_title(title, fontsize=13, fontweight="bold", pad=12, loc="left", color="#1a1a1a")
    if xlabel:
        ax.set_xlabel(xlabel, fontsize=10, color="#333333")
    if ylabel:
        ax.set_ylabel(ylabel, fontsize=10, color="#333333")
    ax.spines["top"].set_visible(False)
    ax.spines["right"].set_visible(False)
    ax.grid(axis="y", linestyle="--", alpha=0.35)


def plot_monthly_gmv_and_orders(monthly: pd.DataFrame, out_path: Path) -> None:
    """Plot monthly delivered GMV (bars) and order volume (line)."""
    df = monthly.copy()
    df["order_month"] = pd.to_datetime(df["order_month"])
    # Exclude single-order partial start month 2016-09 for cleaner axis readability
    df = df[df["order_month"] >= "2016-10-01"].sort_values("order_month")
    labels = df["order_month"].dt.strftime("%Y-%m")

    fig, ax1 = plt.subplots(figsize=(12, 5.2))
    bars = ax1.bar(labels, df["gmv"] / 1e6, color=PRIMARY_BLUE, alpha=0.85, label="GMV (R$ Millions)")
    _style_axis(ax1, "Monthly Delivered GMV and Order Volume (Oct 2016 – Aug 2018)", ylabel="GMV (R$ Millions)")
    ax1.set_ylim(0, 1.38)
    ax1.yaxis.set_major_formatter(mtick.FormatStrFormatter("R$ %.2fM"))
    ax1.tick_params(axis="x", rotation=45)

    ax2 = ax1.twinx()
    ax2.plot(labels, df["delivered_orders"], color=ACCENT_ORANGE, marker="o", linewidth=2.2, label="Delivered Orders")
    ax2.set_ylabel("Delivered Orders", fontsize=10, color=ACCENT_ORANGE)
    ax2.set_ylim(0, 8500)
    ax2.spines["top"].set_visible(False)
    ax2.yaxis.set_major_formatter(mtick.StrMethodFormatter("{x:,.0f}"))

    peak_idx = df["gmv"].idxmax()
    peak_pos = list(df.index).index(peak_idx)
    peak_val = df.loc[peak_idx, "gmv"] / 1e6
    ax1.annotate(
        f"Nov 2017 Peak\nR$ {peak_val:.2f}M",
        xy=(peak_pos, peak_val),
        xytext=(peak_pos - 3.6, peak_val + 0.08),
        arrowprops={"arrowstyle": "->", "color": "#333333", "lw": 1.1},
        fontsize=9,
        fontweight="bold",
        color="#1a1a1a",
    )

    lines_1, labels_1 = ax1.get_legend_handles_labels()
    lines_2, labels_2 = ax2.get_legend_handles_labels()
    ax1.legend(lines_1 + lines_2, labels_1 + labels_2, loc="upper left", frameon=False)

    plt.tight_layout()
    fig.savefig(out_path, dpi=180)
    plt.close(fig)


def plot_top_categories(delivered_items: pd.DataFrame, out_path: Path) -> None:
    """Plot top 15 product categories by delivered product revenue."""
    cat = (
        delivered_items.groupby("product_category_clean", as_index=False)
        .agg(product_revenue=("item_price", "sum"), units=("order_item_id", "count"))
        .sort_values("product_revenue", ascending=False)
    )
    total_rev = cat["product_revenue"].sum()
    top15 = cat.head(15).sort_values("product_revenue", ascending=True)

    fig, ax = plt.subplots(figsize=(11, 6.2))
    bars = ax.barh(top15["product_category_clean"], top15["product_revenue"] / 1e6, color=PRIMARY_BLUE, alpha=0.9)
    _style_axis(ax, "Top 15 Product Categories by Delivered Revenue (76.34% of Total)", xlabel="Product Revenue (R$ Millions)")
    ax.grid(axis="y", visible=False)
    ax.grid(axis="x", linestyle="--", alpha=0.35)
    ax.xaxis.set_major_formatter(mtick.FormatStrFormatter("R$ %.2fM"))
    ax.set_xlim(0, top15["product_revenue"].max() / 1e6 * 1.22)

    for bar, (_, row) in zip(bars, top15.iterrows()):
        share = row["product_revenue"] / total_rev * 100
        val_m = row["product_revenue"] / 1e6
        ax.text(
            val_m + 0.018,
            bar.get_y() + bar.get_height() / 2,
            f"R$ {val_m:.2f}M ({share:.1f}%)",
            va="center",
            fontsize=8.5,
            color="#222222",
        )

    plt.tight_layout()
    fig.savefig(out_path, dpi=180)
    plt.close(fig)


def plot_state_gmv_and_sla(delivered_orders: pd.DataFrame, out_path: Path) -> None:
    """Plot top 10 states by GMV alongside late delivery rate."""
    state = (
        delivered_orders.groupby("customer_state", as_index=False)
        .agg(
            gmv=("gross_order_value", "sum"),
            avg_days=("delivery_days", "mean"),
            late_pct=("is_late_delivery", lambda s: s.mean() * 100),
        )
        .sort_values("gmv", ascending=False)
        .head(10)
    )

    fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(12.5, 5.0))

    state_gmv = state.sort_values("gmv", ascending=True)
    ax1.barh(state_gmv["customer_state"], state_gmv["gmv"] / 1e6, color=PRIMARY_BLUE)
    _style_axis(ax1, "Top 10 States by Delivered GMV", xlabel="GMV (R$ Millions)")
    ax1.grid(axis="y", visible=False)
    ax1.grid(axis="x", linestyle="--", alpha=0.35)
    ax1.xaxis.set_major_formatter(mtick.FormatStrFormatter("R$ %.1fM"))

    colors = [ACCENT_ORANGE if v >= 10 else TEAL for v in state_gmv["late_pct"]]
    bars2 = ax2.barh(state_gmv["customer_state"], state_gmv["late_pct"], color=colors)
    _style_axis(ax2, "Late Delivery % Across Top 10 States", xlabel="Late Deliveries (%)")
    ax2.grid(axis="y", visible=False)
    ax2.grid(axis="x", linestyle="--", alpha=0.35)
    ax2.set_xlim(0, max(state_gmv["late_pct"]) * 1.25)
    for bar, (_, row) in zip(bars2, state_gmv.iterrows()):
        ax2.text(
            row["late_pct"] + 0.25,
            bar.get_y() + bar.get_height() / 2,
            f"{row['late_pct']:.1f}% ({row['avg_days']:.1f}d)",
            va="center",
            fontsize=8.5,
        )

    plt.tight_layout()
    fig.savefig(out_path, dpi=180)
    plt.close(fig)


def plot_rfm_segments(rfm: pd.DataFrame, out_path: Path) -> None:
    """Plot customer share vs GMV share across RFM segments."""
    seg = (
        rfm.groupby("rfm_segment", as_index=False)
        .agg(customers=("customer_unique_id", "count"), gmv=("monetary_gmv", "sum"))
        .sort_values("gmv", ascending=True)
    )
    seg["cust_pct"] = seg["customers"] / seg["customers"].sum() * 100
    seg["gmv_pct"] = seg["gmv"] / seg["gmv"].sum() * 100

    y = range(len(seg))
    height = 0.36

    fig, ax = plt.subplots(figsize=(11.5, 5.8))
    ax.barh([i + height / 2 for i in y], seg["gmv_pct"], height=height, color=PRIMARY_BLUE, label="GMV Share (%)")
    ax.barh([i - height / 2 for i in y], seg["cust_pct"], height=height, color=MUTED_GRAY, alpha=0.75, label="Customer Share (%)")

    ax.set_yticks(list(y))
    ax.set_yticklabels(seg["rfm_segment"], fontsize=9.5)
    _style_axis(ax, "RFM Segment Comparison: Customer Share vs. GMV Share", xlabel="Share of Delivered Base (%)")
    ax.grid(axis="y", visible=False)
    ax.grid(axis="x", linestyle="--", alpha=0.35)
    ax.legend(loc="lower right", frameon=False)

    for i, (_, row) in enumerate(seg.iterrows()):
        ax.text(row["gmv_pct"] + 0.35, i + height / 2, f"{row['gmv_pct']:.1f}%", va="center", fontsize=8.5, color=PRIMARY_BLUE)
        ax.text(row["cust_pct"] + 0.35, i - height / 2, f"{row['cust_pct']:.1f}%", va="center", fontsize=8.5, color="#444444")

    ax.set_xlim(0, max(seg["gmv_pct"].max(), seg["cust_pct"].max()) * 1.18)
    plt.tight_layout()
    fig.savefig(out_path, dpi=180)
    plt.close(fig)


def main() -> None:
    FIGURES_DIR.mkdir(parents=True, exist_ok=True)

    orders = pd.read_csv(PROCESSED_DIR / "fact_orders_clean.csv")
    items = pd.read_csv(PROCESSED_DIR / "fact_order_items_enriched.csv")
    monthly = pd.read_csv(PROCESSED_DIR / "mart_monthly_sales.csv")
    rfm = pd.read_csv(PROCESSED_DIR / "mart_customer_rfm.csv")

    delivered_orders = orders[orders["is_delivered"] == 1].copy()
    delivered_items = items.merge(delivered_orders[["order_id"]], on="order_id", how="inner")

    plot_monthly_gmv_and_orders(monthly, FIGURES_DIR / "01_monthly_gmv_and_orders.png")
    plot_top_categories(delivered_items, FIGURES_DIR / "02_top15_categories_revenue.png")
    plot_state_gmv_and_sla(delivered_orders, FIGURES_DIR / "03_state_gmv_vs_late_delivery.png")
    plot_rfm_segments(rfm, FIGURES_DIR / "04_rfm_segments_overview.png")

    print("Generated 4 figures in:", FIGURES_DIR)


if __name__ == "__main__":
    main()
