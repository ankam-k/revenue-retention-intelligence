
from pathlib import Path
import sqlite3

import pandas as pd
import plotly.express as px
import plotly.graph_objects as go
import plotly.io as pio
import streamlit as st


# ============================================================
# 1. CONFIGURATION
# ============================================================

st.set_page_config(
    page_title="Revenue & Retention Intelligence",
    page_icon="📊",
    layout="wide"
)

pio.templates.default = "plotly_white"

ROOT = Path(__file__).resolve().parents[1]
DB_PATH = ROOT / "data" / "processed" / "olist.db"

CHART_HEIGHT = 400


# ============================================================
# 2. DATA ACCESS
# ============================================================

@st.cache_data
def load_data(db_path, modified_time):

    if not Path(db_path).exists():
        raise FileNotFoundError(f"Database not found: {db_path}")

    with sqlite3.connect(db_path) as conn:

        orders = pd.read_sql_query(
            """
            WITH order_revenue AS (
                SELECT
                    order_id,
                    SUM(price) AS merchandise_revenue
                FROM order_items
                GROUP BY order_id
            )

            SELECT
                o.order_id,
                c.customer_unique_id,
                o.order_purchase_timestamp,
                DATE(o.order_purchase_timestamp) AS purchase_date,
                r.merchandise_revenue

            FROM orders o

            JOIN customers c
                ON o.customer_id = c.customer_id

            JOIN order_revenue r
                ON o.order_id = r.order_id

            WHERE o.order_status = 'delivered'
            """,
            conn
        )

    orders["order_purchase_timestamp"] = pd.to_datetime(
        orders["order_purchase_timestamp"]
    )

    orders["purchase_date"] = pd.to_datetime(
        orders["purchase_date"]
    )

    orders["month"] = (
        orders["order_purchase_timestamp"]
        .dt.to_period("M")
        .astype(str)
    )

    return orders


@st.cache_data
def load_category_data(db_path, start_date, end_date):

    with sqlite3.connect(db_path) as conn:

        categories = pd.read_sql_query(
            """
            SELECT
                COALESCE(
                    ct.product_category_name_english,
                    p.product_category_name,
                    'Unknown'
                ) AS category,

                SUM(i.price) AS revenue,
                COUNT(DISTINCT i.order_id) AS orders

            FROM order_items i

            JOIN orders o
                ON i.order_id = o.order_id

            JOIN products p
                ON i.product_id = p.product_id

            LEFT JOIN category_translation ct
                ON p.product_category_name =
                   ct.product_category_name

            WHERE o.order_status = 'delivered'
              AND DATE(o.order_purchase_timestamp)
                  BETWEEN ? AND ?

            GROUP BY category
            ORDER BY revenue DESC
            """,
            conn,
            params=(str(start_date), str(end_date))
        )

    return categories


# ============================================================
# 3. FORMATTING HELPERS
# ============================================================

def brl(value):
    return f"R$ {value:,.2f}"


def percentage(value):
    return f"{value:.2f}%"


def format_monthly_chart(fig):

    fig.update_layout(
        height=CHART_HEIGHT,
        hovermode="x unified",
        margin=dict(l=35, r=25, t=65, b=45)
    )

    fig.update_xaxes(
        tickformat="%b\n%Y",
        dtick="M3",
        tickangle=0
    )

    return fig


# ============================================================
# 4. LOAD DATABASE
# ============================================================

try:

    orders = load_data(
        str(DB_PATH),
        DB_PATH.stat().st_mtime
    )

except Exception as error:

    st.error(f"Unable to load analytics data: {error}")
    st.stop()


if orders.empty:
    st.warning("No delivered orders are available.")
    st.stop()


min_date = orders["purchase_date"].min().date()
max_date = orders["purchase_date"].max().date()


# ============================================================
# 5. SIDEBAR AND DATE FILTER
# ============================================================

st.sidebar.title("Analytics Controls")

st.sidebar.caption(
    "Revenue & Retention Intelligence"
)

date_range = st.sidebar.date_input(
    "Purchase date range",
    value=(min_date, max_date),
    min_value=min_date,
    max_value=max_date
)

if not isinstance(date_range, (tuple, list)) or len(date_range) != 2:
    st.info("Select both a start date and an end date.")
    st.stop()


start_date, end_date = date_range

if start_date > end_date:

    st.error("Start date must not be after end date.")
    st.stop()


filtered = orders[
    (orders["purchase_date"].dt.date >= start_date)
    & (orders["purchase_date"].dt.date <= end_date)
].copy()


if filtered.empty:

    st.warning(
        "No delivered orders found for this date range."
    )
    st.stop()


# ============================================================
# 6. SHARED BUSINESS METRICS
# ============================================================

total_revenue = filtered["merchandise_revenue"].sum()

total_orders = filtered["order_id"].nunique()

total_customers = filtered["customer_unique_id"].nunique()

average_order_value = (
    total_revenue / total_orders
    if total_orders else 0
)


customer_frequency = (
    filtered.groupby("customer_unique_id")["order_id"]
    .nunique()
)

repeat_customers = int(
    (customer_frequency >= 2).sum()
)

repeat_rate = (
    100 * repeat_customers / total_customers
    if total_customers else 0
)


# ============================================================
# 7. PAGE HEADER
# ============================================================

st.title("Revenue & Retention Intelligence")

st.markdown(
    "An interactive business intelligence dashboard "
    "built using the Olist e-commerce dataset."
)

st.caption(
    f"Analysis period: {start_date} to {end_date} | "
    "Population: Delivered orders | "
    "Revenue: Merchandise value excluding freight | "
    "Currency: BRL"
)

st.divider()


# ============================================================
# 8. NAVIGATION
# ============================================================

overview_tab, revenue_tab, customer_tab, retention_tab = st.tabs(
    [
        "Executive Overview",
        "Revenue Intelligence",
        "Customer Intelligence",
        "Retention Analysis"
    ]
)


# ============================================================
# TAB 1: EXECUTIVE OVERVIEW
# ============================================================

with overview_tab:

    st.subheader("Business Performance")

    col1, col2, col3, col4 = st.columns(4)

    col1.metric(
        "Merchandise Revenue",
        brl(total_revenue)
    )

    col2.metric(
        "Delivered Orders",
        f"{total_orders:,}"
    )

    col3.metric(
        "Unique Customers",
        f"{total_customers:,}"
    )

    col4.metric(
        "Average Order Value",
        brl(average_order_value)
    )

    st.divider()

    st.subheader("Monthly Revenue Performance")

    # Monthly aggregation

    monthly = (
        filtered.groupby("month")
        .agg(
            revenue=("merchandise_revenue", "sum"),
            orders=("order_id", "nunique")
        )
    )

    # Create a complete calendar to retain zero-order months.

    month_calendar = pd.date_range(
        start=filtered["purchase_date"]
        .min()
        .to_period("M")
        .to_timestamp(),

        end=filtered["purchase_date"]
        .max()
        .to_period("M")
        .to_timestamp(),

        freq="MS"
    )

    monthly.index = pd.to_datetime(monthly.index)

    monthly = (
        monthly.reindex(month_calendar)
        .rename_axis("month")
        .reset_index()
    )

    monthly["orders"] = (
        monthly["orders"]
        .fillna(0)
        .astype(int)
    )

    monthly["revenue"] = (
        monthly["revenue"]
        .fillna(0.0)
    )

    # AOV is undefined when there are no delivered orders.

    monthly["aov"] = (
        monthly["revenue"]
        / monthly["orders"].where(monthly["orders"] > 0)
    )

    monthly["volume_status"] = "Sufficient volume"

    monthly.loc[
        (monthly["orders"] > 0)
        & (monthly["orders"] < 10),
        "volume_status"
    ] = "Very low volume"

    monthly.loc[
        (monthly["orders"] >= 10)
        & (monthly["orders"] < 100),
        "volume_status"
    ] = "Low volume"

    monthly.loc[
        monthly["orders"] == 0,
        "volume_status"
    ] = "No delivered orders"

    # Monthly revenue chart

    fig_revenue = px.line(
        monthly,
        x="month",
        y="revenue",
        markers=True,
        title="Monthly Merchandise Revenue",
        labels={
            "month": "Purchase Month",
            "revenue": "Revenue (BRL)"
        },
        hover_data={
            "orders": True,
            "volume_status": True
        }
    )

    fig_revenue.update_traces(
        line=dict(width=2.5),
        marker=dict(size=6)
    )

    fig_revenue.update_yaxes(
        tickformat=",.0f"
    )

    fig_revenue = format_monthly_chart(
        fig_revenue
    )

    st.plotly_chart(
        fig_revenue,
        use_container_width=True
    )

    left, right = st.columns(2)

    # Monthly order volume

    with left:

        st.subheader("Monthly Order Volume")

        fig_orders = px.bar(
            monthly,
            x="month",
            y="orders",
            title="Delivered Orders by Month",
            labels={
                "month": "Purchase Month",
                "orders": "Delivered Orders"
            },
            hover_data={
                "volume_status": True
            }
        )

        fig_orders.update_yaxes(
            tickformat=",d"
        )

        fig_orders = format_monthly_chart(
            fig_orders
        )

        st.plotly_chart(
            fig_orders,
            use_container_width=True
        )

    # Average order value

    with right:

        st.subheader("Average Order Value")

        monthly["aov_for_trend"] = (
            monthly["aov"].where(
                monthly["orders"] >= 10
            )
        )

        fig_aov = px.line(
            monthly,
            x="month",
            y="aov_for_trend",
            markers=True,
            title="AOV Trend — Months with at Least 10 Orders",
            labels={
                "month": "Purchase Month",
                "aov_for_trend": "Average Order Value (BRL)"
            },
            hover_data={
                "orders": True,
                "volume_status": True
            }
        )

        fig_aov.update_traces(
            line=dict(width=2.5),
            marker=dict(size=6)
        )

        fig_aov.update_yaxes(
            tickformat=",.2f"
        )

        fig_aov = format_monthly_chart(
            fig_aov
        )

        st.plotly_chart(
            fig_aov,
            use_container_width=True
        )

        st.caption(
            "Months with fewer than 10 delivered orders "
            "are excluded from the AOV trend to avoid "
            "overinterpreting very-low-volume observations."
        )


# ============================================================
# TAB 2: REVENUE INTELLIGENCE
# ============================================================

with revenue_tab:

    st.subheader("Revenue Analysis")

    left, right = st.columns(2)

    left.metric(
        "Total Merchandise Revenue",
        brl(total_revenue)
    )

    right.metric(
        "Average Order Value",
        brl(average_order_value)
    )

    st.divider()

    st.subheader("Category Revenue Contribution")

    category_items = load_category_data(
        str(DB_PATH),
        start_date,
        end_date
    )

    if category_items.empty:

        st.info(
            "No category revenue data is available "
            "for this date range."
        )

    else:

        top_categories = (
            category_items
            .head(10)
            .sort_values("revenue")
        )

        fig_category = px.bar(
            top_categories,
            x="revenue",
            y="category",
            orientation="h",
            title="Top 10 Categories by Merchandise Revenue",
            labels={
                "revenue": "Revenue (BRL)",
                "category": "Product Category"
            },
            text_auto=".2s"
        )

        fig_category.update_layout(
            height=450,
            margin=dict(l=30, r=30, t=65, b=45)
        )

        fig_category.update_xaxes(
            tickformat=",.0f"
        )

        st.plotly_chart(
            fig_category,
            use_container_width=True
        )

        st.subheader("Category Performance Table")

        display_categories = category_items.copy()

        display_categories["revenue"] = (
            display_categories["revenue"].round(2)
        )

        st.dataframe(
            display_categories,
            use_container_width=True,
            hide_index=True
        )


# ============================================================
# TAB 3: CUSTOMER INTELLIGENCE
# ============================================================

with customer_tab:

    st.subheader("Customer Purchase Behaviour")

    col1, col2, col3 = st.columns(3)

    col1.metric(
        "Total Customers",
        f"{total_customers:,}"
    )

    col2.metric(
        "Repeat Customers",
        f"{repeat_customers:,}"
    )

    col3.metric(
        "Repeat Customer Rate",
        percentage(repeat_rate)
    )

    st.divider()

    # --------------------------------------------------------
    # REPEAT PURCHASE FUNNEL
    # --------------------------------------------------------

    st.subheader("Repeat Purchase Funnel")

    funnel_counts = [
        total_customers,
        int((customer_frequency >= 2).sum()),
        int((customer_frequency >= 3).sum())
    ]

    funnel_names = [
        "First delivered purchase",
        "Second delivered purchase",
        "Third delivered purchase"
    ]

    funnel = pd.DataFrame({
        "stage": funnel_names,
        "customers": funnel_counts
    })

    # Calculate exact percentages relative to first stage.

    funnel["conversion_from_first_pct"] = (
        100 * funnel["customers"] / total_customers
        if total_customers else 0
    )

    fig_funnel = go.Figure(
        go.Funnel(
            y=funnel["stage"],
            x=funnel["customers"],

            customdata=funnel[
                "conversion_from_first_pct"
            ],

            texttemplate=(
                "%{value:,.0f}"
                "<br>%{customdata:.2f}%"
            ),

            textposition="outside",

            marker=dict(
                color="#636EFA"
            ),

            connector=dict(
                line=dict(
                    color="rgba(99,110,250,0.35)",
                    width=1
                )
            )
        )
    )

    fig_funnel.update_layout(
        title="Customer Repeat Purchase Progression",
        height=430,
        margin=dict(l=30, r=100, t=65, b=35),
        showlegend=False
    )

    st.plotly_chart(
        fig_funnel,
        use_container_width=True
    )

    st.caption(
        "Each stage represents customers with at least "
        "1, 2 or 3 delivered orders within the selected "
        "period. Percentages are calculated relative to "
        "the first stage. This is observed purchase "
        "progression, not a time-adjusted conversion rate."
    )

    st.divider()

    # --------------------------------------------------------
    # PURCHASE FREQUENCY
    # --------------------------------------------------------

    st.subheader("Purchase Frequency Distribution")

    frequency = (
        customer_frequency.value_counts()
        .sort_index()
        .reset_index()
    )

    frequency.columns = [
        "purchase_count",
        "customer_count"
    ]

    fig_frequency = px.bar(
        frequency,
        x="purchase_count",
        y="customer_count",
        title="Customers by Number of Delivered Purchases",
        labels={
            "purchase_count": "Delivered Purchases",
            "customer_count": "Customers"
        },
        log_y=True
    )

    fig_frequency.update_layout(
        height=400,
        margin=dict(l=35, r=25, t=65, b=45)
    )

    st.plotly_chart(
        fig_frequency,
        use_container_width=True
    )

    st.caption(
        "The logarithmic vertical axis makes lower-frequency "
        "and higher-frequency customer groups easier to compare."
    )

    # --------------------------------------------------------
    # CUSTOMER REVENUE DISTRIBUTION
    # --------------------------------------------------------

    st.subheader("Customer Revenue Distribution")

    customer_revenue = (
        filtered.groupby("customer_unique_id")
        ["merchandise_revenue"]
        .sum()
        .reset_index()
    )

    fig_customer = px.histogram(
        customer_revenue,
        x="merchandise_revenue",
        nbins=40,
        log_x=True,
        title="Observed Customer Merchandise Revenue",
        labels={
            "merchandise_revenue": "Customer Revenue (BRL)",
            "count": "Number of Customers"
        }
    )

    fig_customer.update_layout(
        height=400,
        margin=dict(l=35, r=25, t=65, b=45)
    )

    st.plotly_chart(
        fig_customer,
        use_container_width=True
    )

    st.caption(
        "Customer revenue represents observed merchandise "
        "revenue across delivered orders in the selected period."
    )


# ============================================================
# TAB 4: RETENTION ANALYSIS
# ============================================================

with retention_tab:

    st.subheader("Customer Cohort Retention")

    # --------------------------------------------------------
    # COHORT CONSTRUCTION
    # --------------------------------------------------------

    cohort_data = filtered[
        ["customer_unique_id", "purchase_date"]
    ].copy()

    cohort_data["purchase_month"] = (
        cohort_data["purchase_date"]
        .dt.to_period("M")
    )

    cohort_data["cohort_month"] = (
        cohort_data.groupby("customer_unique_id")
        ["purchase_month"]
        .transform("min")
    )

    cohort_data = cohort_data.drop_duplicates(
        ["customer_unique_id", "purchase_month"]
    )

    cohort_data["cohort_index"] = (
        (
            cohort_data["purchase_month"].dt.year
            - cohort_data["cohort_month"].dt.year
        ) * 12

        + cohort_data["purchase_month"].dt.month
        - cohort_data["cohort_month"].dt.month
    )

    cohort_sizes = (
        cohort_data.groupby("cohort_month")
        ["customer_unique_id"]
        .nunique()
    )

    retention = (
        cohort_data.groupby(
            ["cohort_month", "cohort_index"]
        )["customer_unique_id"]
        .nunique()
        .reset_index(name="active_customers")
    )

    retention["cohort_size"] = (
        retention["cohort_month"].map(cohort_sizes)
    )

    retention["retention_pct"] = (
        100 * retention["active_customers"]
        / retention["cohort_size"]
    )

    retention_matrix = retention.pivot(
        index="cohort_month",
        columns="cohort_index",
        values="retention_pct"
    )

    if retention_matrix.empty:

        st.info(
            "Insufficient data to calculate customer cohort retention."
        )

    else:

        retention_matrix.index = (
            retention_matrix.index.astype(str)
        )

        fig_heatmap = px.imshow(
            retention_matrix,
            aspect="auto",
            color_continuous_scale="Blues",
            zmin=0,
            zmax=100,
            labels={
                "x": "Months Since First Purchase",
                "y": "Acquisition Cohort",
                "color": "Retention (%)"
            },
            title="Monthly Customer Cohort Retention"
        )

        fig_heatmap.update_layout(
            height=550,
            margin=dict(l=45, r=40, t=65, b=45)
        )

        fig_heatmap.update_xaxes(
            tickmode="array",
            tickvals=list(retention_matrix.columns),
            ticktext=[
                f"M{int(month)}"
                for month in retention_matrix.columns
            ],
            tickangle=0,
            title="Months Since First Purchase"
      )

        st.plotly_chart(
            fig_heatmap,
            use_container_width=True
        )

    st.caption(
        "Cohorts are calculated within the selected date range. "
        "M0 represents the acquisition month. Later periods "
        "represent calendar-month retention."
    )

    st.divider()

    # --------------------------------------------------------
    # CUSTOMER INACTIVITY SEGMENTATION
    # --------------------------------------------------------

    st.subheader("Customer Inactivity Segmentation")

    # Use all delivered purchases up to the selected end date.
    # This avoids artificially changing the last purchase date
    # when the selected start date changes.

    historical = orders[
        orders["purchase_date"].dt.date <= end_date
    ].copy()

    customer_last_purchase = (
        historical.groupby("customer_unique_id")
        ["purchase_date"]
        .max()
        .reset_index()
    )

    customer_last_purchase["inactivity_days"] = (
        pd.Timestamp(end_date)
        - customer_last_purchase["purchase_date"]
    ).dt.days

    customer_last_purchase["segment"] = pd.cut(
        customer_last_purchase["inactivity_days"],
        bins=[
            -1,
            30,
            60,
            90,
            180,
            float("inf")
        ],
        labels=[
            "Active",
            "Cooling",
            "At Risk",
            "Highly Inactive",
            "Long-term Inactive"
        ]
    )

    segment_summary = (
        customer_last_purchase.groupby(
            "segment",
            observed=False
        )
        .size()
        .reset_index(name="customers")
    )

    fig_segments = px.bar(
        segment_summary,
        x="segment",
        y="customers",
        title="Customers by Inactivity Segment",
        labels={
            "segment": "Inactivity Segment",
            "customers": "Customers"
        },
        text_auto=".2s"
    )

    fig_segments.update_layout(
        height=430,
        margin=dict(l=35, r=25, t=65, b=65)
    )

    fig_segments.update_yaxes(
        tickformat=",.0f"
    )

    st.plotly_chart(
        fig_segments,
        use_container_width=True
    )

    st.caption(
        "Inactivity thresholds are analytical assumptions, "
        "not proof of permanent customer churn. The cutoff "
        "is the selected end date."
    )


# ============================================================
# 9. FOOTER
# ============================================================

st.divider()

st.caption(
    "Revenue & Retention Intelligence | "
    "Data source: Olist Brazilian E-commerce Dataset | "
    "Built with Python, SQLite, SQL, Streamlit and Plotly"
)
