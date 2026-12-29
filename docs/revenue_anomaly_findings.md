# Revenue Anomaly Detection Findings

## Objective

Identify unusual monthly merchandise revenue patterns
relative to a trailing three-month baseline and
investigate associated order-volume and average-order-value
deviations.

## Analytical Population

Delivered orders only.

Revenue is calculated using order-item prices,
excluding freight.

The analytical grain is one calendar month.

## Methodology

- Three-month trailing revenue average.
- Current month excluded from its baseline.
- Positive anomaly: revenue deviation above 30%.
- Negative anomaly: revenue deviation below -30%.
- Boundary months excluded from evaluation.
- Three valid preceding interior months required.
- Months without delivered orders are separately classified.

## Results

Total calendar months: 26.

Evaluated months: 18.

- Positive anomalies: 4
- Negative anomalies: 0
- Within threshold: 14

Positive anomalies occurred in:

- March 2017: +211.41%
- April 2017: +44.92%
- May 2017: +57.16%
- November 2017: +63.69%

## Key Findings

All four flagged revenue anomalies exhibited stronger
absolute deviations in order volume than in average
order value.

November 2017 generated BRL 987,765.37 in merchandise
revenue, exceeding its trailing baseline by 63.69%.
Order volume increased by 70.56%, while average order
value decreased by 3.98% relative to its baseline.

This indicates that the observed revenue spike was
predominantly associated with increased transaction
volume.

## Limitations

- Fixed thresholds are exploratory assumptions.
- The rolling baseline does not control for seasonality.
- Early marketplace growth can inflate relative deviations.
- Dominant deviation is an analytical signal, not causal proof.
- No delivered orders does not imply no marketplace activity.
- March 2017's baseline contains an unusually low-volume
  December 2016 observation.
- The analysis does not establish future revenue risk.