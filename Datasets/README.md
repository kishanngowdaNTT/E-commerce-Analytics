# Ecommerce Analytics Production Dataset v2

## Purpose
This is the rebuilt two-batch production-style dataset for the E-commerce Analytics capstone. It preserves the originally agreed source filenames, raw row counts, final Silver targets, intentional invalid/duplicate scenarios, reprocessing scenarios, financial formula, and customer snapshot scenarios. The business transaction dates are distributed across 2022–2026 for Power BI trend analysis.

**Dataset as-of date:** 20 December 2026  
**Total raw source rows:** 1,992  
**Intentional invalid + duplicate loser rows:** 89 (4.47%)

## 1. Exact source files and raw row counts

| Source | Batch 001 | Batch 002 |
|---|---:|---:|
| customers | 31 | 19 |
| products | 42 | 19 |
| orders | 328 | 146 |
| order_items | 978 | 429 |

Exact filenames:
- `customers_001.csv`, `customers_002.csv`
- `products_001.csv`, `products_002.csv`
- `orders_001.csv`, `orders_002.csv`
- `order_items_001.csv`, `order_items_002.csv`

## 2. Final accepted Silver targets after Batch 002

| Entity | Batch 001 origin | Batch 002 origin/new | Final distinct |
|---|---:|---:|---:|
| Customers | 28 | 12 new (plus 4 updates to existing IDs) | 40 |
| Products | 39 | 16 | 55 |
| Orders | 315 | 135 | 450 |
| Order items | 945 | 405 | 1,350 |

Recovered Batch 001 records retain their original `BATCH_ID` metadata. The five pending Batch 001 orders and 27 pending Batch 001 item rows are included in the Batch 001 origin totals after recovery.

## 3. Intentional data-quality scenarios

| Entity | Invalid | Duplicate loser |
|---|---:|---:|
| Customers | 4 | 2 |
| Products | 4 | 2 |
| Orders | 15 | 8 |
| Order items | 36 | 18 |
| **Total** | **59** | **30** |

Every case is documented in `DOCUMENTATION/complete_rejection_register.csv`, including source filename, CSV row number, business ID, reason, column, actual value and expected behaviour.

The intentional invalid cases use the agreed dbt validation rules: mandatory-field checks, date parsing, nonnegative monetary checks, positive integer quantities, and valid warranty constraints. No additional unsupported validation rule is relied upon.

## 4. Reprocessing design

### Batch 001 records expected to recover in Batch 002
- Five orders `ORD0311`–`ORD0315` wait for customers `CUST029`–`CUST033`.
- Fifteen order-item rows wait for those five orders.
- Twelve order-item rows wait for products `PROD040`–`PROD043`.

Batch 002 supplies the five customers and products `PROD040`–`PROD055`, allowing the 5 orders and 27 item rows to be reprocessed.

### Records intentionally left pending for Batch 003
- `ORD_FUTURE_001` waits for `CUST041`.
- `ITEM_FUTURE_001`–`ITEM_FUTURE_003` wait for `ORD_FUTURE_001`.

`CUST041` and `ORD_FUTURE_001` are intentionally absent from Batches 001 and 002.

See `reprocessing_scenarios.csv` and `order_item_reprocessing_detail.csv`.

## 5. Business date distribution

Accepted order dates are deliberately distributed across five calendar years:

| Year | Accepted orders |
|---|---:|
| 2022 | 45 |
| 2023 | 75 |
| 2024 | 95 |
| 2025 | 110 |
| 2026 | 125 |
| **Total** | **450** |

Date rules applied:
- Customer registration dates precede the customer's accepted orders.
- Product launch dates precede accepted sales of those products.
- Accepted order update timestamps are on or after the order date and no later than 20 December 2026.
- Order dates span 2022–2026, supporting annual, quarterly and monthly Power BI analysis.
- Date of birth is historical and is not artificially constrained to the order analysis period.

## 6. Financial validation

All 450 accepted orders have exactly three accepted order-item lines each (1,350 lines total).

Expected order total formula:

`SUM(QUANTITY * UNIT_PRICE - ITEM_DISCOUNT + ITEM_TAX) + SHIPPING_FEE - DISCOUNT_AMOUNT + TAX_AMOUNT`

`DOCUMENTATION/financial_reconciliation_expected.csv` contains each order's line count, item total, shipping, discount, tax, expected total, source total, difference and pass/fail status.

Independent dataset QA recalculated all 450 accepted orders. Expected result: **450 PASS, 0 FAIL**, with a 0.01 tolerance.

## 7. Customer snapshot scenarios

Batch 002 changes `CITY` and `STATE` for:
- `CUST001`
- `CUST002`
- `CUST003`

These should create three new snapshot versions under the agreed check strategy (`check_cols=['CITY','STATE']`).

`CUST004` receives a name/email-only update, so it should not create a new snapshot version.

Expected after Batch 002:
- 43 total snapshot rows
- 40 current customer rows

The revised consistency SQL is in `DOCUMENTATION/assert_customer_snapshot_silver_consistency_REVISED.sql`. It compares only `CITY` and `STATE`, matching the selective snapshot configuration.

## 8. Documentation files

- `batch_summary.csv` — per-batch raw counts and intentional quality/pending breakdown.
- `final_silver_targets.csv` — final distinct Silver population targets.
- `complete_rejection_register.csv` — all 89 intentional invalid/duplicate loser rows.
- `intentional_test_cases.csv` — same detailed intentional test register for test-case review.
- `invalid_record_lookup.csv` — lookup copy of the rejection register.
- `reprocessing_scenarios.csv` — Batch 002 recovery and Batch 003 pending scenarios.
- `order_item_reprocessing_detail.csv` — exact 27 Batch 001 pending item records.
- `snapshot_scenarios.csv` — expected selective snapshot changes.
- `financial_reconciliation_expected.csv` — expected financial calculation for every accepted order.
- `file_level_qa.csv` — source file row/column and duplicate-key checks.
- `order_year_distribution.csv` — accepted order distribution by year.
- `validation_execution_report.csv` — results of the final programmatic validation checks.
- `dataset_manifest.json` — machine-readable dataset summary.
- `assert_customer_snapshot_silver_consistency_REVISED.sql` — revised snapshot consistency test.

## 9. Safe execution order

1. Review this README and `DOCUMENTATION/dataset_manifest.json`.
2. Review the detailed rejection and reprocessing registers.
3. Load Batch 001 only.
4. Run the dbt build for Batch 001 and validate actual Silver, quarantine and pending counts.
5. Load Batch 002 only after Batch 001 validation.
6. Run the dbt build for Batch 002 and validate recovery, financial reconciliation, snapshot and final Silver counts.

**Important: this is a replacement for the previously generated v1 dataset. Do not simply overwrite the files in the existing Snowflake stages and rerun the old batch.** The previous v1 Batch 001 was already ingested. Before loading v2, perform a controlled reset/reload plan for the affected Bronze raw data, `FILE_LOAD_LOG`/batch-control state, Silver and quarantine records, and snapshot state. Do not truncate or delete production objects ad hoc. The CSV filenames intentionally remain exactly as originally agreed.

## 10. Validation boundary

The generated CSVs and their internal relationships were programmatically checked during creation. The detailed PASS/FAIL evidence is in `DOCUMENTATION/validation_execution_report.csv`; all listed checks passed. This does not mean the data has already been executed through the user's Snowflake/dbt project. Runtime results must still be verified after a controlled load.
