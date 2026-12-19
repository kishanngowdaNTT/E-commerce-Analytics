
æ9
Datasets/README.md˚8# Ecommerce Analytics Production Dataset v2

## Purpose
This is the rebuilt two-batch production-style dataset for the E-commerce Analytics capstone. It preserves the originally agreed source filenames, raw row counts, final Silver targets, intentional invalid/duplicate scenarios, reprocessing scenarios, financial formula, and customer snapshot scenarios. The business transaction dates are distributed across 2022‚Äì2026 for Power BI trend analysis.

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
- Five orders `ORD0311`‚Äì`ORD0315` wait for customers `CUST029`‚Äì`CUST033`.
- Fifteen order-item rows wait for those five orders.
- Twelve order-item rows wait for products `PROD040`‚Äì`PROD043`.

Batch 002 supplies the five customers and products `PROD040`‚Äì`PROD055`, allowing the 5 orders and 27 item rows to be reprocessed.

### Records intentionally left pending for Batch 003
- `ORD_FUTURE_001` waits for `CUST041`.
- `ITEM_FUTURE_001`‚Äì`ITEM_FUTURE_003` wait for `ORD_FUTURE_001`.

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
- Order dates span 2022‚Äì2026, supporting annual, quarterly and monthly Power BI analysis.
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

- `batch_summary.csv` ‚Äî per-batch raw counts and intentional quality/pending breakdown.
- `final_silver_targets.csv` ‚Äî final distinct Silver population targets.
- `complete_rejection_register.csv` ‚Äî all 89 intentional invalid/duplicate loser rows.
- `intentional_test_cases.csv` ‚Äî same detailed intentional test register for test-case review.
- `invalid_record_lookup.csv` ‚Äî lookup copy of the rejection register.
- `reprocessing_scenarios.csv` ‚Äî Batch 002 recovery and Batch 003 pending scenarios.
- `order_item_reprocessing_detail.csv` ‚Äî exact 27 Batch 001 pending item records.
- `snapshot_scenarios.csv` ‚Äî expected selective snapshot changes.
- `financial_reconciliation_expected.csv` ‚Äî expected financial calculation for every accepted order.
- `file_level_qa.csv` ‚Äî source file row/column and duplicate-key checks.
- `order_year_distribution.csv` ‚Äî accepted order distribution by year.
- `validation_execution_report.csv` ‚Äî results of the final programmatic validation checks.
- `dataset_manifest.json` ‚Äî machine-readable dataset summary.
- `assert_customer_snapshot_silver_consistency_REVISED.sql` ‚Äî revised snapshot consistency test.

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
*
Ÿ˜õŸ 52fb6ea389b2bd3fcf8dc1c8a55cdf44
–
SEcommerce_analytics_dbt/dbt_packages/dbt_utils/.github/ISSUE_TEMPLATE/bug_report.mdÃ
---
name: Bug report
about: Report a bug or an issue you've found with this package
title: ''
labels: bug, triage
assignees: ''

---

### Describe the bug
<!---
A clear and concise description of what the bug is. You can also use the issue title to do this
--->

### Steps to reproduce
<!---
In as much detail as possible, please provide steps to reproduce the issue. Sample data that triggers the issue, example model code, etc is all very helpful here.
--->

### Expected results
<!---
A clear and concise description of what you expected to happen.
--->

### Actual results
<!---
A clear and concise description of what you expected to happen.
--->

### Screenshots and log output
<!---
If applicable, add screenshots or log output to help explain your problem.
--->

### System information
**The contents of your `packages.yml` file:**

**Which database are you using dbt with?**
- [ ] postgres
- [ ] redshift
- [ ] bigquery
- [ ] snowflake
- [ ] other (specify: ____________)


**The output of `dbt --version`:**
```
<output goes here>
```


### Additional context
<!---
Add any other context about the problem here. For example, if you think you know which line of code is causing the issue.
--->

### Are you interested in contributing the fix?
<!---
Let us know if you want to contribute the fix, and whether would need a hand getting started
--->
*
Ÿ˜õŸ 990c025bf7e5ff327958c60ec46764b1
‡

ZEcommerce_analytics_dbt/dbt_packages/dbt_utils/.github/ISSUE_TEMPLATE/dbt_minor_release.md’	---
name: dbt Minor Release Follow-Up
about: A checklist of tasks to complete after a minor release is made to dbt
title: 'dbt Minor Release Follow up for dbt v0.x.0'
labels:
assignees: ''
---

<!---
This template is to be used once a new dbt minor release is available on pypi.
In the future, we will consider doing pre-releases.
-->

First, check if this is a breaking change
- [ ] Increase the upper bound of the `require-dbt-version` config in the `dbt_project.yml`
- [ ] Increase the upper bound of the dbt version in `run_test.sh`
- [ ] Create a PR against the `main` branch to see if tests pass

If test pass, this is _not_ a breaking change. You should:
- [ ] Merge into `main`
- [ ] Create a patch release

If tests fail, this _is_ a breaking change. You'll need to create a minor release:
- [ ] Change the PR base to be against the next `dev` branch.
- [ ] Increase the lower bound to the current dbt minor version in both the `dbt_project.yml` and `run_test.sh` files
- [ ] Fix any errors
- [ ] Merge `dev` into `main`
- [ ] Create a minor release
- [ ] Once the release is available on hub,¬†[create a new issue](https://github.com/dbt-labs/dbt-utils/issues/new/choose) using the "dbt-utils Minor Release Checklist" template
*
Ÿ˜õŸ 1091a64958d9e7e72d6030485395cac9
∂
XEcommerce_analytics_dbt/dbt_packages/dbt_utils/.github/ISSUE_TEMPLATE/feature_request.md≠---
name: Feature request
about: Suggest an idea for this package
title: ''
labels: enhancement, triage
assignees: ''

---

### Describe the feature
A clear and concise description of what you want to happen.

### Describe alternatives you've considered
A clear and concise description of any alternative solutions or features you've considered.

### Additional context
Is this feature database-specific? Which database(s) is/are relevant? Please include any other relevant context here.

### Who will this benefit?
What kind of use case will this feature be useful for? Please be specific and provide examples, this will help us prioritize properly.

### Are you interested in contributing this feature?
<!---
Let us know if you want to contribute the feature, and whether would need a hand getting started
--->
*
Ÿ˜õŸ bd75086e42d19da2b114c43e6f63b95a
˛
\Ecommerce_analytics_dbt/dbt_packages/dbt_utils/.github/ISSUE_TEMPLATE/utils_minor_release.mdÒ---
name: dbt-utils Minor Release Follow-up
about: A checklist of tasks to complete after making a dbt-utils minor release
title: 'dbt Minor Release Follow up for dbt-utils v0.x.0'
labels:
assignees: ''
---

<!---
This template is to be used once a new dbt-utils release is available on hub.
In the future, we will consider automating this.
-->

## Process for each dependent package
First, check if this is a breaking change
- [ ] Increase the upper bound of the `dbt-utils` `version:` config in the `packages.yml` of the dependent package.
- [ ] Push to a new branch to see if tests pass, or test locally.

If this is _not_ a breaking change:
- [ ] Create a patch release

If this _is_ a breaking change:
- [ ] Fix any breaking changes
- [ ] Increase the lower bound to the current dbt-utils minor version
- [ ] Create a minor release for the package

## Checklist of dependent packages
| Package                                                                      | PR     | Release     |
|------------------------------------------------------------------------------|--------|-------------|
| [audit-helper](https://github.com/dbt-labs/dbt-audit-helper)                 | [PR]() | [Release]() |
| [codegen](https://github.com/dbt-labs/dbt-codegen)                           | [PR]() | [Release]() |
| [redshift](https://github.com/dbt-labs/redshift)                             | [PR]() | [Release]() |
| [event-logging](https://github.com/dbt-labs/dbt-event-logging)               | [PR]() | [Release]() |
| [snowplow](https://github.com/dbt-labs/snowplow)                             | [PR]() | [Release]() |
| [external-tables](https://github.com/dbt-labs/dbt-external-tables)           | [PR]() | [Release]() |
| [segment](https://github.com/dbt-labs/segment)                               | [PR]() | [Release]() |
| [facebook-ads](https://github.com/dbt-labs/facebook-ads)                     | [PR]() | [Release]() |
| [stitch-utils](https://github.com/dbt-labs/stitch-utils)                     | [PR]() | [Release]() |
*
Ÿ˜õŸ 4b982e2fcdbfae827e2321101c148876
´
OEcommerce_analytics_dbt/dbt_packages/dbt_utils/.github/pull_request_template.md´resolves #

### Problem

<!---
  Describe the problem this PR is solving. What is the application state
  before this PR is merged?
-->

### Solution

<!---
  Describe the way this PR solves the above problem. Add as much detail as you
  can to help reviewers understand your changes. Include any alternatives and
  tradeoffs you considered.
-->

## Checklist
- [ ] This code is associated with an [issue](https://github.com/dbt-labs/dbt-utils/issues) which has been triaged and [accepted for development](https://docs.getdbt.com/docs/contributing/oss-expectations#pull-requests).
- [ ] I have read [the contributing guide](https://github.com/dbt-labs/dbt-utils/blob/main/CONTRIBUTING.md) and understand what's expected of me
- [ ] I have run this code in development and it appears to resolve the stated issue
- [ ] This PR includes tests, or tests are not required/relevant for this PR
- [ ] I have updated the README.md (if applicable)
*
Ÿ˜õŸ c5752ab315e8eba3c13bd7a9fb76ea88
ëÓ
;Ecommerce_analytics_dbt/dbt_packages/dbt_utils/CHANGELOG.md§Ì# Unreleased
**Full Changelog**: https://github.com/dbt-labs/dbt-utils/compare/1.4.2...main

# dbt utils v1.4.2

## What's Changed
* fix `equal_rowcount` between 2 different tables by @light-le in https://github.com/dbt-labs/dbt-utils/pull/987
* fix: return 0 in `equal_rowcount` when both models have 0 rows by @i-125 in https://github.com/dbt-labs/dbt-utils/pull/974
* fix: NULL-safe diff calculation in `equal_rowcount` by @sdebruyn in https://github.com/dbt-labs/dbt-utils/pull/1090
* fix: treat NULL group keys as ordinary groups in `equal_rowcount` by @dbeatty10 in https://github.com/dbt-labs/dbt-utils/pull/1151
* fix: fail `fewer_rows_than` when both models have 0 rows by @dbeatty10 in https://github.com/dbt-labs/dbt-utils/pull/1144
* fix: show 0 instead of NULL in `fewer_rows_than` count columns for unmatched groups by @dbeatty10 in https://github.com/dbt-labs/dbt-utils/pull/1146
* fix: treat NULL group keys as ordinary groups in `fewer_rows_than` by @dbeatty10 in https://github.com/dbt-labs/dbt-utils/pull/1152

### Bug fixes for data tests

This release causes some scenarios for the `equal_rowcount` and `equal_rowcount ` generic data tests that previously passed ‚úÖ to fail ‚ùå instead.

The previous behavior was incorrect, and the new behavior is correct instead. If this test starts failing for people, their options are to:
- change the underlying data
- [change the test `severity`](https://docs.getdbt.com/reference/resource-configs/severity?version=2) from `error` (default) to `warn`
- remove/disable the test


#### All scenarios for the `dbt_utils.equal_rowcount` generic data test

Before / After: ‚úÖ = test passes, ‚ùå = test fails, "error" = dbt errors out.

| Scenario | Before | After |
|---|---|---|
| `equal_rowcount`, groups only in one model (disjoint) | ‚úÖ | ‚ùå |
| `equal_rowcount`, no groups, other model empty | ‚úÖ | ‚ùå |
| `equal_rowcount`, `NULL` group key in both models with different counts | ‚úÖ | ‚ùå |
| `equal_rowcount`, `NULL` group key in only one model | ‚úÖ | ‚ùå |
| `equal_rowcount`, both models empty | error | ‚úÖ |
| `equal_rowcount`, `NULL` group key in both models with equal counts | ‚úÖ | ‚úÖ |


#### All scenarios for the `dbt_utils.fewer_rows_than` generic data test

| Scenario | Before | After |
|---|---|---|
| `fewer_rows_than`, ours has a group the other model lacks | ‚úÖ | ‚ùå |
| `fewer_rows_than`, no groups, ours has rows, other model empty | ‚úÖ | ‚ùå |
| `fewer_rows_than`, `NULL` group key in both models with equal counts | ‚úÖ | ‚ùå |
| `fewer_rows_than`, `NULL` group key in our model only | ‚úÖ | ‚ùå |
| `fewer_rows_than`, both models empty | error | ‚ùå |
| `fewer_rows_than`, no groups, ours empty, other has rows | ‚úÖ | ‚úÖ |
| `fewer_rows_than`, `NULL` group key in both models, ours has fewer rows | ‚úÖ | ‚úÖ |

## Under the hood / minor changes
* fix(get_single_value): route 'no rows' message through log() by @panagiotis-sourilas in https://github.com/dbt-labs/dbt-utils/pull/1113
* fix: variable name typo in haversine_distance documentation by @arijitroy003 in https://github.com/dbt-labs/dbt-utils/pull/1114
* ci: switch Snowflake integration tests to key-pair auth by @ash2shukla in https://github.com/dbt-labs/dbt-utils/pull/1121
* ci: require a label before running fork PRs by @dbeatty10 in https://github.com/dbt-labs/dbt-utils/pull/1163
* ci: test the PR's code rather than `main` branch by @dbeatty10 in https://github.com/dbt-labs/dbt-utils/pull/1164
* ci: re-enable GitHub Actions integration tests by @dbeatty10 in https://github.com/dbt-labs/dbt-utils/pull/1155
* ci: create `dbt_utils_test` database in `docker-compose` postgres service by @dbeatty10 in https://github.com/dbt-labs/dbt-utils/pull/1174
* ci: Remove disabled `create-table-of-contents` workflow by @dbeatty10 in https://github.com/dbt-labs/dbt-utils/pull/1181
* ci: Disable CircleCI in favor of GitHub Actions by @dbeatty10 in https://github.com/dbt-labs/dbt-utils/pull/1182

## New Contributors
* @panagiotis-sourilas made their first contribution in https://github.com/dbt-labs/dbt-utils/pull/1113
* @arijitroy003 made their first contribution in https://github.com/dbt-labs/dbt-utils/pull/1114
* @ash2shukla made their first contribution in https://github.com/dbt-labs/dbt-utils/pull/1121
* @light-le made their first contribution in https://github.com/dbt-labs/dbt-utils/pull/987
* @i-125 made their first contribution in https://github.com/dbt-labs/dbt-utils/pull/974

**Full Changelog**: https://github.com/dbt-labs/dbt-utils/compare/1.4.1...1.4.2

# dbt utils v1.4.1

## What's Changed
* Pass recency tests when using the `--empty` flag by @dbeatty10 in https://github.com/dbt-labs/dbt-utils/pull/1102
* fix/star-rename-casing by @fivetran-joemarkiewicz in https://github.com/dbt-labs/dbt-utils/pull/1107
* fix(star): match `rename` keys to column names case-insensitively by @nnqtruong in https://github.com/dbt-labs/dbt-utils/pull/1097

## New Contributors
* @nnqtruong made their first contribution in https://github.com/dbt-labs/dbt-utils/pull/1097

**Full Changelog**: https://github.com/dbt-labs/dbt-utils/compare/1.4.0...1.4.1

# dbt utils v1.4.0

## What's Changed
* fix(recency): handle empty tables returning NULL by @dinaatmiro in https://github.com/dbt-labs/dbt-utils/pull/1065
* ci: pin dbt-core install to 1.latest branch by @tauhid621 in https://github.com/dbt-labs/dbt-utils/pull/1091
* feature/star-unquote-alias-rename by @fivetran-joemarkiewicz in https://github.com/dbt-labs/dbt-utils/pull/1094

## New Contributors
* @dinaatmiro made their first contribution in https://github.com/dbt-labs/dbt-utils/pull/1065
* @tauhid621 made their first contribution in https://github.com/dbt-labs/dbt-utils/pull/1091

**Full Changelog**: https://github.com/dbt-labs/dbt-utils/compare/1.3.3...1.4.0

# dbt utils v1.3.3

* fix: Render relations to avoid including time filters in source_column_name by @harshvardhan-j in https://github.com/dbt-labs/dbt-utils/pull/1061
* Output '*' in union_relations when no columns are found in compile mode by @martinshjung in https://github.com/dbt-labs/dbt-utils/pull/832

## New Contributors
* @harshvardhan-j made their first contribution in https://github.com/dbt-labs/dbt-utils/pull/1061
* @martinshjung made their first contribution in https://github.com/dbt-labs/dbt-utils/pull/832

**Full Changelog**: https://github.com/dbt-labs/dbt-utils/compare/1.3.2...1.3.3

# dbt utils v1.3.0

## What's Changed

### New features

* Add `quote_identifiers` parameter to `unpivot` to handle case-sensitive column names by @error418 in https://github.com/dbt-labs/dbt-utils/pull/792

### Fixes

* Slugify handle empty strings by @dbeatty10 in https://github.com/dbt-labs/dbt-utils/pull/912
* Update `not_null_proportion` data test to use cross-database `type_numeric()` macro by @henriblancke in https://github.com/dbt-labs/dbt-utils/pull/800
* Fix `at_least_one` test when `group_by_columns` is configured by @katieclaiborne-duet in https://github.com/dbt-labs/dbt-utils/pull/922

### Documentation

* Remove "I have added an entry to CHANGELOG.md" from the PR template by @dbeatty10 in https://github.com/dbt-labs/dbt-utils/pull/903
* Add a PR checklist item for "I have read the contributing guide..." as a catch-all by @dbeatty10 in https://github.com/dbt-labs/dbt-utils/pull/905
* Simplify the PR checklist in relation to testing by @dbeatty10 in https://github.com/dbt-labs/dbt-utils/pull/907
* Remove the PR checklist items related to the type of change by @dbeatty10 in https://github.com/dbt-labs/dbt-utils/pull/909
* Align the PR description with dbt-core, dbt-adapters, etc. by @dbeatty10 in https://github.com/dbt-labs/dbt-utils/pull/911
* Contributors shouldn't edit the `CHANGELOG.md` directly anymore by @dbeatty10 in https://github.com/dbt-labs/dbt-utils/pull/916
* Contributing guide instructions for allowing commits from maintainers by @dbeatty10 in https://github.com/dbt-labs/dbt-utils/pull/917
* Link to tests that support `group_by_columns` by @dbeatty10 in https://github.com/dbt-labs/dbt-utils/pull/931
* Expand description for the `at_least_one` data test by @dbeatty10 in https://github.com/dbt-labs/dbt-utils/pull/933
* Update release instructions by @dbeatty10 in https://github.com/dbt-labs/dbt-utils/pull/942

### Under the hood

* Move profiles config to project flags by @dbeatty10 in https://github.com/dbt-labs/dbt-utils/pull/926
* Delete the old unused logo file by @anks2024 in https://github.com/dbt-labs/dbt-utils/pull/936
* Add tox by @emmyoop in https://github.com/dbt-labs/dbt-utils/pull/919

## New Contributors

* @henriblancke made their first contribution in https://github.com/dbt-labs/dbt-utils/pull/800
* @katieclaiborne-duet made their first contribution in https://github.com/dbt-labs/dbt-utils/pull/922
* @anks2024 made their first contribution in https://github.com/dbt-labs/dbt-utils/pull/936
* @error418 made their first contribution in https://github.com/dbt-labs/dbt-utils/pull/792
* @emmyoop made their first contribution in https://github.com/dbt-labs/dbt-utils/pull/919

**Full Changelog**: https://github.com/dbt-labs/dbt-utils/compare/1.2.0...1.3.0

## 1.2.1

## Fixes
- Fix Jinja list append pattern for dbt-fusion compatibility in `unique_combination_of_columns` test (#1043)
- Update `require-dbt-version` upper bound to `<3.0.0` to support dbt 2.x

**Full Changelog**: https://github.com/dbt-labs/dbt-utils/compare/1.2.0...1.2.1

# dbt utils v1.2.0

## What's Changed

### New features
- Add option to ignore columns in equality test by @brunocostalopes in https://github.com/dbt-labs/dbt-utils/pull/765
- The `equality` test now accepts an additional argument, `precision` to aide in comparing floating point numbers by @rlh1994 in https://github.com/dbt-labs/dbt-utils/pull/765

### Fixes

* `deduplicate` macro for Databricks now uses the `QUALIFY` clause, which fixes `NULL` columns issues from the default natural join logic by @graciegoheen in https://github.com/dbt-labs/dbt-utils/pull/786
* Use QUALIFY clause in `deduplicate` macro for Redshift by @yauhen-sobaleu in https://github.com/dbt-labs/dbt-utils/pull/811
* get redshift external tables by @brendan-cook-87 in https://github.com/dbt-labs/dbt-utils/pull/753
* Equality test will now raise an error when the second model has less columns than the first by @rlh1994 in https://github.com/dbt-labs/dbt-utils/pull/765

### Documentation

* Update documentation for `get_column_values()` to specify that the `order_by` argument must be expressed as an aggregate function by @bakerbryce in https://github.com/dbt-labs/dbt-utils/pull/872
* Set the correct language identifier in code blocks within the documentation by @yamotech in https://github.com/dbt-labs/dbt-utils/pull/876
* Fix typo of `not_null_proportion` in README.md by @PChambino in https://github.com/dbt-labs/dbt-utils/pull/853
* Fix failing example for `dbt_utils.deduplicate()` in README.md by @pruoff in https://github.com/dbt-labs/dbt-utils/pull/856
* Link to Haversine Distance article on Wikipedia by @dbeatty10 in https://github.com/dbt-labs/dbt-utils/pull/889

### Under the hood

* GitHub Action to close issues as stale as-needed by @dbeatty10 in https://github.com/dbt-labs/dbt-utils/pull/813
* GitHub Action to add/remove triage labels as-needed by @dbeatty10 in https://github.com/dbt-labs/dbt-utils/pull/812
* Instructions for the release process by @dbeatty10 in https://github.com/dbt-labs/dbt-utils/pull/821
* Update dev-requirements for new pip syntax by @gwenwindflower in https://github.com/dbt-labs/dbt-utils/pull/870
* Disable auto-generation of table of contents (TOC) by @dbeatty10 in https://github.com/dbt-labs/dbt-utils/pull/887
* Update tests: -> data_tests: by @graciegoheen in https://github.com/dbt-labs/dbt-utils/pull/893

## New Contributors
* @yauhen-sobaleu made their first contribution in https://github.com/dbt-labs/dbt-utils/pull/811
* @brendan-cook-87 made their first contribution in https://github.com/dbt-labs/dbt-utils/pull/753
* @gwenwindflower made their first contribution in https://github.com/dbt-labs/dbt-utils/pull/870
* @brunocostalopes made their first contribution in https://github.com/dbt-labs/dbt-utils/pull/765
* @rlh1994 made their first contribution in https://github.com/dbt-labs/dbt-utils/pull/765
* @yamotech made their first contribution in https://github.com/dbt-labs/dbt-utils/pull/876
* @PChambino made their first contribution in https://github.com/dbt-labs/dbt-utils/pull/853
* @pruoff made their first contribution in https://github.com/dbt-labs/dbt-utils/pull/856

**Full Changelog**: https://github.com/dbt-labs/dbt-utils/compare/1.1.1...1.2.0

## 1.1.2

## Fixes
- Fix Jinja list append pattern for dbt-fusion compatibility in `unique_combination_of_columns` test (#1043)
- Update `require-dbt-version` upper bound to `<3.0.0` to support dbt 2.x

**Full Changelog**: https://github.com/dbt-labs/dbt-utils/compare/1.1.1...1.1.2

# dbt utils v1.1.1
## New features
* Improve the performance of the `at_least_one` test by pruning early. This is especially helpful when running against external tables. By @joshuahuntley in https://github.com/dbt-labs/dbt-utils/pull/775
## Fixes
* Fix legacy links in README by @dbeatty10 in https://github.com/dbt-labs/dbt-utils/pull/796

# dbt utils v1.1.0
## What's Changed
### New functionality
* Safe subtract by @dchess in https://github.com/dbt-labs/dbt-utils/pull/748
* Add Databricks handler for get_table_types_sql.sql by @Harmuth94 in https://github.com/dbt-labs/dbt-utils/pull/769

### Documentation
* Typo fix by @AndrewLane in https://github.com/dbt-labs/dbt-utils/pull/738
* Removed remark about Dbt 0.9.6 as utils 1.0.0 is now the the default by @ilanbenb in https://github.com/dbt-labs/dbt-utils/pull/740
* Fix link in README by @b-per in https://github.com/dbt-labs/dbt-utils/pull/743
* Update README.md about use `where` with `accepted_range` tests by @eitsupi in https://github.com/dbt-labs/dbt-utils/pull/739
* doc: clarify that `union_relations()` uses `union all` by @owenprough-sift in https://github.com/dbt-labs/dbt-utils/pull/760
* Automatically generate TOC for utils readme by @joellabes in https://github.com/dbt-labs/dbt-utils/pull/486

### Behind the scenes
* Use CircleCI contexts for environment variables by @dbeatty10 in https://github.com/dbt-labs/dbt-utils/pull/754
* fix: #755 - add whitespace control to generate_surrogate_key macro by @akv-akv in https://github.com/dbt-labs/dbt-utils/pull/756
* Fix CI by @joellabes in https://github.com/dbt-labs/dbt-utils/pull/771

## New Contributors
* @AndrewLane made their first contribution in https://github.com/dbt-labs/dbt-utils/pull/738
* @ilanbenb made their first contribution in https://github.com/dbt-labs/dbt-utils/pull/740
* @eitsupi made their first contribution in https://github.com/dbt-labs/dbt-utils/pull/739
* @owenprough-sift made their first contribution in https://github.com/dbt-labs/dbt-utils/pull/760
* @akv-akv made their first contribution in https://github.com/dbt-labs/dbt-utils/pull/756
* @dchess made their first contribution in https://github.com/dbt-labs/dbt-utils/pull/748
* @Harmuth94 made their first contribution in https://github.com/dbt-labs/dbt-utils/pull/769

## 1.0.1

## Fixes
- Fix Jinja list append pattern for dbt-fusion compatibility in `unique_combination_of_columns` test (#1043)
- Update `require-dbt-version` upper bound to `<3.0.0` to support dbt 2.x

**Full Changelog**: https://github.com/dbt-labs/dbt-utils/compare/1.0.0...1.0.1

# dbt utils v1.0.0

## Migration Guide
The full migration guide is at https://docs.getdbt.com/guides/migration/versions/upgrading-to-dbt-utils-v1.0

## New features
- New macro `get_single_value` ([#696](https://github.com/dbt-labs/dbt-utils/pull/696))
- New macro safe_divide() ‚Äî Returns null when the denominator is 0, instead of throwing a divide-by-zero error.
- Add `not_empty_string` generic test that asserts column values are not an empty string. ([#632](https://github.com/dbt-labs/dbt-utils/issues/632), [#634](https://github.com/dbt-labs/dbt-utils/pull/634))

## Enhancements
- Implemented an optional `group_by_columns` argument across many of the generic testing macros to test for properties that only pertain to group-level or are can be more rigorously conducted at the group level. Property available in `recency`, `at_least_one`, `equal_row_count`, `fewer_rows_than`, `not_constant`, `not_null_proportion`, and `sequential` tests [#633](https://github.com/dbt-labs/dbt-utils/pull/633)
- With the addition of an on-by-default quote_identifiers flag in the star() macro, you can now disable quoting if necessary. ([#706](https://github.com/dbt-labs/dbt-utils/pull/706))

## Fixes
- `union()` now includes/excludes columns case-insensitively
- The `expression_is_true test` doesn‚Äôt output * unless storing failures, a cost improvement for BigQuery ([#683](https://github.com/dbt-labs/dbt-utils/issues/683), [#686](https://github.com/dbt-labs/dbt-utils/pull/686))
- Updated the `slugify` macro to prepend "_" to column names beginning with a number since most databases do not allow names to begin with numbers.

## Under the hood
- Remove deprecated table argument from `unpivot` ([#671](https://github.com/dbt-labs/dbt-utils/pull/671))
- Delete the deprecated identifier macro ([#672](https://github.com/dbt-labs/dbt-utils/pull/672))
- Handle deprecations in deduplicate macro ([#673](https://github.com/dbt-labs/dbt-utils/pull/673))
- Fully remove varargs usage in `surrogate_key` and `safe_add` ([#674](https://github.com/dbt-labs/dbt-utils/pull/674))
- Remove obsolete condition argument from `expression_is_true` ([#699](https://github.com/dbt-labs/dbt-utils/pull/699))
- Explicitly stating the namespace for cross-db macros so that the dispatch logic works correctly by restoring the dbt. prefix for all migrated cross-db macros ([#701](https://github.com/dbt-labs/dbt-utils/pull/701))

## Contributors:
- [@CR-Lough] (https://github.com/CR-Lough) (#706) (#696)
- [@fivetran-catfritz](https://github.com/fivetran-catfritz)
- [@crowemi](https://github.com/crowemi)
- [@SimonQuvang](https://github.com/SimonQuvang) (#701)
- [@christineberger](https://github.com/christineberger) (#624)
- [@epapineau](https://github.com/epapineau) (#634)
- [@courentin](https://github.com/courentin) (#651)
- [@zachoj10](https://github.com/zachoj10) (#692)
- [@miles170](https://github.com/miles170)
- [@emilyriederer](https://github.com/emilyriederer)
# 0.9.5
## Fixes
- Stop showing cross-db deprecation warnings for macros who have already been migrated ([#725](https://github.com/dbt-labs/dbt-utils/pull/725))

## 0.9.7

## Fixes
- Fix Jinja list append pattern for dbt-fusion compatibility in `unique_combination_of_columns` test (#1043)
- Update `require-dbt-version` upper bound to `<3.0.0` to support dbt 2.x

**Full Changelog**: https://github.com/dbt-labs/dbt-utils/compare/0.9.6...0.9.7

## 0.9.3 and 0.9.4
Rolled back due to accidental incompatibilities
# dbt-utils 0.9.2
## What's Changed
* Remove unnecessary generated new lines in `star` by @courentin in https://github.com/dbt-labs/dbt-utils/pull/651
* fix: Actually suppress `union_relations` source_column_name when passing `none` by @kmclaugh in https://github.com/dbt-labs/dbt-utils/pull/661
* Make `mutually_exclusive_ranges`' test deterministic by adding `upper_bound_column` to `order by` clause by @sfc-gh-ancoleman in https://github.com/dbt-labs/dbt-utils/pull/660
* update union_relations to use core string literal macro by @dave-connors-3 in https://github.com/dbt-labs/dbt-utils/pull/665
* Add where clause example to get_column_values documentation by @arsenkhy in https://github.com/dbt-labs/dbt-utils/pull/623

## New Contributors
* @courentin made their first contribution in https://github.com/dbt-labs/dbt-utils/pull/651
* @kmclaugh made their first contribution in https://github.com/dbt-labs/dbt-utils/pull/661
* @sfc-gh-ancoleman made their first contribution in https://github.com/dbt-labs/dbt-utils/pull/660
* @dave-connors-3 made their first contribution in https://github.com/dbt-labs/dbt-utils/pull/665
* @arsenkhy made their first contribution in https://github.com/dbt-labs/dbt-utils/pull/623

# dbt-utils 0.9.1
## Fixes
- Remove cross-db dbt_utils references by @clausherther in #650


# dbt-utils 0.9.0
## Changed functionality
* üö® (Almost all) cross-db macros are now implemented in dbt Core instead of dbt-utils. A backwards-compatibility layer remains for now and will be removed in dbt utils 1.0 later this year. Completed by @dbeatty10 and @jtcohen6 in https://github.com/dbt-labs/dbt-utils/pull/597, https://github.com/dbt-labs/dbt-utils/pull/586 and https://github.com/dbt-labs/dbt-utils/pull/615
  * See #487 for further discussion on the backstory
  * If you are a package maintainer with a dependency on these macros, prepare for their removal by switching to `{{ dbt.some_macro() }}`. Refer to [#package-ecosystem in the Community Slack](https://getdbt.slack.com/archives/CU4MRJ7QB/p1658467817852129) for further assistance
* Feature: Add option to remove the `source_column_name` on the `union_relations` macro by @christineberger in https://github.com/dbt-labs/dbt-utils/pull/624

## Fixes
* Use adapter.quote() instead of hardcoded BQ quoting for get_table_types_sql by @alla-bongard in https://github.com/dbt-labs/dbt-utils/pull/636

## Documentation
* standardize yml indentation under the 'models:' line on the README by @leoebfolsom in https://github.com/dbt-labs/dbt-utils/pull/613
* Use MADR 3.0.0 for formatting decision records by @dbeatty10 in https://github.com/dbt-labs/dbt-utils/pull/614
* Docs cleanup by @dbeatty10 in https://github.com/dbt-labs/dbt-utils/pull/620
* Add not_accepted_values to README ToC by @david-beallor in https://github.com/dbt-labs/dbt-utils/pull/646

# New Contributors
* @leoebfolsom made their first contribution in https://github.com/dbt-labs/dbt-utils/pull/613
* @christineberger made their first contribution in https://github.com/dbt-labs/dbt-utils/pull/624
* @alla-bongard made their first contribution in https://github.com/dbt-labs/dbt-utils/pull/636
* @david-beallor made their first contribution in https://github.com/dbt-labs/dbt-utils/pull/646
# dbt-utils v0.8.6

## New features
- New macros `array_append` and `array_construct` ([#595](https://github.com/dbt-labs/dbt-utils/pull/595))

## Fixes
- Use `*` in `star` macro if no columns (for SQLFluff) ([#605](https://github.com/dbt-labs/dbt-utils/issues/605), [#561](https://github.com/dbt-labs/dbt-utils/pull/561))
- Only raise error within `union_relations` for `build`/`run` sub-commands ([#606](https://github.com/dbt-labs/dbt-utils/issues/606), [#607](https://github.com/dbt-labs/dbt-utils/pull/607))

## Quality of life
- Add slugify to list of Jinja Helpers ([#602](https://github.com/dbt-labs/dbt-utils/pull/602))

## Under the hood
- Fix `make test` for running integration tests locally ([#344](https://github.com/dbt-labs/dbt-utils/issues/344), [#564](https://github.com/dbt-labs/dbt-utils/issues/564), [#591](https://github.com/dbt-labs/dbt-utils/pull/591))

## Contributors:
- [@swanjson](https://github.com/swanjson) (#561)
- [@dataders](https://github.com/dataders) (#561)
- [@epapineau](https://github.com/epapineau) (#583)
- [@graciegoheen](https://github.com/graciegoheen) (#595)
- [@jeremyyeo](https://github.com/jeremyyeo) (#606)

# dbt-utils v0.8.5
## üö® deduplicate ([#542](https://github.com/dbt-labs/dbt-utils/pull/542), [#548](https://github.com/dbt-labs/dbt-utils/pull/548))

The call signature of `deduplicate` has changed. The previous call signature is marked as deprecated and will be removed in the next minor version.

- The `group_by` argument is now deprecated and replaced by `partition_by`.
- The `order_by` argument is now required.
- The `relation_alias` argument has been removed as the macro now supports `relation` as a string directly. If you were using `relation_alias` to point to a CTE previously then you can now pass the alias directly to `relation`.

Before:
```sql
{% macro deduplicate(relation, group_by, order_by=none, relation_alias=none) -%}
...
{% endmacro %}
```

After:
```sql
{% macro deduplicate(relation, partition_by, order_by) -%}
...
{% endmacro %}
```

## New features
- Add an optional `where` clause parameter to `get_column_values()` to filter values returned ([#511](https://github.com/dbt-labs/dbt-utils/issues/511), [#583](https://github.com/dbt-labs/dbt-utils/pull/583))
- Add `where` parameter to `union_relations` macro ([#554](https://github.com/dbt-labs/dbt-utils/pull/554))
- Add Postgres specific implementation of `deduplicate()` ([#548](https://github.com/dbt-labs/dbt-utils/pull/548))
- Add Snowflake specific implementation of `deduplicate()` ([#543](https://github.com/dbt-labs/dbt-utils/issues/543), [#548](https://github.com/dbt-labs/dbt-utils/pull/548))

## Fixes
- Fix `union_relations` `source_column_name` none option.
- Enable a negative part_number for `split_part()` ([#557](https://github.com/dbt-labs/dbt-utils/issues/557), [#559](https://github.com/dbt-labs/dbt-utils/pull/559))
- Make `exclude` case insensitive for `union_relations()` ([#578](https://github.com/dbt-labs/dbt-utils/issues/557), [#587](https://github.com/dbt-labs/dbt-utils/issues/587))

## Quality of life
- Documentation about listagg macro ([#544](https://github.com/dbt-labs/dbt-utils/issues/544), [#560](https://github.com/dbt-labs/dbt-utils/pull/560))
- Fix links to macro section in table of contents ([#555](https://github.com/dbt-labs/dbt-utils/pull/555))
- Use the ADR (Architectural Design Record) pattern for documenting significant decisions ([#573](https://github.com/dbt-labs/dbt-utils/pull/573))
- Contributing guide ([#574](https://github.com/dbt-labs/dbt-utils/pull/574))
- Add better documentation for `deduplicate()` ([#542](https://github.com/dbt-labs/dbt-utils/pull/542), [#548](https://github.com/dbt-labs/dbt-utils/pull/548))

## Under the hood
- Fail integration tests appropriately ([#540](https://github.com/dbt-labs/dbt-utils/issues/540), [#545](https://github.com/dbt-labs/dbt-utils/pull/545))
- Upgrade CircleCI postgres convenience image ([#584](https://github.com/dbt-labs/dbt-utils/issues/584), [#585](https://github.com/dbt-labs/dbt-utils/pull/585))
- Run test for `deduplicate` ([#579](https://github.com/dbt-labs/dbt-utils/issues/579), [#580](https://github.com/dbt-labs/dbt-utils/pull/580))
- Reduce warnings when executing integration tests ([#558](https://github.com/dbt-labs/dbt-utils/issues/558), [#581](https://github.com/dbt-labs/dbt-utils/pull/581))
- Framework for functional testing using `pytest` ([#588](https://github.com/dbt-labs/dbt-utils/pull/588))

## Contributors:
- [@graciegoheen](https://github.com/graciegoheen) (#560)
- [@judahrand](https://github.com/judahrand) (#548)
- [@clausherther](https://github.com/clausherther) (#555)
- [@LewisDavies](https://github.com/LewisDavies) (#554)
- [@epapineau](https://github.com/epapineau) (#583)
- [@b-per](https://github.com/b-per) (#559)
- [@dbeatty10](https://github.com/dbeatty10), [@jeremyyeo](https://github.com/jeremyyeo) (#587)

# dbt-utils v0.8.4
## Fixes
- Change from quotes to backticks for BQ ([#536](https://github.com/dbt-labs/dbt-utils/issues/536), [#537](https://github.com/dbt-labs/dbt-utils/pull/537))

# dbt-utils v0.8.3
## New features
- A macro for deduplicating data, `deduplicate()` ([#335](https://github.com/dbt-labs/dbt-utils/issues/335), [#512](https://github.com/dbt-labs/dbt-utils/pull/512))
- A cross-database implementation of `listagg()` ([#530](https://github.com/dbt-labs/dbt-utils/pull/530))
- A new macro to get the columns in a relation as a list, `get_filtered_columns_in_relation()`. This is similar to the `star()` macro, but creates a Jinja list instead of a comma-separated string. ([#516](https://github.com/dbt-labs/dbt-utils/pull/516))

## Fixes
- `get_column_values()` once more raises an error when the model doesn't exist and there is no default provided ([#531](https://github.com/dbt-labs/dbt-utils/issues/531), [#533](https://github.com/dbt-labs/dbt-utils/pull/533))
- `get_column_values()` raises an error when used with an ephemeral model, instead of getting stuck in a compilation loop ([#358](https://github.com/dbt-labs/dbt-utils/issues/358), [#518](https://github.com/dbt-labs/dbt-utils/pull/518))
- BigQuery materialized views work correctly with `get_relations_by_pattern()` ([#525](https://github.com/dbt-labs/dbt-utils/pull/525))

## Quality of life
- Updated references to 'schema test' in project file structure and documentation ([#485](https://github.com/dbt-labs/dbt-utils/issues/485), [#521](https://github.com/dbt-labs/dbt-utils/pull/521))
- `date_trunc()` and `datediff()` default macros now have whitespace control to assist with linting and readability [#529](https://github.com/dbt-labs/dbt-utils/pull/529)
- `star()` no longer raises an error during SQLFluff linting ([#506](https://github.com/dbt-labs/dbt-utils/issues/506), [#532](https://github.com/dbt-labs/dbt-utils/pull/532))

## Contributors:
- [@judahrand](https://github.com/judahrand) (#512)
- [@b-moynihan](https://github.com/b-moynihan) (#521)
- [@sunriselong](https://github.com/sunriselong) (#529)
- [@jpmmcneill](https://github.com/jpmmcneill) (#533)
- [@KamranAMalik](https://github.com/KamranAMalik) (#532)
- [@graciegoheen](https://github.com/graciegoheen) (#530)
- [@luisleon90](https://github.com/luisleon90) (#525)
- [@epapineau](https://github.com/epapineau) (#518)
- [@patkearns10](https://github.com/patkearns10) (#516)

# dbt-utils v0.8.2
## Fixes
- Fix union_relations error from [#473](https://github.com/dbt-labs/dbt-utils/pull/473) when no include/exclude parameters are provided ([#505](https://github.com/dbt-labs/dbt-utils/issues/505), [#509](https://github.com/dbt-labs/dbt-utils/pull/509))

# dbt-utils v0.8.1
## New features
- A cross-database implementation of `any_value()` ([#497](https://github.com/dbt-labs/dbt-utils/issues/497), [#501](https://github.com/dbt-labs/dbt-utils/pull/501))
- A cross-database implementation of `bool_or()` ([#504](https://github.com/dbt-labs/dbt-utils/pull/504))

## Under the hood
- also ignore `dbt_packages/` directory [#463](https://github.com/dbt-labs/dbt-utils/pull/463)
- Remove block comments to make date_spine macro compatible with the Athena connector ([#462](https://github.com/dbt-labs/dbt-utils/pull/462))

## Fixes
- `type_timestamp` macro now explicitly casts postgres and redshift warehouse timestamp data types as `timestamp without time zone`, to be consistent with Snowflake behaviour (`timestamp_ntz`).
- `union_relations` macro will now raise an exception if the use of `include` or `exclude` results in no columns ([#473](https://github.com/dbt-labs/dbt-utils/pull/473), [#266](https://github.com/dbt-labs/dbt-utils/issues/266)).
- `get_relations_by_pattern()` works with foreign data wrappers on Postgres again. ([#357](https://github.com/dbt-labs/dbt-utils/issues/357), [#476](https://github.com/dbt-labs/dbt-utils/pull/476))
- `star()` will only alias columns if a prefix/suffix is provided, to allow the unmodified output to still be used in `group by` clauses etc. [#468](https://github.com/dbt-labs/dbt-utils/pull/468)
- The `sequential_values` test is now compatible with quoted columns [#479](https://github.com/dbt-labs/dbt-utils/pull/479)
- `pivot()` escapes values containing apostrophes [#503](https://github.com/dbt-labs/dbt-utils/pull/503)

## Contributors:
- [grahamwetzler](https://github.com/grahamwetzler) (#473)
- [Aesthet](https://github.com/Aesthet) (#476)
- [Kamitenshi](https://github.com/Kamitenshi) (#462)
- [nickperrott](https://github.com/nickperrott) (#468)
- [jelstongreen](https://github.com/jelstongreen) (#468)
- [armandduijn](https://github.com/armandduijn) (#479)
- [mdutoo](https://github.com/mdutoo) (#503)

# dbt-utils v0.8.0
## üö® Breaking changes
- dbt ONE POINT OH is here! This version of dbt-utils requires _any_ version (minor and patch) of v1, which means far less need for compatibility releases in the future.
- The partition column in the `mutually_exclusive_ranges` test is now always called `partition_by_col`. This enables compatibility with `--store-failures` when multiple columns are concatenated together. If you have models built on top of the failures table, update them to reflect the new column name. ([#423](https://github.com/dbt-labs/dbt-utils/issues/423), [#430](https://github.com/dbt-labs/dbt-utils/pull/430))

## Contributors:
- [codigo-ergo-sum](https://github.com/codigo-ergo-sum) (#430)

# dbt-utils 0.7.5
üö® This is a compatibility release in preparation for `dbt-core` v1.0.0 (üéâ). Projects using dbt-utils 0.7.4 with dbt-core v1.0.0 can expect to see a deprecation warning. This will be resolved in dbt_utils v0.8.0.

## Fixes
- Regression in `get_column_values()` where the default would not be respected if the model didn't exist. ([#444](https://github.com/dbt-labs/dbt-utils/issues/444), [#448](https://github.com/dbt-labs/dbt-utils/pull/448))

## Under the hood
- get_url_host() macro now correctly handles URLs beginning with android-app:// (#426)

## Contributors:
- [foundinblank](https://github.com/foundinblank)

# dbt-utils v0.7.4
## Fixes
- `get_column_values()` now works correctly with mixed-quoting styles on Snowflake ([#424](https://github.com/dbt-labs/dbt-utils/issues/424), [#440](https://github.com/dbt-labs/dbt-utils/pull/440))
- Remove extra semicolon in `insert_by_period` materialization that was causing errors ([#439](https://github.com/dbt-labs/dbt-utils/pull/439))
- Swap `limit 0` out for `{{ limit_zero() }}` on the `slugify()` tests to allow for compatibility with [tsql-utils](https://github.com/dbt-msft/tsql-utils) ([#437](https://github.com/dbt-labs/dbt-utils/pull/437))

## Contributors:
- [sean-rose](https://github.com/sean-rose)
- [@swanderz](https://github.com/swanderz)


# dbt-utils v0.7.4b1
:rotating_light:üö® We have renamed the `master` branch to `main`. If you have a local version of `dbt-utils`, you will need to update to the new branch. See the [GitHub docs](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-branches-in-your-repository/renaming-a-branch#updating-a-local-clone-after-a-branch-name-changes) for more details.

## Under the hood
- Bump `require-dbt-version` to have an upper bound of `'<=1.0.0'`.
- Url link fixes within the README for `not_constant`, `dateadd`, `datediff` and updated the header `Logger` to `Jinja Helpers`. ([#431](https://github.com/dbt-labs/dbt-utils/pull/431))
- Fully qualified a `cte_name.*` in the `equality` test to avoid an Exasol error ([#420](https://github.com/dbt-labs/dbt-utils/pull/420))
- `get_url_host()` macro now correctly handles URLs beginning with `android-app://` ([#426](https://github.com/dbt-labs/dbt-utils/pull/426))

## Contributors:
- [joemarkiewicz](https://github.com/fivetran-joemarkiewicz)
- [TimoKruth](https://github.com/TimoKruth)
- [foundinblank](https://github.com/foundinblank)

# dbt-utils v0.7.3

## Under the hood

- Fix bug introduced in 0.7.2 in dbt_utils.star which could cause the except argument to drop columns that were not explicitly specified ([#418](https://github.com/dbt-labs/dbt-utils/pull/418))
- Remove deprecated argument from not_null_proportion ([#416](https://github.com/dbt-labs/dbt-utils/pull/416))
- Change final select statement in not_null_proportion to avoid false positive failures ([#416](https://github.com/dbt-labs/dbt-utils/pull/416))

# dbt-utils v0.7.2

## Features

- Add `not_null_proportion` generic test that allows the user to specify the minimum (`at_least`) tolerated proportion (e.g., `0.95`) of non-null values ([#411](https://github.com/dbt-labs/dbt-utils/pull/411))


## Under the hood
- Allow user to provide any case type when defining the `exclude` argument in `dbt_utils.star()` ([#403](https://github.com/dbt-labs/dbt-utils/pull/403))
- Log whole row instead of just column name in 'accepted_range' generic test to allow better visibility into failures ([#413](https://github.com/dbt-labs/dbt-utils/pull/413))
- Use column name to group in 'get_column_values ' to allow better cross db functionality ([#407](https://github.com/dbt-labs/dbt-utils/pull/407))

# dbt-utils v0.7.1

## Under the hood

- Declare compatibility with dbt v0.21.0, which has no breaking changes for this package ([#398](https://github.com/dbt-labs/dbt-utils/pull/398))


# dbt-utils v0.7.0
## Breaking changes

### üö® New dbt version

dbt v0.20.0 or greater is required for this release. If you are not ready to upgrade, consider using a previous release of this package.

In accordance with the version upgrade, this package release includes breaking changes to:
- Generic (schema) tests
- `dispatch` functionality

### üö® get_column_values
The order of (optional) arguments has changed in the `get_column_values` macro.

Before:
```sql
{% macro get_column_values(table, column, order_by='count(*) desc', max_records=none, default=none) -%}
...
{% endmacro %}
```

After:
```sql
{% macro get_column_values(table, column, max_records=none, default=none) -%}
...
{% endmacro %}
```
If you were relying on the position to match up your optional arguments, this may be a breaking change ‚Äî in general, we recommend that you explicitly declare any optional arguments (if not all of your arguments!)
```sql
-- before: This works on previous version of dbt-utils, but on 0.7.0, the `50` would be passed through as the `order_by` argument
{% set payment_methods = dbt_utils.get_column_values(
        ref('stg_payments'),
        'payment_method',
        50
) %}

-- after
{% set payment_methods = dbt_utils.get_column_values(
        ref('stg_payments'),
        'payment_method',
        max_records=50
) %}
```

## Features
* Add new argument, `order_by`, to `get_column_values` (code originally in [#289](https://github.com/dbt-labs/dbt-utils/pull/289/) from [@clausherther](https://github.com/clausherther), merged via [#349](https://github.com/dbt-labs/dbt-utils/pull/349/))
* Add `slugify` macro, and use it in the pivot macro. :rotating_light: This macro uses the `re` module, which is only available in dbt v0.19.0+. As a result, this feature introduces a breaking change. ([#314](https://github.com/dbt-labs/dbt-utils/pull/314))
* Add `not_null_proportion` generic test that allows the user to specify the minimum (`at_least`) tolerated proportion (e.g., `0.95`) of non-null values

## Under the hood
* Update the default implementation of concat macro to use `||` operator ([#373](https://github.com/dbt-labs/dbt-utils/pull/314) from [@ChristopheDuong](https://github.com/ChristopheDuong)). Note this may be a breaking change for adapters that support `concat()` but not `||`, such as Apache Spark.
- Use `power()` instead of `pow()` in `generate_series()` and `haversine_distance()` as they are synonyms in most SQL dialects, but some dialects only have `power()` ([#354](https://github.com/dbt-labs/dbt-utils/pull/354) from [@swanderz](https://github.com/swanderz))
- Make `get_column_values` return the default value passed as a parameter instead of an empty string before compilation ([#304](https://github.com/dbt-labs/dbt-utils/pull/386) from [@jmriego](https://github.com/jmriego)

# dbt-utils v0.6.6

## Fixes

- make `sequential_values` generic test use `dbt_utils.type_timestamp()` to allow for compatibility with db's without timestamp data type. [#376](https://github.com/dbt-labs/dbt-utils/pull/376) from [@swanderz](https://github.com/swanderz)

# dbt-utils v0.6.5
## Features
* Add new `accepted_range` test ([#276](https://github.com/dbt-labs/dbt-utils/pull/276) [@joellabes](https://github.com/joellabes))
* Make `expression_is_true` work as a column test (code originally in [#226](https://github.com/dbt-labs/dbt-utils/pull/226/) from [@elliottohara](https://github.com/elliottohara), merged via [#313](https://github.com/dbt-labs/dbt-utils/pull/313/))
* Add new generic test, `not_accepted_values` ([#284](https://github.com/dbt-labs/dbt-utils/pull/284) [@JavierMonton](https://github.com/JavierMonton))
* Support a new argument, `zero_length_range_allowed` in the `mutually_exclusive_ranges` test ([#307](https://github.com/dbt-labs/dbt-utils/pull/307) [@zemekeneng](https://github.com/zemekeneng))
* Add new generic test, `sequential_values` ([#318](https://github.com/dbt-labs/dbt-utils/pull/318), inspired by [@hundredwatt](https://github.com/hundredwatt))
* Support `quarter` in the `postgres__last_day` macro ([#333](https://github.com/dbt-labs/dbt-utils/pull/333/files) [@seunghanhong](https://github.com/seunghanhong))
* Add new argument, `unit`, to `haversine_distance` ([#340](https://github.com/dbt-labs/dbt-utils/pull/340) [@bastienboutonnet](https://github.com/bastienboutonnet))
* Add new generic test, `fewer_rows_than` (code originally in [#221](https://github.com/dbt-labs/dbt-utils/pull/230/) from [@dmarts](https://github.com/dmarts), merged via [#343](https://github.com/dbt-labs/dbt-utils/pull/343/))

## Fixes
* Handle booleans gracefully in the unpivot macro ([#305](https://github.com/dbt-labs/dbt-utils/pull/305) [@avishalom](https://github.com/avishalom))
* Fix a bug in `get_relation_by_prefix` that happens with Snowflake external tables. Now the macro will retrieve tables that match the prefix which are external tables ([#351](https://github.com/dbt-labs/dbt-utils/pull/351))
* Fix `cardinality_equality` test when the two tables' column names differed ([#334](https://github.com/dbt-labs/dbt-utils/pull/334) [@joellabes](https://github.com/joellabes))

## Under the hood
* Fix Markdown formatting for hub rendering ([#336](https://github.com/dbt-labs/dbt-utils/issues/350) [@coapacetic](https://github.com/coapacetic))
* Reorder readme and improve docs

# dbt-utils v0.6.4

### Fixes
- Fix `insert_by_period` to support `dbt v0.19.0`, with backwards compatibility for earlier versions ([#319](https://github.com/dbt-labs/dbt-utils/pull/319), [#320](https://github.com/dbt-labs/dbt-utils/pull/320))

### Under the hood
- Speed up CI via threads, workflows ([#315](https://github.com/dbt-labs/dbt-utils/pull/315), [#316](https://github.com/dbt-labs/dbt-utils/pull/316))
- Fix `equality` test when used with ephemeral models + explicit column set ([#321](https://github.com/dbt-labs/dbt-utils/pull/321))
- Fix `get_query_results_as_dict` integration test with consistent ordering ([#322](https://github.com/dbt-labs/dbt-utils/pull/322))
- All macros are now properly dispatched, making it possible for non-core adapters to implement a shim package for dbt-utils ([#312](https://github.com/dbt-labs/dbt-utils/pull/312)) Thanks [@chaerinlee1](https://github.com/chaerinlee1) and [@swanderz](https://github.com/swanderz)
- Small, non-breaking changes to accomodate TSQL (can't group by column number references, no real TRUE/FALSE values, aggregation CTEs need named columns) ([#310](https://github.com/dbt-labs/dbt-utils/pull/310)) Thanks [@swanderz](https://github.com/swanderz)
- Make `get_relations_by_pattern` and `get_relations_by_prefix` more powerful by returning `relation.type` ([#323](https://github.com/dbt-labs/dbt-utils/pull/323))

# dbt-utils v0.6.3

- Bump `require-dbt-version` to `[">=0.18.0", "<0.20.0"]` to support dbt v0.19.0 ([#308](https://github.com/dbt-labs/dbt-utils/pull/308), [#309](https://github.com/dbt-labs/dbt-utils/pull/309))

# dbt-utils v0.6.2

## Fixes
- Fix the logic in `get_tables_by_pattern_sql` to ensure non-default arguments are respected ([#279](https://github.com/dbt-labs/dbt-utils/pull/279))


# dbt-utils v0.6.1

## Fixes
- Fix the logic in `get_tables_by_pattern_sql` for matching a schema pattern on BigQuery ([#275](https://github.com/dbt-labs/dbt-utils/pull/275/))

# dbt-utils v0.6.0

## Breaking changes
- :rotating_light: dbt v0.18.0 or greater is required for this release. If you are not ready to upgrade, consider using a previous release of this package
- :rotating_light: The `get_tables_by_prefix`, `union_tables` and `get_tables_by_pattern` macros have been removed

## Migration instructions
- Upgrade your dbt project to v0.18.0 using [these instructions](https://discourse.getdbt.com/t/prerelease-v0-18-0-marian-anderson/1545).
- Upgrade your `packages.yml` file to use version `0.6.0` of this package. Run `dbt clean` and `dbt deps`.
- If your project uses the `get_tables_by_prefix` macro, replace it with `get_relations_by_prefix`. All arguments have retained the same name.
- If your project uses the `union_tables` macro, replace it with `union_relations`. While the order of arguments has stayed consistent, the `tables` argument has been renamed to `relations`. Further, the default value for the `source_column_name` argument has changed from `'_dbt_source_table'` to `'_dbt_source_relation'` ‚Äî you may want to explicitly define this argument to avoid breaking changes.

```sql
-- before:
{{ dbt_utils.union_tables(
    tables=[ref('my_model'), source('my_source', 'my_table')],
    exclude=["_loaded_at"]
) }}

-- after:
{{ dbt_utils.union_relations(
    relations=[ref('my_model'), source('my_source', 'my_table')],
    exclude=["_loaded_at"],
    source_column_name='_dbt_source_table'
) }}
```
- If your project uses the `get_tables_by_pattern` macro, replace it with `get_tables_by_pattern_sql` ‚Äî all arguments are consistent.

## Features

* Switch usage of `adapter_macro` to `adapter.dispatch`, and define `dbt_utils_dispatch_list`,
enabling users of community-supported database plugins to add or override macro implementations
specific to their database ([#267](https://github.com/dbt-labs/dbt-utils/pull/267))
* Use `add_ephemeral_prefix` instead of hard-coding a string literal, to support
database adapters that use different prefixes ([#267](https://github.com/dbt-labs/dbt-utils/pull/267))
* Implement a quote_columns argument in the unique_combination_of_columns generic test ([#270](https://github.com/dbt-labs/dbt-utils/pull/270) [@JoshuaHuntley](https://github.com/JoshuaHuntley))

## Quality of life
* Remove deprecated macros `get_tables_by_prefix` and `union_tables` ([#268](https://github.com/dbt-labs/dbt-utils/pull/268))
* Remove `get_tables_by_pattern` macro, which is equivalent to the `get_tables_by_pattern_sql` macro (the latter has a more logical name) ([#268](https://github.com/dbt-labs/dbt-utils/pull/268))

# dbt-utils v0.5.1

## Quality of life
* Improve release process, and fix tests ([#251](https://github.com/dbt-labs/dbt-utils/pull/251))
* Make deprecation warnings more useful ([#258](https://github.com/dbt-labs/dbt-utils/pull/258) [@tayloramurphy](https://github.com/tayloramurphy))
* Add more docs for `date_spine` ([#265](https://github.com/dbt-labs/dbt-utils/pull/265) [@calvingiles](https://github.com/calvingiles))
*
Ÿ˜õŸ f9f8bf2a91b9e5dffe30ee3a38d1eeb8
¢:
>Ecommerce_analytics_dbt/dbt_packages/dbt_utils/CONTRIBUTING.md≥9# Contributing to `dbt-utils`

`dbt-utils` is open source software. It is what it is today because community members have opened issues, provided feedback, and [contributed to the knowledge loop](https://www.getdbt.com/dbt-labs/values/). Whether you are a seasoned open source contributor or a first-time committer, we welcome and encourage you to contribute code, documentation, ideas, or problem statements to this project.

Remember: all PRs (apart from cosmetic fixes like typos) should be [associated with an issue](https://docs.getdbt.com/docs/contributing/oss-expectations#pull-requests).

1. [About this document](#about-this-document)
1. [Getting the code](#getting-the-code)
1. [Setting up an environment](#setting-up-an-environment)
1. [Implementation guidelines](#implementation-guidelines)
1. [Testing dbt-utils](#testing)
1. [Adding CHANGELOG Entry](#adding-changelog-entry)
1. [Submitting a Pull Request](#submitting-a-pull-request)

Enable greater collaboration by selecting ["Allow edits from maintainers"](https://docs.github.com/en/pull-requests/collaborating-with-pull-requests/working-with-forks/allowing-changes-to-a-pull-request-branch-created-from-a-fork#enabling-repository-maintainer-permissions-on-existing-pull-requests) which will allow commits on your PR branch.

## About this document

There are many ways to contribute to the ongoing development of `dbt-utils`, such as by participating in discussions and issues. We encourage you to first read our higher-level document: ["Expectations for Open Source Contributors"](https://docs.getdbt.com/docs/contributing/oss-expectations).

The rest of this document serves as a more granular guide for contributing code changes to `dbt-utils` (this repository). It is not intended as a guide for using `dbt-utils`, and some pieces assume a level of familiarity with Python development (virtualenvs, `pip`, etc). Specific code snippets in this guide assume you are using macOS or Linux and are comfortable with the command line.

### Notes

- **CLA:** Please note that anyone contributing code to `dbt-utils` must sign the [Contributor License Agreement](https://docs.getdbt.com/docs/contributor-license-agreements). If you are unable to sign the CLA, the `dbt-utils` maintainers will unfortunately be unable to merge any of your Pull Requests. We welcome you to participate in discussions, open issues, and comment on existing ones.
- **Branches:** All pull requests from community contributors should target the `main` branch (default). If the change is needed as a patch for a version of `dbt-utils` that has already been released (or is already a release candidate), a maintainer will backport the changes in your PR to the relevant branch.

## Getting the code

### Installing git

You will need `git` in order to download and modify the `dbt-utils` source code. On macOS, the best way to download git is to just install [Xcode](https://developer.apple.com/support/xcode/).

### External contributors

If you are not a member of the `dbt-labs` GitHub organization, you can contribute to `dbt-utils` by forking the `dbt-utils` repository. For a detailed overview on forking, check out the [GitHub docs on forking](https://help.github.com/en/articles/fork-a-repo). In short, you will need to:

1. Fork the `dbt-utils` repository
2. Clone your fork locally
3. Check out a new branch for your proposed changes
4. Push changes to your fork
5. Open a pull request against `dbt-labs/dbt-utils` from your forked repository

### dbt Labs contributors

If you are a member of the `dbt-labs` GitHub organization, you will have push access to the `dbt-utils` repo. Rather than forking `dbt-utils` to make your changes, just clone the repository, check out a new branch, and push directly to that branch.

## Setting up an environment

There are some tools that will be helpful to you in developing locally. While this is the list relevant for `dbt-utils` development, many of these tools are used commonly across open-source python projects.

### Tools

These are the tools used in `dbt-utils` development and testing:
- [`make`](https://users.cs.duke.edu/~ola/courses/programming/Makefiles/Makefiles.html) to run multiple setup or test steps in combination. Don't worry too much, nobody _really_ understands how `make` works, and our Makefile aims to be super simple.
- [GitHub Actions](https://docs.github.com/en/actions) for automating tests and checks, once a PR is pushed to the `dbt-utils` repository

A deep understanding of these tools in not required to effectively contribute to `dbt-utils`, but we recommend checking out the attached documentation if you're interested in learning more about each one.

## Implementation guidelines

Ensure that changes will work on "non-core" adapters by:
- dispatching any new macro(s) so non-core adapters can also use them (e.g. [the `star()` source](https://github.com/dbt-labs/dbt-utils/blob/main/macros/sql/star.sql))
- using the `limit_zero()` macro in place of the literal string: `limit 0`
- using [`type_*` macros](https://docs.getdbt.com/reference/dbt-jinja-functions/cross-database-macros#data-type-functions) instead of explicit datatypes (e.g. [`type_timestamp()`](https://docs.getdbt.com/reference/dbt-jinja-functions/cross-database-macros#type_timestamp) instead of `TIMESTAMP`

## Testing

Once you're able to manually test that your code change is working as expected, it's important to run existing automated tests, as well as adding some new ones. These tests will ensure that:
- Your code changes do not unexpectedly break other established functionality
- Your code changes can handle all known edge cases
- The functionality you're adding will _keep_ working in the future

See here for details for running existing integration tests and adding new ones:
- [integration_tests/README.md](integration_tests/README.md)

## Adding CHANGELOG Entry

We use [automatically generated release notes](https://docs.github.com/en/repositories/releasing-projects-on-github/automatically-generated-release-notes) to generate `CHANGELOG` entries. **Note:** Do not edit the `CHANGELOG.md` directly. Your modifications will be lost.

You don't need to worry about which `dbt-utils` version your change will go into. Just create the changelog entry at the top of CHANGELOG.md and open your PR against the `main` branch. All merged changes will be included in the next minor version of `dbt-utils`. The maintainers _may_ choose to "backport" specific changes in order to patch older minor versions. In that case, a maintainer will take care of that backport after merging your PR, before releasing the new version of `dbt-utils`.

## Submitting a Pull Request

A `dbt-utils` maintainer will review your PR. They may suggest code revision for style or clarity, or request that you add unit or integration test(s). These are good things! We believe that, with a little bit of help, anyone can contribute high-quality code.

Automated tests run via GitHub Actions. If you're a first-time contributor, all tests (including code checks and unit tests) will require a maintainer to approve. Changes in the `dbt-utils` repository trigger integration tests.

Once all tests are passing and your PR has been approved, a `dbt-utils` maintainer will merge your changes into the active development branch. And that's it! Happy developing :tada:
*
Ÿ˜õŸ 563b5ca05ec1a42c33879cf5b3b4b7b5
™ç
8Ecommerce_analytics_dbt/dbt_packages/dbt_utils/README.md¿åThis [dbt](https://github.com/dbt-labs/dbt) package contains macros that can be (re)used across dbt projects.

## Installation Instructions

Check [dbt Hub](https://hub.getdbt.com/dbt-labs/dbt_utils/latest/) for the latest installation instructions, or [read the docs](https://docs.getdbt.com/docs/package-management) for more information on installing packages.

----

<!--This table of contents is automatically generated. Any manual changes between the ts and te tags will be overridden!-->
<!--ts-->
- [Installation Instructions](#installation-instructions)
- [Generic Tests](#generic-tests)
  - [equal\_rowcount (source)](#equal_rowcount-source)
  - [fewer\_rows\_than (source)](#fewer_rows_than-source)
  - [equality (source)](#equality-source)
  - [expression\_is\_true (source)](#expression_is_true-source)
  - [recency (source)](#recency-source)
  - [at\_least\_one (source)](#at_least_one-source)
  - [not\_constant (source)](#not_constant-source)
  - [not\_empty\_string (source)](#not_empty_string-source)
  - [cardinality\_equality (source)](#cardinality_equality-source)
  - [not\_null\_proportion (source)](#not_null_proportion-source)
  - [not\_accepted\_values (source)](#not_accepted_values-source)
  - [relationships\_where (source)](#relationships_where-source)
  - [mutually\_exclusive\_ranges (source)](#mutually_exclusive_ranges-source)
  - [sequential\_values (source)](#sequential_values-source)
  - [unique\_combination\_of\_columns (source)](#unique_combination_of_columns-source)
  - [accepted\_range (source)](#accepted_range-source)
  - [Grouping in tests](#grouping-in-tests)
- [Macros](#macros)
- [Introspective macros](#introspective-macros)
  - [get\_column\_values (source)](#get_column_values-source)
  - [get\_filtered\_columns\_in\_relation (source)](#get_filtered_columns_in_relation-source)
  - [get\_relations\_by\_pattern (source)](#get_relations_by_pattern-source)
  - [get\_relations\_by\_prefix (source)](#get_relations_by_prefix-source)
  - [get\_query\_results\_as\_dict (source)](#get_query_results_as_dict-source)
  - [get\_single\_value (source)](#get_single_value-source)
- [SQL generators](#sql-generators)
  - [date\_spine (source)](#date_spine-source)
  - [deduplicate (source)](#deduplicate-source)
  - [haversine\_distance (source)](#haversine_distance-source)
  - [group\_by (source)](#group_by-source)
  - [star (source)](#star-source)
  - [union\_relations (source)](#union_relations-source)
  - [generate\_series (source)](#generate_series-source)
  - [generate\_surrogate\_key (source)](#generate_surrogate_key-source)
  - [safe\_add (source)](#safe_add-source)
  - [safe\_divide (source)](#safe_divide-source)
  - [safe\_subtract (source)](#safe_subtract-source)
  - [pivot (source)](#pivot-source)
  - [unpivot (source)](#unpivot-source)
  - [width\_bucket (source)](#width_bucket-source)
- [Web macros](#web-macros)
  - [get\_url\_parameter (source)](#get_url_parameter-source)
  - [get\_url\_host (source)](#get_url_host-source)
  - [get\_url\_path (source)](#get_url_path-source)
- [Cross-database macros](#cross-database-macros)
- [Jinja Helpers](#jinja-helpers)
  - [pretty\_time (source)](#pretty_time-source)
  - [pretty\_log\_format (source)](#pretty_log_format-source)
  - [log\_info (source)](#log_info-source)
  - [slugify (source)](#slugify-source)
- [Materializations](#materializations)
  - [insert\_by\_period](#insert_by_period)
- [Reporting bugs and contributing code](#reporting-bugs-and-contributing-code)
- [Dispatch macros](#dispatch-macros)
- [Getting started with dbt](#getting-started-with-dbt)
- [Code of Conduct](#code-of-conduct)

<!-- Created by https://github.com/ekalinin/github-markdown-toc -->
<!-- Added by: runner, at: Thu Feb  9 00:20:43 UTC 2023 -->

<!--te-->
----

## Generic Tests

> [!NOTE]  
> The recommended approach going forward is to nest all test arguments under `arguments:` if you use dbt Core 1.10.6 or higher. ([see information](https://docs.getdbt.com/reference/global-configs/behavior-changes#generic-test-arguments-property) on the `require_generic_test_arguments_property` flag).
> 
> - If you use dbt Core < 1.10.6, remove the `arguments:` key from the examples below and list the actual test arguments directly under the test
> - If you use dbt Core >= 1.10.6 you can set the test arguments under `arguments:` like in the examples, or at the top level
> - If you use Fusion, the `arguments:` key must be used

### equal_rowcount ([source](macros/generic_tests/equal_rowcount.sql))

Asserts that two relations have the same number of rows.

**Usage:**

```yaml
version: 2

models:
  - name: model_name
    tests:
      - dbt_utils.equal_rowcount:
          arguments:
            compare_model: ref('other_table_name')

```

This test supports the `group_by_columns` parameter; see [Grouping in tests](#grouping-in-tests) for details.

### fewer_rows_than ([source](macros/generic_tests/fewer_rows_than.sql))

Asserts that the respective model has fewer rows than the model being compared.

Usage:

```yaml
version: 2

models:
  - name: model_name
    tests:
      - dbt_utils.fewer_rows_than:
          arguments:
            compare_model: ref('other_table_name')
```

This test supports the `group_by_columns` parameter; see [Grouping in tests](#grouping-in-tests) for details.

### equality ([source](macros/generic_tests/equality.sql))

Asserts the equality of two relations. Optionally specify a subset of columns to compare or exclude, and a precision to compare numeric columns on.

**Usage:**

```yaml
version: 2

models:
  # compare the entire table 
  - name: model_name
    tests:
      - dbt_utils.equality:
          arguments:
            compare_model: ref('other_table_name')

  # only compare some of the columns
  - name: model_name_compare_columns
    tests:
      - dbt_utils.equality:
          arguments:
            compare_model: ref('other_table_name')
            compare_columns:
              - first_column
              - second_column
            precision: 4

  # compare all columns except the ones on the ignore list
  - name: model_name_exclude_columns
    tests:
      - dbt_utils.equality:
          arguments:
            compare_model: ref('other_table_name')
            exclude_columns:
              - third_column
```

### expression_is_true ([source](macros/generic_tests/expression_is_true.sql))

Asserts that a valid SQL expression is true for all records. This is useful when checking integrity across columns.
Examples:

- Verify an outcome based on the application of basic algebraic operations between columns.
- Verify the length of a column.
- Verify the truth value of a column.

**Usage:**

```yaml
version: 2

models:
  - name: model_name
    tests:
      - dbt_utils.expression_is_true:
          arguments:
            expression: "col_a + col_b = total"
```

The macro accepts an optional argument `where` that allows for asserting
the `expression` on a subset of all records.

**Usage:**

```yaml
version: 2

models:
  - name: model_name
    tests:
      - dbt_utils.expression_is_true:
          arguments:
            expression: "col_a + col_b = total"
          config:
            where: "created_at > '2018-12-31'"
```

```yaml
version: 2
models:
  - name: model_name
    columns:
      - name: col_a
        tests:
          - dbt_utils.expression_is_true:
              arguments:
                expression: '>= 1'
      - name: col_b
        tests:
          - dbt_utils.expression_is_true:
              arguments:
                expression: '= 1'
              config:
                where: col_a = 1
```

### recency ([source](macros/generic_tests/recency.sql))

Asserts that a timestamp column in the reference model contains data that is at least as recent as the defined date interval.

**Usage:**

```yaml
version: 2

models:
  - name: model_name
    tests:
      - dbt_utils.recency:
          arguments:
            datepart: day
            field: created_at
            interval: 1
```
This test supports the `group_by_columns` parameter; see [Grouping in tests](#grouping-in-tests) for details.

### at_least_one ([source](macros/generic_tests/at_least_one.sql))

Asserts that a column has at least one value that is not `null`.

**Usage:**

```yaml
version: 2

models:
  - name: model_name
    columns:
      - name: col_name
        tests:
          - dbt_utils.at_least_one
```

This test supports the `group_by_columns` parameter; see [Grouping in tests](#grouping-in-tests) for details.

### not_constant ([source](macros/generic_tests/not_constant.sql))

Asserts that a column does not have the same value in all rows.

**Usage:**

```yaml
version: 2

models:
  - name: model_name
    columns:
      - name: column_name
        tests:
          - dbt_utils.not_constant
```

This test supports the `group_by_columns` parameter; see [Grouping in tests](#grouping-in-tests) for details.

### not_empty_string ([source](macros/generic_tests/not_empty_string.sql))
Asserts that a column does not have any values equal to `''`. 

**Usage:**
```yaml
version: 2

models:
  - name: model_name
    columns:
      - name: column_name
        tests:
          - dbt_utils.not_empty_string
```

The macro accepts an optional argument `trim_whitespace` that controls whether whitespace should be trimmed from the column when evaluating. The default is `true`. 

**Usage:**
```yaml
version: 2

models:
  - name: model_name
    columns:
      - name: column_name
        tests:
          - dbt_utils.not_empty_string:
              arguments:
                trim_whitespace: false
              
```

### cardinality_equality ([source](macros/generic_tests/cardinality_equality.sql))

Asserts that values in a given column have exactly the same cardinality as values from a different column in a different model.

**Usage:**

```yaml
version: 2

models:
  - name: model_name
    columns:
      - name: from_column
        tests:
          - dbt_utils.cardinality_equality:
              arguments:
                field: other_column_name
                to: ref('other_model_name')
```


### not_null_proportion ([source](macros/generic_tests/not_null_proportion.sql))

Asserts that the proportion of non-null values present in a column is between a specified range [`at_least`, `at_most`] where `at_most` is an optional argument (default: `1.0`).

**Usage:**

```yaml
version: 2

models:
  - name: my_model
    columns:
      - name: id
        tests:
          - dbt_utils.not_null_proportion:
              arguments:
                at_least: 0.95
```

This test supports the `group_by_columns` parameter; see [Grouping in tests](#grouping-in-tests) for details.

### not_accepted_values ([source](macros/generic_tests/not_accepted_values.sql))

Asserts that there are no rows that match the given values.

Usage:

```yaml
version: 2

models:
  - name: my_model
    columns:
      - name: city
        tests:
          - dbt_utils.not_accepted_values:
              arguments:
                values: ['Barcelona', 'New York']
```

### relationships_where ([source](macros/generic_tests/relationships_where.sql))

Asserts the referential integrity between two relations (same as the core relationships assertions) with an added predicate to filter out some rows from the test. This is useful to exclude records such as test entities, rows created in the last X minutes/hours to account for temporary gaps due to ETL limitations, etc.

**Usage:**

```yaml
version: 2

models:
  - name: model_name
    columns:
      - name: id
        tests:
          - dbt_utils.relationships_where:
              arguments:
                to: ref('other_model_name')
                field: client_id
                from_condition: id <> '4ca448b8-24bf-4b88-96c6-b1609499c38b'
                to_condition: created_date >= '2020-01-01'
```

### mutually_exclusive_ranges ([source](macros/generic_tests/mutually_exclusive_ranges.sql))

Asserts that for a given lower_bound_column and upper_bound_column,
the ranges between the lower and upper bounds do not overlap with the ranges
of another row.

**Usage:**

```yaml
version: 2

models:
  # test that age ranges do not overlap
  - name: age_brackets
    tests:
      - dbt_utils.mutually_exclusive_ranges:
          arguments:
            lower_bound_column: min_age
            upper_bound_column: max_age
            gaps: not_allowed

  # test that each customer can only have one subscription at a time
  - name: subscriptions
    tests:
      - dbt_utils.mutually_exclusive_ranges:
          arguments:
            lower_bound_column: started_at
            upper_bound_column: ended_at
            partition_by: customer_id
            gaps: required

  # test that each customer can have subscriptions that start and end on the same date
  - name: subscriptions
    tests:
      - dbt_utils.mutually_exclusive_ranges:
          arguments:
            lower_bound_column: started_at
            upper_bound_column: ended_at
            partition_by: customer_id
            zero_length_range_allowed: true
```

**Args:**

- `lower_bound_column` (required): The name of the column that represents the
lower value of the range. Must be not null.
- `upper_bound_column` (required): The name of the column that represents the
upper value of the range. Must be not null.
- `partition_by` (optional): If a subset of records should be mutually exclusive
(e.g. all periods for a single subscription_id are mutually exclusive), use this
argument to indicate which column to partition by. `default=none`
- `gaps` (optional): Whether there can be gaps are allowed between ranges.
`default='allowed', one_of=['not_allowed', 'allowed', 'required']`
- `zero_length_range_allowed` (optional): Whether ranges can start and end on the same date.
`default=False`

**Note:** Both `lower_bound_column` and `upper_bound_column` should be not null.
If this is not the case in your data source, consider passing a coalesce function
to the `lower_` and `upper_bound_column` arguments, like so:

```yaml
version: 2

models:
  - name: subscriptions
    tests:
      - dbt_utils.mutually_exclusive_ranges:
          arguments:
            lower_bound_column: coalesce(started_at, '1900-01-01')
            upper_bound_column: coalesce(ended_at, '2099-12-31')
            partition_by: customer_id
            gaps: allowed
```

<details>
<summary>Additional `gaps` and `zero_length_range_allowed` examples</summary>
  **Understanding the `gaps` argument:**

  Here are a number of examples for each allowed `gaps` argument.

- `gaps: not_allowed`: The upper bound of one record must be the lower bound of
  the next record.

  | lower_bound | upper_bound |
  |-------------|-------------|
  | 0           | 1           |
  | 1           | 2           |
  | 2           | 3           |

- `gaps: allowed` (default): There may be a gap between the upper bound of one
  record and the lower bound of the next record.

  | lower_bound | upper_bound |
  |-------------|-------------|
  | 0           | 1           |
  | 2           | 3           |
  | 3           | 4           |

- `gaps: required`: There must be a gap between the upper bound of one record and
  the lower bound of the next record (common for date ranges).

  | lower_bound | upper_bound |
  |-------------|-------------|
  | 0           | 1           |
  | 2           | 3           |
  | 4           | 5           |

  **Understanding the `zero_length_range_allowed` argument:**
  Here are a number of examples for each allowed `zero_length_range_allowed` argument.

- `zero_length_range_allowed: false`: (default) The upper bound of each record must be greater than its lower bound.

  | lower_bound | upper_bound |
  |-------------|-------------|
  | 0           | 1           |
  | 1           | 2           |
  | 2           | 3           |

- `zero_length_range_allowed: true`: The upper bound of each record can be greater than or equal to its lower bound.

  | lower_bound | upper_bound |
  |-------------|-------------|
  | 0           | 1           |
  | 2           | 2           |
  | 3           | 4           |

</details>

### sequential_values ([source](macros/generic_tests/sequential_values.sql))

This test confirms that a column contains sequential values. It can be used
for both numeric values, and datetime values, as follows:

```yaml
version: 2

seeds:
  - name: util_even_numbers
    columns:
      - name: i
        tests:
          - dbt_utils.sequential_values:
              arguments:
                interval: 2


  - name: util_hours
    columns:
      - name: date_hour
        tests:
          - dbt_utils.sequential_values:
              arguments:
                interval: 1
                datepart: 'hour'
```

**Args:**

- `interval` (default=1): The gap between two sequential values
- `datepart` (default=None): Used when the gaps are a unit of time. If omitted, the test will check for a numeric gap.

This test supports the `group_by_columns` parameter; see [Grouping in tests](#grouping-in-tests) for details.

### unique_combination_of_columns ([source](macros/generic_tests/unique_combination_of_columns.sql))

Asserts that the combination of columns is unique. For example, the
combination of month and product is unique, however neither column is unique
in isolation.

We generally recommend testing this uniqueness condition by either:

- generating a [surrogate_key](#generate_surrogate_key-source) for your model and testing
the uniqueness of said key, OR
- passing the `unique` test a concatenation of the columns:
    ```yaml
    models:
      - name: revenue_by_product_by_month
        tests:
          - unique:
              column_name: "month || '-' || product"
    ```

However, these approaches can become non-perfomant on large data sets, in which
case we recommend using this test instead.

**Usage:**

```yaml
- name: revenue_by_product_by_month
  tests:
    - dbt_utils.unique_combination_of_columns:
        arguments:
          combination_of_columns:
            - month
            - product
```

An optional `quote_columns` argument (`default=false`) can also be used if a column name needs to be quoted.

```yaml
- name: revenue_by_product_by_month
  tests:
    - dbt_utils.unique_combination_of_columns:
        arguments:
          combination_of_columns:
            - month
            - group
          quote_columns: true

```

### accepted_range ([source](macros/generic_tests/accepted_range.sql))

Asserts that a column's values fall inside an expected range. Any combination of `min_value` and `max_value` is allowed, and the range can be inclusive or exclusive. Provide [a `where` argument](https://docs.getdbt.com/reference/resource-configs/where) to filter to specific records only.

In addition to comparisons to a scalar value, you can also compare to another column's values. Any data type that supports the `>` or `<` operators can be compared, so you could also run tests like checking that all order dates are in the past.

**Usage:**

```yaml
version: 2

models:
  - name: model_name
    columns:
      - name: user_id
        tests:
          - dbt_utils.accepted_range:
              arguments:
                min_value: 0
                inclusive: false

      - name: account_created_at
        tests:
          - dbt_utils.accepted_range:
              arguments:
                max_value: "getdate()"
                #inclusive is true by default

      - name: num_returned_orders
        tests:
          - dbt_utils.accepted_range:
              arguments:
                min_value: 0
                max_value: "num_orders"

      - name: num_web_sessions
        tests:
          - dbt_utils.accepted_range:
              arguments:
                min_value: 0
                inclusive: false
              config:
                where: "num_orders > 0"
```

----

### Grouping in tests

Certain tests support the optional `group_by_columns` argument to provide more granularity in performing tests. This can be useful when:

- Some data checks can only be expressed within a group (e.g. ID values should be unique within a group but can be repeated between groups)
- Some data checks are more precise when done by group (e.g. not only should table rowcounts be equal but the counts within each group should be equal)

This feature is currently available for the following data tests:

- [equal_rowcount](#equal_rowcount-source)
- [fewer_rows_than](#fewer_rows_than-source)
- [recency](#recency-source)
- [at_least_one](#at_least_one-source)
- [not_constant](#not_constant-source)
- [sequential_values](#sequential_values-source)
- [not_null_proportion](#not_null_proportion-source)

To use this feature, the names of grouping variables can be passed as a list. For example, to test for at least one valid value by group, the `group_by_columns` argument could be used as follows:

```yaml
  - name: data_test_at_least_one
    columns:
      - name: field
        tests:
          - dbt_utils.at_least_one:
              arguments:
                group_by_columns: ['customer_segment']
```

## Macros

## Introspective macros

These macros run a query and return the results of the query as objects. They are typically abstractions over the [statement blocks](https://docs.getdbt.com/reference/dbt-jinja-functions/statement-blocks) in dbt.

### get_column_values ([source](macros/sql/get_column_values.sql))

This macro returns the unique values for a column in a given [relation](https://docs.getdbt.com/docs/writing-code-in-dbt/class-reference/#relation) as an array.

**Args:**

- `table` (required): a [Relation](https://docs.getdbt.com/reference/dbt-classes#relation) (a `ref` or `source`) that contains the list of columns you wish to select from
- `column` (required): The name of the column you wish to find the column values of
- `where` (optional, default=`none`): A where clause to filter the column values by.
- `order_by` (optional, default=`'count(*) desc'`): How the results should be ordered. Must be an aggregate function, i.e. count(*), max(sort_order). The default is to order by `count(*) desc`, i.e. decreasing frequency. Setting this as `'my_column'` will sort alphabetically, while `'min(created_at)'` will sort by when the value was first observed.
- `max_records` (optional, default=`none`): The maximum number of column values you want to return
- `default` (optional, default=`[]`): The results this macro should return if the relation has not yet been created (and therefore has no column values).

**Usage:**

```sql
-- Returns a list of the payment_methods in the stg_payments model_
{% set payment_methods = dbt_utils.get_column_values(table=ref('stg_payments'), column='payment_method') %}

{% for payment_method in payment_methods %}
    ...
{% endfor %}

...
```

```sql
-- Returns the list sorted alphabetically
{% set payment_methods = dbt_utils.get_column_values(
        table=ref('stg_payments'),
        where="payment_method = 'bank_transfer'",
        column='payment_method',
        order_by='payment_method'
) %}
```

```sql
-- Returns the list sorted my most recently observed
{% set payment_methods = dbt_utils.get_column_values(
        table=ref('stg_payments'),
        column='payment_method',
        order_by='max(created_at) desc',
        max_records=50,
        default=['bank_transfer', 'coupon', 'credit_card']
%}
...
```

### get_filtered_columns_in_relation ([source](macros/sql/get_filtered_columns_in_relation.sql))

This macro returns an iterable Jinja list of columns for a given [relation](https://docs.getdbt.com/docs/writing-code-in-dbt/class-reference/#relation), (i.e. not from a CTE)

- optionally exclude columns
- the input values are not case-sensitive (input uppercase or lowercase and it will work!)

> Note: The native [`adapter.get_columns_in_relation` macro](https://docs.getdbt.com/reference/dbt-jinja-functions/adapter#get_columns_in_relation) allows you
to pull column names in a non-filtered fashion, also bringing along with it other (potentially unwanted) information, such as dtype, char_size, numeric_precision, etc.

**Args:**

- `from` (required): a [Relation](https://docs.getdbt.com/reference/dbt-classes#relation) (a `ref` or `source`) that contains the list of columns you wish to select from
- `except` (optional, default=`[]`): The name of the columns you wish to exclude. (case-insensitive)

**Usage:**

```sql
-- Returns a list of the columns from a relation, so you can then iterate in a for loop
{% set column_names = dbt_utils.get_filtered_columns_in_relation(from=ref('your_model'), except=["field_1", "field_2"]) %}
...
{% for column_name in column_names %}
    max({{ column_name }}) ... as max_'{{ column_name }}',
{% endfor %}
...
```

### get_relations_by_pattern ([source](macros/sql/get_relations_by_pattern.sql))

Returns a list of [Relations](https://docs.getdbt.com/docs/writing-code-in-dbt/class-reference/#relation)
that match a given schema- or table-name pattern.

This macro is particularly handy when paired with `union_relations`.

**Usage:**

```sql
-- Returns a list of relations that match schema_pattern%.table
{% set relations = dbt_utils.get_relations_by_pattern('schema_pattern%', 'table_pattern') %}

-- Returns a list of relations that match schema_pattern.table_pattern%
{% set relations = dbt_utils.get_relations_by_pattern('schema_pattern', 'table_pattern%') %}

-- Returns a list of relations as above, excluding any that end in `deprecated`
{% set relations = dbt_utils.get_relations_by_pattern('schema_pattern', 'table_pattern%', '%deprecated') %}

-- Example using the union_relations macro
{% set event_relations = dbt_utils.get_relations_by_pattern('venue%', 'clicks') %}
{{ dbt_utils.union_relations(relations = event_relations) }}
```

**Args:**

- `schema_pattern` (required): The schema pattern to inspect for relations.
- `table_pattern` (required): The name of the table/view (case insensitive).
- `exclude` (optional): Exclude any relations that match this table pattern.
- `database` (optional, default = `target.database`): The database to inspect
for relations.

**Examples:**
Generate drop statements for all Relations that match a naming pattern:

```sql
{% set relations_to_drop = dbt_utils.get_relations_by_pattern(
    schema_pattern='public',
    table_pattern='dbt\_%'
) %}

{% set sql_to_execute = [] %}

{{ log('Statements to run:', info=True) }}

{% for relation in relations_to_drop %}
    {% set drop_command -%}
    -- drop {{ relation.type }} {{ relation }} cascade;
    {%- endset %}
    {% do log(drop_command, info=True) %}
    {% do sql_to_execute.append(drop_command) %}
{% endfor %}
```

### get_relations_by_prefix ([source](macros/sql/get_relations_by_prefix.sql))

> This macro will soon be deprecated in favor of the more flexible `get_relations_by_pattern` macro (above)

Returns a list of [Relations](https://docs.getdbt.com/docs/writing-code-in-dbt/class-reference/#relation)
that match a given prefix, with an optional exclusion pattern. It's particularly
handy paired with `union_relations`.

**Usage:**

```sql
-- Returns a list of relations that match schema.prefix%
{% set relations = dbt_utils.get_relations_by_prefix('my_schema', 'my_prefix') %}

-- Returns a list of relations as above, excluding any that end in `deprecated`
{% set relations = dbt_utils.get_relations_by_prefix('my_schema', 'my_prefix', '%deprecated') %}

-- Example using the union_relations macro
{% set event_relations = dbt_utils.get_relations_by_prefix('events', 'event_') %}
{{ dbt_utils.union_relations(relations = event_relations) }}
```

**Args:**

- `schema` (required): The schema to inspect for relations.
- `prefix` (required): The prefix of the table/view (case insensitive)
- `exclude` (optional): Exclude any relations that match this pattern.
- `database` (optional, default = `target.database`): The database to inspect
for relations.

### get_query_results_as_dict ([source](macros/sql/get_query_results_as_dict.sql))

This macro returns a dictionary from a sql query, so that you don't need to interact with the Agate library to operate on the result

**Usage:**

```sql
{% set sql_statement %}
    select city, state from {{ ref('users') }}
{% endset %}

{%- set places = dbt_utils.get_query_results_as_dict(sql_statement) -%}

select

    {% for city in places['CITY'] | unique -%}
      sum(case when city = '{{ city }}' then 1 else 0 end) as users_in_{{ dbt_utils.slugify(city) }},
    {% endfor %}

    {% for state in places['STATE'] | unique -%}
      sum(case when state = '{{ state }}' then 1 else 0 end) as users_in_{{ state }},
    {% endfor %}

    count(*) as total_total

from {{ ref('users') }}
```

### get_single_value ([source](macros/sql/get_single_value.sql))

This macro returns a single value from a sql query, so that you don't need to interact with the Agate library to operate on the result

**Usage:**

```sql
{% set sql_statement %}
    select max(created_at) from {{ ref('processed_orders') }}
{% endset %}

{%- set newest_processed_order = dbt_utils.get_single_value(sql_statement, default="'2020-01-01'") -%}

select

    *,
    last_order_at > '{{ newest_processed_order }}' as has_unprocessed_order

from {{ ref('users') }}
```

## SQL generators

These macros generate SQL (either a complete query, or a part of a query). They often implement patterns that should be easy in SQL, but for some reason are much harder than they need to be.

### date_spine ([source](macros/sql/date_spine.sql))

This macro returns the sql required to build a date spine. The spine will include the `start_date` (if it is aligned to the `datepart`), but it will not include the `end_date`.

**Usage:**

```sql
{{ dbt_utils.date_spine(
    datepart="day",
    start_date="cast('2019-01-01' as date)",
    end_date="cast('2020-01-01' as date)"
   )
}}
```

### deduplicate ([source](macros/sql/deduplicate.sql))

This macro returns the sql required to remove duplicate rows from a model, source, or CTE.

**Args:**

- `relation` (required): a [Relation](https://docs.getdbt.com/reference/dbt-classes#relation) (a `ref` or `source`) or string which identifies the model to deduplicate.
- `partition_by` (required): column names (or expressions) to use to identify a set/window of rows out of which to select one as the deduplicated row.
- `order_by` (required): column names (or expressions) that determine the priority order of which row should be chosen if there are duplicates (comma-separated string). *NB.* if this order by clause results in ties then which row is returned may be nondeterministic across runs.

**Usage:**

```sql
{{ dbt_utils.deduplicate(
    relation=source('my_source', 'my_table'),
    partition_by='user_id, cast(timestamp as day)',
    order_by="timestamp desc",
   )
}}
```

```sql
{{ dbt_utils.deduplicate(
    relation=ref('my_model'),
    partition_by='user_id',
    order_by='effective_date desc, effective_sequence desc',
   )
}}
```

```sql
with my_cte as (
    select *
    from {{ source('my_source', 'my_table') }}
    where user_id = 1
),
deduplicated_cte as (
  {{ dbt_utils.deduplicate(
      relation='my_cte',
      partition_by='user_id, cast(timestamp as date)',
      order_by='timestamp desc',
     )
  }}
)
select * from deduplicated_cte
```

### haversine_distance ([source](macros/sql/haversine_distance.sql))

This macro calculates the [haversine distance](https://en.wikipedia.org/wiki/Haversine_formula) between a pair of x/y coordinates.

Optionally takes a `unit` string argument ('km' or 'mi') which defaults to miles (imperial system).

**Usage:**

```sql
{{ dbt_utils.haversine_distance(48.864716, 2.349014, 52.379189, 4.899431) }}

{{ dbt_utils.haversine_distance(
    lat1=48.864716,
    lon1=2.349014,
    lat2=52.379189,
    lon2=4.899431,
    unit='km'
) }}
```

**Args:**

- `lat1` (required): latitude of first location
- `lon1` (required): longitude of first location
- `lat2` (required): latitude of second location
- `lon2` (required): longitude of second location
- `unit` (optional, default=`'mi'`): one of `mi` (miles) or `km` (kilometers)

### group_by ([source](macros/sql/groupby.sql))

This macro builds a group by statement for fields 1...N

**Usage:**

```sql
{{ dbt_utils.group_by(n=3) }}
```

Would compile to:

```sql
group by 1,2,3
```

### star ([source](macros/sql/star.sql))

This macro generates a comma-separated list of all fields that exist in the `from` relation, excluding any fields
listed in the `except` argument. The construction is identical to `select * from {{ref('my_model')}}`, replacing star (`*`) with
the star macro.
This macro also has an optional `relation_alias` argument that will prefix all generated fields with an alias (`relation_alias`.`field_name`).
The macro also has optional `prefix` and `suffix` arguments. When one or both are provided, they will be concatenated onto each field's alias
in the output (`prefix` ~ `field_name` ~ `suffix`). NB: This prevents the output from being used in any context other than a select statement.
This macro also has an optional `quote_identifiers` argument that will encase the selected columns and their aliases in double quotes.

**Args:**

- `from` (required): a [Relation](https://docs.getdbt.com/reference/dbt-classes#relation) (a `ref` or `source`) that contains the list of columns you wish to select from
- `except` (optional, default=`[]`): The name of the columns you wish to exclude. (case-insensitive)
- `relation_alias` (optional, default=`''`): will prefix all generated fields with an alias (`relation_alias`.`field_name`).
- `prefix` (optional, default=`''`): will prefix the output `field_name` (`field_name as prefix_field_name`).
- `suffix` (optional, default=`''`): will suffix the output `field_name` (`field_name as field_name_suffix`).
- `quote_identifiers` (optional, default=`True`): will encase selected columns and aliases in double quotes (`"field_name" as "field_name"`).
- `unquote_aliases` (optional, default=`False`): when `quote_identifiers=True`, renders aliases without quotes (`"field_name" as field_name`). Useful when reading from case-sensitive sources (e.g. Polaris/Iceberg catalogs) while producing unquoted aliases for downstream models that follow default case-folding rules.
- `rename` (optional, default=`{}`): a dictionary mapping column names to custom alias names. Keys are matched to column names case-insensitively (the same way `except` is), so a key works regardless of how the warehouse folds identifier case. The alias is always rendered unquoted. Takes precedence over `unquote_aliases` and `prefix`/`suffix` for the matched column. Useful for renaming reserved-word columns that cannot safely use an unquoted alias (e.g. `rename={"comment": "ticket_comment"}`).

**Usage:**

```sql
select
  {{ dbt_utils.star(ref('my_model')) }}
from {{ ref('my_model') }}

```

```sql
select
  {{ dbt_utils.star(from=ref('my_model'), quote_identifiers=False) }}
from {{ ref('my_model') }}

```

```sql
select
{{ dbt_utils.star(from=ref('my_model'), except=["exclude_field_1", "exclude_field_2"]) }}
from {{ ref('my_model') }}

```

```sql
select
{{ dbt_utils.star(from=ref('my_model'), except=["exclude_field_1", "exclude_field_2"], prefix="max_") }}
from {{ ref('my_model') }}

```

```sql
-- Produces: "id" as id, "description" as description, "comment" as ticket_comment
select
{{ dbt_utils.star(
    from=source('my_source', 'my_table'),
    quote_identifiers=true,
    unquote_aliases=true,
    rename={"comment": "ticket_comment"}
) }}
from {{ source('my_source', 'my_table') }}

```

### union_relations ([source](macros/sql/union.sql))

This macro combines via `union all` an array of [Relations](https://docs.getdbt.com/docs/writing-code-in-dbt/class-reference/#relation),
even when columns have differing orders in each Relation, and/or some columns are
missing from some relations. Any columns exclusive to a subset of these
relations will be filled with `null` where not present. A new column
(`_dbt_source_relation`) is also added to indicate the source for each record.

**Usage:**

```sql
{{ dbt_utils.union_relations(
    relations=[ref('my_model'), source('my_source', 'my_table')],
    exclude=["_loaded_at"]
) }}
```

**Args:**

- `relations` (required): An array of [Relations](https://docs.getdbt.com/docs/writing-code-in-dbt/class-reference/#relation).
- `exclude` (optional): A list of column names that should be excluded from
the final query.
- `include` (optional): A list of column names that should be included in the
final query. Note the `include` and `exclude` arguments are mutually exclusive.
- `column_override` (optional): A dictionary of explicit column type overrides,
e.g. `{"some_field": "varchar(100)"}`.``
- `source_column_name` (optional, `default="_dbt_source_relation"`): The name of
the column that records the source of this row. Pass `None` to omit this column from the results.
- `where` (optional): Filter conditions to include in the `where` clause.

### generate_series ([source](macros/sql/generate_series.sql))

This macro implements a cross-database mechanism to generate an arbitrarily long list of numbers. Specify the maximum number you'd like in your list and it will create a 1-indexed SQL result set.

**Usage:**

```sql
{{ dbt_utils.generate_series(upper_bound=1000) }}
```

### generate_surrogate_key ([source](macros/sql/generate_surrogate_key.sql))

This macro implements a cross-database way to generate a hashed surrogate key using the fields specified.

**Usage:**

```sql
{{ dbt_utils.generate_surrogate_key(['field_a', 'field_b'[,...]]) }}
```

A precursor to this macro, `surrogate_key()`, treated nulls and blanks strings the same. If you need to enable this incorrect behaviour for backward compatibility reasons, add the following variable to your `dbt_project.yml`: 

```yaml
#dbt_project.yml
vars:
  surrogate_key_treat_nulls_as_empty_strings: true #turn on legacy behaviour
```

### safe_add ([source](macros/sql/safe_add.sql))

This macro implements a cross-database way to sum nullable fields using the fields specified.

**Usage:**

```sql
{{ dbt_utils.safe_add(['field_a', 'field_b', ...]) }}
```

### safe_divide ([source](macros/sql/safe_divide.sql))

This macro performs division but returns null if the denominator is 0. 

**Args:**

- `numerator` (required): The number or SQL expression you want to divide.
- `denominator` (required): The number or SQL expression you want to divide by.

**Usage:**

```sql
{{ dbt_utils.safe_divide('numerator', 'denominator') }}
```

### safe_subtract ([source](macros/sql/safe_subtract.sql))

This macro implements a cross-database way to take the difference of nullable fields using the fields specified.

**Usage:**

```sql
{{ dbt_utils.safe_subtract(['field_a', 'field_b', ...]) }}
```

### pivot ([source](macros/sql/pivot.sql))

This macro pivots values from rows to columns.

**Usage:**

```sql
{{ dbt_utils.pivot(<column>, <list of values>) }}
```

**Examples:**

    Input: orders

    | size | color |
    |------|-------|
    | S    | red   |
    | S    | blue  |
    | S    | red   |
    | M    | red   |

    select
      size,
      {{ dbt_utils.pivot(
          'color',
          dbt_utils.get_column_values(ref('orders'), 'color')
      ) }}
    from {{ ref('orders') }}
    group by size

    Output:

    | size | red | blue |
    |------|-----|------|
    | S    | 2   | 1    |
    | M    | 1   | 0    |

    Input: orders

    | size | color | quantity |
    |------|-------|----------|
    | S    | red   | 1        |
    | S    | blue  | 2        |
    | S    | red   | 4        |
    | M    | red   | 8        |

    select
      size,
      {{ dbt_utils.pivot(
          'color',
          dbt_utils.get_column_values(ref('orders'), 'color'),
          agg='sum',
          then_value='quantity',
          prefix='pre_',
          suffix='_post'
      ) }}
    from {{ ref('orders') }}
    group by size

    Output:

    | size | pre_red_post | pre_blue_post |
    |------|--------------|---------------|
    | S    | 5            | 2             |
    | M    | 8            | 0             |


**Args:**

- `column`: Column name, required
- `values`: List of row values to turn into columns, required
- `alias`: Whether to create column aliases, default is True
- `agg`: SQL aggregation function, default is sum
- `cmp`: SQL value comparison, default is =
- `prefix`: Column alias prefix, default is blank
- `suffix`: Column alias postfix, default is blank
- `then_value`: Value to use if comparison succeeds, default is 1
- `else_value`: Value to use if comparison fails, default is 0
- `quote_identifiers`: Whether to surround column aliases with double quotes, default is true

### unpivot ([source](macros/sql/unpivot.sql))

This macro "un-pivots" a table from wide format to long format. Functionality is similar to pandas [melt](http://pandas.pydata.org/pandas-docs/stable/generated/pandas.melt.html) function.
Boolean values are replaced with the strings 'true'|'false'

**Usage:**

```sql
{{ dbt_utils.unpivot(
  relation=ref('table_name'),
  cast_to='datatype',
  exclude=[<list of columns to exclude from unpivot>],
  remove=[<list of columns to remove>],
  field_name=<column name for field>,
  value_name=<column name for value>
) }}
```

**Usage:**

    Input: orders

    | date       | size | color | status     |
    |------------|------|-------|------------|
    | 2017-01-01 | S    | red   | complete   |
    | 2017-03-01 | S    | red   | processing |

    {{ dbt_utils.unpivot(ref('orders'), cast_to='varchar', exclude=['date','status']) }}

    Output:

    | date       | status     | field_name | value |
    |------------|------------|------------|-------|
    | 2017-01-01 | complete   | size       | S     |
    | 2017-01-01 | complete   | color      | red   |
    | 2017-03-01 | processing | size       | S     |
    | 2017-03-01 | processing | color      | red   |

**Args:**

- `relation`: The [Relation](https://docs.getdbt.com/docs/writing-code-in-dbt/class-reference/#relation) to unpivot.
- `cast_to`: The data type to cast the unpivoted values to, default is varchar
- `exclude`: A list of columns to exclude from the unpivot operation but keep in the resulting table.
- `remove`: A list of columns to remove from the resulting table.
- `field_name`: column name in the resulting table for field
- `value_name`: column name in the resulting table for value
- `quote_identifiers` (optional, default=`False`): will encase selected columns and aliases in quotes according to your adapter's implementation of `adapter.quote` (e.g. `"field_name" as "field_name"`).

### width_bucket ([source](macros/sql/width_bucket.sql))

This macro is modeled after the `width_bucket` function natively available in Snowflake.

From the original Snowflake [documentation](https://docs.snowflake.net/manuals/sql-reference/functions/width_bucket.html):

Constructs equi-width histograms, in which the histogram range is divided into intervals of identical size, and returns the bucket number into which the value of an expression falls, after it has been evaluated. The function returns an integer value or null (if any input is null).
Notes:

**Args:**

- `expr`: The expression for which the histogram is created. This expression must evaluate to a numeric value or to a value that can be implicitly converted to a numeric value.

- `min_value` and `max_value`: The low and high end points of the acceptable range for the expression. The end points must also evaluate to numeric values and not be equal.

- `num_buckets`:  The desired number of buckets; must be a positive integer value. A value from the expression is assigned to each bucket, and the function then returns the corresponding bucket number.

When an expression falls outside the range, the function returns:

- `0` if the expression is less than min_value.
- `num_buckets + 1` if the expression is greater than or equal to max_value.

**Usage:**

```sql
{{ dbt_utils.width_bucket(expr, min_value, max_value, num_buckets) }}
```

## Web macros

### get_url_parameter ([source](macros/web/get_url_parameter.sql))

This macro extracts a url parameter from a column containing a url.

**Usage:**

```sql
{{ dbt_utils.get_url_parameter(field='page_url', url_parameter='utm_source') }}
```

### get_url_host ([source](macros/web/get_url_host.sql))

This macro extracts a hostname from a column containing a url.

**Usage:**

```sql
{{ dbt_utils.get_url_host(field='page_url') }}
```

### get_url_path ([source](macros/web/get_url_path.sql))

This macro extracts a page path from a column containing a url.

**Usage:**

```sql
{{ dbt_utils.get_url_path(field='page_url') }}
```

----

## Cross-database macros

These macros were removed from `dbt_utils` version 1.0, as they have been implemented in dbt Core instead. See [https://docs.getdbt.com/reference/dbt-jinja-functions/cross-database-macros](https://docs.getdbt.com/reference/dbt-jinja-functions/cross-database-macros).

---

## Jinja Helpers

### pretty_time ([source](macros/jinja_helpers/pretty_time.sql))

This macro returns a string of the current timestamp, optionally taking a datestring format.

```sql
{#- This will return a string like '14:50:34' -#}
{{ dbt_utils.pretty_time() }}

{#- This will return a string like '2019-05-02 14:50:34' -#}
{{ dbt_utils.pretty_time(format='%Y-%m-%d %H:%M:%S') }}
```

### pretty_log_format ([source](macros/jinja_helpers/pretty_log_format.sql))

This macro formats the input in a way that will print nicely to the command line when you `log` it.

```sql
{#- This will return a string like:
"11:07:31 + my pretty message"
-#}

{{ dbt_utils.pretty_log_format("my pretty message") }}
```

### log_info ([source](macros/jinja_helpers/log_info.sql))

This macro logs a formatted message (with a timestamp) to the command line.

```sql
{{ dbt_utils.log_info("my pretty message") }}
```

```shell
11:07:28 | 1 of 1 START table model analytics.fct_orders........................ [RUN]
11:07:31 + my pretty message
```

### slugify ([source](macros/jinja_helpers/slugify.sql))

This macro is useful for transforming Jinja strings into "slugs", and can be useful when using a Jinja object as a column name, especially when that Jinja object is not hardcoded.

For this example, let's pretend that we have payment methods in our payments table like `['venmo App', 'ca$h-money', '1337pay']`, which we can't use as a column name due to the spaces and special characters. This macro does its best to strip those out in a sensible way: `['venmo_app',
'cah_money', '_1337pay']`.

```sql
{%- set payment_methods = dbt_utils.get_column_values(
    table=ref('raw_payments'),
    column='payment_method'
) -%}

select
order_id,
{%- for payment_method in payment_methods %}
sum(case when payment_method = '{{ payment_method }}' then amount end)
  as {{ dbt_utils.slugify(payment_method) }}_amount,

{% endfor %}
...
```

```sql
select
order_id,

sum(case when payment_method = 'Venmo App' then amount end)
  as venmo_app_amount,

sum(case when payment_method = 'ca$h money' then amount end)
  as cah_money_amount,

sum(case when payment_method = '1337pay' then amount end)
  as _1337pay_amount,
...
```
---
## Materializations

### insert_by_period 
In dbt_utils v1.0, this materialization moved to the [experimental features repository](https://github.com/dbt-labs/dbt-labs-experimental-features/tree/main/insert_by_period). 

----

## Reporting bugs and contributing code

- Want to report a bug or request a feature? Let us know by opening [an issue](https://github.com/dbt-labs/dbt-utils/issues/new)
- Want to help us build dbt-utils? Check out the [Contributing Guide](https://github.com/dbt-labs/dbt-utils/blob/main/CONTRIBUTING.md)
  - **TL;DR** Open a Pull Request with 1) your changes, 2) updated documentation for the `README.md` file, and 3) a working integration test. Keep in mind that [most PRs require an approved issue first](https://docs.getdbt.com/community/resources/oss-expectations#pull-requests).

----

## Dispatch macros

**Note:** This is primarily relevant to:

- Users and maintainers of community-supported [adapter plugins](https://docs.getdbt.com/docs/available-adapters)
- Users who wish to override a low-lying `dbt_utils` macro with a custom implementation, and have that implementation used by other `dbt_utils` macros

If you use Postgres, Redshift, Snowflake, or BigQuery, this likely does not apply to you.

[`adapter.dispatch()`](https://docs.getdbt.com/reference/dbt-jinja-functions/adapter#dispatch) provides a reliable way to define different implementations of the same macro across different databases.

In `dbt_project.yml`, you can define a project-level `dispatch` config that enables an "override" setting for all dispatched macros. When dbt searches for implementations of a macro in the `dbt_utils` namespace, it will search through your list of packages instead of just looking in the `dbt_utils` package.

Set the config in `dbt_project.yml`:

```yaml
dispatch:
  - macro_namespace: dbt_utils
    search_order:
      - first_package_to_search    # likely the name of your root project
      - second_package_to_search   # could be a "shim" package, such as spark_utils
      - dbt_utils                  # always include dbt_utils as the last place to search
```

If overriding a dispatched macro with a custom implementation in your own project's `macros/` directory, you must name your custom macro with a prefix: either `default__` (note the two underscores), or the name of your adapter followed by two underscores. For example, if you're running on Postgres and wish to override the behavior of `dbt_utils.safe_add` (such that other macros will use your version instead), you can do this by defining a macro called either `default__safe_add` or `postgres__safe_add`.

Let's say we have the config defined above, and we're running on Spark. When dbt goes to dispatch `dbt_utils.safe_add`, it will search for macros the following in order:

```
first_package_to_search.spark__safe_add
first_package_to_search.default__safe_add
second_package_to_search.spark__safe_add
second_package_to_search.default__safe_add
dbt_utils.spark__safe_add
dbt_utils.default__safe_add
```

----

## Getting started with dbt

- [What is dbt](https://docs.getdbt.com/docs/introduction)?
- Read the [dbt viewpoint](https://docs.getdbt.com/docs/about/viewpoint)
- [Installation](https://docs.getdbt.com/docs/get-started/getting-started/overview)
- Join the [chat](https://www.getdbt.com/community/) on Slack for live questions and support.

## Code of Conduct

Everyone interacting in the dbt project's codebases, issue trackers, chat rooms, and mailing lists is expected to follow the [PyPA Code of Conduct](https://www.pypa.io/en/latest/code-of-conduct/).
*
Ÿ˜õŸ 00618159578788d06bb078031c3a7ef0
œ
9Ecommerce_analytics_dbt/dbt_packages/dbt_utils/RELEASE.mdÂ# dbt-utils releases

## When do we release?
There's a few scenarios that might prompt a release:

| Scenario                                   | Release type |
|--------------------------------------------|--------------|
| Breaking changes to existing macros        | major        |
| New functionality                          | minor        |
| Fixes to existing macros                   | patch        |

## Release process

1. Begin a new release by clicking [here](https://github.com/dbt-labs/dbt-utils/releases/new)
1. Click "Choose a tag", then paste your version number (with no "v" in the name), then click "Create new tag: x.y.z. on publish"
    - The ‚ÄúRelease title‚Äù will be identical to the tag name
1. Click the "Generate release notes" button
1. Copy and paste the generated release notes into [`CHANGELOG.md`](https://github.com/dbt-labs/dbt-utils/blob/main/CHANGELOG.md?plain=1), reformat to match previous entries, commit, and merge into the `main` branch ([example](https://github.com/dbt-labs/dbt-utils/pull/901))
1. Click the "Publish release" button
    - This will automatically create an "Assets" section containing:
        - Source code (zip)
        - Source code (tar.gz)

## Post-release

1. Delete the automatic Zapier post ([example of one intentionally not deleted](https://getdbt.slack.com/archives/CU4MRJ7QB/p1646272037304639)) and replace it with a custom post in the `#package-ecosystem` channel in ‚ÄúThe Community Slack‚Äù using the content from the tagged release notes (but replace GitHub handles with Slack handles) ([example](https://getdbt.slack.com/archives/CU4MRJ7QB/p1649372590957309))
*
Ÿ˜õŸ 6089d04b2846af6aebcd86023c8c9950
±
GEcommerce_analytics_dbt/dbt_packages/dbt_utils/docs/decisions/README.mdπ## ADRs

For any architectural/engineering decisions we make, we will create an [ADR (Architectural Decision Record)](https://cognitect.com/blog/2011/11/15/documenting-architecture-decisions) to keep track of what decision we made and why. This allows us to refer back to decisions in the future and see if the reasons we made a choice still holds true. This also allows for others to more easily understand the code. ADRs will follow this process (or its replacement):
- [adr-0000-documenting-architecture-decisions.md](adr-0000-documenting-architecture-decisions.md)
*
Ÿ˜õŸ bb559c29507b7f3dd4e50266627c341a
˝+
lEcommerce_analytics_dbt/dbt_packages/dbt_utils/docs/decisions/adr-0000-documenting-architecture-decisions.md‡*Source: https://www.cognitect.com/blog/2011/11/15/documenting-architecture-decisions

# DOCUMENTING ARCHITECTURE DECISIONS
Michael Nygard - November 15, 2011

## CONTEXT
Architecture for agile projects has to be described and defined differently. Not all decisions will be made at once, nor will all of them be done when the project begins.

Agile methods are not opposed to documentation, only to valueless documentation. Documents that assist the team itself can have value, but only if they are kept up to date. Large documents are never kept up to date. Small, modular documents have at least a chance at being updated.

Nobody ever reads large documents, either. Most developers have been on at least one project where the specification document was larger (in bytes) than the total source code size. Those documents are too large to open, read, or update. Bite sized pieces are easier for for all stakeholders to consume.

One of the hardest things to track during the life of a project is the motivation behind certain decisions. A new person coming on to a project may be perplexed, baffled, delighted, or infuriated by some past decision. Without understanding the rationale or consequences, this person has only two choices:

1. **Blindly accept the decision.**
This response may be OK, if the decision is still valid. It may not be good, however, if the context has changed and the decision should really be revisited. If the project accumulates too many decisions accepted without understanding, then the development team becomes afraid to change anything and the project collapses under its own weight.

2. **Blindly change it.**
Again, this may be OK if the decision needs to be reversed. On the other hand, changing the decision without understanding its motivation or consequences could mean damaging the project's overall value without realizing it. (E.g., the decision supported a non-functional requirement that hasn't been tested yet.)

It's better to avoid either blind acceptance or blind reversal.

## DECISION
We will keep a collection of records for "architecturally significant" decisions: those that affect the structure, non-functional characteristics, dependencies, interfaces, or construction techniques.

An architecture decision record is a short text file in a format similar to an Alexandrian pattern. (Though the decisions themselves are not necessarily patterns, they share the characteristic balancing of forces.) Each record describes a set of forces and a single decision in response to those forces. Note that the decision is the central piece here, so specific forces may appear in multiple ADRs.

We will keep ADRs in the project repository under doc/arch/adr-NNN.md

We should use a lightweight text formatting language like Markdown or Textile.

ADRs will be numbered sequentially and monotonically. Numbers will not be reused.

If a decision is reversed, we will keep the old one around, but mark it as superseded. (It's still relevant to know that it was the decision, but is no longer the decision.)

We will use a format with just a few parts, so each document is easy to digest. The format has just a few parts.

**Title** These documents have names that are short noun phrases. For example, "ADR 1: Deployment on Ruby on Rails 3.0.10" or "ADR 9: LDAP for Multitenant Integration"

**Context** This section describes the forces at play, including technological, political, social, and project local. These forces are probably in tension, and should be called out as such. The language in this section is value-neutral. It is simply describing facts.

**Decision** This section describes our response to these forces. It is stated in full sentences, with active voice. "We will ‚Ä¶"

**Status** A decision may be "proposed" if the project stakeholders haven't agreed with it yet, or "accepted" once it is agreed. If a later ADR changes or reverses a decision, it may be marked as "deprecated" or "superseded" with a reference to its replacement.

**Consequences** This section describes the resulting context, after applying the decision. All consequences should be listed here, not just the "positive" ones. A particular decision may have positive, negative, and neutral consequences, but all of them affect the team and project in the future.

The whole document should be one or two pages long. We will write each ADR as if it is a conversation with a future developer. This requires good writing style, with full sentences organized into paragraphs. Bullets are acceptable only for visual style, not as an excuse for writing sentence fragments. (Bullets kill people, even PowerPoint bullets.)

## STATUS
Superseded by [ADR-0001](adr-0001-decision-record-format.md).

## CONSEQUENCES
One ADR describes one significant decision for a specific project. It should be something that has an effect on how the rest of the project will run.

The consequences of one ADR are very likely to become the context for subsequent ADRs. This is also similar to Alexander's idea of a pattern language: the large-scale responses create spaces for the smaller scale to fit into.

Developers and project stakeholders can see the ADRs, even as the team composition changes over time.

The motivation behind previous decisions is visible for everyone, present and future. Nobody is left scratching their heads to understand, "What were they thinking?" and the time to change old decisions will be clear from changes in the project's context.
*
Ÿ˜õŸ 29eff1f0437c0fd2a08c1e90068666d2
˛
`Ecommerce_analytics_dbt/dbt_packages/dbt_utils/docs/decisions/adr-0001-decision-record-format.mdÌ# FORMAT AND STRUCTURE OF DECISION RECORDS

## CONTEXT
We previousy decicded to record any decisions made in this project using Nygard's architecture decision record (ADR) format. Should we continue with this format or adopt an alternative?

There are multiple options for formatting:
* [MADR 3.0.0-beta.2](https://github.com/adr/madr/blob/3.0.0-beta.2/template/adr-template.md) ‚Äì Markdown Any Decision Records
* [Michael Nygard's template](http://thinkrelevance.com/blog/2011/11/15/documenting-architecture-decisions) ‚Äì What we are using currently
* [Sustainable Architectural Decisions](https://www.infoq.com/articles/sustainable-architectural-design-decisions) ‚Äì The Y-Statements
* Other templates listed at <https://github.com/joelparkerhenderson/architecture_decision_record>

If we choose to adopt a new format, we'll need to also choose whether to re-format previous decisions. The two main options are:
1. Keep the original formatting
1. Re-format all previous records according to MADR

Keeping the original formatting would have the benefit of not altering Nygard's original post, which was adopted as-is for its elegant self-describing nature. It would have the downside of inconsistent formatting though.

Re-formatting would resolve consistency at the cost of altering Nygard's original work.

## DECISION
Chosen option: "MADR 3.0.0-beta.2", because

* MADR is a matured version of the original ADR proposal that represents the state-of-the-art for ADR.
* MADR has ongoing development and is maintained similar to a software project.
* MADR explicitly uses Markdown, which is easy to read and write.
* MADR 3.0 (optionally) contains structured elements in a YAML block for machine-readability.

* MADR allows for structured capturing of any decision.
* The MADR project is active and continues to iterate with new versions.
* The MADR project itself is maintained like sofware with specifications and new versions.

Choosen option: "keep original formatting", because it feels special and deserves to be celebrated, even if there is slight inconsistency of formatting as a result. This decision is easily reversible in the future, if need be.

## STATUS
Accepted.

## CONSEQUENCES
New decisions will follow the MADR 3.0.0-beta.2 format, and we will update this decision and following decisions once MADR 3.0.0 is officially released. However, previous decisions may retain the original Nygard format. All decision records will be renamed according to MADR conventions including moving from `doc/arch` to `docs/decisions`.
*
Ÿ˜õŸ 3709c111e5f233355baa734803746590
Ü7
^Ecommerce_analytics_dbt/dbt_packages/dbt_utils/docs/decisions/adr-0002-cross-database-utils.md˜5---
status: accepted
date: 2022-03-01
deciders: Joel Labes and Jeremy Cohen
consulted: dbt community
informed: dbt community
---
# The future of `dbt_utils` - break it into more logical chunks

## Context and Problem Statement

`dbt_utils` is the most-used package in the [dbt Hub]() by a wide margin and it is installed in 1/3 of weekly active projects (as-of early 2022). The functionality with this package can be categorized into different use cases (each having their own rate of iteration):
- Cross-database macros serve as a foundation to enable compatibility in other packages
- Macros to abstract away complex work
- Useful tests which aren't built into dbt Core
- A catchall for experiments

The `dbt_utils` package is doing a lot, and it could be split up into more logical chunks. If we pull out each category into a stand-alone package, they can each do their own thing without interfering with one another.

How would this affect users, package maintainers, and adapter maintainers?

## Considered Options

For each category of functionality, there are four main options for its future home:
* stay in `dbt_utils`
* move to its own stand-alone package or another existing repository (e.g. [dbt-expectations](https://github.com/calogica/dbt-expectations) in the case of tests, and [dbt-labs-experimental-features](https://github.com/dbt-labs/dbt-labs-experimental-features) in the case of experiments)
* move to definition in Core, implementation in adapters
* complete abandonment / deprecation

Since there are four categories and 4 possibilities for destinations, that gives 4^4 = 256 unique options. Rather than enumerate all of them, we'll restrict discussion to a shorter list:

* Migrate cross-db functions from `dbt_utils` to definition in Core, implementation in adapters
* Split `dbt_utils` into multiple stand-alone packages
* Keep `dbt_utils` as-is

## Decision Outcome

Chosen option: "Migrate cross-db functions from `dbt_utils` to definition in Core, implementation in adapters", because
that was the consensus that emerged from the discussion in [dbt-utils #487](https://github.com/dbt-labs/dbt-utils/discussions/487).

Passthroughs will be left behind for migrated macros (so that calls to `dbt_utils.hash` don't suddenly start failing). New cross-database macros can be added in minor and major releases for dbt Core (but not patch releases). End users will retain the ability to use `dispatch` to shim/extend packages to adapters that don't yet support a particular macro.

Additional decisions:
- Keep tests and non-cross-database macros together in `dbt_utils`
- Move experiments to a separate repo (i.e., the `load_by_period` macro)

## Validation

Each moved macro will be validated by leaving a definition in `dbt_utils` and dispatching it to `dbt-core`. Independent continuous integration (CI) testing will exist within `dbt-core`, adapters, and `dbt_utils` using the [new pytest framework](https://docs.getdbt.com/docs/contributing/testing-a-new-adapter).

## Pros and Cons of the Options

### Definition in Core, implementation in adapters

* Good, because common, reusable functionality that differs across databases will work "out of the box"
* Good, because functionality can subjected to more [rigorous testing](https://docs.getdbt.com/docs/contributing/testing-a-new-adapter)
* Good, because we hope that many package vendors could drop their dependencies on `dbt_utils` altogether, which makes version resolution easier
* Good, because it's more convenient to reference the macro as `dateadd` instead of `dbt_utils.dateadd` (and `dbt.dateadd` is preserved as an option for those that appreciate an explicit namespace)
* Good, because overriding global macros is more simple than overriding package macros
* Good, because changes to macros are more clearly tied to `dbt-core` versions, rather than needing to worry about breaking changes in the matrix of `dbt-core` + `dbt_utils` minor versions
* Good, because it establishes a precedent and pathway for battle-testing and maturing functionality before being promoted to Core
* Neutral, because new cross-database macros will need to wait for the next minor (or major version) of `dbt-core` -- patch versions aren't an option
    * End users can use `dispatch` or the macro can be added to a release of `dbt_utils` until it is promoted to `dbt-core`
* Bad, because **higher barrier to contribution**
    * to contribute to `dbt_utils` today, you just need to be a fairly skilled user of dbt. Even the integration tests are "just" a dbt project. To contribute to `dbt-core` or adapter plugins, you need to also know enough to set up a local development environment, to feel comfortable writing/updating Pythonic integration tests.
* Bad, because unknown **maturity**
    * adding these macros into `dbt-core` "locks" them in. Changes to any macros may result in uglier code due to our commitment to backwards compatibility (e.g. addition of new arguments)
* Bad, because less **macro discoverability**
    * Arguably, the macros in `dbt-core` are less discoverable than the ones in `dbt_utils`. This can be mitigated somewhat via significant manual effort over at [docs.getdbt.com](https://docs.getdbt.com/)
* Bad, because less opportunity to **teach users about macros/packages**
    * The fact that so many projects install `dbt_utils` feels like a good thing ‚Äî in the process, users are prompted to learn about packages (an essential dbt feature), explore other available packages, and realize that anything written in `dbt_utils` is something they fully have the power to write themselves, in their own projects. (That's not the case for most code in `dbt-core` + adapter plugins). In particular, users can write their own generic tests. We want to empower users to realize that they can write their own and not feel constrained by what's available out of the box.

### Split `dbt_utils` into multiple stand-alone packages

* Good, because all the tests could be in one package, which would make the purpose of each package more clear and logically separated.
* Bad, because it is easier to install a single package and then discover more functionality within it. It is non-trivial to search the whole hub for more packages which is a higher barrier than looking within a single `dbt_utils` package curated by dbt Labs.

### Keep `dbt_utils` as-is

* Good, because we wouldn't have to do anything.
* Good, because the user only has to install one package and gets a ton of functionality.
* Bad, because it feels like the `dbt_utils` package is trying to do too much.
* Bad, because each category of macros can't target their own users and dictate their own rate of iteration.

## More Information

The initial public discussion is in [dbt-utils #487](https://github.com/dbt-labs/dbt-utils/discussions/487), and [dbt-core #4813](https://github.com/dbt-labs/dbt-core/issues/4813) captures the main story.
*
Ÿ˜õŸ 6be300a9ea43b0db6a1106c6c986f3fe
˝ 
JEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/README.mdÇ ### Overview
1. Prerequisites
1. Configure credentials
1. Setup Postgres (optional)
1. Setup virtual environment
1. Installation for development
1. Run the integration tests
1. Run tests
1. Creating a new integration test

### Prerequisites
- python3
- Docker

### Configure credentials
Edit the env file for your TARGET in `integration_tests/.env/[TARGET].env`.  These will be used for your profiles.yml.

Load the environment variables:
```shell
set -a; source integration_tests/.env/[TARGET].env; set +a
```

or more specific:
```shell
set -a; source integration_tests/.env/postgres.env; set +a
```

#### Setup Postgres (optional)

Docker and `docker-compose` are both used in testing. Specific instructions for your OS can be found [here](https://docs.docker.com/get-docker/).

Postgres offers the easiest way to test most `dbt-utils` functionality today. Its tests are the fastest to run, and the easiest to set up. To run the Postgres integration tests, you'll have to do one extra step of setting up the test database:

```shell
make setup-db
```
or, alternatively:
```shell
docker-compose up --detach postgres
```

### Setup virtual environment

We strongly recommend using virtual environments when developing code in `dbt-utils`. We recommend creating this virtualenv
in the root of the `dbt-utils` repository. To create a new virtualenv, run:
```shell
python3 -m venv env
source env/bin/activate
```

This will create and activate a new Python virtual environment.

### Installation for development

First make sure that you set up your virtual environment as described above.  Also ensure you have the latest version of pip installed with `pip install --upgrade pip`. Next, install `dbt-core` (and its dependencies) with:

```shell
make dev target=[postgres|redshift|...]
# or
pip install --pre dbt-[postgres|redshift|...] -r dev-requirements.txt
```

or more specific:

```shell
make dev target=postgres
# or
pip install --pre dbt-postgres -r dev-requirements.txt
```

### Run the integration tests

To run all the integration tests on your local machine like they will get run in the CI (using GitHub Actions):

```shell
make test target=postgres
```

or, to run tests for a single model:
```shell
make test target=[postgres|redshift|...]
```

or more specific:

```shell
make test target=postgres
```

Where possible, targets are being run in docker containers (this works for Postgres or in the future Spark for example). For managed services like Snowflake, BigQuery and Redshift this is not possible, hence your own configuration for these services has to be provided in the appropriate env files in `integration_tests/.env/[TARGET].env`

### Creating a new integration test

#### Add your integration test
This directory contains an example dbt project which tests the macros in the `dbt-utils` package. An integration test typically involves making 1) a new seed file 2) a new model file 3) a generic test to assert anticipated behaviour.

For an example integration tests, check out the tests for the `get_url_parameter` macro:

1. [Macro definition](https://github.com/dbt-labs/dbt-utils/blob/main/macros/web/get_url_parameter.sql)
2. [Seed file with fake data](https://github.com/dbt-labs/dbt-utils/blob/main/integration_tests/data/web/data_urls.csv)
3. [Model to test the macro](https://github.com/dbt-labs/dbt-utils/blob/main/integration_tests/models/web/test_urls.sql)
4. [A generic test to assert the macro works as expected](https://github.com/dbt-labs/dbt-utils/blob/main/integration_tests/models/web/schema.yml)

Once you've added all of these files, you should be able to run:

Assuming you are in the `integration_tests` folder,
```shell
dbt deps --target {your_target}
dbt seed --target {your_target}
dbt run --target {your_target} --model {your_model_name}
dbt test --target {your_target} --model {your_model_name}
```

Alternatively:
```shell
dbt deps --target {your_target}
dbt build --target {your_target} --select +{your_model_name}
```

If the tests all pass, then you're good to go! All tests will be run automatically when you create a PR against this repo.*
Ÿ˜õŸ 9362bd2442efc1c4dfa0a6dc8e3105ee
Ã
,Datasets/DOCUMENTATION/dataset_manifest.jsonÔ{
  "dataset_name": "Ecommerce Analytics Production Dataset v2",
  "as_of_date": "2026-12-20",
  "source_batches": [
    "BATCH_001",
    "BATCH_002"
  ],
  "files": {
    "BATCH_001": {
      "customers": 31,
      "products": 42,
      "orders": 328,
      "order_items": 978
    },
    "BATCH_002": {
      "customers": 19,
      "products": 19,
      "orders": 146,
      "order_items": 429
    }
  },
  "raw_rows_total": 1992,
  "intentional_invalid_records": 59,
  "intentional_duplicate_loser_records": 30,
  "intentional_invalid_and_duplicate_total": 89,
  "invalid_duplicate_percentage": 4.47,
  "final_silver_targets": {
    "customers": 40,
    "products": 55,
    "orders": 450,
    "order_items": 1350
  },
  "final_silver_origin_split": {
    "customers": {
      "batch_001": 28,
      "batch_002_new": 12
    },
    "products": {
      "batch_001": 39,
      "batch_002_new": 16
    },
    "orders": {
      "batch_001": 315,
      "batch_002": 135
    },
    "order_items": {
      "batch_001": 945,
      "batch_002": 405
    }
  },
  "batch_001_pending_for_batch_002": {
    "orders_waiting_for_customers": 5,
    "order_items_waiting_for_orders": 15,
    "order_items_waiting_for_products": 12
  },
  "batch_003_pending": {
    "orders_waiting_for_customer_CUST041": 1,
    "order_items_waiting_for_future_order": 3
  },
  "order_date_distribution": {
    "2022": 45,
    "2023": 75,
    "2024": 95,
    "2025": 110,
    "2026": 125
  },
  "financial_reconciliation": {
    "accepted_orders": 450,
    "accepted_item_lines": 1350,
    "item_lines_per_order": 3,
    "failures": 0,
    "tolerance": 0.01
  },
  "snapshot": {
    "expected_rows_after_batch_002": 43,
    "current_customers": 40,
    "new_versions_for": [
      "CUST001",
      "CUST002",
      "CUST003"
    ],
    "no_new_version_for": [
      "CUST004"
    ],
    "tracked_columns": [
      "CITY",
      "STATE"
    ]
  },
  "qa_status": "PASS - programmatic assertions performed against generated CSVs and documentation",
  "qa_checks_passed": 13,
  "qa_checks_failed": 0,
  "rejection_register_row_accuracy": "PASS - all 89 entries verified against exact source row"
}*
Ÿ˜õŸ 3e444f1f0a2b02920a7a4b1f8414e28f
í
/Ecommerce_analytics_dbt/.vscode/extensions.json3{
  "recommendations": [
    "dbtLabsInc.dbt"
  ]
}*
Ÿ˜õŸ 18baaee15faef2253877f31b7718255c
–
aEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/sql/data_star_aggregate.csv?group_field_1,group_field_2,value_field
a,b,1
a,b,2
c,d,3
c,e,4*
⁄˜õŸ dc8c695fd5c7db516aa1d694f72b189d
´
iEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/sql/data_star_quote_identifiers.csvÔªøcolumn_one
a
*
⁄˜õŸ 739bcd16bbea1a27ff9a441b90634339
”
hEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/sql/data_union_events_expected.csv;user_id,event
1,play
2,pause
3,play
4,pause
5,play
6,pause
*
⁄˜õŸ 57f6943d9be7b13073cc4b9784c710dd
„
iEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/sql/data_union_exclude_expected.csvJid,favorite_color,favorite_number
1,,pi
2,,e
3,,4
1,"green",7
2,"pink",13
*
⁄˜õŸ 2f5b399dbcef4b9aec2b4390224835a8
˜
aEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/sql/data_union_expected.csvfid,name,favorite_color,favorite_number
1,"drew",,pi
2,"bob",,e
3,"alice",,4
1,,"green",7
2,,"pink",13
*
⁄˜õŸ b26df8a5e62eb64626a8acf7d9b14276
ƒ
`Ecommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/sql/data_union_table_1.csv4id,name,favorite_number
1,drew,pi
2,bob,e
3,alice,4
*
⁄˜õŸ e3479799304f4726d3b77ffbbf1975bf
£
ZEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/sql/data_unpivot.csvòcustomer_id,created_at,status,segment,name
123,2017-01-01,active,tier 1,name 1
234,2017-02-01,active,tier 3,name 3
567,2017-03-01,churned,tier 2,name 2
*
⁄˜õŸ 3c6801015b6173faf271057590ff6606
•
_Ecommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/sql/data_unpivot_bool.csvïcustomer_id,created_at,status,segment,is_updated
123,2017-01-01,active,tier 1,TRUE
234,2017-02-01,active,tier 3,FALSE
567,2017-03-01,churned,tier 2,
*
⁄˜õŸ 272882d5beb5c89649213e6c750b31ef
≈
hEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/sql/data_unpivot_bool_expected.csv¨customer_id,created_at,prop,val
123,2017-01-01,segment,tier 1
123,2017-01-01,status,active
123,2017-01-01,is_updated,true
234,2017-02-01,segment,tier 3
234,2017-02-01,status,active
234,2017-02-01,is_updated,false
567,2017-03-01,status,churned
567,2017-03-01,is_updated,
567,2017-03-01,segment,tier 2
*
⁄˜õŸ dda0bcaf46e83012bd9c6a1f037b6262
ä
cEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/sql/data_unpivot_expected.csvˆcustomer_id,created_at,prop,val
123,"2017-01-01","segment","tier 1"
123,"2017-01-01","status","active"
234,"2017-02-01","segment","tier 3"
234,"2017-02-01","status","active"
567,"2017-03-01","status","churned"
567,"2017-03-01","segment","tier 2"
*
⁄˜õŸ a107816249aead5c15aa14f26aeb79c2
À
pEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/sql/data_unpivot_original_api_expected.csv™customer_id,created_at,field_name,value
123,2017-01-01,status,active
123,2017-01-01,segment,tier 1
234,2017-02-01,status,active
234,2017-02-01,segment,tier 3
567,2017-03-01,status,churned
567,2017-03-01,segment,tier 2
123,2017-01-01,name,name 1
234,2017-02-01,name,name 3
567,2017-03-01,name,name 2*
⁄˜õŸ 1a4489a19d510fd4e5c98a5161df354e
©
`Ecommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/sql/data_unpivot_quote.csvòCustomer_Id,Created_At,sTaTuS,SEGMENT,Name
123,2017-01-01,active,tier 1,name 1
234,2017-02-01,active,tier 3,name 3
567,2017-03-01,churned,tier 2,name 2
*
⁄˜õŸ 14344c4d2953ba4e75e56d3a3393a6b2
ê
iEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/sql/data_unpivot_quote_expected.csvˆCustomer_Id,Created_At,Prop,Val
123,"2017-01-01","SEGMENT","tier 1"
123,"2017-01-01","sTaTuS","active"
234,"2017-02-01","SEGMENT","tier 3"
234,"2017-02-01","sTaTuS","active"
567,"2017-03-01","sTaTuS","churned"
567,"2017-03-01","SEGMENT","tier 2"
*
⁄˜õŸ 300ce1a86e8d90321a84ab16e7519410
∂
[Ecommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/web/data_url_host.csv™original_url,parsed_url
www.google.co.uk?utm_source=google&utm_medium=cpc&utm_campaign=spring-summer,www.google.co.uk
http://witanddelight.com/2018/01/tips-tricks-how-run-half-marathon-first-time/,witanddelight.com
https://www.nytimes.com/2018/01/01/blog,www.nytimes.com
android-app://m.facebook.com/,m.facebook.com
docs.nytimes.com/2021/01/01/index.js?utm_source=google,docs.nytimes.com
https://m.facebook.com/,m.facebook.com*
⁄˜õŸ f7adf59aebcc8d1641b83bd865874608

[Ecommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/web/data_url_path.csv‰original_url,parsed_path
www.google.co.uk?utm_source=google&utm_medium=cpc&utm_campaign=spring-summer,
http://witanddelight.com/2018/01/tips-tricks-how-run-half-marathon-first-time/,2018/01/tips-tricks-how-run-half-marathon-first-time/
https://www.nytimes.com/2018/01/01/blog,2018/01/01/blog
http://witanddelight.com/2018/01/tips-tricks-how-run-half-marathon-first-time/?utm_source=google&utm_medium=cpc&utm_campaign=spring-summer,2018/01/tips-tricks-how-run-half-marathon-first-time/*
⁄˜õŸ d8bd3d92d57dd68b1c058e534f270fe2
†
WEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/web/data_urls.csvòurl,medium,source
http://drewbanin.com/milky?utm_medium=organic,organic,
http://drewbanin.com/milky?utm_medium=organic&utm_source=github,organic,github
*
⁄˜õŸ 47fa928c6d7240ed6d085e1e5c04eda4
Œ 
$Datasets/BATCH_001/customers_001.csv˘CUSTOMER_ID,CUSTOMER_NAME,GENDER,DATE_OF_BIRTH,EMAIL,CITY,STATE,POSTAL_CODE,REGISTRATION_DATE,PREFERRED_PAYMENT_METHOD,LAST_UPDATED_AT
CUST001,Customer 001,Male,1989-01-06,customer001@example.com,Mumbai,Maharashtra,400001,2022-01-13,Debit Card,2022-01-27 00:00:00
CUST002,Customer 002,Other,1975-02-27,customer002@example.com,Chennai,Tamil Nadu,600001,2022-01-10,Debit Card,2022-03-26 00:00:00
CUST003,Customer 003,Male,1989-04-28,customer003@example.com,Delhi,Delhi,110001,2022-01-15,Debit Card,2022-02-22 00:00:00
CUST004,Customer 004,Female,1989-07-19,customer004@example.com,Jaipur,Rajasthan,302001,2022-01-07,Credit Card,2022-03-19 00:00:00
CUST005,Customer 005,Male,1976-02-10,customer005@example.com,Mumbai,Maharashtra,400001,2022-01-14,Cash on Delivery,2022-02-13 00:00:00
CUST006,Customer 006,Male,2000-09-10,customer006@example.com,Hyderabad,Telangana,500001,2022-01-01,UPI,2022-03-25 00:00:00
CUST007,Customer 007,Male,1968-02-17,customer007@example.com,Jaipur,Rajasthan,302001,2022-01-02,UPI,2022-01-06 00:00:00
CUST008,Customer 008,Female,2004-12-07,customer008@example.com,Delhi,Delhi,110001,2022-01-14,UPI,2022-02-14 00:00:00
CUST009,Customer 009,Female,1974-01-24,customer009@example.com,Chennai,Tamil Nadu,600001,2022-01-05,Credit Card,2022-01-10 00:00:00
CUST010,Customer 010,Other,1989-09-23,customer010@example.com,Bengaluru,Karnataka,560001,2022-01-10,Net Banking,2022-04-27 00:00:00
CUST011,Customer 011,Male,2004-05-28,customer011@example.com,Jaipur,Rajasthan,302001,2023-01-02,UPI,2023-03-09 00:00:00
CUST012,Customer 012,Female,1972-12-09,customer012@example.com,Mumbai,Maharashtra,400001,2023-01-08,Debit Card,2023-01-21 00:00:00
CUST013,Customer 013,Female,1975-04-03,customer013@example.com,Bengaluru,Karnataka,560001,2023-01-04,Credit Card,2023-01-25 00:00:00
CUST014,Customer 014,Male,1989-01-04,customer014@example.com,Kochi,Kerala,682001,2023-01-06,Debit Card,2023-04-02 00:00:00
CUST015,Customer 015,Other,1980-11-26,customer015@example.com,Delhi,Delhi,110001,2023-01-07,Credit Card,2023-03-09 00:00:00
CUST016,Customer 016,Male,1975-12-10,customer016@example.com,Delhi,Delhi,110001,2023-01-11,UPI,2023-04-07 00:00:00
CUST017,Customer 017,Female,2005-12-01,customer017@example.com,Delhi,Delhi,110001,2023-01-02,UPI,2023-01-19 00:00:00
CUST018,Customer 018,Female,1970-01-05,customer018@example.com,Chennai,Tamil Nadu,600001,2023-01-10,Net Banking,2023-04-17 00:00:00
CUST019,Customer 019,Other,1978-04-01,customer019@example.com,Chennai,Tamil Nadu,600001,2023-01-08,Net Banking,2023-02-19 00:00:00
CUST020,Customer 020,Other,1995-10-09,customer020@example.com,Bengaluru,Karnataka,560001,2023-01-08,Cash on Delivery,2023-03-11 00:00:00
CUST021,Customer 021,Female,1966-12-21,customer021@example.com,Pune,Maharashtra,411001,2024-01-02,Net Banking,2024-02-27 00:00:00
CUST022,Customer 022,Female,1968-05-20,customer022@example.com,Mumbai,Maharashtra,400001,2024-01-07,Cash on Delivery,2024-02-18 00:00:00
CUST023,Customer 023,Other,1996-02-02,customer023@example.com,Mumbai,Maharashtra,400001,2024-01-06,Net Banking,2024-01-23 00:00:00
CUST024,Customer 024,Male,1980-12-16,customer024@example.com,Hyderabad,Telangana,500001,2024-01-07,Credit Card,2024-02-12 00:00:00
CUST025,Customer 025,Male,1981-11-03,customer025@example.com,Hyderabad,Telangana,500001,2024-01-05,UPI,2024-02-16 00:00:00
CUST026,Customer 026,Female,1976-04-01,customer026@example.com,Kochi,Kerala,682001,2024-01-12,Credit Card,2024-03-18 00:00:00
CUST027,Customer 027,Other,1984-07-29,customer027@example.com,Jaipur,Rajasthan,302001,2024-01-05,UPI,2024-02-09 00:00:00
CUST028,Customer 028,Female,1980-10-11,customer028@example.com,Bengaluru,Karnataka,560001,2024-01-06,Debit Card,2024-04-08 00:00:00
CUST_BAD001,Bad Customer Email,Female,1990-05-10,not-an-email,Bengaluru,Karnataka,560001,2024-04-10,UPI,2024-04-11 10:00:00
CUST_BAD002,Bad Customer DOB,Male,31-31-1990,bad.dob@example.com,Mumbai,Maharashtra,400001,2024-05-10,Credit Card,2024-05-11 10:00:00
CUST028,Customer 028,Female,1980-10-11,customer028@example.com,Bengaluru,Karnataka,560001,2024-01-08,Debit Card,2024-03-18 00:00:00
*
Ÿ˜õŸ 4bb447731dca29f215f35103ed9ea1b8
⁄È
!Datasets/BATCH_001/orders_001.csváÈORDER_ID,CUSTOMER_ID,ORDER_DATE,ORDER_STATUS,PAYMENT_STATUS,PAYMENT_METHOD,SHIPPING_CITY,SHIPPING_STATE,SHIPPING_POSTAL_CODE,SHIPPING_FEE,DISCOUNT_AMOUNT,ORDER_CHANNEL,TAX_AMOUNT,TOTAL_ORDER_AMOUNT,CURRENCY_CODE,ORDER_UPDATED_AT
ORD0001,CUST001,2022-11-04,PROCESSING,PAID,Cash on Delivery,Delhi,Delhi,110001,60.00,0.00,MOBILE_APP,727.99,31292.72,INR,2022-11-05 09:00:00
ORD0002,CUST003,2022-09-15,CANCELLED,PAID,Credit Card,Bengaluru,Karnataka,560001,60.00,100.00,WEB,1128.71,65113.85,INR,2022-09-16 19:00:00
ORD0003,CUST004,2022-02-01,SHIPPED,PAID,Net Banking,Delhi,Delhi,110001,100.00,50.00,MOBILE_APP,794.73,32144.19,INR,2022-02-02 17:00:00
ORD0004,CUST010,2022-05-20,DELIVERED,PENDING,UPI,Chennai,Tamil Nadu,600001,0.00,0.00,MARKETPLACE,1238.88,81282.15,INR,2022-05-21 12:00:00
ORD0005,CUST010,2022-03-24,SHIPPED,PENDING,Credit Card,Bengaluru,Karnataka,560001,60.00,0.00,MOBILE_APP,923.23,36856.06,INR,2022-03-24 16:00:00
ORD0006,CUST007,2022-05-20,CANCELLED,PAID,UPI,Pune,Maharashtra,411001,0.00,50.00,MOBILE_APP,641.61,46787.30,INR,2022-05-20 08:00:00
ORD0007,CUST002,2022-07-27,PROCESSING,REFUNDED,Debit Card,Bengaluru,Karnataka,560001,100.00,50.00,WEB,718.58,20234.54,INR,2022-07-27 12:00:00
ORD0008,CUST010,2022-06-18,PROCESSING,REFUNDED,Cash on Delivery,Mumbai,Maharashtra,400001,0.00,0.00,MARKETPLACE,902.50,51047.29,INR,2022-06-19 23:00:00
ORD0009,CUST009,2022-03-27,PROCESSING,REFUNDED,Credit Card,Delhi,Delhi,110001,0.00,0.00,WEB,411.57,12196.37,INR,2022-03-27 18:00:00
ORD0010,CUST003,2022-10-27,PROCESSING,PAID,Net Banking,Jaipur,Rajasthan,302001,100.00,0.00,WEB,809.37,56140.00,INR,2022-10-27 22:00:00
ORD0011,CUST006,2022-10-17,CANCELLED,REFUNDED,Credit Card,Kochi,Kerala,682001,60.00,50.00,MOBILE_APP,1126.14,50572.63,INR,2022-10-18 18:00:00
ORD0012,CUST006,2022-02-26,SHIPPED,PAID,UPI,Chennai,Tamil Nadu,600001,100.00,50.00,MARKETPLACE,268.64,18915.06,INR,2022-02-26 15:00:00
ORD0013,CUST008,2022-05-28,SHIPPED,PENDING,Net Banking,Kochi,Kerala,682001,60.00,100.00,MARKETPLACE,509.45,25942.08,INR,2022-05-29 17:00:00
ORD0014,CUST008,2022-03-30,DELIVERED,REFUNDED,Net Banking,Chennai,Tamil Nadu,600001,100.00,100.00,MARKETPLACE,375.90,19170.93,INR,2022-03-31 09:00:00
ORD0015,CUST003,2022-08-05,DELIVERED,REFUNDED,Cash on Delivery,Mumbai,Maharashtra,400001,0.00,0.00,MARKETPLACE,997.97,50896.39,INR,2022-08-05 12:00:00
ORD0016,CUST006,2022-10-02,CANCELLED,PENDING,Debit Card,Mumbai,Maharashtra,400001,100.00,0.00,WEB,764.78,39103.68,INR,2022-10-02 11:00:00
ORD0017,CUST006,2022-06-03,SHIPPED,PENDING,UPI,Mumbai,Maharashtra,400001,60.00,100.00,WEB,1058.79,53958.30,INR,2022-06-04 04:00:00
ORD0018,CUST010,2022-06-28,SHIPPED,REFUNDED,Cash on Delivery,Delhi,Delhi,110001,0.00,50.00,MOBILE_APP,1032.17,52590.79,INR,2022-06-30 00:00:00
ORD0019,CUST002,2022-02-10,CANCELLED,REFUNDED,Net Banking,Bengaluru,Karnataka,560001,60.00,100.00,WEB,546.16,27814.39,INR,2022-02-10 13:00:00
ORD0020,CUST010,2022-11-28,SHIPPED,PAID,Debit Card,Hyderabad,Telangana,500001,80.00,100.00,MOBILE_APP,236.07,12019.55,INR,2022-11-29 17:00:00
ORD0021,CUST010,2022-08-23,CANCELLED,PAID,Net Banking,Pune,Maharashtra,411001,0.00,0.00,WEB,632.62,32263.60,INR,2022-08-23 19:00:00
ORD0022,CUST006,2022-11-05,DELIVERED,PENDING,Net Banking,Bengaluru,Karnataka,560001,0.00,0.00,MOBILE_APP,740.24,37752.03,INR,2022-11-05 14:00:00
ORD0023,CUST009,2022-09-01,PROCESSING,PAID,Debit Card,Delhi,Delhi,110001,100.00,50.00,MOBILE_APP,834.40,42604.25,INR,2022-09-02 14:00:00
ORD0024,CUST004,2022-04-18,SHIPPED,PAID,Debit Card,Bengaluru,Karnataka,560001,40.00,0.00,WEB,915.66,46738.80,INR,2022-04-19 10:00:00
ORD0025,CUST002,2022-05-30,CANCELLED,PENDING,Credit Card,Jaipur,Rajasthan,302001,40.00,100.00,MOBILE_APP,537.41,27347.72,INR,2022-05-30 06:00:00
ORD0026,CUST002,2022-08-13,DELIVERED,REFUNDED,Credit Card,Bengaluru,Karnataka,560001,0.00,0.00,MARKETPLACE,833.17,42491.55,INR,2022-08-14 17:00:00
ORD0027,CUST003,2022-02-10,DELIVERED,REFUNDED,Credit Card,Chennai,Tamil Nadu,600001,60.00,50.00,WEB,1005.27,51278.69,INR,2022-02-11 06:00:00
ORD0028,CUST005,2022-07-14,SHIPPED,REFUNDED,Cash on Delivery,Delhi,Delhi,110001,60.00,0.00,MARKETPLACE,384.37,19663.04,INR,2022-07-14 03:00:00
ORD0029,CUST003,2022-09-15,SHIPPED,REFUNDED,Debit Card,Bengaluru,Karnataka,560001,0.00,50.00,MARKETPLACE,234.12,11889.94,INR,2022-09-15 13:00:00
ORD0030,CUST003,2022-05-01,DELIVERED,PAID,Debit Card,Kochi,Kerala,682001,40.00,100.00,MARKETPLACE,560.01,28500.56,INR,2022-05-02 15:00:00
ORD0031,CUST001,2022-07-19,DELIVERED,PAID,Cash on Delivery,Chennai,Tamil Nadu,600001,100.00,0.00,WEB,563.06,28816.21,INR,2022-07-20 10:00:00
ORD0032,CUST004,2022-10-05,SHIPPED,PAID,Credit Card,Pune,Maharashtra,411001,60.00,0.00,MARKETPLACE,1386.73,70783.09,INR,2022-10-06 05:00:00
ORD0033,CUST005,2022-08-30,PROCESSING,REFUNDED,Debit Card,Bengaluru,Karnataka,560001,0.00,0.00,MARKETPLACE,500.50,25525.52,INR,2022-08-30 13:00:00
ORD0034,CUST001,2022-12-08,SHIPPED,PENDING,UPI,Delhi,Delhi,110001,100.00,100.00,MOBILE_APP,997.79,50887.08,INR,2022-12-08 05:00:00
ORD0035,CUST005,2022-07-16,CANCELLED,PENDING,Debit Card,Delhi,Delhi,110001,0.00,100.00,MOBILE_APP,838.97,42687.60,INR,2022-07-16 20:00:00
ORD0036,CUST006,2022-11-08,PROCESSING,REFUNDED,Credit Card,Pune,Maharashtra,411001,80.00,100.00,MARKETPLACE,617.22,31458.19,INR,2022-11-10 00:00:00
ORD0037,CUST010,2022-11-21,DELIVERED,PAID,UPI,Jaipur,Rajasthan,302001,100.00,0.00,MARKETPLACE,730.97,37379.65,INR,2022-11-22 17:00:00
ORD0038,CUST008,2022-03-04,PROCESSING,PENDING,Cash on Delivery,Jaipur,Rajasthan,302001,40.00,0.00,MARKETPLACE,809.13,41305.52,INR,2022-03-05 01:00:00
ORD0039,CUST001,2022-10-09,PROCESSING,PAID,Net Banking,Kochi,Kerala,682001,0.00,100.00,MARKETPLACE,682.28,34696.15,INR,2022-10-09 02:00:00
ORD0040,CUST009,2022-04-17,CANCELLED,PENDING,Credit Card,Jaipur,Rajasthan,302001,60.00,50.00,MOBILE_APP,1367.87,69771.31,INR,2022-04-17 03:00:00
ORD0041,CUST005,2022-05-20,CANCELLED,PAID,Cash on Delivery,Kochi,Kerala,682001,0.00,50.00,MARKETPLACE,740.65,37723.23,INR,2022-05-21 21:00:00
ORD0042,CUST009,2022-11-27,DELIVERED,REFUNDED,Cash on Delivery,Hyderabad,Telangana,500001,100.00,0.00,MOBILE_APP,1417.21,72377.79,INR,2022-11-28 20:00:00
ORD0043,CUST002,2022-10-14,SHIPPED,PENDING,Cash on Delivery,Hyderabad,Telangana,500001,40.00,50.00,MOBILE_APP,552.20,28152.22,INR,2022-10-14 23:00:00
ORD0044,CUST001,2022-09-14,SHIPPED,PAID,Debit Card,Delhi,Delhi,110001,80.00,50.00,WEB,914.41,46664.91,INR,2022-09-15 09:00:00
ORD0045,CUST009,2022-05-27,CANCELLED,REFUNDED,Cash on Delivery,Mumbai,Maharashtra,400001,0.00,100.00,WEB,980.50,49905.51,INR,2022-05-28 11:00:00
ORD0046,CUST008,2023-10-04,DELIVERED,PENDING,Credit Card,Chennai,Tamil Nadu,600001,100.00,0.00,MARKETPLACE,355.47,18228.76,INR,2023-10-04 14:00:00
ORD0047,CUST001,2023-09-26,SHIPPED,PAID,Debit Card,Mumbai,Maharashtra,400001,40.00,100.00,MARKETPLACE,582.21,29632.54,INR,2023-09-26 18:00:00
ORD0048,CUST016,2023-10-03,CANCELLED,PENDING,Cash on Delivery,Jaipur,Rajasthan,302001,100.00,100.00,WEB,521.24,26583.06,INR,2023-10-03 21:00:00
ORD0049,CUST002,2023-07-01,SHIPPED,REFUNDED,Debit Card,Delhi,Delhi,110001,40.00,0.00,MOBILE_APP,320.22,16371.09,INR,2023-07-01 07:00:00
ORD0050,CUST015,2023-10-10,DELIVERED,REFUNDED,Credit Card,Mumbai,Maharashtra,400001,60.00,0.00,WEB,709.66,36252.78,INR,2023-10-11 19:00:00
ORD0051,CUST012,2023-06-02,CANCELLED,PENDING,UPI,Pune,Maharashtra,411001,0.00,0.00,WEB,972.45,49594.90,INR,2023-06-02 23:00:00
ORD0052,CUST016,2023-04-01,DELIVERED,REFUNDED,Debit Card,Bengaluru,Karnataka,560001,40.00,50.00,WEB,886.00,45175.88,INR,2023-04-02 16:00:00
ORD0053,CUST006,2023-02-08,CANCELLED,REFUNDED,Debit Card,Kochi,Kerala,682001,80.00,100.00,WEB,1084.99,55314.52,INR,2023-02-09 10:00:00
ORD0054,CUST004,2023-11-08,PROCESSING,REFUNDED,UPI,Hyderabad,Telangana,500001,60.00,100.00,MOBILE_APP,934.83,47636.12,INR,2023-11-08 04:00:00
ORD0055,CUST002,2023-09-21,PROCESSING,PENDING,Credit Card,Bengaluru,Karnataka,560001,100.00,50.00,MOBILE_APP,1000.99,51100.49,INR,2023-09-22 07:00:00
ORD0056,CUST018,2023-06-07,CANCELLED,PENDING,Net Banking,Chennai,Tamil Nadu,600001,60.00,100.00,MOBILE_APP,584.13,29750.43,INR,2023-06-08 19:00:00
ORD0057,CUST002,2023-07-21,DELIVERED,PAID,Debit Card,Pune,Maharashtra,411001,100.00,50.00,MOBILE_APP,614.25,31376.76,INR,2023-07-21 04:00:00
ORD0058,CUST003,2023-05-31,DELIVERED,PENDING,UPI,Kochi,Kerala,682001,60.00,0.00,WEB,1371.98,70030.88,INR,2023-06-01 02:00:00
ORD0059,CUST017,2023-10-01,DELIVERED,PENDING,UPI,Jaipur,Rajasthan,302001,80.00,0.00,WEB,635.43,32486.84,INR,2023-10-02 08:00:00
ORD0060,CUST006,2023-02-17,DELIVERED,PENDING,Debit Card,Mumbai,Maharashtra,400001,0.00,100.00,MOBILE_APP,287.13,14543.77,INR,2023-02-18 01:00:00
ORD0061,CUST001,2023-06-01,DELIVERED,REFUNDED,Credit Card,Hyderabad,Telangana,500001,100.00,50.00,WEB,1297.13,66203.59,INR,2023-06-02 10:00:00
ORD0062,CUST014,2023-07-22,PROCESSING,PENDING,Cash on Delivery,Hyderabad,Telangana,500001,100.00,50.00,WEB,740.21,37800.84,INR,2023-07-22 08:00:00
ORD0063,CUST019,2023-09-06,SHIPPED,PENDING,Debit Card,Pune,Maharashtra,411001,60.00,100.00,MARKETPLACE,835.43,42566.89,INR,2023-09-06 08:00:00
ORD0064,CUST012,2023-04-29,SHIPPED,PAID,Debit Card,Chennai,Tamil Nadu,600001,40.00,50.00,MARKETPLACE,331.64,16903.60,INR,2023-04-30 01:00:00
ORD0065,CUST004,2023-06-07,CANCELLED,REFUNDED,Cash on Delivery,Chennai,Tamil Nadu,600001,0.00,0.00,MARKETPLACE,809.03,41260.76,INR,2023-06-07 09:00:00
ORD0066,CUST010,2023-09-09,PROCESSING,PENDING,Cash on Delivery,Hyderabad,Telangana,500001,0.00,0.00,MOBILE_APP,546.53,27873.14,INR,2023-09-10 23:00:00
ORD0067,CUST020,2023-10-27,DELIVERED,PENDING,Cash on Delivery,Jaipur,Rajasthan,302001,100.00,0.00,MOBILE_APP,1201.47,61375.17,INR,2023-10-27 21:00:00
ORD0068,CUST013,2023-03-14,SHIPPED,PAID,Net Banking,Bengaluru,Karnataka,560001,0.00,50.00,WEB,776.92,39572.92,INR,2023-03-15 04:00:00
ORD0069,CUST004,2023-12-06,DELIVERED,PENDING,Net Banking,Mumbai,Maharashtra,400001,0.00,50.00,WEB,1222.48,62296.43,INR,2023-12-06 21:00:00
ORD0070,CUST017,2023-11-28,CANCELLED,PENDING,Credit Card,Kochi,Kerala,682001,0.00,100.00,MARKETPLACE,631.93,32128.21,INR,2023-11-28 16:00:00
ORD0071,CUST009,2023-04-30,CANCELLED,REFUNDED,Credit Card,Mumbai,Maharashtra,400001,40.00,0.00,MOBILE_APP,579.01,29569.76,INR,2023-04-30 15:00:00
ORD0072,CUST011,2023-07-19,DELIVERED,PENDING,UPI,Bengaluru,Karnataka,560001,100.00,100.00,WEB,1076.68,54910.71,INR,2023-07-19 14:00:00
ORD0073,CUST013,2023-03-16,CANCELLED,REFUNDED,Credit Card,Hyderabad,Telangana,500001,100.00,100.00,MARKETPLACE,607.76,30995.68,INR,2023-03-17 16:00:00
ORD0074,CUST013,2023-03-13,SHIPPED,PAID,Cash on Delivery,Mumbai,Maharashtra,400001,80.00,50.00,MOBILE_APP,798.69,40763.12,INR,2023-03-13 18:00:00
ORD0075,CUST003,2023-07-05,DELIVERED,PAID,Debit Card,Hyderabad,Telangana,500001,80.00,0.00,MOBILE_APP,1531.03,78162.28,INR,2023-07-06 16:00:00
ORD0076,CUST014,2023-03-12,DELIVERED,PENDING,Credit Card,Kochi,Kerala,682001,60.00,0.00,MARKETPLACE,341.23,17462.67,INR,2023-03-12 16:00:00
ORD0077,CUST013,2023-03-23,DELIVERED,PAID,Debit Card,Mumbai,Maharashtra,400001,40.00,100.00,MOBILE_APP,1208.61,61579.10,INR,2023-03-24 17:00:00
ORD0078,CUST009,2023-02-12,SHIPPED,REFUNDED,Debit Card,Mumbai,Maharashtra,400001,80.00,0.00,MARKETPLACE,811.75,41479.42,INR,2023-02-12 05:00:00
ORD0079,CUST001,2023-07-11,SHIPPED,PAID,Cash on Delivery,Hyderabad,Telangana,500001,0.00,0.00,MARKETPLACE,813.52,41489.34,INR,2023-07-11 14:00:00
ORD0080,CUST020,2023-05-10,PROCESSING,REFUNDED,Credit Card,Pune,Maharashtra,411001,100.00,0.00,WEB,496.05,25398.63,INR,2023-05-11 10:00:00
ORD0081,CUST001,2023-05-31,SHIPPED,PAID,Credit Card,Bengaluru,Karnataka,560001,60.00,50.00,WEB,470.21,23990.50,INR,2023-06-01 14:00:00
ORD0082,CUST002,2023-02-03,SHIPPED,PENDING,Net Banking,Pune,Maharashtra,411001,0.00,100.00,MARKETPLACE,943.07,47996.37,INR,2023-02-03 03:00:00
ORD0083,CUST003,2023-02-16,CANCELLED,PAID,Credit Card,Pune,Maharashtra,411001,40.00,0.00,MOBILE_APP,843.60,43063.40,INR,2023-02-16 21:00:00
ORD0084,CUST002,2023-04-26,SHIPPED,PAID,UPI,Delhi,Delhi,110001,40.00,0.00,MARKETPLACE,411.29,21015.90,INR,2023-04-26 23:00:00
ORD0085,CUST014,2023-04-20,CANCELLED,PENDING,Net Banking,Pune,Maharashtra,411001,40.00,0.00,MARKETPLACE,1276.79,65156.07,INR,2023-04-21 06:00:00
ORD0086,CUST019,2023-07-01,CANCELLED,PENDING,Debit Card,Pune,Maharashtra,411001,80.00,0.00,MOBILE_APP,844.19,43133.55,INR,2023-07-02 16:00:00
ORD0087,CUST019,2023-10-27,DELIVERED,REFUNDED,Cash on Delivery,Hyderabad,Telangana,500001,60.00,0.00,WEB,771.17,39389.53,INR,2023-10-28 02:00:00
ORD0088,CUST008,2023-03-25,CANCELLED,PENDING,Cash on Delivery,Pune,Maharashtra,411001,0.00,100.00,MOBILE_APP,892.39,45411.84,INR,2023-03-26 00:00:00
ORD0089,CUST003,2023-11-14,CANCELLED,PAID,Credit Card,Chennai,Tamil Nadu,600001,40.00,0.00,WEB,1229.02,62719.88,INR,2023-11-15 21:00:00
ORD0090,CUST014,2023-08-01,SHIPPED,PAID,Debit Card,Pune,Maharashtra,411001,60.00,100.00,MARKETPLACE,479.55,24417.13,INR,2023-08-01 04:00:00
ORD0091,CUST011,2023-08-05,DELIVERED,REFUNDED,Cash on Delivery,Jaipur,Rajasthan,302001,0.00,0.00,MARKETPLACE,553.42,28224.29,INR,2023-08-05 19:00:00
ORD0092,CUST002,2023-08-17,CANCELLED,PAID,Credit Card,Pune,Maharashtra,411001,100.00,50.00,MARKETPLACE,436.51,22311.93,INR,2023-08-17 11:00:00
ORD0093,CUST015,2023-03-07,PROCESSING,PAID,Credit Card,Jaipur,Rajasthan,302001,40.00,100.00,MARKETPLACE,1239.61,63160.06,INR,2023-03-08 16:00:00
ORD0094,CUST005,2023-06-14,CANCELLED,PENDING,Credit Card,Delhi,Delhi,110001,60.00,0.00,WEB,513.00,26223.12,INR,2023-06-15 22:00:00
ORD0095,CUST016,2023-04-20,PROCESSING,PENDING,Debit Card,Bengaluru,Karnataka,560001,40.00,0.00,MARKETPLACE,551.98,28190.90,INR,2023-04-21 06:00:00
ORD0096,CUST010,2023-06-30,SHIPPED,PENDING,Net Banking,Bengaluru,Karnataka,560001,80.00,0.00,WEB,890.25,45482.65,INR,2023-07-01 13:00:00
ORD0097,CUST004,2023-10-21,DELIVERED,PENDING,Debit Card,Chennai,Tamil Nadu,600001,40.00,100.00,WEB,677.73,34504.35,INR,2023-10-21 23:00:00
ORD0098,CUST017,2023-03-10,CANCELLED,PENDING,Net Banking,Delhi,Delhi,110001,100.00,50.00,MOBILE_APP,486.01,24836.63,INR,2023-03-11 22:00:00
ORD0099,CUST005,2023-11-01,SHIPPED,PENDING,Debit Card,Chennai,Tamil Nadu,600001,80.00,100.00,MARKETPLACE,295.33,15041.62,INR,2023-11-01 23:00:00
ORD0100,CUST015,2023-08-16,DELIVERED,PAID,Net Banking,Jaipur,Rajasthan,302001,0.00,0.00,WEB,837.90,42732.76,INR,2023-08-17 16:00:00
ORD0101,CUST009,2023-05-19,DELIVERED,REFUNDED,Credit Card,Kochi,Kerala,682001,40.00,50.00,WEB,404.30,20609.45,INR,2023-05-19 19:00:00
ORD0102,CUST009,2023-10-25,PROCESSING,REFUNDED,Credit Card,Kochi,Kerala,682001,0.00,0.00,MOBILE_APP,713.09,36367.65,INR,2023-10-26 05:00:00
ORD0103,CUST013,2023-03-03,DELIVERED,PENDING,Credit Card,Kochi,Kerala,682001,40.00,100.00,WEB,894.73,45571.16,INR,2023-03-03 15:00:00
ORD0104,CUST013,2023-03-26,CANCELLED,REFUNDED,Debit Card,Hyderabad,Telangana,500001,40.00,50.00,MOBILE_APP,550.88,28084.82,INR,2023-03-27 12:00:00
ORD0105,CUST007,2023-04-27,DELIVERED,REFUNDED,Cash on Delivery,Chennai,Tamil Nadu,600001,40.00,0.00,MOBILE_APP,798.94,40785.99,INR,2023-04-27 11:00:00
ORD0106,CUST014,2023-02-12,DELIVERED,PENDING,UPI,Hyderabad,Telangana,500001,60.00,50.00,WEB,1059.01,54019.32,INR,2023-02-12 04:00:00
ORD0107,CUST011,2023-07-04,DELIVERED,REFUNDED,UPI,Kochi,Kerala,682001,100.00,0.00,MARKETPLACE,867.33,44333.88,INR,2023-07-05 11:00:00
ORD0108,CUST013,2023-09-05,SHIPPED,PAID,UPI,Chennai,Tamil Nadu,600001,40.00,0.00,MOBILE_APP,236.03,12077.73,INR,2023-09-06 04:00:00
ORD0109,CUST012,2023-04-18,CANCELLED,REFUNDED,Cash on Delivery,Pune,Maharashtra,411001,100.00,0.00,MARKETPLACE,1063.90,54358.69,INR,2023-04-18 22:00:00
ORD0110,CUST017,2023-03-24,DELIVERED,PENDING,Debit Card,Chennai,Tamil Nadu,600001,100.00,0.00,MARKETPLACE,319.96,16418.03,INR,2023-03-24 04:00:00
ORD0111,CUST006,2023-02-15,CANCELLED,PAID,Net Banking,Kochi,Kerala,682001,60.00,0.00,WEB,1595.55,81433.17,INR,2023-02-15 04:00:00
ORD0112,CUST016,2023-03-10,CANCELLED,REFUNDED,Credit Card,Bengaluru,Karnataka,560001,80.00,50.00,WEB,1078.97,55057.65,INR,2023-03-10 12:00:00
ORD0113,CUST003,2023-10-09,DELIVERED,REFUNDED,Cash on Delivery,Jaipur,Rajasthan,302001,100.00,0.00,WEB,1030.47,52653.97,INR,2023-10-10 16:00:00
ORD0114,CUST018,2023-08-21,SHIPPED,PENDING,Credit Card,Bengaluru,Karnataka,560001,0.00,50.00,MARKETPLACE,486.02,24736.84,INR,2023-08-22 09:00:00
ORD0115,CUST015,2023-06-07,PROCESSING,PENDING,Credit Card,Pune,Maharashtra,411001,40.00,0.00,WEB,681.70,34806.79,INR,2023-06-08 14:00:00
ORD0116,CUST015,2023-11-09,CANCELLED,PAID,Credit Card,Delhi,Delhi,110001,40.00,50.00,WEB,1276.67,65099.92,INR,2023-11-10 12:00:00
ORD0117,CUST005,2023-10-12,CANCELLED,PAID,UPI,Mumbai,Maharashtra,400001,100.00,0.00,WEB,949.85,48542.54,INR,2023-10-13 05:00:00
ORD0118,CUST016,2023-07-16,DELIVERED,REFUNDED,Cash on Delivery,Chennai,Tamil Nadu,600001,0.00,0.00,MOBILE_APP,295.17,15053.71,INR,2023-07-17 04:00:00
ORD0119,CUST018,2023-10-10,DELIVERED,PENDING,Debit Card,Pune,Maharashtra,411001,80.00,0.00,MARKETPLACE,867.44,44319.28,INR,2023-10-11 07:00:00
ORD0120,CUST005,2023-08-29,PROCESSING,REFUNDED,Credit Card,Jaipur,Rajasthan,302001,40.00,100.00,MOBILE_APP,1141.59,58161.10,INR,2023-08-30 14:00:00
ORD0121,CUST002,2024-06-27,PROCESSING,PAID,UPI,Kochi,Kerala,682001,60.00,100.00,MOBILE_APP,388.14,19755.04,INR,2024-06-27 18:00:00
ORD0122,CUST003,2024-09-22,DELIVERED,REFUNDED,UPI,Bengaluru,Karnataka,560001,40.00,50.00,MARKETPLACE,1375.62,70146.49,INR,2024-09-23 14:00:00
ORD0123,CUST026,2024-02-11,DELIVERED,REFUNDED,Net Banking,Chennai,Tamil Nadu,600001,80.00,50.00,MOBILE_APP,586.34,29933.21,INR,2024-02-12 01:00:00
ORD0124,CUST021,2024-08-29,SHIPPED,PAID,Credit Card,Hyderabad,Telangana,500001,60.00,0.00,MOBILE_APP,559.18,28578.23,INR,2024-08-29 09:00:00
ORD0125,CUST003,2024-05-11,SHIPPED,REFUNDED,Net Banking,Jaipur,Rajasthan,302001,100.00,0.00,WEB,650.60,33280.70,INR,2024-05-11 22:00:00
ORD0126,CUST021,2024-05-15,SHIPPED,PAID,Credit Card,Pune,Maharashtra,411001,100.00,100.00,MARKETPLACE,254.97,13003.64,INR,2024-05-16 22:00:00
ORD0127,CUST027,2024-02-20,DELIVERED,PENDING,UPI,Chennai,Tamil Nadu,600001,80.00,100.00,WEB,549.25,27991.90,INR,2024-02-21 23:00:00
ORD0128,CUST026,2024-04-08,SHIPPED,PAID,Net Banking,Bengaluru,Karnataka,560001,100.00,50.00,MARKETPLACE,263.19,13472.85,INR,2024-04-09 10:00:00
ORD0129,CUST018,2024-10-02,DELIVERED,PENDING,Debit Card,Mumbai,Maharashtra,400001,80.00,50.00,WEB,670.17,34208.82,INR,2024-10-03 20:00:00
ORD0130,CUST024,2024-09-29,DELIVERED,PENDING,Credit Card,Mumbai,Maharashtra,400001,0.00,0.00,MOBILE_APP,873.29,44537.71,INR,2024-09-29 14:00:00
ORD0131,CUST028,2024-08-22,DELIVERED,REFUNDED,Credit Card,Delhi,Delhi,110001,0.00,0.00,MOBILE_APP,598.67,30532.28,INR,2024-08-23 13:00:00
ORD0132,CUST004,2024-03-14,SHIPPED,PENDING,Cash on Delivery,Hyderabad,Telangana,500001,40.00,0.00,MARKETPLACE,543.65,27765.94,INR,2024-03-15 12:00:00
ORD0133,CUST024,2024-02-17,SHIPPED,PAID,Debit Card,Hyderabad,Telangana,500001,0.00,50.00,WEB,670.46,34143.54,INR,2024-02-18 09:00:00
ORD0134,CUST010,2024-05-02,DELIVERED,PENDING,Credit Card,Chennai,Tamil Nadu,600001,40.00,100.00,MARKETPLACE,904.58,46073.60,INR,2024-05-02 07:00:00
ORD0135,CUST024,2024-02-08,DELIVERED,PENDING,Debit Card,Hyderabad,Telangana,500001,100.00,50.00,MOBILE_APP,593.97,30342.43,INR,2024-02-09 10:00:00
ORD0136,CUST003,2024-10-19,PROCESSING,REFUNDED,Cash on Delivery,Jaipur,Rajasthan,302001,0.00,0.00,WEB,941.40,48011.40,INR,2024-10-19 23:00:00
ORD0137,CUST019,2024-05-31,SHIPPED,PENDING,Net Banking,Mumbai,Maharashtra,400001,100.00,0.00,MOBILE_APP,619.79,31709.30,INR,2024-06-01 02:00:00
ORD0138,CUST022,2024-07-03,DELIVERED,PAID,Cash on Delivery,Mumbai,Maharashtra,400001,100.00,0.00,MARKETPLACE,368.29,18882.79,INR,2024-07-04 08:00:00
ORD0139,CUST004,2024-05-02,DELIVERED,REFUNDED,Net Banking,Kochi,Kerala,682001,80.00,50.00,WEB,1605.46,81908.63,INR,2024-05-02 12:00:00
ORD0140,CUST027,2024-09-23,CANCELLED,PENDING,Debit Card,Mumbai,Maharashtra,400001,60.00,0.00,MOBILE_APP,446.70,22841.54,INR,2024-09-24 08:00:00
ORD0141,CUST009,2024-02-02,DELIVERED,REFUNDED,Debit Card,Delhi,Delhi,110001,40.00,100.00,MARKETPLACE,644.41,32804.77,INR,2024-02-02 09:00:00
ORD0142,CUST008,2024-04-02,DELIVERED,REFUNDED,Net Banking,Bengaluru,Karnataka,560001,80.00,0.00,MARKETPLACE,503.25,25745.70,INR,2024-04-02 19:00:00
ORD0143,CUST002,2024-10-23,SHIPPED,PAID,Credit Card,Mumbai,Maharashtra,400001,80.00,0.00,WEB,406.04,20787.92,INR,2024-10-23 02:00:00
ORD0144,CUST004,2024-05-16,CANCELLED,PENDING,Cash on Delivery,Hyderabad,Telangana,500001,0.00,0.00,WEB,1300.45,66323.09,INR,2024-05-18 00:00:00
ORD0145,CUST026,2024-05-21,SHIPPED,PENDING,Cash on Delivery,Mumbai,Maharashtra,400001,0.00,0.00,MOBILE_APP,642.48,32766.26,INR,2024-05-21 23:00:00
ORD0146,CUST008,2024-02-24,SHIPPED,PAID,UPI,Jaipur,Rajasthan,302001,100.00,0.00,MARKETPLACE,611.76,31299.66,INR,2024-02-25 11:00:00
ORD0147,CUST019,2024-11-25,PROCESSING,REFUNDED,UPI,Kochi,Kerala,682001,40.00,100.00,WEB,365.80,18596.03,INR,2024-11-25 18:00:00
ORD0148,CUST008,2024-08-15,DELIVERED,PAID,Credit Card,Bengaluru,Karnataka,560001,100.00,50.00,WEB,321.58,16450.34,INR,2024-08-16 07:00:00
ORD0149,CUST009,2024-10-09,SHIPPED,PENDING,Credit Card,Hyderabad,Telangana,500001,40.00,0.00,WEB,1106.55,56474.26,INR,2024-10-09 08:00:00
ORD0150,CUST010,2024-04-14,PROCESSING,PAID,Net Banking,Bengaluru,Karnataka,560001,0.00,50.00,WEB,402.93,20499.33,INR,2024-04-14 13:00:00
ORD0151,CUST014,2024-06-17,DELIVERED,PAID,Cash on Delivery,Pune,Maharashtra,411001,80.00,0.00,MOBILE_APP,1180.19,60269.54,INR,2024-06-18 15:00:00
ORD0152,CUST017,2024-10-01,PROCESSING,REFUNDED,UPI,Kochi,Kerala,682001,80.00,100.00,MARKETPLACE,1245.35,63493.04,INR,2024-10-01 16:00:00
ORD0153,CUST008,2024-07-04,SHIPPED,PAID,Debit Card,Delhi,Delhi,110001,60.00,50.00,MARKETPLACE,535.17,27303.84,INR,2024-07-04 04:00:00
ORD0154,CUST017,2024-05-29,CANCELLED,REFUNDED,UPI,Mumbai,Maharashtra,400001,100.00,50.00,WEB,972.48,49646.58,INR,2024-05-29 20:00:00
ORD0155,CUST007,2024-05-17,SHIPPED,PENDING,Net Banking,Delhi,Delhi,110001,80.00,0.00,WEB,1091.98,55770.77,INR,2024-05-17 05:00:00
ORD0156,CUST001,2024-10-14,PROCESSING,REFUNDED,Net Banking,Delhi,Delhi,110001,0.00,0.00,WEB,442.34,22559.21,INR,2024-10-15 14:00:00
ORD0157,CUST012,2024-10-04,DELIVERED,REFUNDED,Debit Card,Jaipur,Rajasthan,302001,80.00,0.00,WEB,1394.78,71213.53,INR,2024-10-05 09:00:00
ORD0158,CUST018,2024-07-20,DELIVERED,PENDING,Credit Card,Pune,Maharashtra,411001,80.00,0.00,MOBILE_APP,870.78,44489.90,INR,2024-07-20 18:00:00
ORD0159,CUST021,2024-10-17,CANCELLED,PENDING,Debit Card,Bengaluru,Karnataka,560001,80.00,100.00,MARKETPLACE,470.36,23968.36,INR,2024-10-18 00:00:00
ORD0160,CUST026,2024-08-29,SHIPPED,PENDING,Net Banking,Pune,Maharashtra,411001,40.00,100.00,MOBILE_APP,1080.82,55062.00,INR,2024-08-30 09:00:00
ORD0161,CUST023,2024-02-03,PROCESSING,PENDING,Net Banking,Bengaluru,Karnataka,560001,0.00,0.00,WEB,1032.87,52676.18,INR,2024-02-03 21:00:00
ORD0162,CUST015,2024-08-15,PROCESSING,PENDING,Debit Card,Jaipur,Rajasthan,302001,80.00,0.00,MOBILE_APP,546.01,27926.66,INR,2024-08-16 15:00:00
ORD0163,CUST007,2024-10-07,PROCESSING,PENDING,Credit Card,Jaipur,Rajasthan,302001,100.00,0.00,MOBILE_APP,564.41,28885.14,INR,2024-10-08 15:00:00
ORD0164,CUST007,2024-10-26,PROCESSING,PAID,UPI,Kochi,Kerala,682001,40.00,100.00,MOBILE_APP,217.68,11041.77,INR,2024-10-26 18:00:00
ORD0165,CUST021,2024-03-09,CANCELLED,PAID,Debit Card,Mumbai,Maharashtra,400001,60.00,100.00,WEB,890.33,45366.75,INR,2024-03-10 03:00:00
ORD0166,CUST023,2024-12-07,DELIVERED,PENDING,UPI,Jaipur,Rajasthan,302001,100.00,50.00,MARKETPLACE,313.40,16033.49,INR,2024-12-08 09:00:00
ORD0167,CUST001,2024-11-24,CANCELLED,REFUNDED,Debit Card,Pune,Maharashtra,411001,80.00,100.00,WEB,953.47,48607.11,INR,2024-11-25 02:00:00
ORD0168,CUST027,2024-10-14,PROCESSING,REFUNDED,Cash on Delivery,Jaipur,Rajasthan,302001,40.00,100.00,MOBILE_APP,1046.60,53316.48,INR,2024-10-14 16:00:00
ORD0169,CUST025,2024-09-29,CANCELLED,PAID,UPI,Kochi,Kerala,682001,40.00,50.00,MARKETPLACE,454.05,23146.50,INR,2024-09-29 06:00:00
ORD0170,CUST001,2024-02-25,SHIPPED,PAID,UPI,Hyderabad,Telangana,500001,80.00,0.00,MOBILE_APP,747.33,38193.92,INR,2024-02-25 18:00:00
ORD0171,CUST015,2024-07-06,DELIVERED,REFUNDED,Cash on Delivery,Jaipur,Rajasthan,302001,60.00,0.00,MOBILE_APP,834.10,42599.04,INR,2024-07-07 10:00:00
ORD0172,CUST005,2024-06-06,SHIPPED,PENDING,UPI,Chennai,Tamil Nadu,600001,80.00,100.00,WEB,534.02,27215.24,INR,2024-06-06 23:00:00
ORD0173,CUST027,2024-03-25,DELIVERED,PENDING,UPI,Delhi,Delhi,110001,0.00,100.00,WEB,1411.03,71862.48,INR,2024-03-26 21:00:00
ORD0174,CUST004,2024-02-06,SHIPPED,PENDING,Credit Card,Mumbai,Maharashtra,400001,60.00,0.00,MARKETPLACE,297.17,15215.46,INR,2024-02-07 02:00:00
ORD0175,CUST019,2024-08-05,CANCELLED,PAID,Debit Card,Delhi,Delhi,110001,60.00,0.00,MARKETPLACE,320.44,16402.38,INR,2024-08-06 16:00:00
ORD0176,CUST009,2024-09-30,SHIPPED,REFUNDED,UPI,Delhi,Delhi,110001,60.00,0.00,MARKETPLACE,503.31,25729.03,INR,2024-10-01 02:00:00
ORD0177,CUST011,2024-12-06,DELIVERED,PENDING,Debit Card,Hyderabad,Telangana,500001,80.00,100.00,MARKETPLACE,1165.62,59426.43,INR,2024-12-06 13:00:00
ORD0178,CUST014,2024-09-18,DELIVERED,REFUNDED,Debit Card,Hyderabad,Telangana,500001,40.00,50.00,MARKETPLACE,1108.64,56530.81,INR,2024-09-18 20:00:00
ORD0179,CUST001,2024-06-19,PROCESSING,PAID,Debit Card,Pune,Maharashtra,411001,80.00,50.00,WEB,677.05,34559.47,INR,2024-06-20 21:00:00
ORD0180,CUST024,2024-02-10,SHIPPED,REFUNDED,Credit Card,Hyderabad,Telangana,500001,100.00,100.00,WEB,894.47,45617.95,INR,2024-02-11 16:00:00
ORD0181,CUST004,2024-12-09,CANCELLED,PENDING,Cash on Delivery,Pune,Maharashtra,411001,100.00,0.00,MARKETPLACE,730.17,37338.57,INR,2024-12-09 02:00:00
ORD0182,CUST006,2024-11-28,DELIVERED,REFUNDED,Net Banking,Jaipur,Rajasthan,302001,0.00,0.00,MOBILE_APP,1056.85,53899.42,INR,2024-11-28 08:00:00
ORD0183,CUST024,2024-08-01,PROCESSING,REFUNDED,Net Banking,Pune,Maharashtra,411001,100.00,0.00,MARKETPLACE,840.97,42989.62,INR,2024-08-02 15:00:00
ORD0184,CUST013,2024-02-03,PROCESSING,REFUNDED,Net Banking,Chennai,Tamil Nadu,600001,80.00,0.00,WEB,761.53,38917.82,INR,2024-02-03 03:00:00
ORD0185,CUST002,2024-11-19,SHIPPED,PENDING,UPI,Delhi,Delhi,110001,80.00,0.00,WEB,431.02,22062.15,INR,2024-11-19 16:00:00
ORD0186,CUST020,2024-07-02,PROCESSING,REFUNDED,Debit Card,Bengaluru,Karnataka,560001,60.00,0.00,MARKETPLACE,1562.02,79722.88,INR,2024-07-02 12:00:00
ORD0187,CUST008,2024-11-12,DELIVERED,REFUNDED,Credit Card,Chennai,Tamil Nadu,600001,60.00,100.00,WEB,529.15,26946.78,INR,2024-11-12 07:00:00
ORD0188,CUST028,2024-10-05,CANCELLED,REFUNDED,Credit Card,Bengaluru,Karnataka,560001,80.00,0.00,MARKETPLACE,548.65,28060.92,INR,2024-10-06 03:00:00
ORD0189,CUST003,2024-09-08,PROCESSING,REFUNDED,Credit Card,Pune,Maharashtra,411001,40.00,50.00,MARKETPLACE,1400.29,71404.91,INR,2024-09-08 03:00:00
ORD0190,CUST002,2024-07-10,PROCESSING,PENDING,UPI,Chennai,Tamil Nadu,600001,60.00,50.00,MARKETPLACE,1355.46,69138.71,INR,2024-07-10 19:00:00
ORD0191,CUST028,2024-10-21,SHIPPED,REFUNDED,Cash on Delivery,Bengaluru,Karnataka,560001,100.00,0.00,WEB,1085.35,55453.04,INR,2024-10-21 12:00:00
ORD0192,CUST026,2024-06-03,SHIPPED,PAID,Credit Card,Jaipur,Rajasthan,302001,40.00,100.00,MOBILE_APP,450.33,22906.81,INR,2024-06-04 05:00:00
ORD0193,CUST025,2024-10-21,SHIPPED,PENDING,Credit Card,Pune,Maharashtra,411001,40.00,50.00,MARKETPLACE,925.98,47215.00,INR,2024-10-21 05:00:00
ORD0194,CUST021,2024-02-24,PROCESSING,PENDING,Debit Card,Bengaluru,Karnataka,560001,100.00,100.00,MARKETPLACE,886.00,45185.85,INR,2024-02-25 02:00:00
ORD0195,CUST028,2024-08-18,CANCELLED,REFUNDED,UPI,Hyderabad,Telangana,500001,100.00,0.00,WEB,1143.20,58403.36,INR,2024-08-19 11:00:00
ORD0196,CUST005,2024-07-03,DELIVERED,REFUNDED,Credit Card,Kochi,Kerala,682001,60.00,0.00,WEB,774.28,39548.46,INR,2024-07-03 16:00:00
ORD0197,CUST021,2024-02-20,SHIPPED,PAID,UPI,Jaipur,Rajasthan,302001,40.00,100.00,MARKETPLACE,1151.51,58666.76,INR,2024-02-20 07:00:00
ORD0198,CUST011,2024-10-16,CANCELLED,PAID,Cash on Delivery,Hyderabad,Telangana,500001,60.00,100.00,WEB,574.97,29283.41,INR,2024-10-16 17:00:00
ORD0199,CUST021,2024-11-30,SHIPPED,PAID,Cash on Delivery,Pune,Maharashtra,411001,100.00,50.00,MOBILE_APP,822.04,41974.07,INR,2024-11-30 11:00:00
ORD0200,CUST016,2024-03-05,PROCESSING,PAID,Credit Card,Jaipur,Rajasthan,302001,0.00,0.00,MARKETPLACE,474.13,24180.67,INR,2024-03-05 04:00:00
ORD0201,CUST022,2024-06-11,CANCELLED,REFUNDED,Debit Card,Chennai,Tamil Nadu,600001,80.00,50.00,MARKETPLACE,1114.87,56888.27,INR,2024-06-12 19:00:00
ORD0202,CUST012,2024-07-25,PROCESSING,PAID,Net Banking,Jaipur,Rajasthan,302001,100.00,50.00,MOBILE_APP,392.83,20084.13,INR,2024-07-25 20:00:00
ORD0203,CUST003,2024-05-14,SHIPPED,REFUNDED,Cash on Delivery,Mumbai,Maharashtra,400001,60.00,100.00,MARKETPLACE,269.27,13692.65,INR,2024-05-14 15:00:00
ORD0204,CUST006,2024-03-24,PROCESSING,PAID,Debit Card,Delhi,Delhi,110001,60.00,0.00,MOBILE_APP,670.09,34234.42,INR,2024-03-25 21:00:00
ORD0205,CUST028,2024-04-18,DELIVERED,REFUNDED,Net Banking,Delhi,Delhi,110001,0.00,50.00,MOBILE_APP,785.10,39989.98,INR,2024-04-18 11:00:00
ORD0206,CUST001,2024-07-05,DELIVERED,PAID,Net Banking,Pune,Maharashtra,411001,60.00,0.00,WEB,629.16,32147.02,INR,2024-07-05 02:00:00
ORD0207,CUST020,2024-09-17,CANCELLED,REFUNDED,Net Banking,Chennai,Tamil Nadu,600001,60.00,0.00,MOBILE_APP,360.17,18428.44,INR,2024-09-17 18:00:00
ORD0208,CUST003,2024-05-05,PROCESSING,PAID,Debit Card,Chennai,Tamil Nadu,600001,0.00,100.00,WEB,490.89,24935.50,INR,2024-05-05 13:00:00
ORD0209,CUST019,2024-08-29,CANCELLED,REFUNDED,Debit Card,Bengaluru,Karnataka,560001,60.00,100.00,WEB,1289.56,65727.37,INR,2024-08-30 03:00:00
ORD0210,CUST018,2024-08-21,SHIPPED,REFUNDED,Cash on Delivery,Jaipur,Rajasthan,302001,40.00,0.00,MARKETPLACE,636.63,32508.20,INR,2024-08-21 12:00:00
ORD0211,CUST023,2024-10-24,DELIVERED,REFUNDED,Cash on Delivery,Jaipur,Rajasthan,302001,100.00,0.00,MARKETPLACE,1426.12,72831.98,INR,2024-10-24 19:00:00
ORD0212,CUST028,2024-05-11,SHIPPED,PAID,Debit Card,Bengaluru,Karnataka,560001,60.00,0.00,MOBILE_APP,548.87,28052.37,INR,2024-05-12 16:00:00
ORD0213,CUST014,2024-05-31,CANCELLED,REFUNDED,Debit Card,Mumbai,Maharashtra,400001,40.00,100.00,WEB,913.80,46543.60,INR,2024-05-31 10:00:00
ORD0214,CUST018,2024-05-08,CANCELLED,PAID,Net Banking,Bengaluru,Karnataka,560001,60.00,100.00,MOBILE_APP,844.95,43052.36,INR,2024-05-08 05:00:00
ORD0215,CUST025,2024-06-16,SHIPPED,REFUNDED,UPI,Hyderabad,Telangana,500001,40.00,0.00,MOBILE_APP,671.31,34276.90,INR,2024-06-16 17:00:00
ORD0216,CUST023,2025-11-11,DELIVERED,REFUNDED,Credit Card,Jaipur,Rajasthan,302001,40.00,50.00,WEB,1174.98,59913.74,INR,2025-11-12 20:00:00
ORD0217,CUST027,2025-06-07,DELIVERED,PENDING,Credit Card,Delhi,Delhi,110001,100.00,0.00,MOBILE_APP,712.80,36452.85,INR,2025-06-07 15:00:00
ORD0218,CUST013,2025-10-21,DELIVERED,PAID,Cash on Delivery,Pune,Maharashtra,411001,60.00,50.00,MOBILE_APP,1231.66,62824.67,INR,2025-10-22 15:00:00
ORD0219,CUST015,2025-09-26,DELIVERED,REFUNDED,Net Banking,Bengaluru,Karnataka,560001,0.00,50.00,WEB,871.79,44411.24,INR,2025-09-26 13:00:00
ORD0220,CUST014,2025-10-30,SHIPPED,REFUNDED,Credit Card,Delhi,Delhi,110001,60.00,100.00,MOBILE_APP,934.73,47631.01,INR,2025-10-30 23:00:00
ORD0221,CUST026,2025-03-17,CANCELLED,PENDING,Net Banking,Jaipur,Rajasthan,302001,60.00,50.00,WEB,800.33,40826.85,INR,2025-03-18 16:00:00
ORD0222,CUST008,2025-02-10,PROCESSING,REFUNDED,UPI,Kochi,Kerala,682001,80.00,100.00,MOBILE_APP,632.23,32223.61,INR,2025-02-10 05:00:00
ORD0223,CUST022,2025-06-02,SHIPPED,PAID,Credit Card,Mumbai,Maharashtra,400001,60.00,100.00,MOBILE_APP,585.00,29795.25,INR,2025-06-02 08:00:00
ORD0224,CUST024,2025-04-08,DELIVERED,REFUNDED,UPI,Jaipur,Rajasthan,302001,40.00,0.00,MOBILE_APP,565.36,28873.26,INR,2025-04-09 03:00:00
ORD0225,CUST007,2025-03-15,SHIPPED,PAID,Net Banking,Jaipur,Rajasthan,302001,80.00,0.00,MARKETPLACE,1290.66,65903.54,INR,2025-03-16 18:00:00
ORD0226,CUST003,2025-03-24,PROCESSING,PAID,Debit Card,Hyderabad,Telangana,500001,0.00,50.00,MARKETPLACE,494.27,25157.66,INR,2025-03-24 23:00:00
ORD0227,CUST021,2025-06-12,PROCESSING,PENDING,UPI,Delhi,Delhi,110001,0.00,0.00,MARKETPLACE,425.75,21713.22,INR,2025-06-12 15:00:00
ORD0228,CUST027,2025-09-09,CANCELLED,PAID,UPI,Jaipur,Rajasthan,302001,80.00,0.00,WEB,1002.58,51211.70,INR,2025-09-09 21:00:00
ORD0229,CUST014,2025-11-16,SHIPPED,REFUNDED,Cash on Delivery,Hyderabad,Telangana,500001,60.00,0.00,WEB,610.25,31182.88,INR,2025-11-16 08:00:00
ORD0230,CUST024,2025-04-29,SHIPPED,PAID,UPI,Hyderabad,Telangana,500001,0.00,100.00,MOBILE_APP,641.06,32594.01,INR,2025-04-30 12:00:00
ORD0231,CUST002,2025-08-19,PROCESSING,PAID,Debit Card,Jaipur,Rajasthan,302001,40.00,0.00,MARKETPLACE,1177.79,60107.23,INR,2025-08-19 10:00:00
ORD0232,CUST004,2025-10-04,PROCESSING,PAID,Credit Card,Kochi,Kerala,682001,100.00,0.00,MOBILE_APP,985.95,50383.55,INR,2025-10-05 10:00:00
ORD0233,CUST010,2025-06-01,DELIVERED,PENDING,Credit Card,Kochi,Kerala,682001,0.00,50.00,WEB,859.93,43806.54,INR,2025-06-02 18:00:00
ORD0234,CUST020,2025-07-26,SHIPPED,REFUNDED,Debit Card,Chennai,Tamil Nadu,600001,0.00,100.00,MARKETPLACE,94.19,4703.93,INR,2025-07-27 01:00:00
ORD0235,CUST028,2025-09-26,CANCELLED,PENDING,Debit Card,Mumbai,Maharashtra,400001,80.00,50.00,WEB,519.20,26509.32,INR,2025-09-27 03:00:00
ORD0236,CUST023,2025-08-13,PROCESSING,PAID,Credit Card,Jaipur,Rajasthan,302001,80.00,0.00,WEB,1121.18,57260.36,INR,2025-08-14 19:00:00
ORD0237,CUST013,2025-05-17,SHIPPED,REFUNDED,Net Banking,Mumbai,Maharashtra,400001,80.00,0.00,MARKETPLACE,398.26,20391.15,INR,2025-05-18 03:00:00
ORD0238,CUST009,2025-05-11,CANCELLED,PAID,UPI,Delhi,Delhi,110001,0.00,100.00,MOBILE_APP,619.03,31470.45,INR,2025-05-13 00:00:00
ORD0239,CUST013,2025-09-26,PROCESSING,PAID,Debit Card,Bengaluru,Karnataka,560001,60.00,0.00,MOBILE_APP,534.65,27327.10,INR,2025-09-27 04:00:00
ORD0240,CUST004,2025-08-31,CANCELLED,REFUNDED,Cash on Delivery,Jaipur,Rajasthan,302001,0.00,100.00,MOBILE_APP,645.89,32840.59,INR,2025-08-31 09:00:00
ORD0241,CUST003,2025-02-24,DELIVERED,PAID,UPI,Pune,Maharashtra,411001,80.00,50.00,MARKETPLACE,886.46,45239.22,INR,2025-02-25 00:00:00
ORD0242,CUST026,2025-04-22,SHIPPED,PENDING,UPI,Hyderabad,Telangana,500001,60.00,100.00,MARKETPLACE,1259.67,64203.17,INR,2025-04-22 12:00:00
ORD0243,CUST001,2025-09-07,DELIVERED,REFUNDED,Credit Card,Bengaluru,Karnataka,560001,60.00,0.00,WEB,1514.20,77284.43,INR,2025-09-08 15:00:00
ORD0244,CUST016,2025-07-31,DELIVERED,PENDING,Net Banking,Mumbai,Maharashtra,400001,0.00,0.00,WEB,408.44,20830.32,INR,2025-08-01 06:00:00
ORD0245,CUST004,2025-03-15,PROCESSING,REFUNDED,Credit Card,Pune,Maharashtra,411001,40.00,50.00,MOBILE_APP,636.12,32432.29,INR,2025-03-16 05:00:00
ORD0246,CUST028,2025-08-15,SHIPPED,REFUNDED,UPI,Pune,Maharashtra,411001,60.00,0.00,MARKETPLACE,275.00,14084.89,INR,2025-08-15 13:00:00
ORD0247,CUST013,2025-09-17,SHIPPED,PAID,Credit Card,Jaipur,Rajasthan,302001,100.00,0.00,MOBILE_APP,1165.78,59554.87,INR,2025-09-18 11:00:00
ORD0248,CUST014,2025-08-24,SHIPPED,PAID,Net Banking,Jaipur,Rajasthan,302001,40.00,0.00,MARKETPLACE,1350.01,68890.32,INR,2025-08-25 23:00:00
ORD0249,CUST008,2025-06-05,SHIPPED,PAID,Credit Card,Bengaluru,Karnataka,560001,60.00,100.00,WEB,558.50,28443.72,INR,2025-06-05 06:00:00
ORD0250,CUST003,2025-11-07,CANCELLED,REFUNDED,Cash on Delivery,Pune,Maharashtra,411001,0.00,0.00,WEB,679.98,34679.03,INR,2025-11-07 05:00:00
ORD0251,CUST002,2025-11-03,SHIPPED,PENDING,UPI,Pune,Maharashtra,411001,60.00,0.00,MOBILE_APP,1034.00,52794.24,INR,2025-11-04 14:00:00
ORD0252,CUST008,2025-04-07,DELIVERED,PENDING,Cash on Delivery,Delhi,Delhi,110001,40.00,0.00,MOBILE_APP,419.71,21445.18,INR,2025-04-07 02:00:00
ORD0253,CUST013,2025-07-22,SHIPPED,REFUNDED,UPI,Jaipur,Rajasthan,302001,40.00,0.00,MOBILE_APP,685.42,34996.38,INR,2025-07-23 20:00:00
ORD0254,CUST009,2025-03-28,CANCELLED,REFUNDED,Credit Card,Bengaluru,Karnataka,560001,80.00,0.00,WEB,448.99,22978.61,INR,2025-03-29 08:00:00
ORD0255,CUST025,2025-07-24,SHIPPED,REFUNDED,UPI,Jaipur,Rajasthan,302001,60.00,50.00,MARKETPLACE,927.73,47324.03,INR,2025-07-24 13:00:00
ORD0256,CUST013,2025-07-23,SHIPPED,PENDING,UPI,Pune,Maharashtra,411001,80.00,0.00,MOBILE_APP,683.61,34943.95,INR,2025-07-23 12:00:00
ORD0257,CUST022,2025-08-24,PROCESSING,PENDING,UPI,Hyderabad,Telangana,500001,100.00,50.00,MARKETPLACE,571.05,29173.52,INR,2025-08-24 12:00:00
ORD0258,CUST010,2025-08-13,DELIVERED,REFUNDED,Debit Card,Jaipur,Rajasthan,302001,0.00,0.00,WEB,758.22,38669.31,INR,2025-08-13 16:00:00
ORD0259,CUST013,2025-04-26,SHIPPED,PENDING,Cash on Delivery,Kochi,Kerala,682001,0.00,0.00,MOBILE_APP,369.28,18833.49,INR,2025-04-27 20:00:00
ORD0260,CUST027,2025-04-13,SHIPPED,PENDING,Cash on Delivery,Pune,Maharashtra,411001,80.00,0.00,MARKETPLACE,878.08,44861.90,INR,2025-04-13 08:00:00
ORD0261,CUST024,2025-06-06,SHIPPED,REFUNDED,Cash on Delivery,Jaipur,Rajasthan,302001,100.00,100.00,MARKETPLACE,569.82,29060.99,INR,2025-06-07 02:00:00
ORD0262,CUST002,2025-10-02,PROCESSING,PAID,UPI,Jaipur,Rajasthan,302001,0.00,100.00,MOBILE_APP,462.72,23498.67,INR,2025-10-03 06:00:00
ORD0263,CUST021,2025-04-15,PROCESSING,PAID,Cash on Delivery,Jaipur,Rajasthan,302001,100.00,0.00,MARKETPLACE,1354.50,69179.54,INR,2025-04-15 04:00:00
ORD0264,CUST020,2025-02-21,PROCESSING,PAID,Debit Card,Delhi,Delhi,110001,80.00,0.00,MARKETPLACE,254.02,13034.89,INR,2025-02-22 05:00:00
ORD0265,CUST026,2025-07-15,PROCESSING,PENDING,Net Banking,Hyderabad,Telangana,500001,40.00,100.00,WEB,683.65,34806.37,INR,2025-07-15 18:00:00
ORD0266,CUST012,2025-08-31,DELIVERED,PAID,Net Banking,Delhi,Delhi,110001,0.00,50.00,MOBILE_APP,604.82,30795.74,INR,2025-09-01 08:00:00
ORD0267,CUST009,2025-02-15,DELIVERED,REFUNDED,UPI,Chennai,Tamil Nadu,600001,80.00,0.00,MOBILE_APP,473.56,24231.43,INR,2025-02-16 18:00:00
ORD0268,CUST017,2025-08-19,SHIPPED,PENDING,UPI,Mumbai,Maharashtra,400001,40.00,0.00,WEB,1086.00,55426.01,INR,2025-08-19 22:00:00
ORD0269,CUST004,2025-11-16,DELIVERED,PAID,Debit Card,Jaipur,Rajasthan,302001,100.00,50.00,MOBILE_APP,320.31,16385.77,INR,2025-11-17 08:00:00
ORD0270,CUST022,2025-07-20,CANCELLED,PENDING,UPI,Delhi,Delhi,110001,100.00,0.00,MARKETPLACE,1313.49,67087.89,INR,2025-07-20 15:00:00
ORD0271,CUST001,2025-02-28,SHIPPED,PAID,Net Banking,Pune,Maharashtra,411001,60.00,100.00,MOBILE_APP,1064.80,54264.84,INR,2025-02-28 16:00:00
ORD0272,CUST004,2025-05-28,DELIVERED,PENDING,Net Banking,Delhi,Delhi,110001,0.00,100.00,MARKETPLACE,843.46,42916.61,INR,2025-05-29 10:00:00
ORD0273,CUST002,2025-02-06,DELIVERED,REFUNDED,UPI,Delhi,Delhi,110001,80.00,0.00,MARKETPLACE,715.69,36580.16,INR,2025-02-07 05:00:00
ORD0274,CUST021,2025-11-23,PROCESSING,PENDING,Credit Card,Jaipur,Rajasthan,302001,60.00,100.00,MOBILE_APP,705.66,35948.54,INR,2025-11-24 21:00:00
ORD0275,CUST005,2025-08-01,PROCESSING,PAID,Cash on Delivery,Pune,Maharashtra,411001,100.00,0.00,MOBILE_APP,416.61,21347.06,INR,2025-08-01 11:00:00
ORD0276,CUST027,2025-10-25,DELIVERED,PAID,Debit Card,Delhi,Delhi,110001,80.00,0.00,WEB,776.37,39674.95,INR,2025-10-25 02:00:00
ORD0277,CUST016,2025-03-07,PROCESSING,REFUNDED,Debit Card,Pune,Maharashtra,411001,60.00,50.00,MARKETPLACE,426.18,21745.41,INR,2025-03-09 00:00:00
ORD0278,CUST013,2025-12-05,CANCELLED,REFUNDED,UPI,Chennai,Tamil Nadu,600001,0.00,0.00,MARKETPLACE,585.01,29835.54,INR,2025-12-06 11:00:00
ORD0279,CUST002,2025-08-11,SHIPPED,PENDING,Debit Card,Mumbai,Maharashtra,400001,80.00,50.00,MOBILE_APP,375.20,19164.96,INR,2025-08-12 12:00:00
ORD0280,CUST005,2025-02-01,DELIVERED,PENDING,Net Banking,Bengaluru,Karnataka,560001,80.00,100.00,WEB,1030.12,52516.01,INR,2025-02-02 12:00:00
ORD0281,CUST019,2025-06-08,CANCELLED,REFUNDED,Debit Card,Kochi,Kerala,682001,40.00,100.00,MOBILE_APP,611.73,31138.07,INR,2025-06-09 13:00:00
ORD0282,CUST004,2025-05-22,SHIPPED,PENDING,UPI,Hyderabad,Telangana,500001,60.00,0.00,WEB,1128.13,57594.68,INR,2025-05-22 03:00:00
ORD0283,CUST028,2025-09-18,DELIVERED,REFUNDED,UPI,Jaipur,Rajasthan,302001,80.00,100.00,MARKETPLACE,1016.85,51839.44,INR,2025-09-18 21:00:00
ORD0284,CUST019,2025-10-20,CANCELLED,PENDING,UPI,Delhi,Delhi,110001,80.00,50.00,MARKETPLACE,602.12,30738.02,INR,2025-10-21 09:00:00
ORD0285,CUST027,2025-10-23,PROCESSING,PENDING,Cash on Delivery,Hyderabad,Telangana,500001,80.00,0.00,MOBILE_APP,1377.04,70309.20,INR,2025-10-24 18:00:00
ORD0286,CUST003,2025-08-30,CANCELLED,PAID,Cash on Delivery,Pune,Maharashtra,411001,80.00,0.00,MOBILE_APP,1743.66,89006.47,INR,2025-08-30 16:00:00
ORD0287,CUST021,2025-08-11,CANCELLED,PAID,Credit Card,Chennai,Tamil Nadu,600001,80.00,50.00,MOBILE_APP,329.02,16809.84,INR,2025-08-12 16:00:00
ORD0288,CUST008,2025-03-27,PROCESSING,PENDING,UPI,Bengaluru,Karnataka,560001,40.00,100.00,MARKETPLACE,568.15,28915.56,INR,2025-03-28 19:00:00
ORD0289,CUST018,2025-11-26,CANCELLED,REFUNDED,UPI,Bengaluru,Karnataka,560001,60.00,50.00,MOBILE_APP,1372.97,70031.36,INR,2025-11-27 03:00:00
ORD0290,CUST002,2025-07-04,SHIPPED,PAID,UPI,Chennai,Tamil Nadu,600001,60.00,100.00,WEB,1085.84,55337.82,INR,2025-07-05 18:00:00
ORD0291,CUST009,2025-04-26,CANCELLED,REFUNDED,Credit Card,Pune,Maharashtra,411001,80.00,50.00,WEB,730.64,37292.42,INR,2025-04-26 03:00:00
ORD0292,CUST006,2025-10-15,DELIVERED,PAID,Credit Card,Pune,Maharashtra,411001,60.00,0.00,MOBILE_APP,666.37,34044.96,INR,2025-10-16 21:00:00
ORD0293,CUST022,2025-09-07,PROCESSING,PENDING,UPI,Delhi,Delhi,110001,100.00,50.00,WEB,1027.50,52452.38,INR,2025-09-08 06:00:00
ORD0294,CUST024,2025-08-12,PROCESSING,PENDING,Cash on Delivery,Hyderabad,Telangana,500001,40.00,0.00,MARKETPLACE,1079.48,55093.38,INR,2025-08-12 18:00:00
ORD0295,CUST019,2025-06-04,DELIVERED,PENDING,UPI,Jaipur,Rajasthan,302001,80.00,0.00,MOBILE_APP,1296.40,66196.29,INR,2025-06-05 10:00:00
ORD0296,CUST008,2025-03-10,SHIPPED,PENDING,Cash on Delivery,Jaipur,Rajasthan,302001,80.00,50.00,WEB,668.99,34148.38,INR,2025-03-10 14:00:00
ORD0297,CUST003,2025-06-28,PROCESSING,PAID,UPI,Hyderabad,Telangana,500001,40.00,100.00,WEB,717.27,36520.77,INR,2025-06-29 19:00:00
ORD0298,CUST008,2025-06-10,SHIPPED,PENDING,UPI,Hyderabad,Telangana,500001,100.00,100.00,WEB,664.08,33868.07,INR,2025-06-10 20:00:00
ORD0299,CUST025,2025-04-04,CANCELLED,REFUNDED,Debit Card,Kochi,Kerala,682001,60.00,0.00,MOBILE_APP,780.26,39853.40,INR,2025-04-05 22:00:00
ORD0300,CUST017,2025-08-24,CANCELLED,PAID,Cash on Delivery,Hyderabad,Telangana,500001,40.00,100.00,MARKETPLACE,759.80,38689.60,INR,2025-08-24 04:00:00
ORD0301,CUST001,2025-05-27,SHIPPED,REFUNDED,Credit Card,Jaipur,Rajasthan,302001,60.00,0.00,MARKETPLACE,1117.87,57071.38,INR,2025-05-27 08:00:00
ORD0302,CUST024,2025-04-22,PROCESSING,REFUNDED,UPI,Mumbai,Maharashtra,400001,80.00,0.00,MARKETPLACE,597.26,30540.36,INR,2025-04-23 06:00:00
ORD0303,CUST001,2025-08-09,PROCESSING,PENDING,Cash on Delivery,Mumbai,Maharashtra,400001,80.00,0.00,MARKETPLACE,1195.30,61040.33,INR,2025-08-09 07:00:00
ORD0304,CUST011,2025-11-29,DELIVERED,PAID,Cash on Delivery,Jaipur,Rajasthan,302001,40.00,0.00,WEB,1022.96,52211.05,INR,2025-11-30 14:00:00
ORD0305,CUST001,2025-04-29,PROCESSING,PAID,Cash on Delivery,Jaipur,Rajasthan,302001,0.00,100.00,MARKETPLACE,1116.99,56866.62,INR,2025-04-29 18:00:00
ORD0306,CUST026,2025-09-07,SHIPPED,PAID,Debit Card,Kochi,Kerala,682001,0.00,100.00,WEB,354.87,17998.56,INR,2025-09-08 00:00:00
ORD0307,CUST012,2025-09-07,PROCESSING,PENDING,Cash on Delivery,Kochi,Kerala,682001,40.00,100.00,MOBILE_APP,784.31,39939.70,INR,2025-09-07 20:00:00
ORD0308,CUST008,2025-04-16,SHIPPED,PENDING,Debit Card,Bengaluru,Karnataka,560001,40.00,50.00,MARKETPLACE,570.33,29076.74,INR,2025-04-16 20:00:00
ORD0309,CUST020,2025-09-06,DELIVERED,REFUNDED,UPI,Chennai,Tamil Nadu,600001,60.00,0.00,MARKETPLACE,182.80,9383.04,INR,2025-09-06 03:00:00
ORD0310,CUST002,2025-11-03,CANCELLED,PENDING,UPI,Mumbai,Maharashtra,400001,100.00,0.00,MARKETPLACE,778.59,39808.03,INR,2025-11-04 14:00:00
ORD0311,CUST029,2025-05-08,CANCELLED,PENDING,UPI,Bengaluru,Karnataka,560001,60.00,100.00,MOBILE_APP,1418.64,72310.76,INR,2025-05-08 08:00:00
ORD0312,CUST030,2025-08-21,CANCELLED,PENDING,UPI,Delhi,Delhi,110001,60.00,0.00,MARKETPLACE,597.05,30509.79,INR,2025-08-21 08:00:00
ORD0313,CUST031,2025-10-03,CANCELLED,PAID,UPI,Pune,Maharashtra,411001,80.00,0.00,MARKETPLACE,648.08,33131.85,INR,2025-10-03 08:00:00
ORD0314,CUST032,2025-04-23,DELIVERED,PENDING,Credit Card,Mumbai,Maharashtra,400001,40.00,0.00,MOBILE_APP,287.82,14718.82,INR,2025-04-23 08:00:00
ORD0315,CUST033,2025-10-13,DELIVERED,PENDING,UPI,Delhi,Delhi,110001,0.00,0.00,MARKETPLACE,1234.84,62976.64,INR,2025-10-13 08:00:00
ORD_BAD001,CUST026,2025-09-07,PROCESSING,PAID,Cash on Delivery,Delhi,Delhi,110001,-10.00,0.00,MOBILE_APP,727.99,31292.72,INR,2025-09-09 21:00:00
ORD_BAD002,CUST014,2025-12-01,CANCELLED,PAID,,Bengaluru,Karnataka,560001,60.00,100.00,WEB,1128.71,65113.85,INR,2025-12-01 03:00:00
ORD_BAD003,CUST009,2025-10-10,SHIPPED,PAID,Net Banking,Delhi,Delhi,110001,100.00,-5.00,MOBILE_APP,794.73,32144.19,INR,2025-10-10 22:00:00
ORD_BAD004,CUST014,2025-09-07,DELIVERED,PENDING,UPI,Chennai,Tamil Nadu,600001,0.00,0.00,MARKETPLACE,1238.88,-1.00,INR,2025-09-09 19:00:00
ORD_BAD005,CUST007,2026-07-31,SHIPPED,PENDING,Credit Card,Bengaluru,Karnataka,560001,60.00,0.00,MOBILE_APP,-2.00,36856.06,INR,2026-08-01 03:00:00
ORD_BAD006,CUST025,2026-02-21,CANCELLED,PAID,UPI,Pune,Maharashtra,411001,0.00,50.00,MOBILE_APP,641.61,46787.30,,2026-02-22 02:00:00
ORD_BAD007,CUST026,2025-09-10,,REFUNDED,Debit Card,Bengaluru,Karnataka,560001,100.00,50.00,WEB,718.58,20234.54,INR,2025-09-10 10:00:00
ORD_BAD008,CUST009,2025-12-02,PROCESSING,REFUNDED,Cash on Delivery,Mumbai,Maharashtra,400001,-25.00,0.00,MARKETPLACE,902.50,51047.29,INR,2021-01-01 00:00:00
ORD0021,CUST003,2025-01-11,CANCELLED,PAID,Net Banking,Pune,Maharashtra,411001,0.00,0.00,WEB,632.62,32263.60,INR,2025-01-12 16:00:00
ORD0041,CUST005,2026-05-04,CANCELLED,PAID,Cash on Delivery,Kochi,Kerala,682001,0.00,50.00,MARKETPLACE,740.65,37723.23,INR,2026-05-07 00:00:00
ORD0061,CUST020,2025-05-09,DELIVERED,REFUNDED,Credit Card,Hyderabad,Telangana,500001,100.00,50.00,WEB,1297.13,66203.59,INR,2025-05-10 22:00:00
ORD0081,CUST024,2024-03-09,SHIPPED,PAID,Credit Card,Bengaluru,Karnataka,560001,60.00,50.00,WEB,470.21,23990.50,INR,2024-03-11 01:00:00
ORD_FUTURE_001,CUST041,2026-11-20,DELIVERED,REFUNDED,Credit Card,Kochi,Kerala,682001,40.00,50.00,WEB,404.30,20609.45,INR,2026-11-21 10:00:00
*
Ÿ˜õŸ ebb2e46b5c6073967d40ea700eb690a1
§
$Datasets/BATCH_002/customers_002.csvœCUSTOMER_ID,CUSTOMER_NAME,GENDER,DATE_OF_BIRTH,EMAIL,CITY,STATE,POSTAL_CODE,REGISTRATION_DATE,PREFERRED_PAYMENT_METHOD,LAST_UPDATED_AT
CUST029,Customer 029,Female,2002-09-03,customer029@example.com,Delhi,Delhi,110001,2024-01-10,UPI,2024-03-17 00:00:00
CUST030,Customer 030,Other,1986-09-20,customer030@example.com,Mumbai,Maharashtra,400001,2024-01-14,UPI,2024-05-04 00:00:00
CUST031,Customer 031,Other,1969-02-23,customer031@example.com,Pune,Maharashtra,411001,2024-01-04,Credit Card,2024-04-16 00:00:00
CUST032,Customer 032,Male,1989-01-27,customer032@example.com,Hyderabad,Telangana,500001,2024-01-07,Cash on Delivery,2024-02-10 00:00:00
CUST033,Customer 033,Other,1974-05-05,customer033@example.com,Bengaluru,Karnataka,560001,2024-01-09,UPI,2024-03-18 00:00:00
CUST034,Customer 034,Female,1968-09-10,customer034@example.com,Chennai,Tamil Nadu,600001,2024-01-02,Cash on Delivery,2024-01-28 00:00:00
CUST035,Customer 035,Male,1974-01-11,customer035@example.com,Hyderabad,Telangana,500001,2025-01-10,UPI,2025-04-06 00:00:00
CUST036,Customer 036,Female,1979-03-08,customer036@example.com,Pune,Maharashtra,411001,2025-01-15,UPI,2025-02-11 00:00:00
CUST037,Customer 037,Other,1969-01-18,customer037@example.com,Bengaluru,Karnataka,560001,2025-01-08,Debit Card,2025-03-24 00:00:00
CUST038,Customer 038,Female,2002-05-16,customer038@example.com,Kochi,Kerala,682001,2025-01-13,UPI,2025-02-16 00:00:00
CUST039,Customer 039,Other,1982-03-21,customer039@example.com,Mumbai,Maharashtra,400001,2025-01-01,UPI,2025-02-18 00:00:00
CUST040,Customer 040,Other,1968-11-03,customer040@example.com,Hyderabad,Telangana,500001,2025-01-05,UPI,2025-03-21 00:00:00
CUST001,Customer 001,Male,1989-01-06,customer001@example.com,Jaipur,Rajasthan,302001,2022-01-07,Debit Card,2023-02-11 00:00:00
CUST002,Customer 002,Other,1975-02-27,customer002@example.com,Kochi,Kerala,682001,2022-01-09,Debit Card,2023-02-13 00:00:00
CUST003,Customer 003,Male,1989-04-28,customer003@example.com,Jaipur,Rajasthan,302001,2022-01-03,Debit Card,2023-02-07 00:00:00
CUST004,Customer 004 Updated,Female,1989-07-19,customer004.updated@example.com,Jaipur,Rajasthan,302001,2022-01-12,Credit Card,2023-02-16 00:00:00
CUST_BAD003,,Female,1988-02-02,bad3@example.com,Delhi,Delhi,110001,2025-03-01,UPI,2025-03-02 10:00:00
CUST_BAD004,Bad Email 4,Male,1992-03-03,bad4-at-example.com,Pune,Maharashtra,411001,2025-04-01,UPI,2025-04-02 10:00:00
CUST040,Customer 040,Other,1968-11-03,customer040@example.com,Hyderabad,Telangana,500001,2025-01-12,UPI,2025-03-01 00:00:00
*
Ÿ˜õŸ 17ac4355be632201dce7eb88f8881452
˘µ
&Datasets/BATCH_002/order_items_002.csv°µORDER_ITEM_ID,ORDER_ID,PRODUCT_ID,QUANTITY,UNIT_PRICE,ITEM_DISCOUNT,ITEM_TAX
ITEM_ORD0316_1,ORD0316,PROD040,4,712.57,71.11,433.71
ITEM_ORD0316_2,ORD0316,PROD041,4,8458.34,49.36,1258.49
ITEM_ORD0316_3,ORD0316,PROD042,3,940.89,10.67,1468.62
ITEM_ORD0317_1,ORD0317,PROD043,1,7435.83,17.67,237.90
ITEM_ORD0317_2,ORD0317,PROD044,3,918.73,41.19,1469.83
ITEM_ORD0317_3,ORD0317,PROD045,4,1477.31,32.34,1848.40
ITEM_ORD0318_1,ORD0318,PROD046,4,8925.99,39.39,1918.91
ITEM_ORD0318_2,ORD0318,PROD047,1,7060.03,63.12,215.65
ITEM_ORD0318_3,ORD0318,PROD048,4,9894.85,34.05,1059.90
ITEM_ORD0319_1,ORD0319,PROD049,4,1235.22,24.93,399.92
ITEM_ORD0319_2,ORD0319,PROD050,2,965.43,96.96,793.41
ITEM_ORD0319_3,ORD0319,PROD051,3,175.05,57.85,337.83
ITEM_ORD0320_1,ORD0320,PROD052,2,3946.98,20.71,402.93
ITEM_ORD0320_2,ORD0320,PROD053,3,5913.54,34.86,128.59
ITEM_ORD0320_3,ORD0320,PROD054,4,5828.47,17.79,685.12
ITEM_ORD0321_1,ORD0321,PROD055,4,3569.11,85.12,542.46
ITEM_ORD0321_2,ORD0321,PROD038,2,3430.07,14.96,342.26
ITEM_ORD0321_3,ORD0321,PROD017,3,795.57,33.55,117.66
ITEM_ORD0322_1,ORD0322,PROD038,2,3430.07,99.45,338.03
ITEM_ORD0322_2,ORD0322,PROD026,2,2106.48,73.70,206.96
ITEM_ORD0322_3,ORD0322,PROD003,4,2733.56,5.31,546.45
ITEM_ORD0323_1,ORD0323,PROD016,4,868.92,5.72,173.50
ITEM_ORD0323_2,ORD0323,PROD009,2,1587.67,42.15,156.66
ITEM_ORD0323_3,ORD0323,PROD005,4,2415.80,99.52,478.18
ITEM_ORD0324_1,ORD0324,PROD035,1,1577.01,43.26,76.69
ITEM_ORD0324_2,ORD0324,PROD032,3,8590.05,25.24,1287.25
ITEM_ORD0324_3,ORD0324,PROD037,3,9604.40,50.74,1438.12
ITEM_ORD0325_1,ORD0325,PROD004,1,9812.59,18.19,489.72
ITEM_ORD0325_2,ORD0325,PROD030,3,5308.01,65.17,792.94
ITEM_ORD0325_3,ORD0325,PROD019,3,4039.69,28.28,604.54
ITEM_ORD0326_1,ORD0326,PROD006,1,4376.05,7.28,218.44
ITEM_ORD0326_2,ORD0326,PROD030,3,5308.01,92.25,791.59
ITEM_ORD0326_3,ORD0326,PROD007,4,4775.73,32.79,953.51
ITEM_ORD0327_1,ORD0327,PROD037,3,9604.40,69.30,1437.19
ITEM_ORD0327_2,ORD0327,PROD034,3,1077.15,77.64,157.69
ITEM_ORD0327_3,ORD0327,PROD007,2,4775.73,65.94,474.28
ITEM_ORD0328_1,ORD0328,PROD007,1,4775.73,4.62,238.56
ITEM_ORD0328_2,ORD0328,PROD014,4,4816.43,5.04,963.03
ITEM_ORD0328_3,ORD0328,PROD012,1,7982.62,62.43,396.01
ITEM_ORD0329_1,ORD0329,PROD021,3,5856.92,12.64,877.91
ITEM_ORD0329_2,ORD0329,PROD018,3,5536.17,30.87,828.88
ITEM_ORD0329_3,ORD0329,PROD017,1,795.57,21.37,38.71
ITEM_ORD0330_1,ORD0330,PROD015,2,5044.26,51.61,501.85
ITEM_ORD0330_2,ORD0330,PROD020,1,3753.31,7.14,187.31
ITEM_ORD0330_3,ORD0330,PROD004,1,9812.59,66.86,487.29
ITEM_ORD0331_1,ORD0331,PROD022,2,2911.02,12.09,290.50
ITEM_ORD0331_2,ORD0331,PROD007,4,4775.73,19.79,954.16
ITEM_ORD0331_3,ORD0331,PROD026,2,2106.48,76.47,206.82
ITEM_ORD0332_1,ORD0332,PROD001,1,2271.49,71.74,109.99
ITEM_ORD0332_2,ORD0332,PROD028,2,2005.82,7.27,200.22
ITEM_ORD0332_3,ORD0332,PROD004,1,9812.59,91.45,486.06
ITEM_ORD0333_1,ORD0333,PROD011,4,6730.88,63.76,1342.99
ITEM_ORD0333_2,ORD0333,PROD028,2,2005.82,51.71,198.00
ITEM_ORD0333_3,ORD0333,PROD009,3,1587.67,53.22,235.49
ITEM_ORD0334_1,ORD0334,PROD038,4,3430.07,47.34,683.65
ITEM_ORD0334_2,ORD0334,PROD019,1,4039.69,77.62,198.10
ITEM_ORD0334_3,ORD0334,PROD006,3,4376.05,98.34,651.49
ITEM_ORD0335_1,ORD0335,PROD021,4,5856.92,11.26,1170.82
ITEM_ORD0335_2,ORD0335,PROD023,1,9321.35,35.83,464.28
ITEM_ORD0335_3,ORD0335,PROD001,3,2271.49,87.25,336.36
ITEM_ORD0336_1,ORD0336,PROD013,2,8407.11,14.58,839.98
ITEM_ORD0336_2,ORD0336,PROD037,2,9604.40,90.40,955.92
ITEM_ORD0336_3,ORD0336,PROD021,3,5856.92,9.78,878.05
ITEM_ORD0337_1,ORD0337,PROD008,4,9250.10,40.34,1848.00
ITEM_ORD0337_2,ORD0337,PROD026,2,2106.48,66.86,207.31
ITEM_ORD0337_3,ORD0337,PROD029,3,9794.36,72.46,1465.53
ITEM_ORD0338_1,ORD0338,PROD029,3,9794.36,42.59,1467.02
ITEM_ORD0338_2,ORD0338,PROD008,1,9250.10,81.82,458.41
ITEM_ORD0338_3,ORD0338,PROD010,1,6304.81,91.31,310.68
ITEM_ORD0339_1,ORD0339,PROD012,2,7982.62,13.96,797.56
ITEM_ORD0339_2,ORD0339,PROD004,1,9812.59,35.12,488.87
ITEM_ORD0339_3,ORD0339,PROD036,4,6766.93,88.86,1348.94
ITEM_ORD0340_1,ORD0340,PROD015,1,5044.26,81.61,248.13
ITEM_ORD0340_2,ORD0340,PROD019,1,4039.69,84.18,197.78
ITEM_ORD0340_3,ORD0340,PROD018,3,5536.17,13.23,829.76
ITEM_ORD0341_1,ORD0341,PROD021,2,5856.92,66.44,582.37
ITEM_ORD0341_2,ORD0341,PROD015,2,5044.26,20.05,503.42
ITEM_ORD0341_3,ORD0341,PROD006,4,4376.05,1.07,875.16
ITEM_ORD0342_1,ORD0342,PROD005,2,2415.80,33.37,239.91
ITEM_ORD0342_2,ORD0342,PROD007,3,4775.73,82.98,712.21
ITEM_ORD0342_3,ORD0342,PROD027,4,4462.45,52.07,889.89
ITEM_ORD0343_1,ORD0343,PROD003,3,2733.56,82.92,405.89
ITEM_ORD0343_2,ORD0343,PROD006,4,4376.05,1.11,875.15
ITEM_ORD0343_3,ORD0343,PROD007,1,4775.73,69.38,235.32
ITEM_ORD0344_1,ORD0344,PROD030,3,5308.01,60.29,793.19
ITEM_ORD0344_2,ORD0344,PROD023,3,9321.35,47.51,1395.83
ITEM_ORD0344_3,ORD0344,PROD016,4,868.92,65.35,170.52
ITEM_ORD0345_1,ORD0345,PROD029,4,9794.36,30.62,1957.34
ITEM_ORD0345_2,ORD0345,PROD028,3,2005.82,19.63,299.89
ITEM_ORD0345_3,ORD0345,PROD027,2,4462.45,21.13,445.19
ITEM_ORD0346_1,ORD0346,PROD030,4,5308.01,68.58,1058.17
ITEM_ORD0346_2,ORD0346,PROD035,3,1577.01,13.45,235.88
ITEM_ORD0346_3,ORD0346,PROD030,4,5308.01,70.39,1058.08
ITEM_ORD0347_1,ORD0347,PROD012,4,7982.62,82.55,1592.40
ITEM_ORD0347_2,ORD0347,PROD010,1,6304.81,87.21,310.88
ITEM_ORD0347_3,ORD0347,PROD001,3,2271.49,92.91,336.08
ITEM_ORD0348_1,ORD0348,PROD006,3,4376.05,43.09,654.25
ITEM_ORD0348_2,ORD0348,PROD004,3,9812.59,19.75,1470.90
ITEM_ORD0348_3,ORD0348,PROD032,1,8590.05,22.07,428.40
ITEM_ORD0349_1,ORD0349,PROD020,1,3753.31,44.71,185.43
ITEM_ORD0349_2,ORD0349,PROD037,3,9604.40,43.55,1438.48
ITEM_ORD0349_3,ORD0349,PROD032,1,8590.05,92.16,424.89
ITEM_ORD0350_1,ORD0350,PROD006,2,4376.05,80.70,433.57
ITEM_ORD0350_2,ORD0350,PROD032,2,8590.05,84.94,854.76
ITEM_ORD0350_3,ORD0350,PROD001,1,2271.49,69.90,110.08
ITEM_ORD0351_1,ORD0351,PROD005,3,2415.80,5.96,362.07
ITEM_ORD0351_2,ORD0351,PROD028,3,2005.82,67.07,297.52
ITEM_ORD0351_3,ORD0351,PROD025,3,8104.59,72.43,1212.07
ITEM_ORD0352_1,ORD0352,PROD017,1,795.57,70.36,36.26
ITEM_ORD0352_2,ORD0352,PROD029,2,9794.36,92.94,974.79
ITEM_ORD0352_3,ORD0352,PROD029,2,9794.36,30.80,977.90
ITEM_ORD0353_1,ORD0353,PROD033,2,6428.57,2.06,642.75
ITEM_ORD0353_2,ORD0353,PROD018,2,5536.17,12.87,552.97
ITEM_ORD0353_3,ORD0353,PROD021,3,5856.92,87.94,874.14
ITEM_ORD0354_1,ORD0354,PROD034,4,1077.15,48.66,213.00
ITEM_ORD0354_2,ORD0354,PROD020,1,3753.31,88.09,183.26
ITEM_ORD0354_3,ORD0354,PROD029,4,9794.36,83.70,1954.69
ITEM_ORD0355_1,ORD0355,PROD003,1,2733.56,10.86,136.13
ITEM_ORD0355_2,ORD0355,PROD024,2,1335.72,75.98,129.77
ITEM_ORD0355_3,ORD0355,PROD006,4,4376.05,23.63,874.03
ITEM_ORD0356_1,ORD0356,PROD006,4,4376.05,37.47,873.34
ITEM_ORD0356_2,ORD0356,PROD011,3,6730.88,51.54,1007.05
ITEM_ORD0356_3,ORD0356,PROD006,3,4376.05,96.75,651.57
ITEM_ORD0357_1,ORD0357,PROD037,4,9604.40,91.13,1916.32
ITEM_ORD0357_2,ORD0357,PROD023,3,9321.35,96.34,1393.39
ITEM_ORD0357_3,ORD0357,PROD025,3,8104.59,74.27,1211.98
ITEM_ORD0358_1,ORD0358,PROD035,4,1577.01,31.16,313.84
ITEM_ORD0358_2,ORD0358,PROD020,3,3753.31,8.44,562.57
ITEM_ORD0358_3,ORD0358,PROD038,2,3430.07,62.17,339.90
ITEM_ORD0359_1,ORD0359,PROD025,3,8104.59,7.30,1215.32
ITEM_ORD0359_2,ORD0359,PROD026,1,2106.48,94.95,100.58
ITEM_ORD0359_3,ORD0359,PROD032,4,8590.05,54.56,1715.28
ITEM_ORD0360_1,ORD0360,PROD039,1,2186.31,26.44,107.99
ITEM_ORD0360_2,ORD0360,PROD018,2,5536.17,45.34,551.35
ITEM_ORD0360_3,ORD0360,PROD026,2,2106.48,45.63,208.37
ITEM_ORD0361_1,ORD0361,PROD002,1,3133.02,53.12,154.00
ITEM_ORD0361_2,ORD0361,PROD002,2,3133.02,64.00,310.10
ITEM_ORD0361_3,ORD0361,PROD012,2,7982.62,13.11,797.61
ITEM_ORD0362_1,ORD0362,PROD029,1,9794.36,21.82,488.63
ITEM_ORD0362_2,ORD0362,PROD013,4,8407.11,63.07,1678.27
ITEM_ORD0362_3,ORD0362,PROD020,4,3753.31,30.30,749.15
ITEM_ORD0363_1,ORD0363,PROD007,3,4775.73,27.38,714.99
ITEM_ORD0363_2,ORD0363,PROD033,3,6428.57,63.14,961.13
ITEM_ORD0363_3,ORD0363,PROD015,2,5044.26,53.10,501.77
ITEM_ORD0364_1,ORD0364,PROD021,1,5856.92,32.79,291.21
ITEM_ORD0364_2,ORD0364,PROD038,2,3430.07,65.60,339.73
ITEM_ORD0364_3,ORD0364,PROD036,4,6766.93,55.10,1350.63
ITEM_ORD0365_1,ORD0365,PROD028,2,2005.82,88.49,196.16
ITEM_ORD0365_2,ORD0365,PROD033,2,6428.57,79.10,638.90
ITEM_ORD0365_3,ORD0365,PROD012,2,7982.62,18.49,797.34
ITEM_ORD0366_1,ORD0366,PROD013,4,8407.11,98.04,1676.52
ITEM_ORD0366_2,ORD0366,PROD025,4,8104.59,28.82,1619.48
ITEM_ORD0366_3,ORD0366,PROD036,3,6766.93,15.41,1014.27
ITEM_ORD0367_1,ORD0367,PROD026,3,2106.48,79.41,312.00
ITEM_ORD0367_2,ORD0367,PROD021,1,5856.92,88.26,288.43
ITEM_ORD0367_3,ORD0367,PROD029,2,9794.36,31.09,977.88
ITEM_ORD0368_1,ORD0368,PROD034,4,1077.15,44.34,213.21
ITEM_ORD0368_2,ORD0368,PROD020,2,3753.31,12.31,374.72
ITEM_ORD0368_3,ORD0368,PROD013,4,8407.11,12.84,1680.78
ITEM_ORD0369_1,ORD0369,PROD001,1,2271.49,68.22,110.16
ITEM_ORD0369_2,ORD0369,PROD016,2,868.92,47.18,84.53
ITEM_ORD0369_3,ORD0369,PROD028,3,2005.82,69.68,297.39
ITEM_ORD0370_1,ORD0370,PROD003,3,2733.56,77.10,406.18
ITEM_ORD0370_2,ORD0370,PROD010,3,6304.81,83.61,941.54
ITEM_ORD0370_3,ORD0370,PROD021,1,5856.92,69.72,289.36
ITEM_ORD0371_1,ORD0371,PROD028,1,2005.82,50.09,97.79
ITEM_ORD0371_2,ORD0371,PROD029,1,9794.36,88.37,485.30
ITEM_ORD0371_3,ORD0371,PROD009,2,1587.67,45.74,156.48
ITEM_ORD0372_1,ORD0372,PROD013,1,8407.11,33.86,418.66
ITEM_ORD0372_2,ORD0372,PROD033,3,6428.57,20.41,963.26
ITEM_ORD0372_3,ORD0372,PROD039,3,2186.31,49.29,325.48
ITEM_ORD0373_1,ORD0373,PROD010,2,6304.81,64.87,627.24
ITEM_ORD0373_2,ORD0373,PROD002,2,3133.02,65.46,310.03
ITEM_ORD0373_3,ORD0373,PROD006,3,4376.05,84.38,652.19
ITEM_ORD0374_1,ORD0374,PROD003,4,2733.56,87.62,542.33
ITEM_ORD0374_2,ORD0374,PROD034,4,1077.15,84.03,211.23
ITEM_ORD0374_3,ORD0374,PROD034,2,1077.15,4.37,107.50
ITEM_ORD0375_1,ORD0375,PROD036,4,6766.93,84.65,1349.15
ITEM_ORD0375_2,ORD0375,PROD035,2,1577.01,93.10,153.05
ITEM_ORD0375_3,ORD0375,PROD011,1,6730.88,51.94,333.95
ITEM_ORD0376_1,ORD0376,PROD003,4,2733.56,68.94,543.26
ITEM_ORD0376_2,ORD0376,PROD022,4,2911.02,66.53,578.88
ITEM_ORD0376_3,ORD0376,PROD017,1,795.57,15.15,39.02
ITEM_ORD0377_1,ORD0377,PROD011,4,6730.88,94.18,1341.47
ITEM_ORD0377_2,ORD0377,PROD002,4,3133.02,30.18,625.10
ITEM_ORD0377_3,ORD0377,PROD012,3,7982.62,88.89,1192.95
ITEM_ORD0378_1,ORD0378,PROD025,3,8104.59,42.68,1213.55
ITEM_ORD0378_2,ORD0378,PROD022,1,2911.02,29.04,144.10
ITEM_ORD0378_3,ORD0378,PROD016,2,868.92,59.38,83.92
ITEM_ORD0379_1,ORD0379,PROD010,4,6304.81,82.84,1256.82
ITEM_ORD0379_2,ORD0379,PROD020,3,3753.31,82.93,558.85
ITEM_ORD0379_3,ORD0379,PROD012,1,7982.62,46.66,396.80
ITEM_ORD0380_1,ORD0380,PROD036,4,6766.93,49.10,1350.93
ITEM_ORD0380_2,ORD0380,PROD034,4,1077.15,3.68,215.25
ITEM_ORD0380_3,ORD0380,PROD029,1,9794.36,57.54,486.84
ITEM_ORD0381_1,ORD0381,PROD013,4,8407.11,72.14,1677.82
ITEM_ORD0381_2,ORD0381,PROD028,4,2005.82,72.09,397.56
ITEM_ORD0381_3,ORD0381,PROD038,2,3430.07,87.96,338.61
ITEM_ORD0382_1,ORD0382,PROD026,2,2106.48,47.74,208.26
ITEM_ORD0382_2,ORD0382,PROD011,1,6730.88,43.24,334.38
ITEM_ORD0382_3,ORD0382,PROD011,1,6730.88,7.12,336.19
ITEM_ORD0383_1,ORD0383,PROD009,2,1587.67,63.97,155.57
ITEM_ORD0383_2,ORD0383,PROD023,2,9321.35,59.31,929.17
ITEM_ORD0383_3,ORD0383,PROD029,3,9794.36,63.22,1465.99
ITEM_ORD0384_1,ORD0384,PROD016,1,868.92,3.53,43.27
ITEM_ORD0384_2,ORD0384,PROD027,1,4462.45,0.89,223.08
ITEM_ORD0384_3,ORD0384,PROD020,2,3753.31,19.52,374.36
ITEM_ORD0385_1,ORD0385,PROD038,1,3430.07,70.43,167.98
ITEM_ORD0385_2,ORD0385,PROD017,2,795.57,78.87,75.61
ITEM_ORD0385_3,ORD0385,PROD017,4,795.57,0.20,159.10
ITEM_ORD0386_1,ORD0386,PROD001,2,2271.49,68.59,223.72
ITEM_ORD0386_2,ORD0386,PROD035,4,1577.01,44.86,313.16
ITEM_ORD0386_3,ORD0386,PROD017,1,795.57,8.40,39.36
ITEM_ORD0387_1,ORD0387,PROD035,4,1577.01,77.53,311.53
ITEM_ORD0387_2,ORD0387,PROD002,3,3133.02,36.98,468.10
ITEM_ORD0387_3,ORD0387,PROD001,1,2271.49,95.88,108.78
ITEM_ORD0388_1,ORD0388,PROD021,4,5856.92,98.67,1166.45
ITEM_ORD0388_2,ORD0388,PROD030,1,5308.01,36.71,263.56
ITEM_ORD0388_3,ORD0388,PROD032,3,8590.05,81.44,1284.44
ITEM_ORD0389_1,ORD0389,PROD009,2,1587.67,50.05,156.26
ITEM_ORD0389_2,ORD0389,PROD015,1,5044.26,77.12,248.36
ITEM_ORD0389_3,ORD0389,PROD015,1,5044.26,1.72,252.13
ITEM_ORD0390_1,ORD0390,PROD023,1,9321.35,19.33,465.10
ITEM_ORD0390_2,ORD0390,PROD016,2,868.92,97.62,82.01
ITEM_ORD0390_3,ORD0390,PROD030,2,5308.01,38.32,528.89
ITEM_ORD0391_1,ORD0391,PROD004,3,9812.59,88.03,1467.49
ITEM_ORD0391_2,ORD0391,PROD008,1,9250.10,33.77,460.82
ITEM_ORD0391_3,ORD0391,PROD008,3,9250.10,4.56,1387.29
ITEM_ORD0392_1,ORD0392,PROD028,4,2005.82,85.97,396.87
ITEM_ORD0392_2,ORD0392,PROD022,2,2911.02,9.18,290.64
ITEM_ORD0392_3,ORD0392,PROD038,3,3430.07,59.10,511.56
ITEM_ORD0393_1,ORD0393,PROD007,4,4775.73,2.96,955.00
ITEM_ORD0393_2,ORD0393,PROD001,2,2271.49,74.68,223.41
ITEM_ORD0393_3,ORD0393,PROD028,3,2005.82,96.73,296.04
ITEM_ORD0394_1,ORD0394,PROD010,1,6304.81,31.42,313.67
ITEM_ORD0394_2,ORD0394,PROD033,1,6428.57,7.43,321.06
ITEM_ORD0394_3,ORD0394,PROD022,2,2911.02,76.87,287.26
ITEM_ORD0395_1,ORD0395,PROD033,2,6428.57,8.43,642.44
ITEM_ORD0395_2,ORD0395,PROD003,4,2733.56,12.83,546.07
ITEM_ORD0395_3,ORD0395,PROD031,2,2431.83,6.57,242.85
ITEM_ORD0396_1,ORD0396,PROD017,3,795.57,32.58,117.71
ITEM_ORD0396_2,ORD0396,PROD017,4,795.57,90.51,154.59
ITEM_ORD0396_3,ORD0396,PROD028,2,2005.82,16.16,199.77
ITEM_ORD0397_1,ORD0397,PROD010,4,6304.81,64.00,1257.76
ITEM_ORD0397_2,ORD0397,PROD033,2,6428.57,99.32,637.89
ITEM_ORD0397_3,ORD0397,PROD018,4,5536.17,60.38,1104.21
ITEM_ORD0398_1,ORD0398,PROD001,4,2271.49,25.11,453.04
ITEM_ORD0398_2,ORD0398,PROD012,3,7982.62,16.28,1196.58
ITEM_ORD0398_3,ORD0398,PROD010,4,6304.81,5.81,1260.67
ITEM_ORD0399_1,ORD0399,PROD009,4,1587.67,64.25,314.32
ITEM_ORD0399_2,ORD0399,PROD018,2,5536.17,32.98,551.97
ITEM_ORD0399_3,ORD0399,PROD010,1,6304.81,69.80,311.75
ITEM_ORD0400_1,ORD0400,PROD027,1,4462.45,71.66,219.54
ITEM_ORD0400_2,ORD0400,PROD021,3,5856.92,50.33,876.02
ITEM_ORD0400_3,ORD0400,PROD016,3,868.92,36.44,128.52
ITEM_ORD0401_1,ORD0401,PROD004,3,9812.59,39.08,1469.93
ITEM_ORD0401_2,ORD0401,PROD039,3,2186.31,1.94,327.85
ITEM_ORD0401_3,ORD0401,PROD022,1,2911.02,19.55,144.57
ITEM_ORD0402_1,ORD0402,PROD025,2,8104.59,91.79,805.87
ITEM_ORD0402_2,ORD0402,PROD007,4,4775.73,21.04,954.09
ITEM_ORD0402_3,ORD0402,PROD036,1,6766.93,6.38,338.03
ITEM_ORD0403_1,ORD0403,PROD012,3,7982.62,57.63,1194.51
ITEM_ORD0403_2,ORD0403,PROD026,4,2106.48,32.00,419.70
ITEM_ORD0403_3,ORD0403,PROD039,1,2186.31,71.48,105.74
ITEM_ORD0404_1,ORD0404,PROD039,4,2186.31,13.10,436.61
ITEM_ORD0404_2,ORD0404,PROD038,2,3430.07,11.73,342.42
ITEM_ORD0404_3,ORD0404,PROD002,2,3133.02,23.26,312.14
ITEM_ORD0405_1,ORD0405,PROD006,2,4376.05,87.95,433.21
ITEM_ORD0405_2,ORD0405,PROD038,4,3430.07,8.30,685.60
ITEM_ORD0405_3,ORD0405,PROD019,2,4039.69,67.27,400.61
ITEM_ORD0406_1,ORD0406,PROD015,2,5044.26,37.03,502.57
ITEM_ORD0406_2,ORD0406,PROD036,3,6766.93,10.13,1014.53
ITEM_ORD0406_3,ORD0406,PROD001,2,2271.49,32.50,225.52
ITEM_ORD0407_1,ORD0407,PROD004,4,9812.59,23.27,1961.35
ITEM_ORD0407_2,ORD0407,PROD012,3,7982.62,34.98,1195.64
ITEM_ORD0407_3,ORD0407,PROD021,3,5856.92,31.95,876.94
ITEM_ORD0408_1,ORD0408,PROD008,1,9250.10,3.59,462.33
ITEM_ORD0408_2,ORD0408,PROD036,3,6766.93,80.47,1011.02
ITEM_ORD0408_3,ORD0408,PROD036,4,6766.93,21.76,1352.30
ITEM_ORD0409_1,ORD0409,PROD034,2,1077.15,88.01,103.31
ITEM_ORD0409_2,ORD0409,PROD005,1,2415.80,55.10,118.04
ITEM_ORD0409_3,ORD0409,PROD019,4,4039.69,88.59,803.51
ITEM_ORD0410_1,ORD0410,PROD012,4,7982.62,9.13,1596.07
ITEM_ORD0410_2,ORD0410,PROD015,1,5044.26,66.49,248.89
ITEM_ORD0410_3,ORD0410,PROD023,4,9321.35,93.23,1859.61
ITEM_ORD0411_1,ORD0411,PROD008,2,9250.10,96.00,920.21
ITEM_ORD0411_2,ORD0411,PROD036,1,6766.93,92.00,333.75
ITEM_ORD0411_3,ORD0411,PROD031,2,2431.83,91.72,238.60
ITEM_ORD0412_1,ORD0412,PROD004,1,9812.59,51.86,488.04
ITEM_ORD0412_2,ORD0412,PROD030,1,5308.01,75.21,261.64
ITEM_ORD0412_3,ORD0412,PROD032,2,8590.05,81.29,854.94
ITEM_ORD0413_1,ORD0413,PROD006,3,4376.05,10.54,655.88
ITEM_ORD0413_2,ORD0413,PROD006,4,4376.05,4.39,874.99
ITEM_ORD0413_3,ORD0413,PROD035,3,1577.01,33.15,234.89
ITEM_ORD0414_1,ORD0414,PROD001,1,2271.49,94.50,108.85
ITEM_ORD0414_2,ORD0414,PROD026,4,2106.48,66.37,417.98
ITEM_ORD0414_3,ORD0414,PROD010,4,6304.81,47.00,1258.61
ITEM_ORD0415_1,ORD0415,PROD023,1,9321.35,28.22,464.66
ITEM_ORD0415_2,ORD0415,PROD030,3,5308.01,87.84,791.81
ITEM_ORD0415_3,ORD0415,PROD001,1,2271.49,87.15,109.22
ITEM_ORD0416_1,ORD0416,PROD036,2,6766.93,51.29,674.13
ITEM_ORD0416_2,ORD0416,PROD034,1,1077.15,67.54,50.48
ITEM_ORD0416_3,ORD0416,PROD006,2,4376.05,81.34,433.54
ITEM_ORD0417_1,ORD0417,PROD019,2,4039.69,29.06,402.52
ITEM_ORD0417_2,ORD0417,PROD034,2,1077.15,47.80,105.33
ITEM_ORD0417_3,ORD0417,PROD017,2,795.57,3.31,79.39
ITEM_ORD0418_1,ORD0418,PROD010,4,6304.81,62.68,1257.83
ITEM_ORD0418_2,ORD0418,PROD012,1,7982.62,23.76,397.94
ITEM_ORD0418_3,ORD0418,PROD034,4,1077.15,30.90,213.89
ITEM_ORD0419_1,ORD0419,PROD017,2,795.57,53.54,76.88
ITEM_ORD0419_2,ORD0419,PROD019,4,4039.69,86.32,803.62
ITEM_ORD0419_3,ORD0419,PROD009,1,1587.67,82.91,75.24
ITEM_ORD0420_1,ORD0420,PROD015,3,5044.26,29.27,755.18
ITEM_ORD0420_2,ORD0420,PROD003,1,2733.56,74.93,132.93
ITEM_ORD0420_3,ORD0420,PROD003,4,2733.56,20.54,545.68
ITEM_ORD0421_1,ORD0421,PROD025,3,8104.59,10.94,1215.14
ITEM_ORD0421_2,ORD0421,PROD019,2,4039.69,38.84,402.03
ITEM_ORD0421_3,ORD0421,PROD010,1,6304.81,95.46,310.47
ITEM_ORD0422_1,ORD0422,PROD026,4,2106.48,12.23,420.68
ITEM_ORD0422_2,ORD0422,PROD011,3,6730.88,78.43,1005.71
ITEM_ORD0422_3,ORD0422,PROD039,3,2186.31,31.13,326.39
ITEM_ORD0423_1,ORD0423,PROD025,3,8104.59,32.84,1214.05
ITEM_ORD0423_2,ORD0423,PROD021,2,5856.92,16.23,584.88
ITEM_ORD0423_3,ORD0423,PROD038,4,3430.07,86.41,681.69
ITEM_ORD0424_1,ORD0424,PROD007,4,4775.73,85.55,950.87
ITEM_ORD0424_2,ORD0424,PROD037,1,9604.40,96.52,475.39
ITEM_ORD0424_3,ORD0424,PROD028,1,2005.82,61.04,97.24
ITEM_ORD0425_1,ORD0425,PROD034,2,1077.15,59.99,104.72
ITEM_ORD0425_2,ORD0425,PROD014,3,4816.43,10.09,721.96
ITEM_ORD0425_3,ORD0425,PROD037,1,9604.40,41.34,478.15
ITEM_ORD0426_1,ORD0426,PROD001,4,2271.49,80.18,450.29
ITEM_ORD0426_2,ORD0426,PROD027,3,4462.45,64.04,666.17
ITEM_ORD0426_3,ORD0426,PROD022,4,2911.02,6.73,581.87
ITEM_ORD0427_1,ORD0427,PROD032,3,8590.05,44.42,1286.29
ITEM_ORD0427_2,ORD0427,PROD031,3,2431.83,82.73,360.64
ITEM_ORD0427_3,ORD0427,PROD003,3,2733.56,7.10,409.68
ITEM_ORD0428_1,ORD0428,PROD004,1,9812.59,34.66,488.90
ITEM_ORD0428_2,ORD0428,PROD032,4,8590.05,0.09,1718.01
ITEM_ORD0428_3,ORD0428,PROD032,1,8590.05,18.32,428.59
ITEM_ORD0429_1,ORD0429,PROD038,4,3430.07,76.12,682.21
ITEM_ORD0429_2,ORD0429,PROD017,4,795.57,29.23,157.65
ITEM_ORD0429_3,ORD0429,PROD033,1,6428.57,7.17,321.07
ITEM_ORD0430_1,ORD0430,PROD003,4,2733.56,83.56,542.53
ITEM_ORD0430_2,ORD0430,PROD015,1,5044.26,80.20,248.20
ITEM_ORD0430_3,ORD0430,PROD016,2,868.92,20.72,85.86
ITEM_ORD0431_1,ORD0431,PROD018,3,5536.17,35.58,828.65
ITEM_ORD0431_2,ORD0431,PROD036,4,6766.93,4.39,1353.17
ITEM_ORD0431_3,ORD0431,PROD031,3,2431.83,33.55,363.10
ITEM_ORD0432_1,ORD0432,PROD009,4,1587.67,93.43,312.86
ITEM_ORD0432_2,ORD0432,PROD028,3,2005.82,17.21,300.01
ITEM_ORD0432_3,ORD0432,PROD026,3,2106.48,91.91,311.38
ITEM_ORD0433_1,ORD0433,PROD015,2,5044.26,31.19,502.87
ITEM_ORD0433_2,ORD0433,PROD005,1,2415.80,89.54,116.31
ITEM_ORD0433_3,ORD0433,PROD038,1,3430.07,55.02,168.75
ITEM_ORD0434_1,ORD0434,PROD012,3,7982.62,62.69,1194.26
ITEM_ORD0434_2,ORD0434,PROD005,3,2415.80,49.38,359.90
ITEM_ORD0434_3,ORD0434,PROD004,2,9812.59,42.19,979.15
ITEM_ORD0435_1,ORD0435,PROD003,4,2733.56,40.41,544.69
ITEM_ORD0435_2,ORD0435,PROD036,4,6766.93,55.93,1350.59
ITEM_ORD0435_3,ORD0435,PROD038,3,3430.07,25.13,513.25
ITEM_ORD0436_1,ORD0436,PROD005,4,2415.80,50.36,480.64
ITEM_ORD0436_2,ORD0436,PROD001,2,2271.49,30.16,225.64
ITEM_ORD0436_3,ORD0436,PROD007,4,4775.73,72.99,951.50
ITEM_ORD0437_1,ORD0437,PROD029,3,9794.36,91.84,1464.56
ITEM_ORD0437_2,ORD0437,PROD007,4,4775.73,31.44,953.57
ITEM_ORD0437_3,ORD0437,PROD009,4,1587.67,40.17,315.53
ITEM_ORD0438_1,ORD0438,PROD020,2,3753.31,59.41,372.36
ITEM_ORD0438_2,ORD0438,PROD006,4,4376.05,42.61,873.08
ITEM_ORD0438_3,ORD0438,PROD027,3,4462.45,13.86,668.67
ITEM_ORD0439_1,ORD0439,PROD018,3,5536.17,11.24,829.86
ITEM_ORD0439_2,ORD0439,PROD014,2,4816.43,24.26,480.43
ITEM_ORD0439_3,ORD0439,PROD016,4,868.92,87.12,169.43
ITEM_ORD0440_1,ORD0440,PROD038,2,3430.07,26.16,341.70
ITEM_ORD0440_2,ORD0440,PROD035,2,1577.01,45.21,155.44
ITEM_ORD0440_3,ORD0440,PROD028,3,2005.82,44.89,298.63
ITEM_ORD0441_1,ORD0441,PROD006,2,4376.05,76.98,433.76
ITEM_ORD0441_2,ORD0441,PROD027,4,4462.45,5.70,892.20
ITEM_ORD0441_3,ORD0441,PROD039,1,2186.31,41.01,107.26
ITEM_ORD0442_1,ORD0442,PROD011,1,6730.88,16.36,335.73
ITEM_ORD0442_2,ORD0442,PROD012,1,7982.62,47.42,396.76
ITEM_ORD0442_3,ORD0442,PROD013,2,8407.11,34.29,839.00
ITEM_ORD0443_1,ORD0443,PROD001,4,2271.49,87.21,449.94
ITEM_ORD0443_2,ORD0443,PROD039,3,2186.31,13.01,327.30
ITEM_ORD0443_3,ORD0443,PROD025,4,8104.59,68.75,1617.48
ITEM_ORD0444_1,ORD0444,PROD027,3,4462.45,51.28,666.80
ITEM_ORD0444_2,ORD0444,PROD033,3,6428.57,5.39,964.02
ITEM_ORD0444_3,ORD0444,PROD006,1,4376.05,13.53,218.13
ITEM_ORD0445_1,ORD0445,PROD028,3,2005.82,89.86,296.38
ITEM_ORD0445_2,ORD0445,PROD014,3,4816.43,42.18,720.36
ITEM_ORD0445_3,ORD0445,PROD022,3,2911.02,51.73,434.07
ITEM_ORD0446_1,ORD0446,PROD015,2,5044.26,39.56,502.45
ITEM_ORD0446_2,ORD0446,PROD014,2,4816.43,64.69,478.41
ITEM_ORD0446_3,ORD0446,PROD006,4,4376.05,39.42,873.24
ITEM_ORD0447_1,ORD0447,PROD020,4,3753.31,24.26,749.45
ITEM_ORD0447_2,ORD0447,PROD031,2,2431.83,14.77,242.44
ITEM_ORD0447_3,ORD0447,PROD025,1,8104.59,5.44,404.96
ITEM_ORD0448_1,ORD0448,PROD009,4,1587.67,94.88,312.79
ITEM_ORD0448_2,ORD0448,PROD009,4,1587.67,39.69,315.55
ITEM_ORD0448_3,ORD0448,PROD031,4,2431.83,32.84,484.72
ITEM_ORD0449_1,ORD0449,PROD022,3,2911.02,82.55,432.53
ITEM_ORD0449_2,ORD0449,PROD003,2,2733.56,48.85,270.91
ITEM_ORD0449_3,ORD0449,PROD007,4,4775.73,9.59,954.67
ITEM_ORD0450_1,ORD0450,PROD034,3,1077.15,58.34,158.66
ITEM_ORD0450_2,ORD0450,PROD033,2,6428.57,26.74,641.52
ITEM_ORD0450_3,ORD0450,PROD022,4,2911.02,83.93,578.01
ITEM2_BAD001,ORD0316,PROD039,0,2186.31,71.11,433.71
ITEM2_BAD002,ORD0316,PROD010,0,6304.81,49.36,1258.49
ITEM2_BAD003,ORD0316,PROD029,0,9794.36,10.67,1468.62
ITEM2_BAD004,ORD0317,PROD007,0,4775.73,17.67,237.90
ITEM2_BAD005,ORD0317,PROD004,2.5,9812.59,41.19,1469.83
ITEM2_BAD006,ORD0317,PROD008,2.5,9250.10,32.34,1848.40
ITEM2_BAD007,ORD0318,PROD037,2.5,9604.40,39.39,1918.91
ITEM2_BAD008,ORD0318,PROD006,2.5,4376.05,63.12,215.65
ITEM2_BAD009,ORD0318,PROD030,4,5308.01,34.05,-3.00
ITEM2_BAD010,ORD0319,PROD028,4,2005.82,24.93,-3.00
ITEM2_BAD011,ORD0319,PROD012,2,7982.62,96.96,-3.00
ITEM2_BAD012,ORD0319,PROD001,3,2271.49,57.85,-3.00
ITEM2_BAD013,ORD0320,PROD019,2,4039.69,-4.00,402.93
ITEM2_BAD014,ORD0320,PROD016,3,868.92,-4.00,128.59
ITEM2_BAD015,ORD0320,PROD038,4,3430.07,-4.00,685.12
ITEM2_BAD016,ORD0321,PROD003,4,2733.56,-4.00,542.46
ITEM_ORD0329_2,ORD0329,PROD018,3,5536.17,30.87,828.88
ITEM_ORD0329_3,ORD0329,PROD017,1,795.57,21.37,38.71
ITEM_ORD0330_1,ORD0330,PROD015,2,5044.26,51.61,501.85
ITEM_ORD0330_2,ORD0330,PROD020,1,3753.31,7.14,187.31
ITEM_ORD0330_3,ORD0330,PROD004,1,9812.59,66.86,487.29
ITEM_ORD0331_1,ORD0331,PROD022,2,2911.02,12.09,290.50
ITEM_ORD0331_2,ORD0331,PROD007,4,4775.73,19.79,954.16
ITEM_ORD0331_3,ORD0331,PROD026,2,2106.48,76.47,206.82
*
Ÿ˜õŸ 16cba935701e3d16694d2806982a6343
·¢
!Datasets/BATCH_002/orders_002.csvé¢ORDER_ID,CUSTOMER_ID,ORDER_DATE,ORDER_STATUS,PAYMENT_STATUS,PAYMENT_METHOD,SHIPPING_CITY,SHIPPING_STATE,SHIPPING_POSTAL_CODE,SHIPPING_FEE,DISCOUNT_AMOUNT,ORDER_CHANNEL,TAX_AMOUNT,TOTAL_ORDER_AMOUNT,CURRENCY_CODE,ORDER_UPDATED_AT
ORD0316,CUST035,2025-02-05,CANCELLED,PENDING,Net Banking,Hyderabad,Telangana,500001,0.00,50.00,WEB,1327.54,43813.53,INR,2025-02-06 04:00:00
ORD0317,CUST028,2025-10-11,DELIVERED,REFUNDED,Net Banking,Mumbai,Maharashtra,400001,0.00,0.00,MOBILE_APP,1493.58,21059.77,INR,2025-10-11 13:00:00
ORD0318,CUST003,2025-07-23,DELIVERED,PAID,Debit Card,Pune,Maharashtra,411001,60.00,100.00,MOBILE_APP,1341.67,86702.96,INR,2025-07-24 17:00:00
ORD0319,CUST029,2025-03-10,PROCESSING,PAID,Debit Card,Bengaluru,Karnataka,560001,80.00,100.00,MOBILE_APP,643.09,9371.40,INR,2025-03-10 14:00:00
ORD0320,CUST038,2025-10-25,SHIPPED,PAID,Credit Card,Kochi,Kerala,682001,0.00,0.00,MARKETPLACE,510.99,50602.73,INR,2025-10-26 20:00:00
ORD0321,CUST035,2025-09-10,PROCESSING,PAID,Debit Card,Kochi,Kerala,682001,0.00,0.00,MOBILE_APP,421.00,24813.04,INR,2025-09-11 07:00:00
ORD0322,CUST006,2025-09-06,CANCELLED,REFUNDED,Cash on Delivery,Hyderabad,Telangana,500001,0.00,0.00,WEB,458.41,23378.73,INR,2025-09-06 19:00:00
ORD0323,CUST022,2025-05-17,CANCELLED,REFUNDED,Cash on Delivery,Pune,Maharashtra,411001,80.00,0.00,MOBILE_APP,339.50,17394.67,INR,2025-05-18 13:00:00
ORD0324,CUST007,2025-03-11,SHIPPED,PENDING,UPI,Pune,Maharashtra,411001,100.00,100.00,MARKETPLACE,1176.86,60020.04,INR,2025-03-12 03:00:00
ORD0325,CUST034,2025-06-16,CANCELLED,PENDING,Net Banking,Delhi,Delhi,110001,60.00,50.00,MARKETPLACE,792.62,40433.87,INR,2025-06-17 06:00:00
ORD0326,CUST003,2026-03-18,DELIVERED,PENDING,Debit Card,Delhi,Delhi,110001,0.00,0.00,MARKETPLACE,824.68,42058.90,INR,2026-03-18 16:00:00
ORD0327,CUST029,2026-12-08,SHIPPED,PENDING,Net Banking,Kochi,Kerala,682001,60.00,0.00,MOBILE_APP,869.05,44381.44,INR,2026-12-08 17:00:00
ORD0328,CUST019,2026-09-29,SHIPPED,PAID,Credit Card,Mumbai,Maharashtra,400001,80.00,100.00,MOBILE_APP,670.99,34200.57,INR,2026-09-29 02:00:00
ORD0329,CUST014,2026-05-30,PROCESSING,REFUNDED,Debit Card,Mumbai,Maharashtra,400001,100.00,0.00,WEB,733.11,37488.57,INR,2026-05-30 09:00:00
ORD0330,CUST016,2026-03-07,PROCESSING,PAID,Credit Card,Delhi,Delhi,110001,60.00,100.00,WEB,494.11,25159.37,INR,2026-03-07 04:00:00
ORD0331,CUST005,2026-10-12,SHIPPED,PAID,UPI,Mumbai,Maharashtra,400001,60.00,100.00,WEB,609.62,31050.67,INR,2026-10-13 02:00:00
ORD0332,CUST004,2026-03-12,SHIPPED,REFUNDED,Debit Card,Hyderabad,Telangana,500001,40.00,100.00,WEB,334.43,16995.96,INR,2026-03-12 14:00:00
ORD0333,CUST037,2026-05-12,DELIVERED,PAID,Credit Card,Kochi,Kerala,682001,60.00,0.00,MARKETPLACE,746.12,38112.08,INR,2026-05-12 11:00:00
ORD0334,CUST029,2026-04-13,SHIPPED,REFUNDED,Credit Card,Bengaluru,Karnataka,560001,0.00,100.00,MARKETPLACE,643.96,32742.02,INR,2026-04-13 11:00:00
ORD0335,CUST007,2026-02-17,SHIPPED,REFUNDED,UPI,Kochi,Kerala,682001,40.00,0.00,MOBILE_APP,828.01,42268.63,INR,2026-02-18 19:00:00
ORD0336,CUST009,2026-07-06,DELIVERED,PENDING,Cash on Delivery,Delhi,Delhi,110001,60.00,0.00,MOBILE_APP,1123.06,57336.03,INR,2026-07-07 16:00:00
ORD0337,CUST027,2026-04-03,CANCELLED,PAID,Credit Card,Chennai,Tamil Nadu,600001,80.00,100.00,MARKETPLACE,1478.75,75396.37,INR,2026-04-03 05:00:00
ORD0338,CUST038,2026-03-14,SHIPPED,REFUNDED,Credit Card,Pune,Maharashtra,411001,0.00,0.00,MARKETPLACE,939.17,47897.55,INR,2026-03-14 09:00:00
ORD0339,CUST020,2026-08-30,DELIVERED,PAID,Cash on Delivery,Chennai,Tamil Nadu,600001,100.00,0.00,WEB,1106.86,56549.84,INR,2026-08-31 23:00:00
ORD0340,CUST035,2026-03-18,PROCESSING,REFUNDED,Debit Card,Jaipur,Rajasthan,302001,40.00,100.00,WEB,535.78,27264.89,INR,2026-03-19 10:00:00
ORD0341,CUST004,2026-02-01,DELIVERED,PENDING,UPI,Pune,Maharashtra,411001,60.00,100.00,MARKETPLACE,823.60,41963.55,INR,2026-02-01 22:00:00
ORD0342,CUST038,2026-07-09,SHIPPED,PAID,Debit Card,Mumbai,Maharashtra,400001,40.00,0.00,WEB,773.64,39495.82,INR,2026-07-10 17:00:00
ORD0343,CUST034,2026-08-21,DELIVERED,PAID,Cash on Delivery,Chennai,Tamil Nadu,600001,100.00,50.00,WEB,636.87,32530.43,INR,2026-08-21 23:00:00
ORD0344,CUST025,2026-07-07,PROCESSING,PAID,Cash on Delivery,Chennai,Tamil Nadu,600001,40.00,0.00,MOBILE_APP,991.00,50581.15,INR,2026-07-07 07:00:00
ORD0345,CUST008,2026-02-06,PROCESSING,PENDING,Cash on Delivery,Kochi,Kerala,682001,80.00,50.00,MARKETPLACE,1135.02,57915.86,INR,2026-02-06 23:00:00
ORD0346,CUST008,2026-02-18,DELIVERED,PENDING,Cash on Delivery,Kochi,Kerala,682001,40.00,100.00,MOBILE_APP,987.90,50322.72,INR,2026-02-19 06:00:00
ORD0347,CUST004,2026-09-27,CANCELLED,PAID,Debit Card,Mumbai,Maharashtra,400001,40.00,100.00,WEB,940.53,47906.98,INR,2026-09-28 09:00:00
ORD0348,CUST005,2026-08-28,DELIVERED,PAID,Net Banking,Pune,Maharashtra,411001,60.00,100.00,MOBILE_APP,1072.49,54657.10,INR,2026-08-29 15:00:00
ORD0349,CUST031,2026-10-06,CANCELLED,PAID,UPI,Bengaluru,Karnataka,560001,100.00,0.00,WEB,860.50,43985.44,INR,2026-10-06 04:00:00
ORD0350,CUST018,2026-04-03,SHIPPED,REFUNDED,Credit Card,Bengaluru,Karnataka,560001,40.00,50.00,MOBILE_APP,587.33,29943.89,INR,2026-04-03 23:00:00
ORD0351,CUST031,2026-03-09,CANCELLED,REFUNDED,Debit Card,Mumbai,Maharashtra,400001,80.00,0.00,WEB,786.10,40170.93,INR,2026-03-10 03:00:00
ORD0352,CUST023,2026-07-09,SHIPPED,PAID,Debit Card,Bengaluru,Karnataka,560001,0.00,50.00,MARKETPLACE,835.36,42553.22,INR,2026-07-10 18:00:00
ORD0353,CUST001,2026-04-26,CANCELLED,PAID,Net Banking,Kochi,Kerala,682001,40.00,0.00,WEB,869.34,44376.57,INR,2026-04-27 03:00:00
ORD0354,CUST018,2026-04-06,DELIVERED,PAID,Debit Card,Jaipur,Rajasthan,302001,100.00,0.00,WEB,987.40,50457.25,INR,2026-04-06 09:00:00
ORD0355,CUST012,2026-06-28,PROCESSING,REFUNDED,Cash on Delivery,Hyderabad,Telangana,500001,40.00,0.00,MARKETPLACE,478.77,24457.43,INR,2026-06-28 14:00:00
ORD0356,CUST039,2026-05-17,DELIVERED,REFUNDED,Debit Card,Mumbai,Maharashtra,400001,80.00,50.00,MOBILE_APP,1063.42,54264.61,INR,2026-05-17 17:00:00
ORD0357,CUST001,2026-12-08,PROCESSING,REFUNDED,Cash on Delivery,Delhi,Delhi,110001,100.00,50.00,MOBILE_APP,1899.11,96904.48,INR,2026-12-08 22:00:00
ORD0358,CUST016,2026-12-07,SHIPPED,REFUNDED,Credit Card,Hyderabad,Telangana,500001,0.00,0.00,MARKETPLACE,510.85,26053.50,INR,2026-12-09 00:00:00
ORD0359,CUST024,2026-04-19,CANCELLED,REFUNDED,UPI,Jaipur,Rajasthan,302001,100.00,0.00,MOBILE_APP,1273.10,65027.92,INR,2026-04-19 20:00:00
ORD0360,CUST001,2026-05-20,DELIVERED,PENDING,Debit Card,Bengaluru,Karnataka,560001,100.00,0.00,MARKETPLACE,364.44,18686.35,INR,2026-05-21 05:00:00
ORD0361,CUST018,2026-08-19,SHIPPED,PAID,Debit Card,Chennai,Tamil Nadu,600001,80.00,100.00,WEB,529.92,27005.70,INR,2026-08-19 17:00:00
ORD0362,CUST040,2026-06-26,DELIVERED,PENDING,Cash on Delivery,Kochi,Kerala,682001,0.00,50.00,MARKETPLACE,1224.74,62411.64,INR,2026-06-27 00:00:00
ORD0363,CUST027,2026-12-01,DELIVERED,PENDING,Net Banking,Chennai,Tamil Nadu,600001,100.00,0.00,MOBILE_APP,914.71,46750.40,INR,2026-12-01 17:00:00
ORD0364,CUST015,2026-05-27,DELIVERED,PENDING,Debit Card,Mumbai,Maharashtra,400001,60.00,0.00,WEB,832.26,42505.12,INR,2026-05-27 23:00:00
ORD0365,CUST037,2026-05-24,SHIPPED,PAID,Cash on Delivery,Pune,Maharashtra,411001,100.00,0.00,WEB,685.61,35065.95,INR,2026-05-25 04:00:00
ORD0366,CUST002,2026-02-04,CANCELLED,PAID,Net Banking,Mumbai,Maharashtra,400001,80.00,0.00,WEB,1810.31,92405.90,INR,2026-02-04 17:00:00
ORD0367,CUST009,2026-09-09,DELIVERED,PENDING,Cash on Delivery,Mumbai,Maharashtra,400001,80.00,0.00,MARKETPLACE,662.89,33887.52,INR,2026-09-09 12:00:00
ORD0368,CUST037,2026-07-28,SHIPPED,PAID,UPI,Mumbai,Maharashtra,400001,0.00,100.00,WEB,952.86,48495.74,INR,2026-07-28 11:00:00
ORD0369,CUST010,2026-08-06,CANCELLED,PAID,Credit Card,Hyderabad,Telangana,500001,80.00,0.00,MARKETPLACE,206.68,10620.47,INR,2026-08-06 09:00:00
ORD0370,CUST035,2026-06-21,DELIVERED,PAID,Cash on Delivery,Mumbai,Maharashtra,400001,80.00,0.00,MARKETPLACE,687.57,35146.25,INR,2026-06-21 10:00:00
ORD0371,CUST021,2026-11-25,DELIVERED,PAID,UPI,Chennai,Tamil Nadu,600001,40.00,0.00,MOBILE_APP,310.62,15881.51,INR,2026-11-25 02:00:00
ORD0372,CUST037,2026-02-17,SHIPPED,PAID,Debit Card,Kochi,Kerala,682001,60.00,100.00,MARKETPLACE,717.11,36532.70,INR,2026-02-18 13:00:00
ORD0373,CUST009,2026-03-29,PROCESSING,REFUNDED,Credit Card,Chennai,Tamil Nadu,600001,0.00,0.00,WEB,667.57,34046.13,INR,2026-03-30 17:00:00
ORD0374,CUST017,2026-06-23,PROCESSING,REFUNDED,UPI,Kochi,Kerala,682001,0.00,100.00,WEB,361.64,18343.82,INR,2026-06-23 19:00:00
ORD0375,CUST030,2026-10-15,PROCESSING,PAID,Cash on Delivery,Hyderabad,Telangana,500001,80.00,0.00,MARKETPLACE,771.18,39410.26,INR,2026-10-15 21:00:00
ORD0376,CUST024,2026-07-27,DELIVERED,PAID,UPI,Chennai,Tamil Nadu,600001,80.00,100.00,MOBILE_APP,487.69,24852.12,INR,2026-07-28 04:00:00
ORD0377,CUST011,2026-09-29,PROCESSING,PENDING,Credit Card,Bengaluru,Karnataka,560001,80.00,0.00,WEB,1326.99,67756.72,INR,2026-09-29 13:00:00
ORD0378,CUST006,2026-05-07,SHIPPED,PENDING,Credit Card,Delhi,Delhi,110001,40.00,0.00,WEB,605.46,30918.56,INR,2026-05-07 18:00:00
ORD0379,CUST003,2026-07-11,PROCESSING,REFUNDED,UPI,Chennai,Tamil Nadu,600001,100.00,0.00,MOBILE_APP,929.24,47491.07,INR,2026-07-11 09:00:00
ORD0380,CUST034,2026-10-13,CANCELLED,PENDING,Debit Card,Jaipur,Rajasthan,302001,0.00,50.00,MOBILE_APP,862.27,43925.65,INR,2026-10-13 02:00:00
ORD0381,CUST030,2026-10-09,PROCESSING,PAID,UPI,Bengaluru,Karnataka,560001,80.00,0.00,MOBILE_APP,1013.87,51787.53,INR,2026-10-10 00:00:00
ORD0382,CUST012,2026-11-12,PROCESSING,PENDING,UPI,Hyderabad,Telangana,500001,80.00,0.00,MOBILE_APP,369.11,18904.56,INR,2026-11-12 21:00:00
ORD0383,CUST007,2026-07-27,CANCELLED,PAID,Debit Card,Hyderabad,Telangana,500001,60.00,0.00,WEB,1071.31,54696.66,INR,2026-07-28 10:00:00
ORD0384,CUST014,2026-04-15,CANCELLED,REFUNDED,Cash on Delivery,Chennai,Tamil Nadu,600001,80.00,0.00,MARKETPLACE,269.10,13803.86,INR,2026-04-15 11:00:00
ORD0385,CUST023,2026-10-14,SHIPPED,REFUNDED,UPI,Pune,Maharashtra,411001,0.00,100.00,WEB,169.13,8525.81,INR,2026-10-15 21:00:00
ORD0386,CUST025,2026-10-19,SHIPPED,PENDING,UPI,Delhi,Delhi,110001,60.00,100.00,MOBILE_APP,242.02,12303.00,INR,2026-10-21 00:00:00
ORD0387,CUST026,2026-08-28,SHIPPED,REFUNDED,Cash on Delivery,Pune,Maharashtra,411001,80.00,0.00,MOBILE_APP,373.13,19109.74,INR,2026-08-28 18:00:00
ORD0388,CUST004,2026-11-30,DELIVERED,PENDING,Net Banking,Jaipur,Rajasthan,302001,80.00,50.00,MOBILE_APP,1140.07,58173.54,INR,2026-11-30 09:00:00
ORD0389,CUST009,2026-11-28,DELIVERED,PAID,Net Banking,Delhi,Delhi,110001,40.00,0.00,MOBILE_APP,275.83,14107.55,INR,2026-11-28 15:00:00
ORD0390,CUST009,2026-08-28,PROCESSING,PAID,Cash on Delivery,Chennai,Tamil Nadu,600001,0.00,50.00,MOBILE_APP,451.92,22997.86,INR,2026-08-29 19:00:00
ORD0391,CUST003,2026-10-27,SHIPPED,REFUNDED,Credit Card,Pune,Maharashtra,411001,80.00,100.00,MOBILE_APP,1392.55,70999.96,INR,2026-10-27 22:00:00
ORD0392,CUST034,2026-12-05,SHIPPED,REFUNDED,UPI,Chennai,Tamil Nadu,600001,0.00,0.00,WEB,503.61,25683.96,INR,2026-12-06 18:00:00
ORD0393,CUST031,2026-11-11,CANCELLED,PAID,Debit Card,Delhi,Delhi,110001,100.00,50.00,MARKETPLACE,619.27,31632.71,INR,2026-11-11 14:00:00
ORD0394,CUST007,2026-03-15,DELIVERED,REFUNDED,Cash on Delivery,Pune,Maharashtra,411001,60.00,0.00,MOBILE_APP,387.23,19808.92,INR,2026-03-16 16:00:00
ORD0395,CUST018,2026-12-09,DELIVERED,PENDING,Net Banking,Mumbai,Maharashtra,400001,80.00,0.00,MARKETPLACE,601.17,30739.74,INR,2026-12-10 11:00:00
ORD0396,CUST030,2026-09-16,PROCESSING,REFUNDED,UPI,Jaipur,Rajasthan,302001,80.00,0.00,MOBILE_APP,198.27,10191.72,INR,2026-09-17 17:00:00
ORD0397,CUST009,2026-06-19,SHIPPED,PAID,Net Banking,Delhi,Delhi,110001,100.00,100.00,MARKETPLACE,1259.94,64257.16,INR,2026-06-19 16:00:00
ORD0398,CUST021,2026-09-29,CANCELLED,REFUNDED,Credit Card,Pune,Maharashtra,411001,80.00,50.00,WEB,1222.32,62368.47,INR,2026-09-30 01:00:00
ORD0399,CUST011,2026-04-25,PROCESSING,REFUNDED,Cash on Delivery,Chennai,Tamil Nadu,600001,0.00,50.00,MOBILE_APP,494.78,25183.62,INR,2026-04-25 10:00:00
ORD0400,CUST019,2026-05-20,SHIPPED,PENDING,UPI,Kochi,Kerala,682001,100.00,0.00,MARKETPLACE,514.11,26319.73,INR,2026-05-21 03:00:00
ORD0401,CUST036,2026-08-16,SHIPPED,PENDING,Net Banking,Mumbai,Maharashtra,400001,40.00,100.00,MOBILE_APP,815.79,41545.29,INR,2026-08-17 23:00:00
ORD0402,CUST016,2026-04-24,CANCELLED,REFUNDED,Cash on Delivery,Pune,Maharashtra,411001,100.00,100.00,MOBILE_APP,881.16,44938.97,INR,2026-04-24 14:00:00
ORD0403,CUST026,2026-09-18,CANCELLED,PENDING,Credit Card,Jaipur,Rajasthan,302001,80.00,0.00,WEB,722.38,36921.31,INR,2026-09-18 16:00:00
ORD0404,CUST014,2026-02-21,CANCELLED,PAID,Debit Card,Pune,Maharashtra,411001,0.00,0.00,WEB,458.29,23372.79,INR,2026-02-22 00:00:00
ORD0405,CUST017,2026-07-12,PROCESSING,PAID,Net Banking,Pune,Maharashtra,411001,40.00,100.00,MOBILE_APP,638.15,32485.81,INR,2026-07-12 17:00:00
ORD0406,CUST026,2026-05-17,PROCESSING,REFUNDED,Cash on Delivery,Jaipur,Rajasthan,302001,0.00,50.00,MARKETPLACE,731.90,37277.15,INR,2026-05-18 10:00:00
ORD0407,CUST010,2026-02-18,DELIVERED,PAID,UPI,Mumbai,Maharashtra,400001,40.00,100.00,MARKETPLACE,1694.25,86346.96,INR,2026-02-19 15:00:00
ORD0408,CUST030,2026-10-16,PROCESSING,REFUNDED,Cash on Delivery,Jaipur,Rajasthan,302001,80.00,100.00,WEB,1186.77,60505.21,INR,2026-10-17 22:00:00
ORD0409,CUST007,2026-12-09,PROCESSING,PAID,Net Banking,Jaipur,Rajasthan,302001,60.00,0.00,MARKETPLACE,430.44,22012.46,INR,2026-12-09 13:00:00
ORD0410,CUST005,2026-10-29,DELIVERED,PAID,Credit Card,Chennai,Tamil Nadu,600001,100.00,100.00,MARKETPLACE,1555.92,79351.78,INR,2026-10-30 12:00:00
ORD0411,CUST023,2026-11-30,CANCELLED,PAID,Net Banking,Delhi,Delhi,110001,100.00,50.00,MOBILE_APP,626.87,32020.50,INR,2026-11-30 20:00:00
ORD0412,CUST033,2026-06-15,PROCESSING,REFUNDED,UPI,Bengaluru,Karnataka,560001,40.00,100.00,MOBILE_APP,673.94,34310.90,INR,2026-06-15 15:00:00
ORD0413,CUST016,2026-04-29,PROCESSING,PENDING,Net Banking,Pune,Maharashtra,411001,100.00,0.00,WEB,741.62,37922.68,INR,2026-04-29 22:00:00
ORD0414,CUST036,2026-09-23,SHIPPED,REFUNDED,UPI,Pune,Maharashtra,411001,100.00,100.00,WEB,749.88,38244.10,INR,2026-09-23 15:00:00
ORD0415,CUST030,2026-03-02,DELIVERED,PAID,Credit Card,Kochi,Kerala,682001,100.00,100.00,WEB,573.59,29252.94,INR,2026-03-03 01:00:00
ORD0416,CUST002,2026-04-08,CANCELLED,PENDING,Cash on Delivery,Pune,Maharashtra,411001,60.00,50.00,WEB,486.42,24817.51,INR,2026-04-09 17:00:00
ORD0417,CUST037,2026-07-24,CANCELLED,PENDING,Cash on Delivery,Jaipur,Rajasthan,302001,80.00,0.00,WEB,246.64,12658.53,INR,2026-07-24 20:00:00
ORD0418,CUST029,2026-02-11,DELIVERED,REFUNDED,Net Banking,Hyderabad,Telangana,500001,40.00,100.00,WEB,785.26,39988.04,INR,2026-02-11 16:00:00
ORD0419,CUST014,2026-10-02,CANCELLED,PAID,Net Banking,Kochi,Kerala,682001,80.00,100.00,MOBILE_APP,401.41,20451.95,INR,2026-10-02 18:00:00
ORD0420,CUST002,2026-03-16,SHIPPED,PENDING,Cash on Delivery,Jaipur,Rajasthan,302001,40.00,0.00,MARKETPLACE,602.19,30751.82,INR,2026-03-17 20:00:00
ORD0421,CUST024,2026-08-08,SHIPPED,REFUNDED,Credit Card,Delhi,Delhi,110001,60.00,0.00,MOBILE_APP,809.61,41349.97,INR,2026-08-08 17:00:00
ORD0422,CUST004,2026-04-22,SHIPPED,PENDING,UPI,Jaipur,Rajasthan,302001,80.00,0.00,MOBILE_APP,736.17,37624.65,INR,2026-04-22 03:00:00
ORD0423,CUST036,2026-05-06,DELIVERED,PENDING,Cash on Delivery,Chennai,Tamil Nadu,600001,60.00,100.00,MARKETPLACE,1041.86,53094.89,INR,2026-05-07 01:00:00
ORD0424,CUST002,2026-10-04,CANCELLED,PAID,Debit Card,Kochi,Kerala,682001,80.00,100.00,MOBILE_APP,639.87,32613.40,INR,2026-10-05 15:00:00
ORD0425,CUST025,2026-05-08,CANCELLED,PAID,Net Banking,Chennai,Tamil Nadu,600001,0.00,0.00,WEB,548.03,27949.43,INR,2026-05-09 21:00:00
ORD0426,CUST027,2026-09-03,CANCELLED,PENDING,UPI,Pune,Maharashtra,411001,0.00,50.00,MARKETPLACE,713.30,36328.07,INR,2026-09-03 08:00:00
ORD0427,CUST038,2026-08-14,SHIPPED,REFUNDED,Debit Card,Kochi,Kerala,682001,60.00,100.00,MOBILE_APP,863.77,44012.45,INR,2026-08-15 20:00:00
ORD0428,CUST027,2026-04-12,CANCELLED,PAID,Net Banking,Bengaluru,Karnataka,560001,80.00,0.00,MOBILE_APP,1106.91,56532.18,INR,2026-04-13 10:00:00
ORD0429,CUST039,2026-05-27,DELIVERED,PENDING,Cash on Delivery,Pune,Maharashtra,411001,80.00,50.00,MARKETPLACE,487.59,24897.13,INR,2026-05-27 11:00:00
ORD0430,CUST034,2026-07-01,CANCELLED,REFUNDED,Cash on Delivery,Chennai,Tamil Nadu,600001,100.00,50.00,MARKETPLACE,368.17,18826.62,INR,2026-07-01 18:00:00
ORD0431,CUST040,2026-07-04,PROCESSING,PAID,UPI,Delhi,Delhi,110001,100.00,100.00,MOBILE_APP,1068.86,54511.98,INR,2026-07-05 00:00:00
ORD0432,CUST026,2026-04-08,DELIVERED,PENDING,Credit Card,Mumbai,Maharashtra,400001,0.00,100.00,MOBILE_APP,388.19,19697.47,INR,2026-04-09 20:00:00
ORD0433,CUST025,2026-07-22,PROCESSING,PAID,Debit Card,Hyderabad,Telangana,500001,100.00,0.00,MOBILE_APP,330.93,16977.50,INR,2026-07-23 00:00:00
ORD0434,CUST015,2026-03-24,DELIVERED,REFUNDED,UPI,Hyderabad,Telangana,500001,100.00,0.00,WEB,1063.99,54363.48,INR,2026-03-24 16:00:00
ORD0435,CUST007,2026-07-25,SHIPPED,PENDING,Credit Card,Hyderabad,Telangana,500001,100.00,100.00,MOBILE_APP,1011.58,51590.81,INR,2026-07-25 02:00:00
ORD0436,CUST007,2026-04-14,PROCESSING,REFUNDED,UPI,Jaipur,Rajasthan,302001,40.00,100.00,MARKETPLACE,696.27,35449.64,INR,2026-04-14 14:00:00
ORD0437,CUST005,2026-10-26,PROCESSING,PAID,Credit Card,Hyderabad,Telangana,500001,40.00,0.00,MARKETPLACE,1148.14,58595.03,INR,2026-10-27 22:00:00
ORD0438,CUST030,2026-04-09,CANCELLED,PENDING,Net Banking,Pune,Maharashtra,411001,60.00,50.00,MARKETPLACE,803.93,41010.33,INR,2026-04-10 22:00:00
ORD0439,CUST020,2026-02-12,CANCELLED,PAID,Net Banking,Delhi,Delhi,110001,100.00,0.00,MARKETPLACE,621.48,31795.63,INR,2026-02-12 11:00:00
ORD0440,CUST008,2026-04-23,PROCESSING,PAID,Net Banking,Bengaluru,Karnataka,560001,40.00,0.00,WEB,334.22,17085.35,INR,2026-04-24 21:00:00
ORD0441,CUST026,2026-04-27,CANCELLED,REFUNDED,Net Banking,Pune,Maharashtra,411001,80.00,100.00,WEB,601.95,30679.69,INR,2026-04-28 06:00:00
ORD0442,CUST017,2026-08-30,DELIVERED,PAID,Debit Card,Kochi,Kerala,682001,40.00,0.00,WEB,660.02,33701.16,INR,2026-08-30 04:00:00
ORD0443,CUST029,2026-07-16,DELIVERED,PAID,Cash on Delivery,Pune,Maharashtra,411001,80.00,50.00,MOBILE_APP,1005.78,51324.78,INR,2026-07-18 00:00:00
ORD0444,CUST035,2026-07-19,CANCELLED,PENDING,Net Banking,Hyderabad,Telangana,500001,80.00,0.00,WEB,776.56,39684.42,INR,2026-07-19 09:00:00
ORD0445,CUST020,2026-08-28,PROCESSING,REFUNDED,Net Banking,Pune,Maharashtra,411001,100.00,50.00,WEB,609.34,31126.19,INR,2026-08-28 18:00:00
ORD0446,CUST024,2026-04-21,SHIPPED,REFUNDED,Debit Card,Bengaluru,Karnataka,560001,0.00,50.00,WEB,778.72,39664.73,INR,2026-04-22 09:00:00
ORD0447,CUST023,2026-11-11,DELIVERED,PAID,Net Banking,Hyderabad,Telangana,500001,40.00,100.00,MARKETPLACE,586.68,29860.55,INR,2026-11-12 19:00:00
ORD0448,CUST034,2026-03-30,PROCESSING,PENDING,Cash on Delivery,Pune,Maharashtra,411001,40.00,0.00,WEB,467.49,23881.82,INR,2026-03-31 03:00:00
ORD0449,CUST012,2026-05-30,CANCELLED,PAID,Debit Card,Jaipur,Rajasthan,302001,40.00,50.00,MOBILE_APP,696.40,35506.62,INR,2026-05-31 09:00:00
ORD0450,CUST029,2026-12-01,PROCESSING,REFUNDED,Credit Card,Chennai,Tamil Nadu,600001,40.00,0.00,MARKETPLACE,578.84,29560.69,INR,2026-12-02 07:00:00
ORD2_BAD001,CUST040,2026-09-17,CANCELLED,PENDING,Net Banking,Hyderabad,Telangana,500001,-20.00,50.00,WEB,1327.54,67654.78,INR,2026-09-19 14:00:00
ORD2_BAD002,CUST029,2025-12-01,DELIVERED,REFUNDED,Net Banking,Mumbai,Maharashtra,400001,0.00,-10.00,MOBILE_APP,1493.58,76172.41,INR,2025-12-01 09:00:00
ORD2_BAD003,CUST021,2024-09-09,DELIVERED,PAID,Debit Card,Pune,Maharashtra,411001,60.00,100.00,MOBILE_APP,1341.67,-50.00,INR,2024-09-10 13:00:00
ORD2_BAD004,CUST017,2025-01-11,PROCESSING,PAID,Debit Card,Bengaluru,Karnataka,560001,80.00,100.00,MOBILE_APP,-1.00,32777.50,INR,2025-01-13 03:00:00
ORD2_BAD005,CUST003,2025-10-08,SHIPPED,,Credit Card,Kochi,Kerala,682001,0.00,0.00,MARKETPLACE,510.99,26060.69,INR,2025-10-09 12:00:00
ORD2_BAD006,CUST025,2026-02-21,PROCESSING,PAID,Debit Card,Kochi,Kerala,682001,0.00,-15.00,MOBILE_APP,421.00,21470.84,INR,2020-01-01 00:00:00
ORD2_BAD007,CUST024,2026-11-19,CANCELLED,REFUNDED,Cash on Delivery,Hyderabad,Telangana,,0.00,0.00,WEB,458.41,23378.73,INR,2026-11-21 02:00:00
ORD0336,CUST021,2025-05-24,DELIVERED,PENDING,Cash on Delivery,Delhi,Delhi,110001,60.00,0.00,MOBILE_APP,1123.06,57336.03,INR,2025-05-24 09:00:00
ORD0356,CUST012,2026-09-20,DELIVERED,REFUNDED,Debit Card,Mumbai,Maharashtra,400001,80.00,50.00,MOBILE_APP,1063.42,54264.61,INR,2026-09-22 15:00:00
ORD0376,CUST023,2026-10-29,DELIVERED,PAID,UPI,Chennai,Tamil Nadu,600001,80.00,100.00,MOBILE_APP,487.69,24852.12,INR,2026-10-30 09:00:00
ORD0396,CUST003,2025-01-11,PROCESSING,REFUNDED,UPI,Jaipur,Rajasthan,302001,80.00,0.00,MOBILE_APP,198.27,10191.72,INR,2025-01-13 03:00:00
*
Ÿ˜õŸ 6a63717fcececd64f5c2b7d81a0d7ade
∞
#Datasets/BATCH_002/products_002.csv‹PRODUCT_ID,PRODUCT_NAME,BRAND,CATEGORY,SUB_CATEGORY,COST_PRICE,SELLING_PRICE,LAUNCH_DATE,WARRANTY_MONTHS,LAST_UPDATED_AT
PROD040,Sports Product 040,AeroPeak,Sports,Outdoor,6851.18,712.57,2022-01-01,0,2022-01-16 00:00:00
PROD041,Books Product 041,CoreFit,Books,Education,4172.2,8458.34,2022-03-30,12,2022-04-14 00:00:00
PROD042,Home & Kitchen Product 042,NovaTech,Home & Kitchen,Appliances,3543.76,940.89,2022-01-01,12,2022-01-16 00:00:00
PROD043,Fashion Product 043,UrbanNest,Fashion,Footwear,1385.67,7435.83,2022-01-01,24,2022-01-16 00:00:00
PROD044,Home & Kitchen Product 044,UrbanNest,Home & Kitchen,Appliances,3964.21,918.73,2025-07-09,12,2025-07-24 00:00:00
PROD045,Electronics Product 045,NovaTech,Electronics,Mobile Accessories,2012.49,1477.31,2025-09-07,6,2025-09-22 00:00:00
PROD046,Electronics Product 046,UrbanNest,Electronics,Audio,6653.43,8925.99,2025-05-10,6,2025-05-25 00:00:00
PROD047,Electronics Product 047,NovaTech,Electronics,Mobile Accessories,5858.75,7060.03,2025-06-06,0,2025-06-21 00:00:00
PROD048,Fashion Product 048,PageTurner,Fashion,Clothing,6484.26,9894.85,2025-02-18,0,2025-03-05 00:00:00
PROD049,Beauty Product 049,CoreFit,Beauty,Skincare,5774.31,1235.22,2024-11-23,0,2024-12-08 00:00:00
PROD050,Beauty Product 050,UrbanNest,Beauty,Makeup,1227.01,965.43,2024-12-25,0,2025-01-09 00:00:00
PROD051,Home & Kitchen Product 051,CoreFit,Home & Kitchen,Storage,5451.66,175.05,2024-12-04,24,2024-12-19 00:00:00
PROD052,Home & Kitchen Product 052,UrbanNest,Home & Kitchen,Appliances,1124.7,3946.98,2025-05-07,0,2025-05-22 00:00:00
PROD053,Books Product 053,UrbanNest,Books,Fiction,6076.79,5913.54,2025-08-05,24,2025-08-20 00:00:00
PROD054,Sports Product 054,CoreFit,Sports,Outdoor,6512.7,5828.47,2025-09-17,0,2025-10-02 00:00:00
PROD055,Sports Product 055,CoreFit,Sports,Fitness,2496.15,3569.11,2025-04-05,24,2025-04-20 00:00:00
PROD_BAD003,Bad Zero Price,NovaTech,Electronics,Audio,100.0,0.0,2025-01-01,12,2025-01-10 10:00:00
PROD_BAD004,Missing Category,UrbanNest,,Decor,100.0,200.0,2025-02-01,12,2025-02-10 10:00:00
PROD055,Sports Product 055,CoreFit,Sports,Fitness,2496.15,3569.11,2025-04-05,24,2025-04-20 00:00:00
*
Ÿ˜õŸ 57979cf9ae22b10898db451a493ab17d
ı
/Datasets/DOCUMENTATION/final_silver_targets.csvïENTITY,BATCH_001_ORIGIN,BATCH_002_ORIGIN,FINAL_DISTINCT_SILVER_TARGET,NOTES
CUSTOMERS,28,12,40,BATCH_002 includes 4 updates to existing customer IDs; 12 new IDs
PRODUCTS,39,16,55,BATCH_002 adds PROD040-PROD055
ORDERS,315,135,450,BATCH_001 includes 5 pending customer-reference orders recovered in BATCH_002
ORDER_ITEMS,945,405,1350,BATCH_001 includes 27 pending-reference item rows recovered in BATCH_002
*
Ÿ˜õŸ 8a501bff3aa73ef223b4bf8bdfb90239
âÍ
<Datasets/DOCUMENTATION/financial_reconciliation_expected.csvõÈORDER_ID,ITEM_LINE_COUNT,ITEMS_TOTAL,SHIPPING_FEE,ORDER_DISCOUNT,ORDER_TAX,EXPECTED_ORDER_TOTAL,SOURCE_TOTAL,DIFFERENCE,RECONCILIATION_STATUS
ORD0001,3,30504.73,60.00,0.00,727.99,31292.72,31292.72,0.00,PASS
ORD0002,3,64025.14,60.00,100.00,1128.71,65113.85,65113.85,0.00,PASS
ORD0003,3,31299.46,100.00,50.00,794.73,32144.19,32144.19,0.00,PASS
ORD0004,3,80043.27,0.00,0.00,1238.88,81282.15,81282.15,0.00,PASS
ORD0005,3,35872.83,60.00,0.00,923.23,36856.06,36856.06,0.00,PASS
ORD0006,3,46195.69,0.00,50.00,641.61,46787.30,46787.30,0.00,PASS
ORD0007,3,19465.96,100.00,50.00,718.58,20234.54,20234.54,0.00,PASS
ORD0008,3,50144.79,0.00,0.00,902.50,51047.29,51047.29,0.00,PASS
ORD0009,3,11784.80,0.00,0.00,411.57,12196.37,12196.37,0.00,PASS
ORD0010,3,55230.63,100.00,0.00,809.37,56140.00,56140.00,0.00,PASS
ORD0011,3,49436.49,60.00,50.00,1126.14,50572.63,50572.63,0.00,PASS
ORD0012,3,18596.42,100.00,50.00,268.64,18915.06,18915.06,0.00,PASS
ORD0013,3,25472.63,60.00,100.00,509.45,25942.08,25942.08,0.00,PASS
ORD0014,3,18795.03,100.00,100.00,375.90,19170.93,19170.93,0.00,PASS
ORD0015,3,49898.42,0.00,0.00,997.97,50896.39,50896.39,0.00,PASS
ORD0016,3,38238.90,100.00,0.00,764.78,39103.68,39103.68,0.00,PASS
ORD0017,3,52939.51,60.00,100.00,1058.79,53958.30,53958.30,0.00,PASS
ORD0018,3,51608.62,0.00,50.00,1032.17,52590.79,52590.79,0.00,PASS
ORD0019,3,27308.23,60.00,100.00,546.16,27814.39,27814.39,0.00,PASS
ORD0020,3,11803.48,80.00,100.00,236.07,12019.55,12019.55,0.00,PASS
ORD0021,3,31630.98,0.00,0.00,632.62,32263.60,32263.60,0.00,PASS
ORD0022,3,37011.79,0.00,0.00,740.24,37752.03,37752.03,0.00,PASS
ORD0023,3,41719.85,100.00,50.00,834.40,42604.25,42604.25,0.00,PASS
ORD0024,3,45783.14,40.00,0.00,915.66,46738.80,46738.80,0.00,PASS
ORD0025,3,26870.31,40.00,100.00,537.41,27347.72,27347.72,0.00,PASS
ORD0026,3,41658.38,0.00,0.00,833.17,42491.55,42491.55,0.00,PASS
ORD0027,3,50263.42,60.00,50.00,1005.27,51278.69,51278.69,0.00,PASS
ORD0028,3,19218.67,60.00,0.00,384.37,19663.04,19663.04,0.00,PASS
ORD0029,3,11705.82,0.00,50.00,234.12,11889.94,11889.94,0.00,PASS
ORD0030,3,28000.55,40.00,100.00,560.01,28500.56,28500.56,0.00,PASS
ORD0031,3,28153.15,100.00,0.00,563.06,28816.21,28816.21,0.00,PASS
ORD0032,3,69336.36,60.00,0.00,1386.73,70783.09,70783.09,0.00,PASS
ORD0033,3,25025.02,0.00,0.00,500.50,25525.52,25525.52,0.00,PASS
ORD0034,3,49889.29,100.00,100.00,997.79,50887.08,50887.08,0.00,PASS
ORD0035,3,41948.63,0.00,100.00,838.97,42687.60,42687.60,0.00,PASS
ORD0036,3,30860.97,80.00,100.00,617.22,31458.19,31458.19,0.00,PASS
ORD0037,3,36548.68,100.00,0.00,730.97,37379.65,37379.65,0.00,PASS
ORD0038,3,40456.39,40.00,0.00,809.13,41305.52,41305.52,0.00,PASS
ORD0039,3,34113.87,0.00,100.00,682.28,34696.15,34696.15,0.00,PASS
ORD0040,3,68393.44,60.00,50.00,1367.87,69771.31,69771.31,0.00,PASS
ORD0041,3,37032.58,0.00,50.00,740.65,37723.23,37723.23,0.00,PASS
ORD0042,3,70860.58,100.00,0.00,1417.21,72377.79,72377.79,0.00,PASS
ORD0043,3,27610.02,40.00,50.00,552.20,28152.22,28152.22,0.00,PASS
ORD0044,3,45720.50,80.00,50.00,914.41,46664.91,46664.91,0.00,PASS
ORD0045,3,49025.01,0.00,100.00,980.50,49905.51,49905.51,0.00,PASS
ORD0046,3,17773.29,100.00,0.00,355.47,18228.76,18228.76,0.00,PASS
ORD0047,3,29110.33,40.00,100.00,582.21,29632.54,29632.54,0.00,PASS
ORD0048,3,26061.82,100.00,100.00,521.24,26583.06,26583.06,0.00,PASS
ORD0049,3,16010.87,40.00,0.00,320.22,16371.09,16371.09,0.00,PASS
ORD0050,3,35483.12,60.00,0.00,709.66,36252.78,36252.78,0.00,PASS
ORD0051,3,48622.45,0.00,0.00,972.45,49594.90,49594.90,0.00,PASS
ORD0052,3,44299.88,40.00,50.00,886.00,45175.88,45175.88,0.00,PASS
ORD0053,3,54249.53,80.00,100.00,1084.99,55314.52,55314.52,0.00,PASS
ORD0054,3,46741.29,60.00,100.00,934.83,47636.12,47636.12,0.00,PASS
ORD0055,3,50049.50,100.00,50.00,1000.99,51100.49,51100.49,0.00,PASS
ORD0056,3,29206.30,60.00,100.00,584.13,29750.43,29750.43,0.00,PASS
ORD0057,3,30712.51,100.00,50.00,614.25,31376.76,31376.76,0.00,PASS
ORD0058,3,68598.90,60.00,0.00,1371.98,70030.88,70030.88,0.00,PASS
ORD0059,3,31771.41,80.00,0.00,635.43,32486.84,32486.84,0.00,PASS
ORD0060,3,14356.64,0.00,100.00,287.13,14543.77,14543.77,0.00,PASS
ORD0061,3,64856.46,100.00,50.00,1297.13,66203.59,66203.59,0.00,PASS
ORD0062,3,37010.63,100.00,50.00,740.21,37800.84,37800.84,0.00,PASS
ORD0063,3,41771.46,60.00,100.00,835.43,42566.89,42566.89,0.00,PASS
ORD0064,3,16581.96,40.00,50.00,331.64,16903.60,16903.60,0.00,PASS
ORD0065,3,40451.73,0.00,0.00,809.03,41260.76,41260.76,0.00,PASS
ORD0066,3,27326.61,0.00,0.00,546.53,27873.14,27873.14,0.00,PASS
ORD0067,3,60073.70,100.00,0.00,1201.47,61375.17,61375.17,0.00,PASS
ORD0068,3,38846.00,0.00,50.00,776.92,39572.92,39572.92,0.00,PASS
ORD0069,3,61123.95,0.00,50.00,1222.48,62296.43,62296.43,0.00,PASS
ORD0070,3,31596.28,0.00,100.00,631.93,32128.21,32128.21,0.00,PASS
ORD0071,3,28950.75,40.00,0.00,579.01,29569.76,29569.76,0.00,PASS
ORD0072,3,53834.03,100.00,100.00,1076.68,54910.71,54910.71,0.00,PASS
ORD0073,3,30387.92,100.00,100.00,607.76,30995.68,30995.68,0.00,PASS
ORD0074,3,39934.43,80.00,50.00,798.69,40763.12,40763.12,0.00,PASS
ORD0075,3,76551.25,80.00,0.00,1531.03,78162.28,78162.28,0.00,PASS
ORD0076,3,17061.44,60.00,0.00,341.23,17462.67,17462.67,0.00,PASS
ORD0077,3,60430.49,40.00,100.00,1208.61,61579.10,61579.10,0.00,PASS
ORD0078,3,40587.67,80.00,0.00,811.75,41479.42,41479.42,0.00,PASS
ORD0079,3,40675.82,0.00,0.00,813.52,41489.34,41489.34,0.00,PASS
ORD0080,3,24802.58,100.00,0.00,496.05,25398.63,25398.63,0.00,PASS
ORD0081,3,23510.29,60.00,50.00,470.21,23990.50,23990.50,0.00,PASS
ORD0082,3,47153.30,0.00,100.00,943.07,47996.37,47996.37,0.00,PASS
ORD0083,3,42179.80,40.00,0.00,843.60,43063.40,43063.40,0.00,PASS
ORD0084,3,20564.61,40.00,0.00,411.29,21015.90,21015.90,0.00,PASS
ORD0085,3,63839.28,40.00,0.00,1276.79,65156.07,65156.07,0.00,PASS
ORD0086,3,42209.36,80.00,0.00,844.19,43133.55,43133.55,0.00,PASS
ORD0087,3,38558.36,60.00,0.00,771.17,39389.53,39389.53,0.00,PASS
ORD0088,3,44619.45,0.00,100.00,892.39,45411.84,45411.84,0.00,PASS
ORD0089,3,61450.86,40.00,0.00,1229.02,62719.88,62719.88,0.00,PASS
ORD0090,3,23977.58,60.00,100.00,479.55,24417.13,24417.13,0.00,PASS
ORD0091,3,27670.87,0.00,0.00,553.42,28224.29,28224.29,0.00,PASS
ORD0092,3,21825.42,100.00,50.00,436.51,22311.93,22311.93,0.00,PASS
ORD0093,3,61980.45,40.00,100.00,1239.61,63160.06,63160.06,0.00,PASS
ORD0094,3,25650.12,60.00,0.00,513.00,26223.12,26223.12,0.00,PASS
ORD0095,3,27598.92,40.00,0.00,551.98,28190.90,28190.90,0.00,PASS
ORD0096,3,44512.40,80.00,0.00,890.25,45482.65,45482.65,0.00,PASS
ORD0097,3,33886.62,40.00,100.00,677.73,34504.35,34504.35,0.00,PASS
ORD0098,3,24300.62,100.00,50.00,486.01,24836.63,24836.63,0.00,PASS
ORD0099,3,14766.29,80.00,100.00,295.33,15041.62,15041.62,0.00,PASS
ORD0100,3,41894.86,0.00,0.00,837.90,42732.76,42732.76,0.00,PASS
ORD0101,3,20215.15,40.00,50.00,404.30,20609.45,20609.45,0.00,PASS
ORD0102,3,35654.56,0.00,0.00,713.09,36367.65,36367.65,0.00,PASS
ORD0103,3,44736.43,40.00,100.00,894.73,45571.16,45571.16,0.00,PASS
ORD0104,3,27543.94,40.00,50.00,550.88,28084.82,28084.82,0.00,PASS
ORD0105,3,39947.05,40.00,0.00,798.94,40785.99,40785.99,0.00,PASS
ORD0106,3,52950.31,60.00,50.00,1059.01,54019.32,54019.32,0.00,PASS
ORD0107,3,43366.55,100.00,0.00,867.33,44333.88,44333.88,0.00,PASS
ORD0108,3,11801.70,40.00,0.00,236.03,12077.73,12077.73,0.00,PASS
ORD0109,3,53194.79,100.00,0.00,1063.90,54358.69,54358.69,0.00,PASS
ORD0110,3,15998.07,100.00,0.00,319.96,16418.03,16418.03,0.00,PASS
ORD0111,3,79777.62,60.00,0.00,1595.55,81433.17,81433.17,0.00,PASS
ORD0112,3,53948.68,80.00,50.00,1078.97,55057.65,55057.65,0.00,PASS
ORD0113,3,51523.50,100.00,0.00,1030.47,52653.97,52653.97,0.00,PASS
ORD0114,3,24300.82,0.00,50.00,486.02,24736.84,24736.84,0.00,PASS
ORD0115,3,34085.09,40.00,0.00,681.70,34806.79,34806.79,0.00,PASS
ORD0116,3,63833.25,40.00,50.00,1276.67,65099.92,65099.92,0.00,PASS
ORD0117,3,47492.69,100.00,0.00,949.85,48542.54,48542.54,0.00,PASS
ORD0118,3,14758.54,0.00,0.00,295.17,15053.71,15053.71,0.00,PASS
ORD0119,3,43371.84,80.00,0.00,867.44,44319.28,44319.28,0.00,PASS
ORD0120,3,57079.51,40.00,100.00,1141.59,58161.10,58161.10,0.00,PASS
ORD0121,3,19406.90,60.00,100.00,388.14,19755.04,19755.04,0.00,PASS
ORD0122,3,68780.87,40.00,50.00,1375.62,70146.49,70146.49,0.00,PASS
ORD0123,3,29316.87,80.00,50.00,586.34,29933.21,29933.21,0.00,PASS
ORD0124,3,27959.05,60.00,0.00,559.18,28578.23,28578.23,0.00,PASS
ORD0125,3,32530.10,100.00,0.00,650.60,33280.70,33280.70,0.00,PASS
ORD0126,3,12748.67,100.00,100.00,254.97,13003.64,13003.64,0.00,PASS
ORD0127,3,27462.65,80.00,100.00,549.25,27991.90,27991.90,0.00,PASS
ORD0128,3,13159.66,100.00,50.00,263.19,13472.85,13472.85,0.00,PASS
ORD0129,3,33508.65,80.00,50.00,670.17,34208.82,34208.82,0.00,PASS
ORD0130,3,43664.42,0.00,0.00,873.29,44537.71,44537.71,0.00,PASS
ORD0131,3,29933.61,0.00,0.00,598.67,30532.28,30532.28,0.00,PASS
ORD0132,3,27182.29,40.00,0.00,543.65,27765.94,27765.94,0.00,PASS
ORD0133,3,33523.08,0.00,50.00,670.46,34143.54,34143.54,0.00,PASS
ORD0134,3,45229.02,40.00,100.00,904.58,46073.60,46073.60,0.00,PASS
ORD0135,3,29698.46,100.00,50.00,593.97,30342.43,30342.43,0.00,PASS
ORD0136,3,47070.00,0.00,0.00,941.40,48011.40,48011.40,0.00,PASS
ORD0137,3,30989.51,100.00,0.00,619.79,31709.30,31709.30,0.00,PASS
ORD0138,3,18414.50,100.00,0.00,368.29,18882.79,18882.79,0.00,PASS
ORD0139,3,80273.17,80.00,50.00,1605.46,81908.63,81908.63,0.00,PASS
ORD0140,3,22334.84,60.00,0.00,446.70,22841.54,22841.54,0.00,PASS
ORD0141,3,32220.36,40.00,100.00,644.41,32804.77,32804.77,0.00,PASS
ORD0142,3,25162.45,80.00,0.00,503.25,25745.70,25745.70,0.00,PASS
ORD0143,3,20301.88,80.00,0.00,406.04,20787.92,20787.92,0.00,PASS
ORD0144,3,65022.64,0.00,0.00,1300.45,66323.09,66323.09,0.00,PASS
ORD0145,3,32123.78,0.00,0.00,642.48,32766.26,32766.26,0.00,PASS
ORD0146,3,30587.90,100.00,0.00,611.76,31299.66,31299.66,0.00,PASS
ORD0147,3,18290.23,40.00,100.00,365.80,18596.03,18596.03,0.00,PASS
ORD0148,3,16078.76,100.00,50.00,321.58,16450.34,16450.34,0.00,PASS
ORD0149,3,55327.71,40.00,0.00,1106.55,56474.26,56474.26,0.00,PASS
ORD0150,3,20146.40,0.00,50.00,402.93,20499.33,20499.33,0.00,PASS
ORD0151,3,59009.35,80.00,0.00,1180.19,60269.54,60269.54,0.00,PASS
ORD0152,3,62267.69,80.00,100.00,1245.35,63493.04,63493.04,0.00,PASS
ORD0153,3,26758.67,60.00,50.00,535.17,27303.84,27303.84,0.00,PASS
ORD0154,3,48624.10,100.00,50.00,972.48,49646.58,49646.58,0.00,PASS
ORD0155,3,54598.79,80.00,0.00,1091.98,55770.77,55770.77,0.00,PASS
ORD0156,3,22116.87,0.00,0.00,442.34,22559.21,22559.21,0.00,PASS
ORD0157,3,69738.75,80.00,0.00,1394.78,71213.53,71213.53,0.00,PASS
ORD0158,3,43539.12,80.00,0.00,870.78,44489.90,44489.90,0.00,PASS
ORD0159,3,23518.00,80.00,100.00,470.36,23968.36,23968.36,0.00,PASS
ORD0160,3,54041.18,40.00,100.00,1080.82,55062.00,55062.00,0.00,PASS
ORD0161,3,51643.31,0.00,0.00,1032.87,52676.18,52676.18,0.00,PASS
ORD0162,3,27300.65,80.00,0.00,546.01,27926.66,27926.66,0.00,PASS
ORD0163,3,28220.73,100.00,0.00,564.41,28885.14,28885.14,0.00,PASS
ORD0164,3,10884.09,40.00,100.00,217.68,11041.77,11041.77,0.00,PASS
ORD0165,3,44516.42,60.00,100.00,890.33,45366.75,45366.75,0.00,PASS
ORD0166,3,15670.09,100.00,50.00,313.40,16033.49,16033.49,0.00,PASS
ORD0167,3,47673.64,80.00,100.00,953.47,48607.11,48607.11,0.00,PASS
ORD0168,3,52329.88,40.00,100.00,1046.60,53316.48,53316.48,0.00,PASS
ORD0169,3,22702.45,40.00,50.00,454.05,23146.50,23146.50,0.00,PASS
ORD0170,3,37366.59,80.00,0.00,747.33,38193.92,38193.92,0.00,PASS
ORD0171,3,41704.94,60.00,0.00,834.10,42599.04,42599.04,0.00,PASS
ORD0172,3,26701.22,80.00,100.00,534.02,27215.24,27215.24,0.00,PASS
ORD0173,3,70551.45,0.00,100.00,1411.03,71862.48,71862.48,0.00,PASS
ORD0174,3,14858.29,60.00,0.00,297.17,15215.46,15215.46,0.00,PASS
ORD0175,3,16021.94,60.00,0.00,320.44,16402.38,16402.38,0.00,PASS
ORD0176,3,25165.72,60.00,0.00,503.31,25729.03,25729.03,0.00,PASS
ORD0177,3,58280.81,80.00,100.00,1165.62,59426.43,59426.43,0.00,PASS
ORD0178,3,55432.17,40.00,50.00,1108.64,56530.81,56530.81,0.00,PASS
ORD0179,3,33852.42,80.00,50.00,677.05,34559.47,34559.47,0.00,PASS
ORD0180,3,44723.48,100.00,100.00,894.47,45617.95,45617.95,0.00,PASS
ORD0181,3,36508.40,100.00,0.00,730.17,37338.57,37338.57,0.00,PASS
ORD0182,3,52842.57,0.00,0.00,1056.85,53899.42,53899.42,0.00,PASS
ORD0183,3,42048.65,100.00,0.00,840.97,42989.62,42989.62,0.00,PASS
ORD0184,3,38076.29,80.00,0.00,761.53,38917.82,38917.82,0.00,PASS
ORD0185,3,21551.13,80.00,0.00,431.02,22062.15,22062.15,0.00,PASS
ORD0186,3,78100.86,60.00,0.00,1562.02,79722.88,79722.88,0.00,PASS
ORD0187,3,26457.63,60.00,100.00,529.15,26946.78,26946.78,0.00,PASS
ORD0188,3,27432.27,80.00,0.00,548.65,28060.92,28060.92,0.00,PASS
ORD0189,3,70014.62,40.00,50.00,1400.29,71404.91,71404.91,0.00,PASS
ORD0190,3,67773.25,60.00,50.00,1355.46,69138.71,69138.71,0.00,PASS
ORD0191,3,54267.69,100.00,0.00,1085.35,55453.04,55453.04,0.00,PASS
ORD0192,3,22516.48,40.00,100.00,450.33,22906.81,22906.81,0.00,PASS
ORD0193,3,46299.02,40.00,50.00,925.98,47215.00,47215.00,0.00,PASS
ORD0194,3,44299.85,100.00,100.00,886.00,45185.85,45185.85,0.00,PASS
ORD0195,3,57160.16,100.00,0.00,1143.20,58403.36,58403.36,0.00,PASS
ORD0196,3,38714.18,60.00,0.00,774.28,39548.46,39548.46,0.00,PASS
ORD0197,3,57575.25,40.00,100.00,1151.51,58666.76,58666.76,0.00,PASS
ORD0198,3,28748.44,60.00,100.00,574.97,29283.41,29283.41,0.00,PASS
ORD0199,3,41102.03,100.00,50.00,822.04,41974.07,41974.07,0.00,PASS
ORD0200,3,23706.54,0.00,0.00,474.13,24180.67,24180.67,0.00,PASS
ORD0201,3,55743.40,80.00,50.00,1114.87,56888.27,56888.27,0.00,PASS
ORD0202,3,19641.30,100.00,50.00,392.83,20084.13,20084.13,0.00,PASS
ORD0203,3,13463.38,60.00,100.00,269.27,13692.65,13692.65,0.00,PASS
ORD0204,3,33504.33,60.00,0.00,670.09,34234.42,34234.42,0.00,PASS
ORD0205,3,39254.88,0.00,50.00,785.10,39989.98,39989.98,0.00,PASS
ORD0206,3,31457.86,60.00,0.00,629.16,32147.02,32147.02,0.00,PASS
ORD0207,3,18008.27,60.00,0.00,360.17,18428.44,18428.44,0.00,PASS
ORD0208,3,24544.61,0.00,100.00,490.89,24935.50,24935.50,0.00,PASS
ORD0209,3,64477.81,60.00,100.00,1289.56,65727.37,65727.37,0.00,PASS
ORD0210,3,31831.57,40.00,0.00,636.63,32508.20,32508.20,0.00,PASS
ORD0211,3,71305.86,100.00,0.00,1426.12,72831.98,72831.98,0.00,PASS
ORD0212,3,27443.50,60.00,0.00,548.87,28052.37,28052.37,0.00,PASS
ORD0213,3,45689.80,40.00,100.00,913.80,46543.60,46543.60,0.00,PASS
ORD0214,3,42247.41,60.00,100.00,844.95,43052.36,43052.36,0.00,PASS
ORD0215,3,33565.59,40.00,0.00,671.31,34276.90,34276.90,0.00,PASS
ORD0216,3,58748.76,40.00,50.00,1174.98,59913.74,59913.74,0.00,PASS
ORD0217,3,35640.05,100.00,0.00,712.80,36452.85,36452.85,0.00,PASS
ORD0218,3,61583.01,60.00,50.00,1231.66,62824.67,62824.67,0.00,PASS
ORD0219,3,43589.45,0.00,50.00,871.79,44411.24,44411.24,0.00,PASS
ORD0220,3,46736.28,60.00,100.00,934.73,47631.01,47631.01,0.00,PASS
ORD0221,3,40016.52,60.00,50.00,800.33,40826.85,40826.85,0.00,PASS
ORD0222,3,31611.38,80.00,100.00,632.23,32223.61,32223.61,0.00,PASS
ORD0223,3,29250.25,60.00,100.00,585.00,29795.25,29795.25,0.00,PASS
ORD0224,3,28267.90,40.00,0.00,565.36,28873.26,28873.26,0.00,PASS
ORD0225,3,64532.88,80.00,0.00,1290.66,65903.54,65903.54,0.00,PASS
ORD0226,3,24713.39,0.00,50.00,494.27,25157.66,25157.66,0.00,PASS
ORD0227,3,21287.47,0.00,0.00,425.75,21713.22,21713.22,0.00,PASS
ORD0228,3,50129.12,80.00,0.00,1002.58,51211.70,51211.70,0.00,PASS
ORD0229,3,30512.63,60.00,0.00,610.25,31182.88,31182.88,0.00,PASS
ORD0230,3,32052.95,0.00,100.00,641.06,32594.01,32594.01,0.00,PASS
ORD0231,3,58889.44,40.00,0.00,1177.79,60107.23,60107.23,0.00,PASS
ORD0232,3,49297.60,100.00,0.00,985.95,50383.55,50383.55,0.00,PASS
ORD0233,3,42996.61,0.00,50.00,859.93,43806.54,43806.54,0.00,PASS
ORD0234,3,4709.74,0.00,100.00,94.19,4703.93,4703.93,0.00,PASS
ORD0235,3,25960.12,80.00,50.00,519.20,26509.32,26509.32,0.00,PASS
ORD0236,3,56059.18,80.00,0.00,1121.18,57260.36,57260.36,0.00,PASS
ORD0237,3,19912.89,80.00,0.00,398.26,20391.15,20391.15,0.00,PASS
ORD0238,3,30951.42,0.00,100.00,619.03,31470.45,31470.45,0.00,PASS
ORD0239,3,26732.45,60.00,0.00,534.65,27327.10,27327.10,0.00,PASS
ORD0240,3,32294.70,0.00,100.00,645.89,32840.59,32840.59,0.00,PASS
ORD0241,3,44322.76,80.00,50.00,886.46,45239.22,45239.22,0.00,PASS
ORD0242,3,62983.50,60.00,100.00,1259.67,64203.17,64203.17,0.00,PASS
ORD0243,3,75710.23,60.00,0.00,1514.20,77284.43,77284.43,0.00,PASS
ORD0244,3,20421.88,0.00,0.00,408.44,20830.32,20830.32,0.00,PASS
ORD0245,3,31806.17,40.00,50.00,636.12,32432.29,32432.29,0.00,PASS
ORD0246,3,13749.89,60.00,0.00,275.00,14084.89,14084.89,0.00,PASS
ORD0247,3,58289.09,100.00,0.00,1165.78,59554.87,59554.87,0.00,PASS
ORD0248,3,67500.31,40.00,0.00,1350.01,68890.32,68890.32,0.00,PASS
ORD0249,3,27925.22,60.00,100.00,558.50,28443.72,28443.72,0.00,PASS
ORD0250,3,33999.05,0.00,0.00,679.98,34679.03,34679.03,0.00,PASS
ORD0251,3,51700.24,60.00,0.00,1034.00,52794.24,52794.24,0.00,PASS
ORD0252,3,20985.47,40.00,0.00,419.71,21445.18,21445.18,0.00,PASS
ORD0253,3,34270.96,40.00,0.00,685.42,34996.38,34996.38,0.00,PASS
ORD0254,3,22449.62,80.00,0.00,448.99,22978.61,22978.61,0.00,PASS
ORD0255,3,46386.30,60.00,50.00,927.73,47324.03,47324.03,0.00,PASS
ORD0256,3,34180.34,80.00,0.00,683.61,34943.95,34943.95,0.00,PASS
ORD0257,3,28552.47,100.00,50.00,571.05,29173.52,29173.52,0.00,PASS
ORD0258,3,37911.09,0.00,0.00,758.22,38669.31,38669.31,0.00,PASS
ORD0259,3,18464.21,0.00,0.00,369.28,18833.49,18833.49,0.00,PASS
ORD0260,3,43903.82,80.00,0.00,878.08,44861.90,44861.90,0.00,PASS
ORD0261,3,28491.17,100.00,100.00,569.82,29060.99,29060.99,0.00,PASS
ORD0262,3,23135.95,0.00,100.00,462.72,23498.67,23498.67,0.00,PASS
ORD0263,3,67725.04,100.00,0.00,1354.50,69179.54,69179.54,0.00,PASS
ORD0264,3,12700.87,80.00,0.00,254.02,13034.89,13034.89,0.00,PASS
ORD0265,3,34182.72,40.00,100.00,683.65,34806.37,34806.37,0.00,PASS
ORD0266,3,30240.92,0.00,50.00,604.82,30795.74,30795.74,0.00,PASS
ORD0267,3,23677.87,80.00,0.00,473.56,24231.43,24231.43,0.00,PASS
ORD0268,3,54300.01,40.00,0.00,1086.00,55426.01,55426.01,0.00,PASS
ORD0269,3,16015.46,100.00,50.00,320.31,16385.77,16385.77,0.00,PASS
ORD0270,3,65674.40,100.00,0.00,1313.49,67087.89,67087.89,0.00,PASS
ORD0271,3,53240.04,60.00,100.00,1064.80,54264.84,54264.84,0.00,PASS
ORD0272,3,42173.15,0.00,100.00,843.46,42916.61,42916.61,0.00,PASS
ORD0273,3,35784.47,80.00,0.00,715.69,36580.16,36580.16,0.00,PASS
ORD0274,3,35282.88,60.00,100.00,705.66,35948.54,35948.54,0.00,PASS
ORD0275,3,20830.45,100.00,0.00,416.61,21347.06,21347.06,0.00,PASS
ORD0276,3,38818.58,80.00,0.00,776.37,39674.95,39674.95,0.00,PASS
ORD0277,3,21309.23,60.00,50.00,426.18,21745.41,21745.41,0.00,PASS
ORD0278,3,29250.53,0.00,0.00,585.01,29835.54,29835.54,0.00,PASS
ORD0279,3,18759.76,80.00,50.00,375.20,19164.96,19164.96,0.00,PASS
ORD0280,3,51505.89,80.00,100.00,1030.12,52516.01,52516.01,0.00,PASS
ORD0281,3,30586.34,40.00,100.00,611.73,31138.07,31138.07,0.00,PASS
ORD0282,3,56406.55,60.00,0.00,1128.13,57594.68,57594.68,0.00,PASS
ORD0283,3,50842.59,80.00,100.00,1016.85,51839.44,51839.44,0.00,PASS
ORD0284,3,30105.90,80.00,50.00,602.12,30738.02,30738.02,0.00,PASS
ORD0285,3,68852.16,80.00,0.00,1377.04,70309.20,70309.20,0.00,PASS
ORD0286,3,87182.81,80.00,0.00,1743.66,89006.47,89006.47,0.00,PASS
ORD0287,3,16450.82,80.00,50.00,329.02,16809.84,16809.84,0.00,PASS
ORD0288,3,28407.41,40.00,100.00,568.15,28915.56,28915.56,0.00,PASS
ORD0289,3,68648.39,60.00,50.00,1372.97,70031.36,70031.36,0.00,PASS
ORD0290,3,54291.98,60.00,100.00,1085.84,55337.82,55337.82,0.00,PASS
ORD0291,3,36531.78,80.00,50.00,730.64,37292.42,37292.42,0.00,PASS
ORD0292,3,33318.59,60.00,0.00,666.37,34044.96,34044.96,0.00,PASS
ORD0293,3,51374.88,100.00,50.00,1027.50,52452.38,52452.38,0.00,PASS
ORD0294,3,53973.90,40.00,0.00,1079.48,55093.38,55093.38,0.00,PASS
ORD0295,3,64819.89,80.00,0.00,1296.40,66196.29,66196.29,0.00,PASS
ORD0296,3,33449.39,80.00,50.00,668.99,34148.38,34148.38,0.00,PASS
ORD0297,3,35863.50,40.00,100.00,717.27,36520.77,36520.77,0.00,PASS
ORD0298,3,33203.99,100.00,100.00,664.08,33868.07,33868.07,0.00,PASS
ORD0299,3,39013.14,60.00,0.00,780.26,39853.40,39853.40,0.00,PASS
ORD0300,3,37989.80,40.00,100.00,759.80,38689.60,38689.60,0.00,PASS
ORD0301,3,55893.51,60.00,0.00,1117.87,57071.38,57071.38,0.00,PASS
ORD0302,3,29863.10,80.00,0.00,597.26,30540.36,30540.36,0.00,PASS
ORD0303,3,59765.03,80.00,0.00,1195.30,61040.33,61040.33,0.00,PASS
ORD0304,3,51148.09,40.00,0.00,1022.96,52211.05,52211.05,0.00,PASS
ORD0305,3,55849.63,0.00,100.00,1116.99,56866.62,56866.62,0.00,PASS
ORD0306,3,17743.69,0.00,100.00,354.87,17998.56,17998.56,0.00,PASS
ORD0307,3,39215.39,40.00,100.00,784.31,39939.70,39939.70,0.00,PASS
ORD0308,3,28516.41,40.00,50.00,570.33,29076.74,29076.74,0.00,PASS
ORD0309,3,9140.24,60.00,0.00,182.80,9383.04,9383.04,0.00,PASS
ORD0310,3,38929.44,100.00,0.00,778.59,39808.03,39808.03,0.00,PASS
ORD0311,3,70932.12,60.00,100.00,1418.64,72310.76,72310.76,0.00,PASS
ORD0312,3,29852.74,60.00,0.00,597.05,30509.79,30509.79,0.00,PASS
ORD0313,3,32403.77,80.00,0.00,648.08,33131.85,33131.85,0.00,PASS
ORD0314,3,14391.00,40.00,0.00,287.82,14718.82,14718.82,0.00,PASS
ORD0315,3,61741.80,0.00,0.00,1234.84,62976.64,62976.64,0.00,PASS
ORD0316,3,42535.99,0.00,50.00,1327.54,43813.53,43813.53,0.00,PASS
ORD0317,3,19566.19,0.00,0.00,1493.58,21059.77,21059.77,0.00,PASS
ORD0318,3,85401.29,60.00,100.00,1341.67,86702.96,86702.96,0.00,PASS
ORD0319,3,8748.31,80.00,100.00,643.09,9371.40,9371.40,0.00,PASS
ORD0320,3,50091.74,0.00,0.00,510.99,50602.73,50602.73,0.00,PASS
ORD0321,3,24392.04,0.00,0.00,421.00,24813.04,24813.04,0.00,PASS
ORD0322,3,22920.32,0.00,0.00,458.41,23378.73,23378.73,0.00,PASS
ORD0323,3,16975.17,80.00,0.00,339.50,17394.67,17394.67,0.00,PASS
ORD0324,3,58843.18,100.00,100.00,1176.86,60020.04,60020.04,0.00,PASS
ORD0325,3,39631.25,60.00,50.00,792.62,40433.87,40433.87,0.00,PASS
ORD0326,3,41234.22,0.00,0.00,824.68,42058.90,42058.90,0.00,PASS
ORD0327,3,43452.39,60.00,0.00,869.05,44381.44,44381.44,0.00,PASS
ORD0328,3,33549.58,80.00,100.00,670.99,34200.57,34200.57,0.00,PASS
ORD0329,3,36655.46,100.00,0.00,733.11,37488.57,37488.57,0.00,PASS
ORD0330,3,24705.26,60.00,100.00,494.11,25159.37,25159.37,0.00,PASS
ORD0331,3,30481.05,60.00,100.00,609.62,31050.67,31050.67,0.00,PASS
ORD0332,3,16721.53,40.00,100.00,334.43,16995.96,16995.96,0.00,PASS
ORD0333,3,37305.96,60.00,0.00,746.12,38112.08,38112.08,0.00,PASS
ORD0334,3,32198.06,0.00,100.00,643.96,32742.02,32742.02,0.00,PASS
ORD0335,3,41400.62,40.00,0.00,828.01,42268.63,42268.63,0.00,PASS
ORD0336,3,56152.97,60.00,0.00,1123.06,57336.03,57336.03,0.00,PASS
ORD0337,3,73937.62,80.00,100.00,1478.75,75396.37,75396.37,0.00,PASS
ORD0338,3,46958.38,0.00,0.00,939.17,47897.55,47897.55,0.00,PASS
ORD0339,3,55342.98,100.00,0.00,1106.86,56549.84,56549.84,0.00,PASS
ORD0340,3,26789.11,40.00,100.00,535.78,27264.89,27264.89,0.00,PASS
ORD0341,3,41179.95,60.00,100.00,823.60,41963.55,41963.55,0.00,PASS
ORD0342,3,38682.18,40.00,0.00,773.64,39495.82,39495.82,0.00,PASS
ORD0343,3,31843.56,100.00,50.00,636.87,32530.43,32530.43,0.00,PASS
ORD0344,3,49550.15,40.00,0.00,991.00,50581.15,50581.15,0.00,PASS
ORD0345,3,56750.84,80.00,50.00,1135.02,57915.86,57915.86,0.00,PASS
ORD0346,3,49394.82,40.00,100.00,987.90,50322.72,50322.72,0.00,PASS
ORD0347,3,47026.45,40.00,100.00,940.53,47906.98,47906.98,0.00,PASS
ORD0348,3,53624.61,60.00,100.00,1072.49,54657.10,54657.10,0.00,PASS
ORD0349,3,43024.94,100.00,0.00,860.50,43985.44,43985.44,0.00,PASS
ORD0350,3,29366.56,40.00,50.00,587.33,29943.89,29943.89,0.00,PASS
ORD0351,3,39304.83,80.00,0.00,786.10,40170.93,40170.93,0.00,PASS
ORD0352,3,41767.86,0.00,50.00,835.36,42553.22,42553.22,0.00,PASS
ORD0353,3,43467.23,40.00,0.00,869.34,44376.57,44376.57,0.00,PASS
ORD0354,3,49369.85,100.00,0.00,987.40,50457.25,50457.25,0.00,PASS
ORD0355,3,23938.66,40.00,0.00,478.77,24457.43,24457.43,0.00,PASS
ORD0356,3,53171.19,80.00,50.00,1063.42,54264.61,54264.61,0.00,PASS
ORD0357,3,94955.37,100.00,50.00,1899.11,96904.48,96904.48,0.00,PASS
ORD0358,3,25542.65,0.00,0.00,510.85,26053.50,26053.50,0.00,PASS
ORD0359,3,63654.82,100.00,0.00,1273.10,65027.92,65027.92,0.00,PASS
ORD0360,3,18221.91,100.00,0.00,364.44,18686.35,18686.35,0.00,PASS
ORD0361,3,26495.78,80.00,100.00,529.92,27005.70,27005.70,0.00,PASS
ORD0362,3,61236.90,0.00,50.00,1224.74,62411.64,62411.64,0.00,PASS
ORD0363,3,45735.69,100.00,0.00,914.71,46750.40,46750.40,0.00,PASS
ORD0364,3,41612.86,60.00,0.00,832.26,42505.12,42505.12,0.00,PASS
ORD0365,3,34280.34,100.00,0.00,685.61,35065.95,35065.95,0.00,PASS
ORD0366,3,90515.59,80.00,0.00,1810.31,92405.90,92405.90,0.00,PASS
ORD0367,3,33144.63,80.00,0.00,662.89,33887.52,33887.52,0.00,PASS
ORD0368,3,47642.88,0.00,100.00,952.86,48495.74,48495.74,0.00,PASS
ORD0369,3,10333.79,80.00,0.00,206.68,10620.47,10620.47,0.00,PASS
ORD0370,3,34378.68,80.00,0.00,687.57,35146.25,35146.25,0.00,PASS
ORD0371,3,15530.89,40.00,0.00,310.62,15881.51,15881.51,0.00,PASS
ORD0372,3,35855.59,60.00,100.00,717.11,36532.70,36532.70,0.00,PASS
ORD0373,3,33378.56,0.00,0.00,667.57,34046.13,34046.13,0.00,PASS
ORD0374,3,18082.18,0.00,100.00,361.64,18343.82,18343.82,0.00,PASS
ORD0375,3,38559.08,80.00,0.00,771.18,39410.26,39410.26,0.00,PASS
ORD0376,3,24384.43,80.00,100.00,487.69,24852.12,24852.12,0.00,PASS
ORD0377,3,66349.73,80.00,0.00,1326.99,67756.72,67756.72,0.00,PASS
ORD0378,3,30273.10,40.00,0.00,605.46,30918.56,30918.56,0.00,PASS
ORD0379,3,46461.83,100.00,0.00,929.24,47491.07,47491.07,0.00,PASS
ORD0380,3,43113.38,0.00,50.00,862.27,43925.65,43925.65,0.00,PASS
ORD0381,3,50693.66,80.00,0.00,1013.87,51787.53,51787.53,0.00,PASS
ORD0382,3,18455.45,80.00,0.00,369.11,18904.56,18904.56,0.00,PASS
ORD0383,3,53565.35,60.00,0.00,1071.31,54696.66,54696.66,0.00,PASS
ORD0384,3,13454.76,80.00,0.00,269.10,13803.86,13803.86,0.00,PASS
ORD0385,3,8456.68,0.00,100.00,169.13,8525.81,8525.81,0.00,PASS
ORD0386,3,12100.98,60.00,100.00,242.02,12303.00,12303.00,0.00,PASS
ORD0387,3,18656.61,80.00,0.00,373.13,19109.74,19109.74,0.00,PASS
ORD0388,3,57003.47,80.00,50.00,1140.07,58173.54,58173.54,0.00,PASS
ORD0389,3,13791.72,40.00,0.00,275.83,14107.55,14107.55,0.00,PASS
ORD0390,3,22595.94,0.00,50.00,451.92,22997.86,22997.86,0.00,PASS
ORD0391,3,69627.41,80.00,100.00,1392.55,70999.96,70999.96,0.00,PASS
ORD0392,3,25180.35,0.00,0.00,503.61,25683.96,25683.96,0.00,PASS
ORD0393,3,30963.44,100.00,50.00,619.27,31632.71,31632.71,0.00,PASS
ORD0394,3,19361.69,60.00,0.00,387.23,19808.92,19808.92,0.00,PASS
ORD0395,3,30058.57,80.00,0.00,601.17,30739.74,30739.74,0.00,PASS
ORD0396,3,9913.45,80.00,0.00,198.27,10191.72,10191.72,0.00,PASS
ORD0397,3,62997.22,100.00,100.00,1259.94,64257.16,64257.16,0.00,PASS
ORD0398,3,61116.15,80.00,50.00,1222.32,62368.47,62368.47,0.00,PASS
ORD0399,3,24738.84,0.00,50.00,494.78,25183.62,25183.62,0.00,PASS
ORD0400,3,25705.62,100.00,0.00,514.11,26319.73,26319.73,0.00,PASS
ORD0401,3,40789.50,40.00,100.00,815.79,41545.29,41545.29,0.00,PASS
ORD0402,3,44057.81,100.00,100.00,881.16,44938.97,44938.97,0.00,PASS
ORD0403,3,36118.93,80.00,0.00,722.38,36921.31,36921.31,0.00,PASS
ORD0404,3,22914.50,0.00,0.00,458.29,23372.79,23372.79,0.00,PASS
ORD0405,3,31907.66,40.00,100.00,638.15,32485.81,32485.81,0.00,PASS
ORD0406,3,36595.25,0.00,50.00,731.90,37277.15,37277.15,0.00,PASS
ORD0407,3,84712.71,40.00,100.00,1694.25,86346.96,86346.96,0.00,PASS
ORD0408,3,59338.44,80.00,100.00,1186.77,60505.21,60505.21,0.00,PASS
ORD0409,3,21522.02,60.00,0.00,430.44,22012.46,22012.46,0.00,PASS
ORD0410,3,77795.86,100.00,100.00,1555.92,79351.78,79351.78,0.00,PASS
ORD0411,3,31343.63,100.00,50.00,626.87,32020.50,32020.50,0.00,PASS
ORD0412,3,33696.96,40.00,100.00,673.94,34310.90,34310.90,0.00,PASS
ORD0413,3,37081.06,100.00,0.00,741.62,37922.68,37922.68,0.00,PASS
ORD0414,3,37494.22,100.00,100.00,749.88,38244.10,38244.10,0.00,PASS
ORD0415,3,28679.35,100.00,100.00,573.59,29252.94,29252.94,0.00,PASS
ORD0416,3,24321.09,60.00,50.00,486.42,24817.51,24817.51,0.00,PASS
ORD0417,3,12331.89,80.00,0.00,246.64,12658.53,12658.53,0.00,PASS
ORD0418,3,39262.78,40.00,100.00,785.26,39988.04,39988.04,0.00,PASS
ORD0419,3,20070.54,80.00,100.00,401.41,20451.95,20451.95,0.00,PASS
ORD0420,3,30109.63,40.00,0.00,602.19,30751.82,30751.82,0.00,PASS
ORD0421,3,40480.36,60.00,0.00,809.61,41349.97,41349.97,0.00,PASS
ORD0422,3,36808.48,80.00,0.00,736.17,37624.65,37624.65,0.00,PASS
ORD0423,3,52093.03,60.00,100.00,1041.86,53094.89,53094.89,0.00,PASS
ORD0424,3,31993.53,80.00,100.00,639.87,32613.40,32613.40,0.00,PASS
ORD0425,3,27401.40,0.00,0.00,548.03,27949.43,27949.43,0.00,PASS
ORD0426,3,35664.77,0.00,50.00,713.30,36328.07,36328.07,0.00,PASS
ORD0427,3,43188.68,60.00,100.00,863.77,44012.45,44012.45,0.00,PASS
ORD0428,3,55345.27,80.00,0.00,1106.91,56532.18,56532.18,0.00,PASS
ORD0429,3,24379.54,80.00,50.00,487.59,24897.13,24897.13,0.00,PASS
ORD0430,3,18408.45,100.00,50.00,368.17,18826.62,18826.62,0.00,PASS
ORD0431,3,53443.12,100.00,100.00,1068.86,54511.98,54511.98,0.00,PASS
ORD0432,3,19409.28,0.00,100.00,388.19,19697.47,19697.47,0.00,PASS
ORD0433,3,16546.57,100.00,0.00,330.93,16977.50,16977.50,0.00,PASS
ORD0434,3,53199.49,100.00,0.00,1063.99,54363.48,54363.48,0.00,PASS
ORD0435,3,50579.23,100.00,100.00,1011.58,51590.81,51590.81,0.00,PASS
ORD0436,3,34813.37,40.00,100.00,696.27,35449.64,35449.64,0.00,PASS
ORD0437,3,57406.89,40.00,0.00,1148.14,58595.03,58595.03,0.00,PASS
ORD0438,3,40196.40,60.00,50.00,803.93,41010.33,41010.33,0.00,PASS
ORD0439,3,31074.15,100.00,0.00,621.48,31795.63,31795.63,0.00,PASS
ORD0440,3,16711.13,40.00,0.00,334.22,17085.35,17085.35,0.00,PASS
ORD0441,3,30097.74,80.00,100.00,601.95,30679.69,30679.69,0.00,PASS
ORD0442,3,33001.14,40.00,0.00,660.02,33701.16,33701.16,0.00,PASS
ORD0443,3,50289.00,80.00,50.00,1005.78,51324.78,51324.78,0.00,PASS
ORD0444,3,38827.86,80.00,0.00,776.56,39684.42,39684.42,0.00,PASS
ORD0445,3,30466.85,100.00,50.00,609.34,31126.19,31126.19,0.00,PASS
ORD0446,3,38936.01,0.00,50.00,778.72,39664.73,39664.73,0.00,PASS
ORD0447,3,29333.87,40.00,100.00,586.68,29860.55,29860.55,0.00,PASS
ORD0448,3,23374.33,40.00,0.00,467.49,23881.82,23881.82,0.00,PASS
ORD0449,3,34820.22,40.00,50.00,696.40,35506.62,35506.62,0.00,PASS
ORD0450,3,28941.85,40.00,0.00,578.84,29560.69,29560.69,0.00,PASS
*
Ÿ˜õŸ 5e475fe970f40d1cc91efa79c318e710
“k
1Datasets/DOCUMENTATION/intentional_test_cases.csvjBATCH_ID,ENTITY,SOURCE_FILE,CSV_ROW_NUMBER,BUSINESS_ID,REJECTION_TYPE,EXPECTED_REASON,COLUMN_NAME,ACTUAL_VALUE,EXPECTED_BEHAVIOUR
BATCH_001,CUSTOMER,customers_001.csv,30,CUST_BAD001,INVALID,INVALID_EMAIL,EMAIL,not-an-email,Reject invalid supplied email
BATCH_001,CUSTOMER,customers_001.csv,31,CUST_BAD002,INVALID,INVALID_DATE_OF_BIRTH,DATE_OF_BIRTH,31-31-1990,Reject supplied unparsable date
BATCH_002,CUSTOMER,customers_002.csv,18,CUST_BAD003,INVALID,MISSING_CUSTOMER_NAME,CUSTOMER_NAME,,Reject missing mandatory customer name
BATCH_002,CUSTOMER,customers_002.csv,19,CUST_BAD004,INVALID,INVALID_EMAIL,EMAIL,bad4-at-example.com,Reject invalid supplied email
BATCH_001,PRODUCT,products_001.csv,41,PROD_BAD001,INVALID,NEGATIVE_COST_PRICE,COST_PRICE,-100,Reject negative cost price
BATCH_001,PRODUCT,products_001.csv,42,PROD_BAD002,INVALID,INVALID_WARRANTY_MONTHS,WARRANTY_MONTHS,-2,Reject negative warranty months
BATCH_002,PRODUCT,products_002.csv,18,PROD_BAD003,INVALID,NON_POSITIVE_SELLING_PRICE,SELLING_PRICE,0,Reject selling price <= 0
BATCH_002,PRODUCT,products_002.csv,19,PROD_BAD004,INVALID,MISSING_CATEGORY,CATEGORY,,Reject missing mandatory category
BATCH_001,ORDER,orders_001.csv,317,ORD_BAD001,INVALID,NEGATIVE_SHIPPING_FEE,SHIPPING_FEE,-10.00,Reject invalid mandatory or monetary field
BATCH_001,ORDER,orders_001.csv,318,ORD_BAD002,INVALID,MISSING_PAYMENT_METHOD,PAYMENT_METHOD,,Reject invalid mandatory or monetary field
BATCH_001,ORDER,orders_001.csv,319,ORD_BAD003,INVALID,NEGATIVE_DISCOUNT_AMOUNT,DISCOUNT_AMOUNT,-5.00,Reject invalid mandatory or monetary field
BATCH_001,ORDER,orders_001.csv,320,ORD_BAD004,INVALID,NEGATIVE_TOTAL_ORDER_AMOUNT,TOTAL_ORDER_AMOUNT,-1.00,Reject invalid mandatory or monetary field
BATCH_001,ORDER,orders_001.csv,321,ORD_BAD005,INVALID,NEGATIVE_TAX_AMOUNT,TAX_AMOUNT,-2.00,Reject invalid mandatory or monetary field
BATCH_001,ORDER,orders_001.csv,322,ORD_BAD006,INVALID,MISSING_CURRENCY_CODE,CURRENCY_CODE,,Reject invalid mandatory or monetary field
BATCH_001,ORDER,orders_001.csv,323,ORD_BAD007,INVALID,MISSING_ORDER_STATUS,ORDER_STATUS,,Reject invalid mandatory or monetary field
BATCH_001,ORDER,orders_001.csv,324,ORD_BAD008,INVALID,NEGATIVE_SHIPPING_FEE,SHIPPING_FEE,-25.00,Reject invalid mandatory or monetary field
BATCH_002,ORDER,orders_002.csv,137,ORD2_BAD001,INVALID,NEGATIVE_SHIPPING_FEE,SHIPPING_FEE,-20.00,Reject invalid mandatory or monetary field
BATCH_002,ORDER,orders_002.csv,138,ORD2_BAD002,INVALID,NEGATIVE_DISCOUNT_AMOUNT,DISCOUNT_AMOUNT,-10.00,Reject invalid mandatory or monetary field
BATCH_002,ORDER,orders_002.csv,139,ORD2_BAD003,INVALID,NEGATIVE_TOTAL_ORDER_AMOUNT,TOTAL_ORDER_AMOUNT,-50.00,Reject invalid mandatory or monetary field
BATCH_002,ORDER,orders_002.csv,140,ORD2_BAD004,INVALID,NEGATIVE_TAX_AMOUNT,TAX_AMOUNT,-1.00,Reject invalid mandatory or monetary field
BATCH_002,ORDER,orders_002.csv,141,ORD2_BAD005,INVALID,MISSING_PAYMENT_STATUS,PAYMENT_STATUS,,Reject invalid mandatory or monetary field
BATCH_002,ORDER,orders_002.csv,142,ORD2_BAD006,INVALID,NEGATIVE_DISCOUNT_AMOUNT,DISCOUNT_AMOUNT,-15.00,Reject invalid mandatory or monetary field
BATCH_002,ORDER,orders_002.csv,143,ORD2_BAD007,INVALID,MISSING_SHIPPING_POSTAL_CODE,SHIPPING_POSTAL_CODE,,Reject invalid mandatory or monetary field
BATCH_001,ORDER_ITEM,order_items_001.csv,947,ITEM_BAD001,INVALID,NON_POSITIVE_QUANTITY,QUANTITY,0,Reject invalid quantity or negative monetary field
BATCH_001,ORDER_ITEM,order_items_001.csv,948,ITEM_BAD002,INVALID,NON_POSITIVE_QUANTITY,QUANTITY,0,Reject invalid quantity or negative monetary field
BATCH_001,ORDER_ITEM,order_items_001.csv,949,ITEM_BAD003,INVALID,NON_POSITIVE_QUANTITY,QUANTITY,0,Reject invalid quantity or negative monetary field
BATCH_001,ORDER_ITEM,order_items_001.csv,950,ITEM_BAD004,INVALID,NON_POSITIVE_QUANTITY,QUANTITY,0,Reject invalid quantity or negative monetary field
BATCH_001,ORDER_ITEM,order_items_001.csv,951,ITEM_BAD005,INVALID,NON_POSITIVE_QUANTITY,QUANTITY,0,Reject invalid quantity or negative monetary field
BATCH_001,ORDER_ITEM,order_items_001.csv,952,ITEM_BAD006,INVALID,INVALID_QUANTITY_FORMAT,QUANTITY,1.5,Reject invalid quantity or negative monetary field
BATCH_001,ORDER_ITEM,order_items_001.csv,953,ITEM_BAD007,INVALID,INVALID_QUANTITY_FORMAT,QUANTITY,1.5,Reject invalid quantity or negative monetary field
BATCH_001,ORDER_ITEM,order_items_001.csv,954,ITEM_BAD008,INVALID,INVALID_QUANTITY_FORMAT,QUANTITY,1.5,Reject invalid quantity or negative monetary field
BATCH_001,ORDER_ITEM,order_items_001.csv,955,ITEM_BAD009,INVALID,INVALID_QUANTITY_FORMAT,QUANTITY,1.5,Reject invalid quantity or negative monetary field
BATCH_001,ORDER_ITEM,order_items_001.csv,956,ITEM_BAD010,INVALID,INVALID_QUANTITY_FORMAT,QUANTITY,1.5,Reject invalid quantity or negative monetary field
BATCH_001,ORDER_ITEM,order_items_001.csv,957,ITEM_BAD011,INVALID,NEGATIVE_UNIT_PRICE,UNIT_PRICE,-10.00,Reject invalid quantity or negative monetary field
BATCH_001,ORDER_ITEM,order_items_001.csv,958,ITEM_BAD012,INVALID,NEGATIVE_UNIT_PRICE,UNIT_PRICE,-10.00,Reject invalid quantity or negative monetary field
BATCH_001,ORDER_ITEM,order_items_001.csv,959,ITEM_BAD013,INVALID,NEGATIVE_UNIT_PRICE,UNIT_PRICE,-10.00,Reject invalid quantity or negative monetary field
BATCH_001,ORDER_ITEM,order_items_001.csv,960,ITEM_BAD014,INVALID,NEGATIVE_UNIT_PRICE,UNIT_PRICE,-10.00,Reject invalid quantity or negative monetary field
BATCH_001,ORDER_ITEM,order_items_001.csv,961,ITEM_BAD015,INVALID,NEGATIVE_UNIT_PRICE,UNIT_PRICE,-10.00,Reject invalid quantity or negative monetary field
BATCH_001,ORDER_ITEM,order_items_001.csv,962,ITEM_BAD016,INVALID,NEGATIVE_ITEM_DISCOUNT,ITEM_DISCOUNT,-5.00,Reject invalid quantity or negative monetary field
BATCH_001,ORDER_ITEM,order_items_001.csv,963,ITEM_BAD017,INVALID,NEGATIVE_ITEM_DISCOUNT,ITEM_DISCOUNT,-5.00,Reject invalid quantity or negative monetary field
BATCH_001,ORDER_ITEM,order_items_001.csv,964,ITEM_BAD018,INVALID,NEGATIVE_ITEM_DISCOUNT,ITEM_DISCOUNT,-5.00,Reject invalid quantity or negative monetary field
BATCH_001,ORDER_ITEM,order_items_001.csv,965,ITEM_BAD019,INVALID,NEGATIVE_ITEM_DISCOUNT,ITEM_DISCOUNT,-5.00,Reject invalid quantity or negative monetary field
BATCH_001,ORDER_ITEM,order_items_001.csv,966,ITEM_BAD020,INVALID,NEGATIVE_ITEM_DISCOUNT,ITEM_DISCOUNT,-5.00,Reject invalid quantity or negative monetary field
BATCH_002,ORDER_ITEM,order_items_002.csv,407,ITEM2_BAD001,INVALID,NON_POSITIVE_QUANTITY,QUANTITY,0,Reject invalid quantity or negative monetary field
BATCH_002,ORDER_ITEM,order_items_002.csv,408,ITEM2_BAD002,INVALID,NON_POSITIVE_QUANTITY,QUANTITY,0,Reject invalid quantity or negative monetary field
BATCH_002,ORDER_ITEM,order_items_002.csv,409,ITEM2_BAD003,INVALID,NON_POSITIVE_QUANTITY,QUANTITY,0,Reject invalid quantity or negative monetary field
BATCH_002,ORDER_ITEM,order_items_002.csv,410,ITEM2_BAD004,INVALID,NON_POSITIVE_QUANTITY,QUANTITY,0,Reject invalid quantity or negative monetary field
BATCH_002,ORDER_ITEM,order_items_002.csv,411,ITEM2_BAD005,INVALID,INVALID_QUANTITY_FORMAT,QUANTITY,2.5,Reject invalid quantity or negative monetary field
BATCH_002,ORDER_ITEM,order_items_002.csv,412,ITEM2_BAD006,INVALID,INVALID_QUANTITY_FORMAT,QUANTITY,2.5,Reject invalid quantity or negative monetary field
BATCH_002,ORDER_ITEM,order_items_002.csv,413,ITEM2_BAD007,INVALID,INVALID_QUANTITY_FORMAT,QUANTITY,2.5,Reject invalid quantity or negative monetary field
BATCH_002,ORDER_ITEM,order_items_002.csv,414,ITEM2_BAD008,INVALID,INVALID_QUANTITY_FORMAT,QUANTITY,2.5,Reject invalid quantity or negative monetary field
BATCH_002,ORDER_ITEM,order_items_002.csv,415,ITEM2_BAD009,INVALID,NEGATIVE_ITEM_TAX,ITEM_TAX,-3.00,Reject invalid quantity or negative monetary field
BATCH_002,ORDER_ITEM,order_items_002.csv,416,ITEM2_BAD010,INVALID,NEGATIVE_ITEM_TAX,ITEM_TAX,-3.00,Reject invalid quantity or negative monetary field
BATCH_002,ORDER_ITEM,order_items_002.csv,417,ITEM2_BAD011,INVALID,NEGATIVE_ITEM_TAX,ITEM_TAX,-3.00,Reject invalid quantity or negative monetary field
BATCH_002,ORDER_ITEM,order_items_002.csv,418,ITEM2_BAD012,INVALID,NEGATIVE_ITEM_TAX,ITEM_TAX,-3.00,Reject invalid quantity or negative monetary field
BATCH_002,ORDER_ITEM,order_items_002.csv,419,ITEM2_BAD013,INVALID,NEGATIVE_ITEM_DISCOUNT,ITEM_DISCOUNT,-4.00,Reject invalid quantity or negative monetary field
BATCH_002,ORDER_ITEM,order_items_002.csv,420,ITEM2_BAD014,INVALID,NEGATIVE_ITEM_DISCOUNT,ITEM_DISCOUNT,-4.00,Reject invalid quantity or negative monetary field
BATCH_002,ORDER_ITEM,order_items_002.csv,421,ITEM2_BAD015,INVALID,NEGATIVE_ITEM_DISCOUNT,ITEM_DISCOUNT,-4.00,Reject invalid quantity or negative monetary field
BATCH_002,ORDER_ITEM,order_items_002.csv,422,ITEM2_BAD016,INVALID,NEGATIVE_ITEM_DISCOUNT,ITEM_DISCOUNT,-4.00,Reject invalid quantity or negative monetary field
BATCH_001,CUSTOMER,customers_001.csv,32,CUST028,DUPLICATE,DUPLICATE_CUSTOMER_ID_IN_BATCH,CUSTOMER_ID,CUST028,Keep ranked winner; reject duplicate loser
BATCH_002,CUSTOMER,customers_002.csv,20,CUST040,DUPLICATE,DUPLICATE_CUSTOMER_ID_IN_BATCH,CUSTOMER_ID,CUST040,Keep ranked winner; reject duplicate loser
BATCH_001,PRODUCT,products_001.csv,43,PROD006,DUPLICATE,DUPLICATE_PRODUCT_ID_IN_BATCH,PRODUCT_ID,PROD006,Keep ranked winner; reject duplicate loser
BATCH_002,PRODUCT,products_002.csv,20,PROD055,DUPLICATE,DUPLICATE_PRODUCT_ID_IN_BATCH,PRODUCT_ID,PROD055,Keep ranked winner; reject duplicate loser
BATCH_001,ORDER,orders_001.csv,325,ORD0021,DUPLICATE,DUPLICATE_ORDER_ID_IN_BATCH,ORDER_ID,ORD0021,Keep ranked winner; reject duplicate loser
BATCH_001,ORDER,orders_001.csv,326,ORD0041,DUPLICATE,DUPLICATE_ORDER_ID_IN_BATCH,ORDER_ID,ORD0041,Keep ranked winner; reject duplicate loser
BATCH_001,ORDER,orders_001.csv,327,ORD0061,DUPLICATE,DUPLICATE_ORDER_ID_IN_BATCH,ORDER_ID,ORD0061,Keep ranked winner; reject duplicate loser
BATCH_001,ORDER,orders_001.csv,328,ORD0081,DUPLICATE,DUPLICATE_ORDER_ID_IN_BATCH,ORDER_ID,ORD0081,Keep ranked winner; reject duplicate loser
BATCH_002,ORDER,orders_002.csv,144,ORD0336,DUPLICATE,DUPLICATE_ORDER_ID_IN_BATCH,ORDER_ID,ORD0336,Keep ranked winner; reject duplicate loser
BATCH_002,ORDER,orders_002.csv,145,ORD0356,DUPLICATE,DUPLICATE_ORDER_ID_IN_BATCH,ORDER_ID,ORD0356,Keep ranked winner; reject duplicate loser
BATCH_002,ORDER,orders_002.csv,146,ORD0376,DUPLICATE,DUPLICATE_ORDER_ID_IN_BATCH,ORDER_ID,ORD0376,Keep ranked winner; reject duplicate loser
BATCH_002,ORDER,orders_002.csv,147,ORD0396,DUPLICATE,DUPLICATE_ORDER_ID_IN_BATCH,ORDER_ID,ORD0396,Keep ranked winner; reject duplicate loser
BATCH_001,ORDER_ITEM,order_items_001.csv,967,ITEM_ORD0011_1,DUPLICATE,DUPLICATE_ORDER_ITEM_ID_IN_BATCH,ORDER_ITEM_ID,ITEM_ORD0011_1,Keep ranked winner; reject duplicate loser
BATCH_001,ORDER_ITEM,order_items_001.csv,968,ITEM_ORD0011_2,DUPLICATE,DUPLICATE_ORDER_ITEM_ID_IN_BATCH,ORDER_ITEM_ID,ITEM_ORD0011_2,Keep ranked winner; reject duplicate loser
BATCH_001,ORDER_ITEM,order_items_001.csv,969,ITEM_ORD0011_3,DUPLICATE,DUPLICATE_ORDER_ITEM_ID_IN_BATCH,ORDER_ITEM_ID,ITEM_ORD0011_3,Keep ranked winner; reject duplicate loser
BATCH_001,ORDER_ITEM,order_items_001.csv,970,ITEM_ORD0012_1,DUPLICATE,DUPLICATE_ORDER_ITEM_ID_IN_BATCH,ORDER_ITEM_ID,ITEM_ORD0012_1,Keep ranked winner; reject duplicate loser
BATCH_001,ORDER_ITEM,order_items_001.csv,971,ITEM_ORD0012_2,DUPLICATE,DUPLICATE_ORDER_ITEM_ID_IN_BATCH,ORDER_ITEM_ID,ITEM_ORD0012_2,Keep ranked winner; reject duplicate loser
BATCH_001,ORDER_ITEM,order_items_001.csv,972,ITEM_ORD0012_3,DUPLICATE,DUPLICATE_ORDER_ITEM_ID_IN_BATCH,ORDER_ITEM_ID,ITEM_ORD0012_3,Keep ranked winner; reject duplicate loser
BATCH_001,ORDER_ITEM,order_items_001.csv,973,ITEM_ORD0013_1,DUPLICATE,DUPLICATE_ORDER_ITEM_ID_IN_BATCH,ORDER_ITEM_ID,ITEM_ORD0013_1,Keep ranked winner; reject duplicate loser
BATCH_001,ORDER_ITEM,order_items_001.csv,974,ITEM_ORD0013_2,DUPLICATE,DUPLICATE_ORDER_ITEM_ID_IN_BATCH,ORDER_ITEM_ID,ITEM_ORD0013_2,Keep ranked winner; reject duplicate loser
BATCH_001,ORDER_ITEM,order_items_001.csv,975,ITEM_ORD0013_3,DUPLICATE,DUPLICATE_ORDER_ITEM_ID_IN_BATCH,ORDER_ITEM_ID,ITEM_ORD0013_3,Keep ranked winner; reject duplicate loser
BATCH_001,ORDER_ITEM,order_items_001.csv,976,ITEM_ORD0014_1,DUPLICATE,DUPLICATE_ORDER_ITEM_ID_IN_BATCH,ORDER_ITEM_ID,ITEM_ORD0014_1,Keep ranked winner; reject duplicate loser
BATCH_002,ORDER_ITEM,order_items_002.csv,423,ITEM_ORD0329_2,DUPLICATE,DUPLICATE_ORDER_ITEM_ID_IN_BATCH,ORDER_ITEM_ID,ITEM_ORD0329_2,Keep ranked winner; reject duplicate loser
BATCH_002,ORDER_ITEM,order_items_002.csv,424,ITEM_ORD0329_3,DUPLICATE,DUPLICATE_ORDER_ITEM_ID_IN_BATCH,ORDER_ITEM_ID,ITEM_ORD0329_3,Keep ranked winner; reject duplicate loser
BATCH_002,ORDER_ITEM,order_items_002.csv,425,ITEM_ORD0330_1,DUPLICATE,DUPLICATE_ORDER_ITEM_ID_IN_BATCH,ORDER_ITEM_ID,ITEM_ORD0330_1,Keep ranked winner; reject duplicate loser
BATCH_002,ORDER_ITEM,order_items_002.csv,426,ITEM_ORD0330_2,DUPLICATE,DUPLICATE_ORDER_ITEM_ID_IN_BATCH,ORDER_ITEM_ID,ITEM_ORD0330_2,Keep ranked winner; reject duplicate loser
BATCH_002,ORDER_ITEM,order_items_002.csv,427,ITEM_ORD0330_3,DUPLICATE,DUPLICATE_ORDER_ITEM_ID_IN_BATCH,ORDER_ITEM_ID,ITEM_ORD0330_3,Keep ranked winner; reject duplicate loser
BATCH_002,ORDER_ITEM,order_items_002.csv,428,ITEM_ORD0331_1,DUPLICATE,DUPLICATE_ORDER_ITEM_ID_IN_BATCH,ORDER_ITEM_ID,ITEM_ORD0331_1,Keep ranked winner; reject duplicate loser
BATCH_002,ORDER_ITEM,order_items_002.csv,429,ITEM_ORD0331_2,DUPLICATE,DUPLICATE_ORDER_ITEM_ID_IN_BATCH,ORDER_ITEM_ID,ITEM_ORD0331_2,Keep ranked winner; reject duplicate loser
BATCH_002,ORDER_ITEM,order_items_002.csv,430,ITEM_ORD0331_3,DUPLICATE,DUPLICATE_ORDER_ITEM_ID_IN_BATCH,ORDER_ITEM_ID,ITEM_ORD0331_3,Keep ranked winner; reject duplicate loser
*
Ÿ˜õŸ f281b967187e5283c62fb5502a5b4e31
—k
0Datasets/DOCUMENTATION/invalid_record_lookup.csvjBATCH_ID,ENTITY,SOURCE_FILE,CSV_ROW_NUMBER,BUSINESS_ID,REJECTION_TYPE,EXPECTED_REASON,COLUMN_NAME,ACTUAL_VALUE,EXPECTED_BEHAVIOUR
BATCH_001,CUSTOMER,customers_001.csv,30,CUST_BAD001,INVALID,INVALID_EMAIL,EMAIL,not-an-email,Reject invalid supplied email
BATCH_001,CUSTOMER,customers_001.csv,31,CUST_BAD002,INVALID,INVALID_DATE_OF_BIRTH,DATE_OF_BIRTH,31-31-1990,Reject supplied unparsable date
BATCH_002,CUSTOMER,customers_002.csv,18,CUST_BAD003,INVALID,MISSING_CUSTOMER_NAME,CUSTOMER_NAME,,Reject missing mandatory customer name
BATCH_002,CUSTOMER,customers_002.csv,19,CUST_BAD004,INVALID,INVALID_EMAIL,EMAIL,bad4-at-example.com,Reject invalid supplied email
BATCH_001,PRODUCT,products_001.csv,41,PROD_BAD001,INVALID,NEGATIVE_COST_PRICE,COST_PRICE,-100,Reject negative cost price
BATCH_001,PRODUCT,products_001.csv,42,PROD_BAD002,INVALID,INVALID_WARRANTY_MONTHS,WARRANTY_MONTHS,-2,Reject negative warranty months
BATCH_002,PRODUCT,products_002.csv,18,PROD_BAD003,INVALID,NON_POSITIVE_SELLING_PRICE,SELLING_PRICE,0,Reject selling price <= 0
BATCH_002,PRODUCT,products_002.csv,19,PROD_BAD004,INVALID,MISSING_CATEGORY,CATEGORY,,Reject missing mandatory category
BATCH_001,ORDER,orders_001.csv,317,ORD_BAD001,INVALID,NEGATIVE_SHIPPING_FEE,SHIPPING_FEE,-10.00,Reject invalid mandatory or monetary field
BATCH_001,ORDER,orders_001.csv,318,ORD_BAD002,INVALID,MISSING_PAYMENT_METHOD,PAYMENT_METHOD,,Reject invalid mandatory or monetary field
BATCH_001,ORDER,orders_001.csv,319,ORD_BAD003,INVALID,NEGATIVE_DISCOUNT_AMOUNT,DISCOUNT_AMOUNT,-5.00,Reject invalid mandatory or monetary field
BATCH_001,ORDER,orders_001.csv,320,ORD_BAD004,INVALID,NEGATIVE_TOTAL_ORDER_AMOUNT,TOTAL_ORDER_AMOUNT,-1.00,Reject invalid mandatory or monetary field
BATCH_001,ORDER,orders_001.csv,321,ORD_BAD005,INVALID,NEGATIVE_TAX_AMOUNT,TAX_AMOUNT,-2.00,Reject invalid mandatory or monetary field
BATCH_001,ORDER,orders_001.csv,322,ORD_BAD006,INVALID,MISSING_CURRENCY_CODE,CURRENCY_CODE,,Reject invalid mandatory or monetary field
BATCH_001,ORDER,orders_001.csv,323,ORD_BAD007,INVALID,MISSING_ORDER_STATUS,ORDER_STATUS,,Reject invalid mandatory or monetary field
BATCH_001,ORDER,orders_001.csv,324,ORD_BAD008,INVALID,NEGATIVE_SHIPPING_FEE,SHIPPING_FEE,-25.00,Reject invalid mandatory or monetary field
BATCH_002,ORDER,orders_002.csv,137,ORD2_BAD001,INVALID,NEGATIVE_SHIPPING_FEE,SHIPPING_FEE,-20.00,Reject invalid mandatory or monetary field
BATCH_002,ORDER,orders_002.csv,138,ORD2_BAD002,INVALID,NEGATIVE_DISCOUNT_AMOUNT,DISCOUNT_AMOUNT,-10.00,Reject invalid mandatory or monetary field
BATCH_002,ORDER,orders_002.csv,139,ORD2_BAD003,INVALID,NEGATIVE_TOTAL_ORDER_AMOUNT,TOTAL_ORDER_AMOUNT,-50.00,Reject invalid mandatory or monetary field
BATCH_002,ORDER,orders_002.csv,140,ORD2_BAD004,INVALID,NEGATIVE_TAX_AMOUNT,TAX_AMOUNT,-1.00,Reject invalid mandatory or monetary field
BATCH_002,ORDER,orders_002.csv,141,ORD2_BAD005,INVALID,MISSING_PAYMENT_STATUS,PAYMENT_STATUS,,Reject invalid mandatory or monetary field
BATCH_002,ORDER,orders_002.csv,142,ORD2_BAD006,INVALID,NEGATIVE_DISCOUNT_AMOUNT,DISCOUNT_AMOUNT,-15.00,Reject invalid mandatory or monetary field
BATCH_002,ORDER,orders_002.csv,143,ORD2_BAD007,INVALID,MISSING_SHIPPING_POSTAL_CODE,SHIPPING_POSTAL_CODE,,Reject invalid mandatory or monetary field
BATCH_001,ORDER_ITEM,order_items_001.csv,947,ITEM_BAD001,INVALID,NON_POSITIVE_QUANTITY,QUANTITY,0,Reject invalid quantity or negative monetary field
BATCH_001,ORDER_ITEM,order_items_001.csv,948,ITEM_BAD002,INVALID,NON_POSITIVE_QUANTITY,QUANTITY,0,Reject invalid quantity or negative monetary field
BATCH_001,ORDER_ITEM,order_items_001.csv,949,ITEM_BAD003,INVALID,NON_POSITIVE_QUANTITY,QUANTITY,0,Reject invalid quantity or negative monetary field
BATCH_001,ORDER_ITEM,order_items_001.csv,950,ITEM_BAD004,INVALID,NON_POSITIVE_QUANTITY,QUANTITY,0,Reject invalid quantity or negative monetary field
BATCH_001,ORDER_ITEM,order_items_001.csv,951,ITEM_BAD005,INVALID,NON_POSITIVE_QUANTITY,QUANTITY,0,Reject invalid quantity or negative monetary field
BATCH_001,ORDER_ITEM,order_items_001.csv,952,ITEM_BAD006,INVALID,INVALID_QUANTITY_FORMAT,QUANTITY,1.5,Reject invalid quantity or negative monetary field
BATCH_001,ORDER_ITEM,order_items_001.csv,953,ITEM_BAD007,INVALID,INVALID_QUANTITY_FORMAT,QUANTITY,1.5,Reject invalid quantity or negative monetary field
BATCH_001,ORDER_ITEM,order_items_001.csv,954,ITEM_BAD008,INVALID,INVALID_QUANTITY_FORMAT,QUANTITY,1.5,Reject invalid quantity or negative monetary field
BATCH_001,ORDER_ITEM,order_items_001.csv,955,ITEM_BAD009,INVALID,INVALID_QUANTITY_FORMAT,QUANTITY,1.5,Reject invalid quantity or negative monetary field
BATCH_001,ORDER_ITEM,order_items_001.csv,956,ITEM_BAD010,INVALID,INVALID_QUANTITY_FORMAT,QUANTITY,1.5,Reject invalid quantity or negative monetary field
BATCH_001,ORDER_ITEM,order_items_001.csv,957,ITEM_BAD011,INVALID,NEGATIVE_UNIT_PRICE,UNIT_PRICE,-10.00,Reject invalid quantity or negative monetary field
BATCH_001,ORDER_ITEM,order_items_001.csv,958,ITEM_BAD012,INVALID,NEGATIVE_UNIT_PRICE,UNIT_PRICE,-10.00,Reject invalid quantity or negative monetary field
BATCH_001,ORDER_ITEM,order_items_001.csv,959,ITEM_BAD013,INVALID,NEGATIVE_UNIT_PRICE,UNIT_PRICE,-10.00,Reject invalid quantity or negative monetary field
BATCH_001,ORDER_ITEM,order_items_001.csv,960,ITEM_BAD014,INVALID,NEGATIVE_UNIT_PRICE,UNIT_PRICE,-10.00,Reject invalid quantity or negative monetary field
BATCH_001,ORDER_ITEM,order_items_001.csv,961,ITEM_BAD015,INVALID,NEGATIVE_UNIT_PRICE,UNIT_PRICE,-10.00,Reject invalid quantity or negative monetary field
BATCH_001,ORDER_ITEM,order_items_001.csv,962,ITEM_BAD016,INVALID,NEGATIVE_ITEM_DISCOUNT,ITEM_DISCOUNT,-5.00,Reject invalid quantity or negative monetary field
BATCH_001,ORDER_ITEM,order_items_001.csv,963,ITEM_BAD017,INVALID,NEGATIVE_ITEM_DISCOUNT,ITEM_DISCOUNT,-5.00,Reject invalid quantity or negative monetary field
BATCH_001,ORDER_ITEM,order_items_001.csv,964,ITEM_BAD018,INVALID,NEGATIVE_ITEM_DISCOUNT,ITEM_DISCOUNT,-5.00,Reject invalid quantity or negative monetary field
BATCH_001,ORDER_ITEM,order_items_001.csv,965,ITEM_BAD019,INVALID,NEGATIVE_ITEM_DISCOUNT,ITEM_DISCOUNT,-5.00,Reject invalid quantity or negative monetary field
BATCH_001,ORDER_ITEM,order_items_001.csv,966,ITEM_BAD020,INVALID,NEGATIVE_ITEM_DISCOUNT,ITEM_DISCOUNT,-5.00,Reject invalid quantity or negative monetary field
BATCH_002,ORDER_ITEM,order_items_002.csv,407,ITEM2_BAD001,INVALID,NON_POSITIVE_QUANTITY,QUANTITY,0,Reject invalid quantity or negative monetary field
BATCH_002,ORDER_ITEM,order_items_002.csv,408,ITEM2_BAD002,INVALID,NON_POSITIVE_QUANTITY,QUANTITY,0,Reject invalid quantity or negative monetary field
BATCH_002,ORDER_ITEM,order_items_002.csv,409,ITEM2_BAD003,INVALID,NON_POSITIVE_QUANTITY,QUANTITY,0,Reject invalid quantity or negative monetary field
BATCH_002,ORDER_ITEM,order_items_002.csv,410,ITEM2_BAD004,INVALID,NON_POSITIVE_QUANTITY,QUANTITY,0,Reject invalid quantity or negative monetary field
BATCH_002,ORDER_ITEM,order_items_002.csv,411,ITEM2_BAD005,INVALID,INVALID_QUANTITY_FORMAT,QUANTITY,2.5,Reject invalid quantity or negative monetary field
BATCH_002,ORDER_ITEM,order_items_002.csv,412,ITEM2_BAD006,INVALID,INVALID_QUANTITY_FORMAT,QUANTITY,2.5,Reject invalid quantity or negative monetary field
BATCH_002,ORDER_ITEM,order_items_002.csv,413,ITEM2_BAD007,INVALID,INVALID_QUANTITY_FORMAT,QUANTITY,2.5,Reject invalid quantity or negative monetary field
BATCH_002,ORDER_ITEM,order_items_002.csv,414,ITEM2_BAD008,INVALID,INVALID_QUANTITY_FORMAT,QUANTITY,2.5,Reject invalid quantity or negative monetary field
BATCH_002,ORDER_ITEM,order_items_002.csv,415,ITEM2_BAD009,INVALID,NEGATIVE_ITEM_TAX,ITEM_TAX,-3.00,Reject invalid quantity or negative monetary field
BATCH_002,ORDER_ITEM,order_items_002.csv,416,ITEM2_BAD010,INVALID,NEGATIVE_ITEM_TAX,ITEM_TAX,-3.00,Reject invalid quantity or negative monetary field
BATCH_002,ORDER_ITEM,order_items_002.csv,417,ITEM2_BAD011,INVALID,NEGATIVE_ITEM_TAX,ITEM_TAX,-3.00,Reject invalid quantity or negative monetary field
BATCH_002,ORDER_ITEM,order_items_002.csv,418,ITEM2_BAD012,INVALID,NEGATIVE_ITEM_TAX,ITEM_TAX,-3.00,Reject invalid quantity or negative monetary field
BATCH_002,ORDER_ITEM,order_items_002.csv,419,ITEM2_BAD013,INVALID,NEGATIVE_ITEM_DISCOUNT,ITEM_DISCOUNT,-4.00,Reject invalid quantity or negative monetary field
BATCH_002,ORDER_ITEM,order_items_002.csv,420,ITEM2_BAD014,INVALID,NEGATIVE_ITEM_DISCOUNT,ITEM_DISCOUNT,-4.00,Reject invalid quantity or negative monetary field
BATCH_002,ORDER_ITEM,order_items_002.csv,421,ITEM2_BAD015,INVALID,NEGATIVE_ITEM_DISCOUNT,ITEM_DISCOUNT,-4.00,Reject invalid quantity or negative monetary field
BATCH_002,ORDER_ITEM,order_items_002.csv,422,ITEM2_BAD016,INVALID,NEGATIVE_ITEM_DISCOUNT,ITEM_DISCOUNT,-4.00,Reject invalid quantity or negative monetary field
BATCH_001,CUSTOMER,customers_001.csv,32,CUST028,DUPLICATE,DUPLICATE_CUSTOMER_ID_IN_BATCH,CUSTOMER_ID,CUST028,Keep ranked winner; reject duplicate loser
BATCH_002,CUSTOMER,customers_002.csv,20,CUST040,DUPLICATE,DUPLICATE_CUSTOMER_ID_IN_BATCH,CUSTOMER_ID,CUST040,Keep ranked winner; reject duplicate loser
BATCH_001,PRODUCT,products_001.csv,43,PROD006,DUPLICATE,DUPLICATE_PRODUCT_ID_IN_BATCH,PRODUCT_ID,PROD006,Keep ranked winner; reject duplicate loser
BATCH_002,PRODUCT,products_002.csv,20,PROD055,DUPLICATE,DUPLICATE_PRODUCT_ID_IN_BATCH,PRODUCT_ID,PROD055,Keep ranked winner; reject duplicate loser
BATCH_001,ORDER,orders_001.csv,325,ORD0021,DUPLICATE,DUPLICATE_ORDER_ID_IN_BATCH,ORDER_ID,ORD0021,Keep ranked winner; reject duplicate loser
BATCH_001,ORDER,orders_001.csv,326,ORD0041,DUPLICATE,DUPLICATE_ORDER_ID_IN_BATCH,ORDER_ID,ORD0041,Keep ranked winner; reject duplicate loser
BATCH_001,ORDER,orders_001.csv,327,ORD0061,DUPLICATE,DUPLICATE_ORDER_ID_IN_BATCH,ORDER_ID,ORD0061,Keep ranked winner; reject duplicate loser
BATCH_001,ORDER,orders_001.csv,328,ORD0081,DUPLICATE,DUPLICATE_ORDER_ID_IN_BATCH,ORDER_ID,ORD0081,Keep ranked winner; reject duplicate loser
BATCH_002,ORDER,orders_002.csv,144,ORD0336,DUPLICATE,DUPLICATE_ORDER_ID_IN_BATCH,ORDER_ID,ORD0336,Keep ranked winner; reject duplicate loser
BATCH_002,ORDER,orders_002.csv,145,ORD0356,DUPLICATE,DUPLICATE_ORDER_ID_IN_BATCH,ORDER_ID,ORD0356,Keep ranked winner; reject duplicate loser
BATCH_002,ORDER,orders_002.csv,146,ORD0376,DUPLICATE,DUPLICATE_ORDER_ID_IN_BATCH,ORDER_ID,ORD0376,Keep ranked winner; reject duplicate loser
BATCH_002,ORDER,orders_002.csv,147,ORD0396,DUPLICATE,DUPLICATE_ORDER_ID_IN_BATCH,ORDER_ID,ORD0396,Keep ranked winner; reject duplicate loser
BATCH_001,ORDER_ITEM,order_items_001.csv,967,ITEM_ORD0011_1,DUPLICATE,DUPLICATE_ORDER_ITEM_ID_IN_BATCH,ORDER_ITEM_ID,ITEM_ORD0011_1,Keep ranked winner; reject duplicate loser
BATCH_001,ORDER_ITEM,order_items_001.csv,968,ITEM_ORD0011_2,DUPLICATE,DUPLICATE_ORDER_ITEM_ID_IN_BATCH,ORDER_ITEM_ID,ITEM_ORD0011_2,Keep ranked winner; reject duplicate loser
BATCH_001,ORDER_ITEM,order_items_001.csv,969,ITEM_ORD0011_3,DUPLICATE,DUPLICATE_ORDER_ITEM_ID_IN_BATCH,ORDER_ITEM_ID,ITEM_ORD0011_3,Keep ranked winner; reject duplicate loser
BATCH_001,ORDER_ITEM,order_items_001.csv,970,ITEM_ORD0012_1,DUPLICATE,DUPLICATE_ORDER_ITEM_ID_IN_BATCH,ORDER_ITEM_ID,ITEM_ORD0012_1,Keep ranked winner; reject duplicate loser
BATCH_001,ORDER_ITEM,order_items_001.csv,971,ITEM_ORD0012_2,DUPLICATE,DUPLICATE_ORDER_ITEM_ID_IN_BATCH,ORDER_ITEM_ID,ITEM_ORD0012_2,Keep ranked winner; reject duplicate loser
BATCH_001,ORDER_ITEM,order_items_001.csv,972,ITEM_ORD0012_3,DUPLICATE,DUPLICATE_ORDER_ITEM_ID_IN_BATCH,ORDER_ITEM_ID,ITEM_ORD0012_3,Keep ranked winner; reject duplicate loser
BATCH_001,ORDER_ITEM,order_items_001.csv,973,ITEM_ORD0013_1,DUPLICATE,DUPLICATE_ORDER_ITEM_ID_IN_BATCH,ORDER_ITEM_ID,ITEM_ORD0013_1,Keep ranked winner; reject duplicate loser
BATCH_001,ORDER_ITEM,order_items_001.csv,974,ITEM_ORD0013_2,DUPLICATE,DUPLICATE_ORDER_ITEM_ID_IN_BATCH,ORDER_ITEM_ID,ITEM_ORD0013_2,Keep ranked winner; reject duplicate loser
BATCH_001,ORDER_ITEM,order_items_001.csv,975,ITEM_ORD0013_3,DUPLICATE,DUPLICATE_ORDER_ITEM_ID_IN_BATCH,ORDER_ITEM_ID,ITEM_ORD0013_3,Keep ranked winner; reject duplicate loser
BATCH_001,ORDER_ITEM,order_items_001.csv,976,ITEM_ORD0014_1,DUPLICATE,DUPLICATE_ORDER_ITEM_ID_IN_BATCH,ORDER_ITEM_ID,ITEM_ORD0014_1,Keep ranked winner; reject duplicate loser
BATCH_002,ORDER_ITEM,order_items_002.csv,423,ITEM_ORD0329_2,DUPLICATE,DUPLICATE_ORDER_ITEM_ID_IN_BATCH,ORDER_ITEM_ID,ITEM_ORD0329_2,Keep ranked winner; reject duplicate loser
BATCH_002,ORDER_ITEM,order_items_002.csv,424,ITEM_ORD0329_3,DUPLICATE,DUPLICATE_ORDER_ITEM_ID_IN_BATCH,ORDER_ITEM_ID,ITEM_ORD0329_3,Keep ranked winner; reject duplicate loser
BATCH_002,ORDER_ITEM,order_items_002.csv,425,ITEM_ORD0330_1,DUPLICATE,DUPLICATE_ORDER_ITEM_ID_IN_BATCH,ORDER_ITEM_ID,ITEM_ORD0330_1,Keep ranked winner; reject duplicate loser
BATCH_002,ORDER_ITEM,order_items_002.csv,426,ITEM_ORD0330_2,DUPLICATE,DUPLICATE_ORDER_ITEM_ID_IN_BATCH,ORDER_ITEM_ID,ITEM_ORD0330_2,Keep ranked winner; reject duplicate loser
BATCH_002,ORDER_ITEM,order_items_002.csv,427,ITEM_ORD0330_3,DUPLICATE,DUPLICATE_ORDER_ITEM_ID_IN_BATCH,ORDER_ITEM_ID,ITEM_ORD0330_3,Keep ranked winner; reject duplicate loser
BATCH_002,ORDER_ITEM,order_items_002.csv,428,ITEM_ORD0331_1,DUPLICATE,DUPLICATE_ORDER_ITEM_ID_IN_BATCH,ORDER_ITEM_ID,ITEM_ORD0331_1,Keep ranked winner; reject duplicate loser
BATCH_002,ORDER_ITEM,order_items_002.csv,429,ITEM_ORD0331_2,DUPLICATE,DUPLICATE_ORDER_ITEM_ID_IN_BATCH,ORDER_ITEM_ID,ITEM_ORD0331_2,Keep ranked winner; reject duplicate loser
BATCH_002,ORDER_ITEM,order_items_002.csv,430,ITEM_ORD0331_3,DUPLICATE,DUPLICATE_ORDER_ITEM_ID_IN_BATCH,ORDER_ITEM_ID,ITEM_ORD0331_3,Keep ranked winner; reject duplicate loser
*
Ÿ˜õŸ 78faf8c9aa77363ae5cf50ae43d83427
ß
2Datasets/DOCUMENTATION/order_year_distribution.csvEORDER_YEAR,ACCEPTED_ORDERS
2022,45
2023,75
2024,95
2025,110
2026,125
*
Ÿ˜õŸ ae156593fb999f3543707160e868014e
´
1Datasets/DOCUMENTATION/reprocessing_scenarios.csv…ENTITY,RECORDS,ORIGINAL_BATCH,DEPENDENCY_TYPE,MISSING_REFERENCE,RECORD_COUNT,EXPECTED_RESULT,EXPLANATION
ORDERS,ORD0311-ORD0315,BATCH_001,CUSTOMER_REFERENCE,CUST029-CUST033,5,RECOVERED_IN_BATCH_002,BATCH_002 adds these five customers
ORDER_ITEMS,15 item IDs linked to ORD0311-ORD0315,BATCH_001,ORDER_REFERENCE,ORD0311-ORD0315,15,RECOVERED_IN_BATCH_002,Orders become valid after customer references resolve
ORDER_ITEMS,12 item IDs linked to ORD0001-ORD0004,BATCH_001,PRODUCT_REFERENCE,PROD040-PROD043,12,RECOVERED_IN_BATCH_002,BATCH_002 adds PROD040-PROD055
ORDERS,ORD_FUTURE_001,BATCH_001,CUSTOMER_REFERENCE,CUST041,1,REMAINS_OPEN_FOR_BATCH_003,CUST041 intentionally absent from BATCH_001 and BATCH_002
ORDER_ITEMS,ITEM_FUTURE_001-003,BATCH_001,ORDER_REFERENCE,ORD_FUTURE_001,3,REMAINS_OPEN_FOR_BATCH_003,Future order itself remains pending
*
Ÿ˜õŸ c792f036e27a883cb983cc3017f43c20
‚
-Datasets/DOCUMENTATION/snapshot_scenarios.csvÑCUSTOMER_ID,INITIAL_BATCH,UPDATE_BATCH,CHANGE_DESCRIPTION,EXPECTED_SNAPSHOT_BEHAVIOUR
CUST001,BATCH_001,BATCH_002,CITY/STATE changed,NEW VERSION EXPECTED
CUST002,BATCH_001,BATCH_002,CITY/STATE changed,NEW VERSION EXPECTED
CUST003,BATCH_001,BATCH_002,CITY/STATE changed,NEW VERSION EXPECTED
CUST004,BATCH_001,BATCH_002,Name/email changed only; CITY/STATE unchanged,NO NEW VERSION EXPECTED
*
Ÿ˜õŸ 8b12b046eafd670d65334736225c369d
≠

6Datasets/DOCUMENTATION/validation_execution_report.csv∆	CHECK,STATUS,DETAIL
Exact raw file counts,PASS,8 source CSV row counts match the agreed manifest
Final accepted population,PASS,"40 customers, 55 products, 450 orders, 1,350 order items"
Three lines per accepted order,PASS,Every accepted order has exactly 3 unique item IDs
Accepted customer references,PASS,Every accepted order customer exists after Batch 002
Accepted product references,PASS,Every accepted item product exists after Batch 002
Accepted order references,PASS,Every accepted item order exists after Batch 002
Order date spread 2022-2026,PASS,"{2022: 45, 2023: 75, 2024: 95, 2025: 110, 2026: 125}"
Customer/order chronology,PASS,Registration precedes order; accepted update timestamp follows order and is not after 2026-12-20
Product launch/order chronology,PASS,Every accepted product launch date precedes its accepted item sale
Intentional rejection totals,PASS,59 invalid + 30 duplicate loser rows
Rejection register source row accuracy,PASS,"All 89 register entries point to the correct CSV row, business ID and value"
Financial reconciliation,PASS,450 accepted orders; zero differences beyond 0.01
B1 pending references,PASS,5 pending orders; 15 items waiting for orders; 12 items waiting for products
*
Ÿ˜õŸ b2446d83bb78dab97c159b5b720fdc54
˝
bEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/datetime/data_date_spine.csvkdate_day
2018-01-01
2018-01-02
2018-01-03
2018-01-04
2018-01-05
2018-01-06
2018-01-07
2018-01-08
2018-01-09*
Ÿ˜õŸ d72f002d65ffdb00c202d0bb2a4dddb6
ä@
YEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/etc/data_people.csvÄ?id,first_name,last_name,email,ip_address,created_at,is_active
1,Dame,Cluley,dcluley0@nih.gov,155.86.204.241,2017-02-07 09:48:26,false
2,Guy,Wittering,gwittering1@reddit.com,221.174.176.36,2017-08-08 00:37:53,false
3,Klement,Bucke,kbucke2@dedecms.com,167.94.85.199,2016-09-05 23:43:19,true
4,Roselia,Dallander,rdallander3@adobe.com,135.10.21.248,2016-08-11 00:00:11,false
5,Arly,Terzza,aterzza4@va.gov,219.66.192.10,2017-03-23 22:11:42,true
6,Arron,Siehard,asiehard5@ibm.com,116.211.108.88,2017-07-07 23:11:50,true
7,Debera,Petrazzi,dpetrazzi6@addthis.com,18.167.49.108,2017-11-12 04:34:50,false
8,Timi,Agget,tagget7@home.pl,170.171.78.217,2016-03-14 02:04:33,true
9,Ines,Brixey,ibrixey8@biblegateway.com,251.141.4.42,2017-10-01 16:41:21,false
10,Karlen,Eggleton,keggleton9@amazon.co.jp,100.179.149.224,2016-04-15 10:05:00,true
11,Hamish,Winfield,hwinfielda@squarespace.com,5.34.205.16,2017-12-29 22:44:52,true
12,Stanton,Tiron,stironb@rambler.ru,171.5.190.125,2017-01-20 23:31:15,true
13,Tyne,Elner,telnerc@jiathis.com,165.155.112.184,2017-06-12 23:42:54,false
14,Lita,Kitley,lkitleyd@gmpg.org,138.131.8.94,2018-01-25 15:03:51,false
15,Alan,Morsley,amorsleye@dell.com,5.81.121.91,2016-03-18 19:37:49,true
16,Erinn,Stokoe,estokoef@walmart.com,244.57.254.248,2017-02-23 22:51:09,true
17,Dela,Oxley,doxleyg@state.gov,163.86.24.94,2017-04-12 20:19:20,true
18,Daryle,Reeve,dreeveh@1und1.de,175.30.172.20,2017-07-09 20:46:10,false
19,Micah,Smitham,msmithami@techcrunch.com,164.75.157.186,2016-02-25 16:17:57,true
20,Bernice,Van der Velde,bvanderveldej@i2i.jp,141.99.132.98,2017-07-28 23:31:24,false
21,Odo,Janacek,ojanacekk@redcross.org,50.195.72.49,2017-05-01 05:59:30,false
22,Lyndsey,Exter,lexterl@scribd.com,244.5.43.160,2017-02-13 11:32:04,false
23,Correy,Brash,cbrashm@loc.gov,233.67.52.95,2018-02-27 05:26:29,false
24,Lyle,Josilevich,ljosilevichn@rambler.ru,99.16.127.176,2016-08-06 03:37:03,false
25,Skip,Castiello,scastielloo@rambler.ru,118.174.3.50,2016-06-07 23:32:19,true
26,Philbert,Daltry,pdaltryp@tamu.edu,181.93.127.23,2016-08-16 12:52:52,true
27,Addie,Sikora,asikoraq@theatlantic.com,120.33.67.44,2016-09-01 12:45:37,true
28,Sibyl,Songist,ssongistr@noaa.gov,151.85.172.142,2016-02-11 01:14:50,false
29,Eyde,Dankersley,edankersleys@illinois.edu,147.170.154.132,2017-08-09 18:14:00,false
30,Dion,Pessler,dpesslert@reverbnation.com,51.92.202.203,2017-01-30 02:05:47,true
31,Rodd,Huntly,rhuntlyu@google.ru,82.198.158.0,2016-04-22 06:44:15,false
32,Inness,Cartmer,icartmerv@tripod.com,44.147.127.200,2017-03-11 12:03:56,false
33,Blakeley,Figgins,bfigginsw@ebay.co.uk,116.54.91.30,2016-05-28 14:25:49,true
34,Yancey,Leeburne,yleeburnex@people.com.cn,8.44.104.205,2016-08-09 03:15:02,false
35,Gustavus,Kemp,gkempy@sourceforge.net,101.126.34.176,2018-02-02 12:15:57,true
36,Annabela,Ardron,aardronz@slideshare.net,135.255.20.212,2017-10-29 03:13:03,true
37,Allister,Janota,ajanota10@yahoo.com,41.139.90.112,2016-09-19 04:21:50,true
38,Yoko,McBryde,ymcbryde11@weather.com,124.17.222.132,2016-08-21 14:32:04,false
39,Aprilette,Colebeck,acolebeck12@elegantthemes.com,14.62.14.45,2017-04-04 04:47:31,true
40,Oralia,Marklew,omarklew13@cnet.com,108.161.10.231,2017-12-29 23:15:15,true
41,Vi,Bryde,vbryde14@harvard.edu,20.91.132.215,2017-12-01 21:02:36,false
42,Koren,Emmanueli,kemmanueli15@fotki.com,151.86.146.63,2016-11-10 22:36:05,true
43,Corrie,Pendry,cpendry16@technorati.com,78.110.104.252,2017-11-22 07:57:23,true
44,Berton,Jakovijevic,bjakovijevic17@themeforest.net,243.201.191.244,2017-12-22 20:30:37,false
45,Ahmad,Lawerence,alawerence18@bluehost.com,234.146.69.92,2017-07-07 17:37:17,true
46,Walther,Mardee,wmardee19@sciencedirect.com,86.10.226.173,2016-06-23 09:20:51,false
47,Raynor,Reignolds,rreignolds1a@github.com,192.159.109.53,2016-04-19 13:32:00,false
48,Dom,Brodhead,dbrodhead1b@ed.gov,13.193.83.80,2016-09-24 03:16:43,false
49,Patton,Marrett,pmarrett1c@sourceforge.net,73.142.143.198,2016-06-02 19:20:48,true
50,Murielle,Reina,mreina1d@washington.edu,88.67.241.169,2017-10-01 01:56:52,true
51,Markos,Zylberdik,mzylberdik1e@ask.com,169.62.233.37,2017-03-23 19:40:19,true
52,Dorisa,Gosalvez,dgosalvez1f@mit.edu,10.111.156.111,2016-02-24 12:37:30,true
53,Amata,Moar,amoar1g@tinypic.com,214.241.229.183,2016-05-22 05:04:06,true
54,Graehme,Finnigan,gfinnigan1h@trellian.com,229.14.230.4,2016-12-27 00:49:18,true
55,Tanya,Sheers,tsheers1i@house.gov,43.212.37.134,2018-02-04 05:17:30,true
56,Germain,Beavers,gbeavers1j@hexun.com,91.219.240.74,2017-01-26 23:03:39,false
57,Emmye,Cerie,ecerie1k@independent.co.uk,58.183.233.79,2017-04-30 14:13:31,true
58,Reese,Glaisner,rglaisner1l@dropbox.com,63.181.9.68,2016-07-29 05:49:41,true
59,Christie,Phlippsen,cphlippsen1m@ucoz.ru,236.91.248.168,2017-07-07 12:37:10,false
60,Anthia,Tolland,atolland1n@hibu.com,124.60.13.101,2016-02-06 14:38:37,true
61,Annamarie,Pipworth,apipworth1o@ftc.gov,53.219.191.107,2017-06-13 08:29:04,true
62,Price,O'Gready,pogready1p@theatlantic.com,131.188.180.57,2016-09-28 08:44:38,false
63,Sergei,Cicero,scicero1q@telegraph.co.uk,100.97.16.84,2017-10-02 15:58:45,false
64,Dolorita,Lilion,dlilion1r@vimeo.com,150.43.252.51,2017-09-06 12:39:46,true
65,Perrine,Peetermann,ppeetermann1s@fema.gov,93.27.202.229,2017-07-08 08:49:37,false
66,Frieda,Gemelli,fgemelli1t@altervista.org,20.21.177.102,2016-04-18 05:58:59,false
67,Webster,Tully,wtully1u@nba.com,61.55.62.136,2016-02-18 11:01:23,true
68,Clara,Dadd,cdadd1v@rakuten.co.jp,67.84.203.36,2017-06-10 22:20:50,false
69,Gardener,Clarkin,gclarkin1w@bbc.co.uk,211.175.17.92,2017-11-27 23:33:42,true
70,Doll,Celez,dcelez1x@imdb.com,65.124.34.165,2017-01-03 06:40:44,true
71,Willy,Remnant,wremnant1y@nasa.gov,183.190.219.35,2017-05-27 11:05:47,false
72,Felicle,Scoterbosh,fscoterbosh1z@macromedia.com,12.103.23.230,2017-05-04 05:22:27,true
73,Egan,Ryland,eryland20@t.co,227.35.15.147,2016-06-09 11:50:39,true
74,Donny,Clissold,dclissold21@yellowpages.com,210.51.117.212,2016-03-08 22:48:18,true
75,Gwyneth,Brash,gbrash22@vistaprint.com,30.243.157.153,2016-01-23 17:11:17,true
76,Mervin,Woolis,mwoolis23@elegantthemes.com,52.171.162.135,2017-06-17 15:36:58,false
77,Alicea,Mewton,amewton24@com.com,236.53.172.152,2017-12-21 10:35:45,true
78,Whittaker,Biaggiotti,wbiaggiotti25@patch.com,85.219.77.207,2017-12-27 09:25:13,true
79,Teddie,Matevushev,tmatevushev26@nsw.gov.au,121.24.14.214,2017-12-09 16:30:35,false
80,Mal,Mc Gee,mmcgee27@eventbrite.com,85.138.92.81,2016-01-14 03:02:43,true
81,Teressa,Lourenco,tlourenco28@zdnet.com,33.2.78.199,2016-03-17 02:29:47,false
82,Willabella,Danelutti,wdanelutti29@ted.com,221.78.224.255,2016-03-06 14:34:53,true
83,Samaria,Hessle,shessle2a@surveymonkey.com,216.8.59.131,2017-03-30 11:02:45,true
84,Ruperto,Staite,rstaite2b@wikispaces.com,79.47.189.125,2017-08-23 22:09:19,true
85,Ashlee,Scotsbrook,ascotsbrook2c@trellian.com,91.104.127.195,2017-10-02 15:01:49,false
86,Godfry,Lawson,glawson2d@seesaa.net,241.54.44.84,2016-04-03 04:42:19,false
87,Rose,Lathleiffure,rlathleiffure2e@instagram.com,21.172.211.218,2016-05-11 04:37:44,true
88,Ricky,Helwig,rhelwig2f@sciencedirect.com,130.213.100.214,2017-12-02 11:58:19,true
89,Hersh,Castleman,hcastleman2g@mediafire.com,196.170.63.20,2016-11-06 15:18:34,false
90,Upton,Midghall,umidghall2h@wordpress.org,29.108.156.94,2017-03-24 03:48:22,true
91,Devi,Lowmass,dlowmass2i@parallels.com,243.189.157.74,2016-07-31 13:35:43,true
92,Cherry,Goldstein,cgoldstein2j@delicious.com,21.78.25.159,2016-06-02 22:19:13,true
93,Alfy,Yakubovics,ayakubovics2k@bigcartel.com,29.28.179.184,2016-10-13 08:03:28,true
94,Ambrosi,Martinyuk,amartinyuk2l@163.com,1.42.244.146,2016-01-24 23:02:40,false
95,Daniel,Duly,dduly2m@engadget.com,74.32.138.66,2017-03-26 09:02:19,false
96,Hazlett,Oakton,hoakton2n@booking.com,248.196.158.127,2016-11-01 10:55:45,true
97,Vivienne,Millery,vmillery2o@nyu.edu,99.21.99.255,2016-04-19 15:25:08,true
98,Glynda,Kupper,gkupper2p@yahoo.co.jp,89.13.224.249,2016-04-05 07:01:28,false
99,Pavlov,MacDwyer,pmacdwyer2q@netvibes.com,147.162.14.191,2018-02-10 06:57:45,true
100,Fonzie,Filip,ffilip2r@tripadvisor.com,244.178.118.180,2016-11-18 00:09:42,false
*
Ÿ˜õŸ d3d77f198fe74a23d319dd2ea2cb6d46
ÿ
_Ecommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/geo/data_haversine_km.csvIlat_1,lon_1,lat_2,lon_2,output
48.864716,2.349014,52.379189,4.899431,430
*
Ÿ˜õŸ c6bccdeaa76d1ef7ddecc9a0a886ba74
±
rEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/schema_tests/data_cardinality_equality_a.csvsame_name
1
2
3*
Ÿ˜õŸ 492716abd6a92074fcec9090b113d65b
∆
rEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/schema_tests/data_cardinality_equality_b.csv$same_name,different_name
1,2
2,3
3,1*
Ÿ˜õŸ 19792134a76119883715971bdd66b69e
“
oEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/schema_tests/data_not_null_proportion.csv3point_5,point_9
1,1
,2
,3
4,4
5,5
6,6
,7
,8
,
10,10*
Ÿ˜õŸ fc8d0efdabca793a8b79595866dfa597
ß
oEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/schema_tests/data_test_accepted_range.csvid
-1
11*
Ÿ˜õŸ 6a7adc7c17964b470791f81d577c330a
∞
mEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/schema_tests/data_test_at_least_one.csvfield,value
a,1
b,
*
Ÿ˜õŸ d9f4823864babf92a23e66768a76b67e
¿
xEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/schema_tests/data_test_equal_rowcount_groups_a.csvgroup_col,field
x,1
y,1
*
Ÿ˜õŸ 5598a7feaddf876e1cf991f855264d19
º
xEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/schema_tests/data_test_equal_rowcount_groups_b.csvgroup_col,field
z,1
*
Ÿ˜õŸ 7f02a3c5db13904e0fe651c2db7d4ea0
«
}Ecommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/schema_tests/data_test_equal_rowcount_null_groups_a.csvgroup_col,field
,1
,2
x,1
*
Ÿ˜õŸ 54ec8bb82a70504ac8eb1be7a83be5cb
«
}Ecommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/schema_tests/data_test_equal_rowcount_null_groups_b.csvgroup_col,field
,1
,2
x,1
*
Ÿ˜õŸ 9b89bf300f588e148d8c64429260046e
«
ÇEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/schema_tests/data_test_equal_rowcount_null_groups_only_b.csvgroup_col,field
x,1
*
Ÿ˜õŸ 93a49adb38a62a05800c083c6bd39c6e
ø
kEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/schema_tests/data_test_equality_a.csv$col_a,col_b,col_c
1,1,3
1,2,1
2,3,3
*
Ÿ˜õŸ 8127ddf67b61802e01545a52dbc20d32
ø
kEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/schema_tests/data_test_equality_b.csv$col_a,col_b,col_c
1,1,2
1,2,2
2,3,2
*
Ÿ˜õŸ f9a9a6e134c4942c549f31d62215cd4b
ì
rEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/schema_tests/data_test_equality_floats_b.csvid,float_number
05ac09c4-f947-45a8-8c14-88f430f8b294,62.3888187
cfae9054-940b-42a1-84d4-052daae6194f,81.2511657
6029501d-c274-49f2-a69d-4c75a3d9931d,23.3959676
c653e520-df81-4a5f-b44b-bb1b4c1b7846,72.2100842
59caed0d-53d6-473c-a88c-3726c7693f05,68.6029435
b441f6a0-ce7f-4ad9-b96b-b41d73a94ae7,72.7861426
26491840-bfd4-4496-9ca9-ad9220a2de47,35.3662224
b4f233ce-a494-4bb6-9cf2-73bb6854e58a,89.1524681
11c979b7-2661-4375-8143-7c9b54b90627,19.5755432
a8057f73-312e-48e6-b344-f4a510a2c4a8,22.9237048
*
Ÿ˜õŸ 27afae2a150ab386086bf7ba6b256fa1
π
zEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/schema_tests/data_test_equality_floats_columns_b.csvéid,float_number,to_ignore
05ac09c4-f947-45a8-8c14-88f430f8b294,62.3888186,b
cfae9054-940b-42a1-84d4-052daae6194f,81.2511656,b
6029501d-c274-49f2-a69d-4c75a3d9931d,23.3959675,b
c653e520-df81-4a5f-b44b-bb1b4c1b7846,72.2100841,b
59caed0d-53d6-473c-a88c-3726c7693f05,68.6029434,b
b441f6a0-ce7f-4ad9-b96b-b41d73a94ae7,72.7861425,b
26491840-bfd4-4496-9ca9-ad9220a2de47,35.3662223,b
b4f233ce-a494-4bb6-9cf2-73bb6854e58a,89.1524680,b
11c979b7-2661-4375-8143-7c9b54b90627,19.5755431,b
a8057f73-312e-48e6-b344-f4a510a2c4a8,22.9237047,b
*
Ÿ˜õŸ 3d58849b6c15125adefd2cda17805541
ø
sEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/schema_tests/data_test_expression_is_true.csvcol_a,col_b
0,1
1,0
0.5,0.5
*
Ÿ˜õŸ e4de4e29405a89e39d2c288aa717df24
≈
~Ecommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/schema_tests/data_test_fewer_rows_than_null_groups_a.csvgroup_col,field
,1
x,1
*
Ÿ˜õŸ 142452723a0658efec5b038b6e5cdc90
Ã
~Ecommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/schema_tests/data_test_fewer_rows_than_null_groups_b.csvgroup_col,field
,1
,2
x,1
x,2
*
Ÿ˜õŸ 4c96a8cac60f50692f52292518906fa9
œ
ÑEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/schema_tests/data_test_fewer_rows_than_null_groups_equal_a.csvgroup_col,field
,1
,2
x,1
*
Ÿ˜õŸ 1d190b78ba4ae7d19d02c1a648f98f52
Ã
ÉEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/schema_tests/data_test_fewer_rows_than_null_groups_only_b.csvgroup_col,field
x,1
x,2
*
Ÿ˜õŸ 3cc3168dc73b3fbe98057e67b3ac4583
¿
xEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/schema_tests/data_test_fewer_rows_than_table_1.csvcol_a,field
1,1
1,2
1,3
*
Ÿ˜õŸ 8a8597c1486b771962c53b74146ee049
ƒ
xEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/schema_tests/data_test_fewer_rows_than_table_2.csvcol_a,field
1,1
1,2
1,3
1,4
*
Ÿ˜õŸ dde272f714ba670f3e8bddc0fa48d722
é
êEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/schema_tests/data_test_mutually_exclusive_ranges_with_gaps_zero_length.csvÃsubscription_id,valid_from,valid_to
3,2020-05-06,2020-05-07
3,2020-05-08,2020-05-10
3,2020-05-08,2020-05-08
3,2020-05-12,2020-05-15
4,2020-06-06,2020-06-07
4,2020-06-08,2020-06-08
4,2020-06-09,2020-06-10
*
Ÿ˜õŸ 6eeac3f6aa334c3cfc16459a5895a512
‘
tEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/schema_tests/data_test_not_accepted_values.csv0id,city
1,Barcelona
2,London
3,Paris
4,New York
*
Ÿ˜õŸ 2e0f8bdcbc4dfebf72f78b3a1e2a2b3d
µ
|Ecommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/schema_tests/data_test_relationships_where_table_2.csv	id
1
2
4
*
Ÿ˜õŸ bb58e7d08458a378a368acf5957eef7a
˜
vEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/schema_tests/data_test_sequential_timestamps.csvQmy_timestamp
2021-01-01 00:00
2021-01-01 01:00
2021-01-01 02:00
2021-01-01 03:00
*
Ÿ˜õŸ 8d10b62dab3d3d31b56a141f31a3d025
Œ
rEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/schema_tests/data_test_sequential_values.csv,col_a,my_even_sequence
1,2
1,4
1,6
2,8
2,10
*
Ÿ˜õŸ d14ec3e85b03175572536c8ef757010f
Ã
yEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/schema_tests/data_unique_combination_of_columns.csv¢month,product,revenue
2019-01-01,jaffle,500
2019-01-01,lamington,100
2019-01-01,pavlova,600
2019-02-01,jaffle,300
2019-02-01,lamington,300
2019-02-01,pavlova,400
*
Ÿ˜õŸ c3a0485cb4a3d850ed03756c0b9168c0
¿
^Ecommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/sql/data_deduplicate.csv2user_id,event,version
1,play,1
1,play,2
2,pause,1
*
Ÿ˜õŸ 45ace310fb75d5e424fa5daba6209431
∂
gEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/sql/data_deduplicate_expected.csvuser_id,event,version
1,play,2
*
Ÿ˜õŸ 11a797b0d770295838d38bc365a6feea
Ø
bEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/sql/data_events_20180101.csvuser_id,event
1,play
2,pause
*
Ÿ˜õŸ 97848496ee22d5a3ab0f135512c1254c
Ø
bEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/sql/data_events_20180102.csvuser_id,event
3,play
4,pause
*
Ÿ˜õŸ 82c3a035d1832c20fa9cf48a58cb7920
Ø
bEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/sql/data_events_20180103.csvuser_id,event
5,play
6,pause
*
Ÿ˜õŸ 4c43d47edff78c3cc4cb17af0c043024
»
oEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/sql/data_filtered_columns_in_relation.csv)field_1,field_2,field_3
a,b,c
d,e,f
g,h,i*
Ÿ˜õŸ 93343b932c6e633d4e257ad8cea7430c
ª
xEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/sql/data_filtered_columns_in_relation_expected.csvfield_2,field_3
h,i*
Ÿ˜õŸ 6f551d915380bd0751515e117dc1b7dc
∏
bEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/sql/data_generate_series.csv&generated_number
1
2
3
4
5
6
7
8
9
10
*
Ÿ˜õŸ d3d57aa184ba2a8dbc39fe6025b056c0
˚
iEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/sql/data_generate_surrogate_key.csv·column_1,column_2,column_3,expected_column_1_only,expected_all_columns
a,b,c,0cc175b9c0f1b6a831c399e269772661,7b193b3d33184464106f41ddf733783b
a,,c,0cc175b9c0f1b6a831c399e269772661,4f32a73dc87b7bbb7a654d8898d58c7e
,,c,f14cc5cdce0420f4a5a6b6d9d7b85f39,d9c538b129f1a3ad6ecfe55345c32a05
,,,f14cc5cdce0420f4a5a6b6d9d7b85f39,2fa5491950d66d153d23cfbcfea4e164
*
Ÿ˜õŸ 24f85812857b6bd4f208458879ac3413
∞
dEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/sql/data_get_column_values.csvfield
a
b
c
d
e
f
g
g
g
g
g
*
Ÿ˜õŸ ba9e8312c557bbd7e0e6614a9ffb49df
∏
lEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/sql/data_get_column_values_dropped.csvfield
a
b
c
d
e
f
g
g
g
g
g
*
Ÿ˜õŸ 7df4e1eea1ca005fc242dff544269382
˚
jEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/sql/data_get_column_values_where.csvafield,condition
a,left
b,right
c,left
d,right
e,left
f,right
g,left
g,right
g,left
g,right
g,left*
Ÿ˜õŸ 06a4169da6af3a45927a1394289b3272
∆
lEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/sql/data_get_query_results_as_dict.csv*col_1,col_2,col_3
1,a,True
2,b,False
3,c,
*
Ÿ˜õŸ fd0b109375729018a4283a5269b222ef
¿
bEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/sql/data_nullcheck_table.csv.field_1,field_2,field_3
a,'',1
'',b,2
'','',3
*
Ÿ˜õŸ f67f1e74020e2d6dccf731a69892c4da
Æ
XEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/sql/data_pivot.csv&size,color
S,red
S,blue
S,blue's
M,red*
Ÿ˜õŸ f364c20902d60e2f79bc4304a2b12333
™
aEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/sql/data_pivot_expected.csvsize,red,blue
S,1,1
M,1,0*
Ÿ˜õŸ db1aea2136964de9822c8468c7791fa6
ø
lEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/sql/data_pivot_expected_apostrophe.csv#size,red,blue,blues
S,1,1,1
M,1,0,0*
Ÿ˜õŸ f13d957b37df45bcdc78d4198589e10a
∆
[Ecommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/sql/data_safe_add.csv;field_1,field_2,field_3,expected
1,2,3,6
1,,3,4
,,2,2
,,,0
*
Ÿ˜õŸ f3e9f0e29774088b9372449d9db957bc
–
^Ecommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/sql/data_safe_divide.csvBnumerator,denominator,output
6,0,
10,5,2
,,
,0,
17,,
0,,
,9,
0,5,0*
Ÿ˜õŸ 79cf0ffc6f9ba6345b0cfe2be7196f49
˘
tEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/sql/data_safe_divide_numerator_expressions.csvUnumerator_1,numerator_2,denominator,output
0,5,9,0
2,3,0,
0,0,0,
3,4,,
,6,14,
2,5,2,5*
Ÿ˜õŸ f01d0f8a9cbb6193873208741352da67
Ã
`Ecommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/sql/data_safe_subtract.csv<field_1,field_2,field_3,expected
3,2,1,0
4,,3,1
,,2,-2
,,,0
*
Ÿ˜õŸ b237e01712dd7340305458e8f7296149
±
WEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/sql/data_star.csv*field_1,field_2,field_3
a,b,c
d,e,f
g,h,i
*
Ÿ˜õŸ a9d7a7aced3c6908779dd3b93b11e9e1
‚
KEcommerce_analytics_dbt/tests/orders/assert_orders_quarantine_integrity.sqlÊ-- A pending order must not remain OPEN after that exact source row
-- has been successfully inserted into Silver. Match source identity,
-- not ORDER_ID alone, because duplicate rows legitimately share ORDER_ID.

SELECT
    q.ORDER_ID,
    q.REJECTION_TYPE,
    q.REJECT_REASON,
    q.QUARANTINE_STATUS,
    'OPEN_PENDING_SOURCE_ROW_ALREADY_IN_SILVER' AS ISSUE
FROM {{ ref('quarantine_orders') }} q
INNER JOIN {{ ref('silver_orders') }} s
    ON q.BATCH_ID = s.BATCH_ID
   AND q.SOURCE_FILE_NAME = s.SOURCE_FILE_NAME
   AND q.SOURCE_ROW_NUMBER = s.SOURCE_ROW_NUMBER
   AND q.INGESTION_RUN_ID = s.INGESTION_RUN_ID
WHERE q.QUARANTINE_STATUS = 'OPEN'
  AND q.VALIDATION_STATUS = 'PENDING_REFERENCE'
  AND q.REJECTION_TYPE = 'PENDING_REFERENCE'
*
€˜õŸ d8f2996233c4f960d95b8a3b70d85d20
Œ
REcommerce_analytics_dbt/tests/orders/assert_orders_quarantine_status_integrity.sqlÀ-- Invalid and duplicate orders are terminal rejections.
-- Pending-reference orders may be OPEN or RESOLVED only.

SELECT
    ORDER_ID,
    REJECTION_TYPE,
    REJECT_REASON,
    QUARANTINE_STATUS
FROM {{ ref('quarantine_orders') }}
WHERE
       (
           REJECTION_TYPE IN ('INVALID', 'DUPLICATE')
           AND COALESCE(QUARANTINE_STATUS, '') <> 'CLOSED'
       )
    OR (
           REJECTION_TYPE = 'PENDING_REFERENCE'
           AND COALESCE(QUARANTINE_STATUS, '') NOT IN ('OPEN', 'RESOLVED')
       )
    OR REJECTION_TYPE NOT IN ('INVALID', 'DUPLICATE', 'PENDING_REFERENCE')
*
€˜õŸ 0c09a4679941a8618c11833baa1882fb
‘
JEcommerce_analytics_dbt/tests/product/assert_product_optional_defaults.sqlŸ
SELECT
    PRODUCT_ID,
    BRAND,
    SUB_CATEGORY,
    WARRANTY_MONTHS
FROM {{ ref('silver_products') }}
WHERE
       BRAND IS NULL
    OR TRIM(BRAND) = ''
    OR SUB_CATEGORY IS NULL
    OR TRIM(SUB_CATEGORY) = ''
*
€˜õŸ 0aecd079eb4a548ec540acb309d299e8
ã
HEcommerce_analytics_dbt/tests/product/assert_product_price_integrity.sqlí
SELECT
    PRODUCT_ID,
    COST_PRICE,
    SELLING_PRICE
FROM {{ ref('silver_products') }}
WHERE
       COST_PRICE < 0
    OR SELLING_PRICE <= 0
*
€˜õŸ e2053c143a4fda057030ae7c9ae7fa7a
∆
MEcommerce_analytics_dbt/tests/product/assert_product_quarantine_integrity.sql»-- Invalid and duplicate products are terminal rejections.
-- They must never be OPEN or marked RESOLVED.

SELECT
    PRODUCT_ID,
    QUARANTINE_STATUS,
    REJECTION_TYPE,
    REJECT_REASON
FROM {{ ref('quarantine_products') }}
WHERE REJECTION_TYPE IN ('INVALID', 'DUPLICATE')
  AND COALESCE(QUARANTINE_STATUS, '') <> 'CLOSED'
*
€˜õŸ 775771b3aa4bd104c4228bbfbc83745f
Ω
NEcommerce_analytics_dbt/tests/product/assert_product_silver_business_rules.sqlæ
SELECT
    PRODUCT_ID,
    PRODUCT_NAME,
    CATEGORY,
    COST_PRICE,
    SELLING_PRICE,
    LAUNCH_DATE,
    LAST_UPDATED_AT
FROM {{ ref('silver_products') }}
WHERE
       PRODUCT_ID IS NULL
    OR TRIM(PRODUCT_ID) = ''
    OR PRODUCT_NAME IS NULL
    OR TRIM(PRODUCT_NAME) = ''
    OR CATEGORY IS NULL
    OR TRIM(CATEGORY) = ''
    OR COST_PRICE IS NULL
    OR SELLING_PRICE IS NULL
    OR LAUNCH_DATE IS NULL
    OR LAST_UPDATED_AT IS NULL
*
€˜õŸ 4b9d5c08cb4bd565a58fbe096f95d289
ä
SEcommerce_analytics_dbt/tests/product/assert_product_silver_gold_reconciliation.sqlÜ
WITH silver_products AS (
    SELECT PRODUCT_ID
    FROM {{ ref('silver_products') }}
),

gold_products AS (
    SELECT PRODUCT_ID
    FROM {{ ref('dim_product') }}
)

SELECT
    'MISSING_IN_GOLD' AS ISSUE,
    s.PRODUCT_ID
FROM silver_products s
LEFT JOIN gold_products g
    ON s.PRODUCT_ID = g.PRODUCT_ID
WHERE g.PRODUCT_ID IS NULL

UNION ALL

SELECT
    'UNEXPECTED_IN_GOLD' AS ISSUE,
    g.PRODUCT_ID
FROM gold_products g
LEFT JOIN silver_products s
    ON g.PRODUCT_ID = s.PRODUCT_ID
WHERE s.PRODUCT_ID IS NULL
*
€˜õŸ 848cc08260c456e8ac66012fa170923c
ô
KEcommerce_analytics_dbt/tests/product/assert_product_warranty_integrity.sqlù
SELECT
    PRODUCT_ID,
    WARRANTY_MONTHS
FROM {{ ref('silver_products') }}
WHERE
    WARRANTY_MONTHS < 0
    OR WARRANTY_MONTHS <> FLOOR(WARRANTY_MONTHS)
*
€˜õŸ 9c71d0a3bfcb69dd73afe2e3fec38343
˜$
&Snowflakes/01_create_bronze_tables.sql†$/*=============================================================================
  E-COMMERCE ANALYTICS
  SCRIPT 01: CREATE BRONZE RAW TABLES

  Infrastructure follows the already-executed E_setup.ipynb:
    Database : ECOMMERCE_ANALYTICS_DB
    Schema   : BRONZE
    Warehouse: E_COMMERCE_ANALYTICS_WH

  Design:
    - Preserve source business values as VARCHAR in the raw landing layer.
    - Add metadata required for batch lineage and orchestration.
    - Do not perform business transformations or deduplication in Bronze.
=============================================================================*/

USE WAREHOUSE E_COMMERCE_ANALYTICS_WH;
USE DATABASE ECOMMERCE_ANALYTICS_DB;
USE SCHEMA BRONZE;

-- 1. Raw Customers
CREATE TABLE IF NOT EXISTS ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_CUSTOMERS (
    CUSTOMER_ID                 VARCHAR(100),
    CUSTOMER_NAME               VARCHAR(500),
    GENDER                      VARCHAR(100),
    DATE_OF_BIRTH                VARCHAR(100),
    EMAIL                       VARCHAR(500),
    CITY                        VARCHAR(250),
    STATE                       VARCHAR(250),
    POSTAL_CODE                 VARCHAR(100),
    REGISTRATION_DATE           VARCHAR(100),
    PREFERRED_PAYMENT_METHOD    VARCHAR(250),
    LAST_UPDATED_AT             VARCHAR(100),

    -- Ingestion metadata
    BATCH_ID                    VARCHAR(50),
    SOURCE_FILE_NAME            VARCHAR(500),
    LOADED_AT                   TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    SOURCE_ROW_NUMBER           NUMBER(38,0),
    INGESTION_RUN_ID             VARCHAR(100)
);

-- 2. Raw Products
CREATE TABLE IF NOT EXISTS ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_PRODUCTS (
    PRODUCT_ID                  VARCHAR(100),
    PRODUCT_NAME                VARCHAR(500),
    BRAND                       VARCHAR(250),
    CATEGORY                    VARCHAR(250),
    SUB_CATEGORY                VARCHAR(250),
    COST_PRICE                  VARCHAR(100),
    SELLING_PRICE               VARCHAR(100),
    LAUNCH_DATE                 VARCHAR(100),
    WARRANTY_MONTHS             VARCHAR(100),
    LAST_UPDATED_AT             VARCHAR(100),

    -- Ingestion metadata
    BATCH_ID                    VARCHAR(50),
    SOURCE_FILE_NAME            VARCHAR(500),
    LOADED_AT                   TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    SOURCE_ROW_NUMBER           NUMBER(38,0),
    INGESTION_RUN_ID             VARCHAR(100)
);

-- 3. Raw Orders
CREATE TABLE IF NOT EXISTS ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_ORDERS (
    ORDER_ID                    VARCHAR(100),
    CUSTOMER_ID                 VARCHAR(100),
    ORDER_DATE                  VARCHAR(100),
    ORDER_STATUS                VARCHAR(150),
    PAYMENT_STATUS              VARCHAR(150),
    PAYMENT_METHOD              VARCHAR(250),
    SHIPPING_CITY               VARCHAR(250),
    SHIPPING_STATE              VARCHAR(250),
    SHIPPING_POSTAL_CODE        VARCHAR(100),
    SHIPPING_FEE                VARCHAR(100),
    DISCOUNT_AMOUNT             VARCHAR(100),
    ORDER_CHANNEL               VARCHAR(150),
    TAX_AMOUNT                  VARCHAR(100),
    TOTAL_ORDER_AMOUNT          VARCHAR(100),
    CURRENCY_CODE               VARCHAR(20),
    ORDER_UPDATED_AT            VARCHAR(100),

    -- Ingestion metadata
    BATCH_ID                    VARCHAR(50),
    SOURCE_FILE_NAME            VARCHAR(500),
    LOADED_AT                   TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    SOURCE_ROW_NUMBER           NUMBER(38,0),
    INGESTION_RUN_ID             VARCHAR(100)
);

-- 4. Raw Order Items
CREATE TABLE IF NOT EXISTS ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_ORDER_ITEMS (
    ORDER_ITEM_ID               VARCHAR(100),
    ORDER_ID                    VARCHAR(100),
    PRODUCT_ID                  VARCHAR(100),
    QUANTITY                    VARCHAR(100),
    UNIT_PRICE                  VARCHAR(100),
    ITEM_DISCOUNT               VARCHAR(100),
    ITEM_TAX                    VARCHAR(100),

    -- Ingestion metadata
    BATCH_ID                    VARCHAR(50),
    SOURCE_FILE_NAME            VARCHAR(500),
    LOADED_AT                   TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    SOURCE_ROW_NUMBER           NUMBER(38,0),
    INGESTION_RUN_ID             VARCHAR(100)
);

-- 5. Verify the four raw tables were created.
SHOW TABLES IN SCHEMA ECOMMERCE_ANALYTICS_DB.BRONZE;

-- 6. Inspect table definitions (run individually if preferred).
DESC TABLE ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_CUSTOMERS;
DESC TABLE ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_PRODUCTS;
DESC TABLE ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_ORDERS;
DESC TABLE ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_ORDER_ITEMS;
*
€˜õŸ a818bd9b2d732fe96561d65389397dca
ò
*Snowflakes/02_create_ingestion_control.sqlΩ/*=============================================================================
  E-COMMERCE ANALYTICS
  SCRIPT 02: CREATE BRONZE INGESTION CONTROL TABLES

  Uses the infrastructure created by E_setup.ipynb:
    Database : ECOMMERCE_ANALYTICS_DB
    Warehouse: E_COMMERCE_ANALYTICS_WH
    Schema   : BRONZE

  Control design:
    - FILE_LOAD_LOG stores one row per file-load attempt (history is retained).
    - BATCH_CONTROL stores the current orchestration state for one batch.
    - Logical keys are documented; Snowflake standard-table PK/UK constraints
      are informational and are not relied on for enforcement.
=============================================================================*/

USE WAREHOUSE E_COMMERCE_ANALYTICS_WH;
USE DATABASE ECOMMERCE_ANALYTICS_DB;
USE SCHEMA BRONZE;

-- ---------------------------------------------------------------------------
-- 1. File-level execution history.
--    One row per attempt, so retries do not overwrite prior failures.
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG (
    LOAD_ATTEMPT_ID       VARCHAR(100)  NOT NULL,
    BATCH_ID              VARCHAR(50)   NOT NULL,
    SOURCE_NAME           VARCHAR(50)   NOT NULL,
    FILE_NAME             VARCHAR(500)  NOT NULL,
    STAGE_NAME            VARCHAR(250)  NOT NULL,

    LOAD_STATUS           VARCHAR(30)   NOT NULL,
    ROWS_PARSED           NUMBER(38,0),
    ROWS_LOADED           NUMBER(38,0),

    QUERY_ID              VARCHAR(100),
    ERROR_CODE            VARCHAR(100),
    ERROR_STATE           VARCHAR(100),
    ERROR_MESSAGE         VARCHAR(5000),

    STARTED_AT            TIMESTAMP_NTZ NOT NULL DEFAULT CURRENT_TIMESTAMP(),
    COMPLETED_AT          TIMESTAMP_NTZ,
    CREATED_AT            TIMESTAMP_NTZ NOT NULL DEFAULT CURRENT_TIMESTAMP()
);

-- ---------------------------------------------------------------------------
-- 2. Batch-level orchestration state.
--    One logical row per BATCH_ID. The controller will MERGE/update this row.
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL (
    BATCH_ID              VARCHAR(50)   NOT NULL,
    BATCH_STATUS          VARCHAR(40)   NOT NULL,

    CUSTOMER_STATUS       VARCHAR(30)   NOT NULL DEFAULT 'PENDING',
    PRODUCT_STATUS        VARCHAR(30)   NOT NULL DEFAULT 'PENDING',
    ORDER_STATUS          VARCHAR(30)   NOT NULL DEFAULT 'PENDING',
    ORDER_ITEM_STATUS     VARCHAR(30)   NOT NULL DEFAULT 'PENDING',

    INGESTION_RUN_ID      VARCHAR(100),
    STARTED_AT            TIMESTAMP_NTZ,
    COMPLETED_AT          TIMESTAMP_NTZ,
    LAST_ERROR_MESSAGE    VARCHAR(5000),

    CREATED_AT            TIMESTAMP_NTZ NOT NULL DEFAULT CURRENT_TIMESTAMP(),
    UPDATED_AT            TIMESTAMP_NTZ NOT NULL DEFAULT CURRENT_TIMESTAMP()
);

-- ---------------------------------------------------------------------------
-- 3. Verify the control tables and their columns.
-- ---------------------------------------------------------------------------
SHOW TABLES LIKE '%CONTROL%' IN SCHEMA ECOMMERCE_ANALYTICS_DB.BRONZE;
SHOW TABLES LIKE '%LOAD_LOG%' IN SCHEMA ECOMMERCE_ANALYTICS_DB.BRONZE;

DESC TABLE ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG;
DESC TABLE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL;
*
€˜õŸ c70ad560daa53ba05c9f88847d16ae85
¸Õ
(Snowflakes/03_create_load_procedures.sql¢Õ/*=============================================================================
  E-COMMERCE ANALYTICS
  SCRIPT 03 (CORRECTED V2): FOUR BRONZE FILE-LOADING PROCEDURES (SQL ONLY)

  Existing infrastructure from E_setup.ipynb:
    DATABASE  : ECOMMERCE_ANALYTICS_DB
    WAREHOUSE : E_COMMERCE_ANALYTICS_WH
    SCHEMA    : BRONZE
    STAGES    : CUSTOMER_STAGE, PRODUCT_STAGE, ORDERS_STAGE,
                ORDER_ITEMS_STAGE

  Assumes Scripts 01 and 02 have already been executed.

  File convention:
    BATCH_001 -> customers_001.csv, products_001.csv,
                 orders_001.csv, order_items_001.csv
    BATCH_002 -> customers_002.csv, products_002.csv,
                 orders_002.csv, order_items_002.csv

  Creates FOUR independent procedures. The master procedure is Script 04.

  IMPORTANT CORRECTION:
    Snowflake SQL stored procedures cannot execute LIST as a dynamic SQL
    statement. This corrected version removes the LIST checks and executes
    COPY directly against the exact expected filename. A missing file or
    other COPY error is captured in FILE_LOAD_LOG as FAILED. For this first
    complete-batch test, upload all four files before calling the master.
    COPY result columns are referenced using their exact quoted lowercase names.
    Missing-file SKIPPED handling can be added later using a supported
    directory-table approach if partial-batch ingestion is required.
=============================================================================*/

USE WAREHOUSE E_COMMERCE_ANALYTICS_WH;
USE DATABASE ECOMMERCE_ANALYTICS_DB;
USE SCHEMA BRONZE;

-- Keep the notebook's PARSE_HEADER=TRUE file format unchanged.
-- This separate format skips the header for positional COPY transformation.
CREATE OR REPLACE FILE FORMAT
    ECOMMERCE_ANALYTICS_DB.BRONZE.ECOMMERCE_CSV_LOAD_FORMAT
    TYPE = CSV
    FIELD_DELIMITER = ','
    FIELD_OPTIONALLY_ENCLOSED_BY = '"'
    SKIP_HEADER = 1
    ERROR_ON_COLUMN_COUNT_MISMATCH = FALSE
    EMPTY_FIELD_AS_NULL = TRUE
    NULL_IF = ('NULL', 'null');


-- ===========================================================================
-- SP_LOAD_CUSTOMERS
-- Source : CUSTOMERS
-- Stage  : CUSTOMER_STAGE
-- Target : RAW_CUSTOMERS
-- ===========================================================================
CREATE OR REPLACE PROCEDURE
    ECOMMERCE_ANALYTICS_DB.BRONZE.SP_LOAD_CUSTOMERS(P_BATCH_ID VARCHAR)
RETURNS VARIANT
LANGUAGE SQL
EXECUTE AS OWNER
AS
$$
DECLARE
    V_BATCH_NUMBER       VARCHAR(3);
    V_FILE_NAME          VARCHAR(500);
    V_RUN_ID             VARCHAR(100);
    V_ATTEMPT_ID         VARCHAR(100);

    V_PRIOR_SUCCESS      NUMBER DEFAULT 0;
    V_COPY_SQL           VARCHAR;
    V_COPY_QUERY_ID      VARCHAR;
    V_COPY_STATUS        VARCHAR;
    V_ROWS_PARSED        NUMBER DEFAULT 0;
    V_ROWS_LOADED        NUMBER DEFAULT 0;

    V_ERROR_MESSAGE      VARCHAR(5000);
    V_ERROR_CODE         VARCHAR(100);
    V_ERROR_STATE        VARCHAR(100);
BEGIN
    -- 1. Validate batch identifier before deriving a filename.
    IF (P_BATCH_ID IS NULL OR NOT REGEXP_LIKE(P_BATCH_ID, '^BATCH_[0-9][0-9][0-9]$')) THEN
        RETURN OBJECT_CONSTRUCT(
            'source_name', 'CUSTOMERS',
            'status', 'FAILED',
            'message', 'Invalid BATCH_ID. Expected format: BATCH_001.'
        );
    END IF;

    V_BATCH_NUMBER := RIGHT(P_BATCH_ID, 3);
    V_FILE_NAME := 'customers_' || V_BATCH_NUMBER || '.csv';
    V_RUN_ID := UUID_STRING();
    V_ATTEMPT_ID := UUID_STRING();

    -- 2. Ensure a batch-control row exists.
    MERGE INTO ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL T
    USING (SELECT :P_BATCH_ID AS BATCH_ID) S
       ON T.BATCH_ID = S.BATCH_ID
    WHEN MATCHED THEN UPDATE SET
        T.BATCH_STATUS = 'BRONZE_RUNNING',
        T.INGESTION_RUN_ID = :V_RUN_ID,
        T.STARTED_AT = COALESCE(T.STARTED_AT, CURRENT_TIMESTAMP()),
        T.UPDATED_AT = CURRENT_TIMESTAMP()
    WHEN NOT MATCHED THEN INSERT
        (BATCH_ID, BATCH_STATUS, CUSTOMER_STATUS, INGESTION_RUN_ID,
         STARTED_AT, CREATED_AT, UPDATED_AT)
    VALUES
        (:P_BATCH_ID, 'BRONZE_RUNNING', 'PENDING', :V_RUN_ID,
         CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP());

    -- 3. Do not load a file that has already completed successfully.
    SELECT COUNT(*)
      INTO :V_PRIOR_SUCCESS
      FROM ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
     WHERE BATCH_ID = :P_BATCH_ID
       AND SOURCE_NAME = 'CUSTOMERS'
       AND FILE_NAME = :V_FILE_NAME
       AND LOAD_STATUS = 'SUCCESS';

    IF (V_PRIOR_SUCCESS > 0) THEN
        INSERT INTO ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
            (LOAD_ATTEMPT_ID, BATCH_ID, SOURCE_NAME, FILE_NAME, STAGE_NAME,
             LOAD_STATUS, ROWS_PARSED, ROWS_LOADED, ERROR_MESSAGE,
             STARTED_AT, COMPLETED_AT)
        VALUES
            (:V_ATTEMPT_ID, :P_BATCH_ID, 'CUSTOMERS', :V_FILE_NAME,
             '@ECOMMERCE_ANALYTICS_DB.BRONZE.CUSTOMER_STAGE',
             'SKIPPED', 0, 0,
             'Previously loaded successfully; duplicate load prevented.',
             CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP());

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET CUSTOMER_STATUS = 'SUCCESS',
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'source_name', 'CUSTOMERS',
            'file_name', V_FILE_NAME,
            'status', 'ALREADY_LOADED',
            'rows_loaded', 0,
            'message', 'A successful load already exists; duplicate load prevented.'
        );
    END IF;

    -- 4. Record the attempt before COPY.
    -- LIST is a standalone stage command and is not supported inside
    -- this SQL procedure. COPY checks the exact FILES entry directly.
    -- If the file is absent or COPY fails, the exception handler records
    -- the error against this attempt in FILE_LOAD_LOG.
    INSERT INTO ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
        (LOAD_ATTEMPT_ID, BATCH_ID, SOURCE_NAME, FILE_NAME, STAGE_NAME,
         LOAD_STATUS, STARTED_AT)
    VALUES
        (:V_ATTEMPT_ID, :P_BATCH_ID, 'CUSTOMERS', :V_FILE_NAME,
         '@ECOMMERCE_ANALYTICS_DB.BRONZE.CUSTOMER_STAGE',
         'STARTED', CURRENT_TIMESTAMP());

    UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
       SET CUSTOMER_STATUS = 'RUNNING',
           UPDATED_AT = CURRENT_TIMESTAMP()
     WHERE BATCH_ID = :P_BATCH_ID;

    -- 5. COPY source fields plus Snowflake file metadata into the RAW table.
    V_COPY_SQL :=
        'COPY INTO ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_CUSTOMERS (' ||
        'CUSTOMER_ID,
        CUSTOMER_NAME,
        GENDER,
        DATE_OF_BIRTH,
        EMAIL,
        CITY,
        STATE,
        POSTAL_CODE,
        REGISTRATION_DATE,
        PREFERRED_PAYMENT_METHOD,
        LAST_UPDATED_AT,
        BATCH_ID,
        SOURCE_FILE_NAME,
        LOADED_AT,
        SOURCE_ROW_NUMBER,
        INGESTION_RUN_ID' ||
        ') FROM (SELECT ' ||
        'T.$1::VARCHAR,
            T.$2::VARCHAR,
            T.$3::VARCHAR,
            T.$4::VARCHAR,
            T.$5::VARCHAR,
            T.$6::VARCHAR,
            T.$7::VARCHAR,
            T.$8::VARCHAR,
            T.$9::VARCHAR,
            T.$10::VARCHAR,
            T.$11::VARCHAR, ' ||
        '''' || P_BATCH_ID || '''::VARCHAR, ' ||
        'METADATA$FILENAME::VARCHAR, ' ||
        'METADATA$START_SCAN_TIME::TIMESTAMP_NTZ, ' ||
        'METADATA$FILE_ROW_NUMBER::NUMBER(38,0), ' ||
        '''' || V_RUN_ID || '''::VARCHAR ' ||
        'FROM @ECOMMERCE_ANALYTICS_DB.BRONZE.CUSTOMER_STAGE T) ' ||
        'FILES = (''' || V_FILE_NAME || ''') ' ||
        'FILE_FORMAT = (FORMAT_NAME = ' ||
        '''ECOMMERCE_ANALYTICS_DB.BRONZE.ECOMMERCE_CSV_LOAD_FORMAT'') ' ||
        'ON_ERROR = ''ABORT_STATEMENT''';

    EXECUTE IMMEDIATE :V_COPY_SQL;
    V_COPY_QUERY_ID := SQLID;

    -- 6. Read the COPY command result.
    SELECT "status", "rows_parsed", "rows_loaded"
      INTO :V_COPY_STATUS, :V_ROWS_PARSED, :V_ROWS_LOADED
      FROM TABLE(RESULT_SCAN(:V_COPY_QUERY_ID));

    IF (V_COPY_STATUS = 'LOADED') THEN
        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
           SET LOAD_STATUS = 'SUCCESS',
               ROWS_PARSED = :V_ROWS_PARSED,
               ROWS_LOADED = :V_ROWS_LOADED,
               QUERY_ID = :V_COPY_QUERY_ID,
               COMPLETED_AT = CURRENT_TIMESTAMP()
         WHERE LOAD_ATTEMPT_ID = :V_ATTEMPT_ID;

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET CUSTOMER_STATUS = 'SUCCESS',
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'source_name', 'CUSTOMERS',
            'file_name', V_FILE_NAME,
            'status', 'SUCCESS',
            'rows_parsed', V_ROWS_PARSED,
            'rows_loaded', V_ROWS_LOADED,
            'copy_query_id', V_COPY_QUERY_ID,
            'ingestion_run_id', V_RUN_ID
        );

    ELSEIF (V_COPY_STATUS = 'LOAD_SKIPPED') THEN
        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
           SET LOAD_STATUS = 'SKIPPED',
               ROWS_PARSED = :V_ROWS_PARSED,
               ROWS_LOADED = :V_ROWS_LOADED,
               QUERY_ID = :V_COPY_QUERY_ID,
               ERROR_MESSAGE = 'Snowflake COPY history indicates this file was already loaded.',
               COMPLETED_AT = CURRENT_TIMESTAMP()
         WHERE LOAD_ATTEMPT_ID = :V_ATTEMPT_ID;

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET CUSTOMER_STATUS = 'SUCCESS',
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'source_name', 'CUSTOMERS',
            'file_name', V_FILE_NAME,
            'status', 'ALREADY_LOADED_BY_COPY_HISTORY',
            'rows_parsed', V_ROWS_PARSED,
            'rows_loaded', V_ROWS_LOADED,
            'copy_query_id', V_COPY_QUERY_ID
        );

    ELSE
        V_ERROR_MESSAGE := 'Unexpected COPY status: ' || COALESCE(V_COPY_STATUS, 'NULL');

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
           SET LOAD_STATUS = 'FAILED',
               ROWS_PARSED = :V_ROWS_PARSED,
               ROWS_LOADED = :V_ROWS_LOADED,
               QUERY_ID = :V_COPY_QUERY_ID,
               ERROR_MESSAGE = :V_ERROR_MESSAGE,
               COMPLETED_AT = CURRENT_TIMESTAMP()
         WHERE LOAD_ATTEMPT_ID = :V_ATTEMPT_ID;

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET CUSTOMER_STATUS = 'FAILED',
               LAST_ERROR_MESSAGE = :V_ERROR_MESSAGE,
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'source_name', 'CUSTOMERS',
            'file_name', V_FILE_NAME,
            'status', 'FAILED',
            'message', V_ERROR_MESSAGE,
            'copy_query_id', V_COPY_QUERY_ID
        );
    END IF;

EXCEPTION
    WHEN OTHER THEN
        V_ERROR_MESSAGE := SQLERRM;
        V_ERROR_CODE := SQLCODE::VARCHAR;
        V_ERROR_STATE := SQLSTATE;

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
           SET LOAD_STATUS = 'FAILED',
               ERROR_CODE = :V_ERROR_CODE,
               ERROR_STATE = :V_ERROR_STATE,
               ERROR_MESSAGE = :V_ERROR_MESSAGE,
               COMPLETED_AT = CURRENT_TIMESTAMP()
         WHERE LOAD_ATTEMPT_ID = :V_ATTEMPT_ID;

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET CUSTOMER_STATUS = 'FAILED',
               LAST_ERROR_MESSAGE = :V_ERROR_MESSAGE,
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'source_name', 'CUSTOMERS',
            'file_name', V_FILE_NAME,
            'status', 'FAILED',
            'error_code', V_ERROR_CODE,
            'error_state', V_ERROR_STATE,
            'error_message', V_ERROR_MESSAGE
        );
END;
$$;


-- ===========================================================================
-- SP_LOAD_PRODUCTS
-- Source : PRODUCTS
-- Stage  : PRODUCT_STAGE
-- Target : RAW_PRODUCTS
-- ===========================================================================
CREATE OR REPLACE PROCEDURE
    ECOMMERCE_ANALYTICS_DB.BRONZE.SP_LOAD_PRODUCTS(P_BATCH_ID VARCHAR)
RETURNS VARIANT
LANGUAGE SQL
EXECUTE AS OWNER
AS
$$
DECLARE
    V_BATCH_NUMBER       VARCHAR(3);
    V_FILE_NAME          VARCHAR(500);
    V_RUN_ID             VARCHAR(100);
    V_ATTEMPT_ID         VARCHAR(100);

    V_PRIOR_SUCCESS      NUMBER DEFAULT 0;
    V_COPY_SQL           VARCHAR;
    V_COPY_QUERY_ID      VARCHAR;
    V_COPY_STATUS        VARCHAR;
    V_ROWS_PARSED        NUMBER DEFAULT 0;
    V_ROWS_LOADED        NUMBER DEFAULT 0;

    V_ERROR_MESSAGE      VARCHAR(5000);
    V_ERROR_CODE         VARCHAR(100);
    V_ERROR_STATE        VARCHAR(100);
BEGIN
    -- 1. Validate batch identifier before deriving a filename.
    IF (P_BATCH_ID IS NULL OR NOT REGEXP_LIKE(P_BATCH_ID, '^BATCH_[0-9][0-9][0-9]$')) THEN
        RETURN OBJECT_CONSTRUCT(
            'source_name', 'PRODUCTS',
            'status', 'FAILED',
            'message', 'Invalid BATCH_ID. Expected format: BATCH_001.'
        );
    END IF;

    V_BATCH_NUMBER := RIGHT(P_BATCH_ID, 3);
    V_FILE_NAME := 'products_' || V_BATCH_NUMBER || '.csv';
    V_RUN_ID := UUID_STRING();
    V_ATTEMPT_ID := UUID_STRING();

    -- 2. Ensure a batch-control row exists.
    MERGE INTO ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL T
    USING (SELECT :P_BATCH_ID AS BATCH_ID) S
       ON T.BATCH_ID = S.BATCH_ID
    WHEN MATCHED THEN UPDATE SET
        T.BATCH_STATUS = 'BRONZE_RUNNING',
        T.INGESTION_RUN_ID = :V_RUN_ID,
        T.STARTED_AT = COALESCE(T.STARTED_AT, CURRENT_TIMESTAMP()),
        T.UPDATED_AT = CURRENT_TIMESTAMP()
    WHEN NOT MATCHED THEN INSERT
        (BATCH_ID, BATCH_STATUS, PRODUCT_STATUS, INGESTION_RUN_ID,
         STARTED_AT, CREATED_AT, UPDATED_AT)
    VALUES
        (:P_BATCH_ID, 'BRONZE_RUNNING', 'PENDING', :V_RUN_ID,
         CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP());

    -- 3. Do not load a file that has already completed successfully.
    SELECT COUNT(*)
      INTO :V_PRIOR_SUCCESS
      FROM ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
     WHERE BATCH_ID = :P_BATCH_ID
       AND SOURCE_NAME = 'PRODUCTS'
       AND FILE_NAME = :V_FILE_NAME
       AND LOAD_STATUS = 'SUCCESS';

    IF (V_PRIOR_SUCCESS > 0) THEN
        INSERT INTO ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
            (LOAD_ATTEMPT_ID, BATCH_ID, SOURCE_NAME, FILE_NAME, STAGE_NAME,
             LOAD_STATUS, ROWS_PARSED, ROWS_LOADED, ERROR_MESSAGE,
             STARTED_AT, COMPLETED_AT)
        VALUES
            (:V_ATTEMPT_ID, :P_BATCH_ID, 'PRODUCTS', :V_FILE_NAME,
             '@ECOMMERCE_ANALYTICS_DB.BRONZE.PRODUCT_STAGE',
             'SKIPPED', 0, 0,
             'Previously loaded successfully; duplicate load prevented.',
             CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP());

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET PRODUCT_STATUS = 'SUCCESS',
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'source_name', 'PRODUCTS',
            'file_name', V_FILE_NAME,
            'status', 'ALREADY_LOADED',
            'rows_loaded', 0,
            'message', 'A successful load already exists; duplicate load prevented.'
        );
    END IF;

    -- 4. Record the attempt before COPY.
    -- LIST is a standalone stage command and is not supported inside
    -- this SQL procedure. COPY checks the exact FILES entry directly.
    -- If the file is absent or COPY fails, the exception handler records
    -- the error against this attempt in FILE_LOAD_LOG.
    INSERT INTO ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
        (LOAD_ATTEMPT_ID, BATCH_ID, SOURCE_NAME, FILE_NAME, STAGE_NAME,
         LOAD_STATUS, STARTED_AT)
    VALUES
        (:V_ATTEMPT_ID, :P_BATCH_ID, 'PRODUCTS', :V_FILE_NAME,
         '@ECOMMERCE_ANALYTICS_DB.BRONZE.PRODUCT_STAGE',
         'STARTED', CURRENT_TIMESTAMP());

    UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
       SET PRODUCT_STATUS = 'RUNNING',
           UPDATED_AT = CURRENT_TIMESTAMP()
     WHERE BATCH_ID = :P_BATCH_ID;

    -- 5. COPY source fields plus Snowflake file metadata into the RAW table.
    V_COPY_SQL :=
        'COPY INTO ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_PRODUCTS (' ||
        'PRODUCT_ID,
        PRODUCT_NAME,
        BRAND,
        CATEGORY,
        SUB_CATEGORY,
        COST_PRICE,
        SELLING_PRICE,
        LAUNCH_DATE,
        WARRANTY_MONTHS,
        LAST_UPDATED_AT,
        BATCH_ID,
        SOURCE_FILE_NAME,
        LOADED_AT,
        SOURCE_ROW_NUMBER,
        INGESTION_RUN_ID' ||
        ') FROM (SELECT ' ||
        'T.$1::VARCHAR,
            T.$2::VARCHAR,
            T.$3::VARCHAR,
            T.$4::VARCHAR,
            T.$5::VARCHAR,
            T.$6::VARCHAR,
            T.$7::VARCHAR,
            T.$8::VARCHAR,
            T.$9::VARCHAR,
            T.$10::VARCHAR, ' ||
        '''' || P_BATCH_ID || '''::VARCHAR, ' ||
        'METADATA$FILENAME::VARCHAR, ' ||
        'METADATA$START_SCAN_TIME::TIMESTAMP_NTZ, ' ||
        'METADATA$FILE_ROW_NUMBER::NUMBER(38,0), ' ||
        '''' || V_RUN_ID || '''::VARCHAR ' ||
        'FROM @ECOMMERCE_ANALYTICS_DB.BRONZE.PRODUCT_STAGE T) ' ||
        'FILES = (''' || V_FILE_NAME || ''') ' ||
        'FILE_FORMAT = (FORMAT_NAME = ' ||
        '''ECOMMERCE_ANALYTICS_DB.BRONZE.ECOMMERCE_CSV_LOAD_FORMAT'') ' ||
        'ON_ERROR = ''ABORT_STATEMENT''';

    EXECUTE IMMEDIATE :V_COPY_SQL;
    V_COPY_QUERY_ID := SQLID;

    -- 6. Read the COPY command result.
    SELECT "status", "rows_parsed", "rows_loaded"
      INTO :V_COPY_STATUS, :V_ROWS_PARSED, :V_ROWS_LOADED
      FROM TABLE(RESULT_SCAN(:V_COPY_QUERY_ID));

    IF (V_COPY_STATUS = 'LOADED') THEN
        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
           SET LOAD_STATUS = 'SUCCESS',
               ROWS_PARSED = :V_ROWS_PARSED,
               ROWS_LOADED = :V_ROWS_LOADED,
               QUERY_ID = :V_COPY_QUERY_ID,
               COMPLETED_AT = CURRENT_TIMESTAMP()
         WHERE LOAD_ATTEMPT_ID = :V_ATTEMPT_ID;

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET PRODUCT_STATUS = 'SUCCESS',
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'source_name', 'PRODUCTS',
            'file_name', V_FILE_NAME,
            'status', 'SUCCESS',
            'rows_parsed', V_ROWS_PARSED,
            'rows_loaded', V_ROWS_LOADED,
            'copy_query_id', V_COPY_QUERY_ID,
            'ingestion_run_id', V_RUN_ID
        );

    ELSEIF (V_COPY_STATUS = 'LOAD_SKIPPED') THEN
        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
           SET LOAD_STATUS = 'SKIPPED',
               ROWS_PARSED = :V_ROWS_PARSED,
               ROWS_LOADED = :V_ROWS_LOADED,
               QUERY_ID = :V_COPY_QUERY_ID,
               ERROR_MESSAGE = 'Snowflake COPY history indicates this file was already loaded.',
               COMPLETED_AT = CURRENT_TIMESTAMP()
         WHERE LOAD_ATTEMPT_ID = :V_ATTEMPT_ID;

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET PRODUCT_STATUS = 'SUCCESS',
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'source_name', 'PRODUCTS',
            'file_name', V_FILE_NAME,
            'status', 'ALREADY_LOADED_BY_COPY_HISTORY',
            'rows_parsed', V_ROWS_PARSED,
            'rows_loaded', V_ROWS_LOADED,
            'copy_query_id', V_COPY_QUERY_ID
        );

    ELSE
        V_ERROR_MESSAGE := 'Unexpected COPY status: ' || COALESCE(V_COPY_STATUS, 'NULL');

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
           SET LOAD_STATUS = 'FAILED',
               ROWS_PARSED = :V_ROWS_PARSED,
               ROWS_LOADED = :V_ROWS_LOADED,
               QUERY_ID = :V_COPY_QUERY_ID,
               ERROR_MESSAGE = :V_ERROR_MESSAGE,
               COMPLETED_AT = CURRENT_TIMESTAMP()
         WHERE LOAD_ATTEMPT_ID = :V_ATTEMPT_ID;

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET PRODUCT_STATUS = 'FAILED',
               LAST_ERROR_MESSAGE = :V_ERROR_MESSAGE,
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'source_name', 'PRODUCTS',
            'file_name', V_FILE_NAME,
            'status', 'FAILED',
            'message', V_ERROR_MESSAGE,
            'copy_query_id', V_COPY_QUERY_ID
        );
    END IF;

EXCEPTION
    WHEN OTHER THEN
        V_ERROR_MESSAGE := SQLERRM;
        V_ERROR_CODE := SQLCODE::VARCHAR;
        V_ERROR_STATE := SQLSTATE;

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
           SET LOAD_STATUS = 'FAILED',
               ERROR_CODE = :V_ERROR_CODE,
               ERROR_STATE = :V_ERROR_STATE,
               ERROR_MESSAGE = :V_ERROR_MESSAGE,
               COMPLETED_AT = CURRENT_TIMESTAMP()
         WHERE LOAD_ATTEMPT_ID = :V_ATTEMPT_ID;

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET PRODUCT_STATUS = 'FAILED',
               LAST_ERROR_MESSAGE = :V_ERROR_MESSAGE,
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'source_name', 'PRODUCTS',
            'file_name', V_FILE_NAME,
            'status', 'FAILED',
            'error_code', V_ERROR_CODE,
            'error_state', V_ERROR_STATE,
            'error_message', V_ERROR_MESSAGE
        );
END;
$$;


-- ===========================================================================
-- SP_LOAD_ORDERS
-- Source : ORDERS
-- Stage  : ORDERS_STAGE
-- Target : RAW_ORDERS
-- ===========================================================================
CREATE OR REPLACE PROCEDURE
    ECOMMERCE_ANALYTICS_DB.BRONZE.SP_LOAD_ORDERS(P_BATCH_ID VARCHAR)
RETURNS VARIANT
LANGUAGE SQL
EXECUTE AS OWNER
AS
$$
DECLARE
    V_BATCH_NUMBER       VARCHAR(3);
    V_FILE_NAME          VARCHAR(500);
    V_RUN_ID             VARCHAR(100);
    V_ATTEMPT_ID         VARCHAR(100);

    V_PRIOR_SUCCESS      NUMBER DEFAULT 0;
    V_COPY_SQL           VARCHAR;
    V_COPY_QUERY_ID      VARCHAR;
    V_COPY_STATUS        VARCHAR;
    V_ROWS_PARSED        NUMBER DEFAULT 0;
    V_ROWS_LOADED        NUMBER DEFAULT 0;

    V_ERROR_MESSAGE      VARCHAR(5000);
    V_ERROR_CODE         VARCHAR(100);
    V_ERROR_STATE        VARCHAR(100);
BEGIN
    -- 1. Validate batch identifier before deriving a filename.
    IF (P_BATCH_ID IS NULL OR NOT REGEXP_LIKE(P_BATCH_ID, '^BATCH_[0-9][0-9][0-9]$')) THEN
        RETURN OBJECT_CONSTRUCT(
            'source_name', 'ORDERS',
            'status', 'FAILED',
            'message', 'Invalid BATCH_ID. Expected format: BATCH_001.'
        );
    END IF;

    V_BATCH_NUMBER := RIGHT(P_BATCH_ID, 3);
    V_FILE_NAME := 'orders_' || V_BATCH_NUMBER || '.csv';
    V_RUN_ID := UUID_STRING();
    V_ATTEMPT_ID := UUID_STRING();

    -- 2. Ensure a batch-control row exists.
    MERGE INTO ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL T
    USING (SELECT :P_BATCH_ID AS BATCH_ID) S
       ON T.BATCH_ID = S.BATCH_ID
    WHEN MATCHED THEN UPDATE SET
        T.BATCH_STATUS = 'BRONZE_RUNNING',
        T.INGESTION_RUN_ID = :V_RUN_ID,
        T.STARTED_AT = COALESCE(T.STARTED_AT, CURRENT_TIMESTAMP()),
        T.UPDATED_AT = CURRENT_TIMESTAMP()
    WHEN NOT MATCHED THEN INSERT
        (BATCH_ID, BATCH_STATUS, ORDER_STATUS, INGESTION_RUN_ID,
         STARTED_AT, CREATED_AT, UPDATED_AT)
    VALUES
        (:P_BATCH_ID, 'BRONZE_RUNNING', 'PENDING', :V_RUN_ID,
         CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP());

    -- 3. Do not load a file that has already completed successfully.
    SELECT COUNT(*)
      INTO :V_PRIOR_SUCCESS
      FROM ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
     WHERE BATCH_ID = :P_BATCH_ID
       AND SOURCE_NAME = 'ORDERS'
       AND FILE_NAME = :V_FILE_NAME
       AND LOAD_STATUS = 'SUCCESS';

    IF (V_PRIOR_SUCCESS > 0) THEN
        INSERT INTO ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
            (LOAD_ATTEMPT_ID, BATCH_ID, SOURCE_NAME, FILE_NAME, STAGE_NAME,
             LOAD_STATUS, ROWS_PARSED, ROWS_LOADED, ERROR_MESSAGE,
             STARTED_AT, COMPLETED_AT)
        VALUES
            (:V_ATTEMPT_ID, :P_BATCH_ID, 'ORDERS', :V_FILE_NAME,
             '@ECOMMERCE_ANALYTICS_DB.BRONZE.ORDERS_STAGE',
             'SKIPPED', 0, 0,
             'Previously loaded successfully; duplicate load prevented.',
             CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP());

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET ORDER_STATUS = 'SUCCESS',
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'source_name', 'ORDERS',
            'file_name', V_FILE_NAME,
            'status', 'ALREADY_LOADED',
            'rows_loaded', 0,
            'message', 'A successful load already exists; duplicate load prevented.'
        );
    END IF;

    -- 4. Record the attempt before COPY.
    -- LIST is a standalone stage command and is not supported inside
    -- this SQL procedure. COPY checks the exact FILES entry directly.
    -- If the file is absent or COPY fails, the exception handler records
    -- the error against this attempt in FILE_LOAD_LOG.
    INSERT INTO ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
        (LOAD_ATTEMPT_ID, BATCH_ID, SOURCE_NAME, FILE_NAME, STAGE_NAME,
         LOAD_STATUS, STARTED_AT)
    VALUES
        (:V_ATTEMPT_ID, :P_BATCH_ID, 'ORDERS', :V_FILE_NAME,
         '@ECOMMERCE_ANALYTICS_DB.BRONZE.ORDERS_STAGE',
         'STARTED', CURRENT_TIMESTAMP());

    UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
       SET ORDER_STATUS = 'RUNNING',
           UPDATED_AT = CURRENT_TIMESTAMP()
     WHERE BATCH_ID = :P_BATCH_ID;

    -- 5. COPY source fields plus Snowflake file metadata into the RAW table.
    V_COPY_SQL :=
        'COPY INTO ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_ORDERS (' ||
        'ORDER_ID,
        CUSTOMER_ID,
        ORDER_DATE,
        ORDER_STATUS,
        PAYMENT_STATUS,
        PAYMENT_METHOD,
        SHIPPING_CITY,
        SHIPPING_STATE,
        SHIPPING_POSTAL_CODE,
        SHIPPING_FEE,
        DISCOUNT_AMOUNT,
        ORDER_CHANNEL,
        TAX_AMOUNT,
        TOTAL_ORDER_AMOUNT,
        CURRENCY_CODE,
        ORDER_UPDATED_AT,
        BATCH_ID,
        SOURCE_FILE_NAME,
        LOADED_AT,
        SOURCE_ROW_NUMBER,
        INGESTION_RUN_ID' ||
        ') FROM (SELECT ' ||
        'T.$1::VARCHAR,
            T.$2::VARCHAR,
            T.$3::VARCHAR,
            T.$4::VARCHAR,
            T.$5::VARCHAR,
            T.$6::VARCHAR,
            T.$7::VARCHAR,
            T.$8::VARCHAR,
            T.$9::VARCHAR,
            T.$10::VARCHAR,
            T.$11::VARCHAR,
            T.$12::VARCHAR,
            T.$13::VARCHAR,
            T.$14::VARCHAR,
            T.$15::VARCHAR,
            T.$16::VARCHAR, ' ||
        '''' || P_BATCH_ID || '''::VARCHAR, ' ||
        'METADATA$FILENAME::VARCHAR, ' ||
        'METADATA$START_SCAN_TIME::TIMESTAMP_NTZ, ' ||
        'METADATA$FILE_ROW_NUMBER::NUMBER(38,0), ' ||
        '''' || V_RUN_ID || '''::VARCHAR ' ||
        'FROM @ECOMMERCE_ANALYTICS_DB.BRONZE.ORDERS_STAGE T) ' ||
        'FILES = (''' || V_FILE_NAME || ''') ' ||
        'FILE_FORMAT = (FORMAT_NAME = ' ||
        '''ECOMMERCE_ANALYTICS_DB.BRONZE.ECOMMERCE_CSV_LOAD_FORMAT'') ' ||
        'ON_ERROR = ''ABORT_STATEMENT''';

    EXECUTE IMMEDIATE :V_COPY_SQL;
    V_COPY_QUERY_ID := SQLID;

    -- 6. Read the COPY command result.
    SELECT "status", "rows_parsed", "rows_loaded"
      INTO :V_COPY_STATUS, :V_ROWS_PARSED, :V_ROWS_LOADED
      FROM TABLE(RESULT_SCAN(:V_COPY_QUERY_ID));

    IF (V_COPY_STATUS = 'LOADED') THEN
        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
           SET LOAD_STATUS = 'SUCCESS',
               ROWS_PARSED = :V_ROWS_PARSED,
               ROWS_LOADED = :V_ROWS_LOADED,
               QUERY_ID = :V_COPY_QUERY_ID,
               COMPLETED_AT = CURRENT_TIMESTAMP()
         WHERE LOAD_ATTEMPT_ID = :V_ATTEMPT_ID;

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET ORDER_STATUS = 'SUCCESS',
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'source_name', 'ORDERS',
            'file_name', V_FILE_NAME,
            'status', 'SUCCESS',
            'rows_parsed', V_ROWS_PARSED,
            'rows_loaded', V_ROWS_LOADED,
            'copy_query_id', V_COPY_QUERY_ID,
            'ingestion_run_id', V_RUN_ID
        );

    ELSEIF (V_COPY_STATUS = 'LOAD_SKIPPED') THEN
        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
           SET LOAD_STATUS = 'SKIPPED',
               ROWS_PARSED = :V_ROWS_PARSED,
               ROWS_LOADED = :V_ROWS_LOADED,
               QUERY_ID = :V_COPY_QUERY_ID,
               ERROR_MESSAGE = 'Snowflake COPY history indicates this file was already loaded.',
               COMPLETED_AT = CURRENT_TIMESTAMP()
         WHERE LOAD_ATTEMPT_ID = :V_ATTEMPT_ID;

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET ORDER_STATUS = 'SUCCESS',
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'source_name', 'ORDERS',
            'file_name', V_FILE_NAME,
            'status', 'ALREADY_LOADED_BY_COPY_HISTORY',
            'rows_parsed', V_ROWS_PARSED,
            'rows_loaded', V_ROWS_LOADED,
            'copy_query_id', V_COPY_QUERY_ID
        );

    ELSE
        V_ERROR_MESSAGE := 'Unexpected COPY status: ' || COALESCE(V_COPY_STATUS, 'NULL');

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
           SET LOAD_STATUS = 'FAILED',
               ROWS_PARSED = :V_ROWS_PARSED,
               ROWS_LOADED = :V_ROWS_LOADED,
               QUERY_ID = :V_COPY_QUERY_ID,
               ERROR_MESSAGE = :V_ERROR_MESSAGE,
               COMPLETED_AT = CURRENT_TIMESTAMP()
         WHERE LOAD_ATTEMPT_ID = :V_ATTEMPT_ID;

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET ORDER_STATUS = 'FAILED',
               LAST_ERROR_MESSAGE = :V_ERROR_MESSAGE,
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'source_name', 'ORDERS',
            'file_name', V_FILE_NAME,
            'status', 'FAILED',
            'message', V_ERROR_MESSAGE,
            'copy_query_id', V_COPY_QUERY_ID
        );
    END IF;

EXCEPTION
    WHEN OTHER THEN
        V_ERROR_MESSAGE := SQLERRM;
        V_ERROR_CODE := SQLCODE::VARCHAR;
        V_ERROR_STATE := SQLSTATE;

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
           SET LOAD_STATUS = 'FAILED',
               ERROR_CODE = :V_ERROR_CODE,
               ERROR_STATE = :V_ERROR_STATE,
               ERROR_MESSAGE = :V_ERROR_MESSAGE,
               COMPLETED_AT = CURRENT_TIMESTAMP()
         WHERE LOAD_ATTEMPT_ID = :V_ATTEMPT_ID;

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET ORDER_STATUS = 'FAILED',
               LAST_ERROR_MESSAGE = :V_ERROR_MESSAGE,
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'source_name', 'ORDERS',
            'file_name', V_FILE_NAME,
            'status', 'FAILED',
            'error_code', V_ERROR_CODE,
            'error_state', V_ERROR_STATE,
            'error_message', V_ERROR_MESSAGE
        );
END;
$$;


-- ===========================================================================
-- SP_LOAD_ORDER_ITEMS
-- Source : ORDER_ITEMS
-- Stage  : ORDER_ITEMS_STAGE
-- Target : RAW_ORDER_ITEMS
-- ===========================================================================
CREATE OR REPLACE PROCEDURE
    ECOMMERCE_ANALYTICS_DB.BRONZE.SP_LOAD_ORDER_ITEMS(P_BATCH_ID VARCHAR)
RETURNS VARIANT
LANGUAGE SQL
EXECUTE AS OWNER
AS
$$
DECLARE
    V_BATCH_NUMBER       VARCHAR(3);
    V_FILE_NAME          VARCHAR(500);
    V_RUN_ID             VARCHAR(100);
    V_ATTEMPT_ID         VARCHAR(100);

    V_PRIOR_SUCCESS      NUMBER DEFAULT 0;
    V_COPY_SQL           VARCHAR;
    V_COPY_QUERY_ID      VARCHAR;
    V_COPY_STATUS        VARCHAR;
    V_ROWS_PARSED        NUMBER DEFAULT 0;
    V_ROWS_LOADED        NUMBER DEFAULT 0;

    V_ERROR_MESSAGE      VARCHAR(5000);
    V_ERROR_CODE         VARCHAR(100);
    V_ERROR_STATE        VARCHAR(100);
BEGIN
    -- 1. Validate batch identifier before deriving a filename.
    IF (P_BATCH_ID IS NULL OR NOT REGEXP_LIKE(P_BATCH_ID, '^BATCH_[0-9][0-9][0-9]$')) THEN
        RETURN OBJECT_CONSTRUCT(
            'source_name', 'ORDER_ITEMS',
            'status', 'FAILED',
            'message', 'Invalid BATCH_ID. Expected format: BATCH_001.'
        );
    END IF;

    V_BATCH_NUMBER := RIGHT(P_BATCH_ID, 3);
    V_FILE_NAME := 'order_items_' || V_BATCH_NUMBER || '.csv';
    V_RUN_ID := UUID_STRING();
    V_ATTEMPT_ID := UUID_STRING();

    -- 2. Ensure a batch-control row exists.
    MERGE INTO ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL T
    USING (SELECT :P_BATCH_ID AS BATCH_ID) S
       ON T.BATCH_ID = S.BATCH_ID
    WHEN MATCHED THEN UPDATE SET
        T.BATCH_STATUS = 'BRONZE_RUNNING',
        T.INGESTION_RUN_ID = :V_RUN_ID,
        T.STARTED_AT = COALESCE(T.STARTED_AT, CURRENT_TIMESTAMP()),
        T.UPDATED_AT = CURRENT_TIMESTAMP()
    WHEN NOT MATCHED THEN INSERT
        (BATCH_ID, BATCH_STATUS, ORDER_ITEM_STATUS, INGESTION_RUN_ID,
         STARTED_AT, CREATED_AT, UPDATED_AT)
    VALUES
        (:P_BATCH_ID, 'BRONZE_RUNNING', 'PENDING', :V_RUN_ID,
         CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP());

    -- 3. Do not load a file that has already completed successfully.
    SELECT COUNT(*)
      INTO :V_PRIOR_SUCCESS
      FROM ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
     WHERE BATCH_ID = :P_BATCH_ID
       AND SOURCE_NAME = 'ORDER_ITEMS'
       AND FILE_NAME = :V_FILE_NAME
       AND LOAD_STATUS = 'SUCCESS';

    IF (V_PRIOR_SUCCESS > 0) THEN
        INSERT INTO ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
            (LOAD_ATTEMPT_ID, BATCH_ID, SOURCE_NAME, FILE_NAME, STAGE_NAME,
             LOAD_STATUS, ROWS_PARSED, ROWS_LOADED, ERROR_MESSAGE,
             STARTED_AT, COMPLETED_AT)
        VALUES
            (:V_ATTEMPT_ID, :P_BATCH_ID, 'ORDER_ITEMS', :V_FILE_NAME,
             '@ECOMMERCE_ANALYTICS_DB.BRONZE.ORDER_ITEMS_STAGE',
             'SKIPPED', 0, 0,
             'Previously loaded successfully; duplicate load prevented.',
             CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP());

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET ORDER_ITEM_STATUS = 'SUCCESS',
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'source_name', 'ORDER_ITEMS',
            'file_name', V_FILE_NAME,
            'status', 'ALREADY_LOADED',
            'rows_loaded', 0,
            'message', 'A successful load already exists; duplicate load prevented.'
        );
    END IF;

    -- 4. Record the attempt before COPY.
    -- LIST is a standalone stage command and is not supported inside
    -- this SQL procedure. COPY checks the exact FILES entry directly.
    -- If the file is absent or COPY fails, the exception handler records
    -- the error against this attempt in FILE_LOAD_LOG.
    INSERT INTO ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
        (LOAD_ATTEMPT_ID, BATCH_ID, SOURCE_NAME, FILE_NAME, STAGE_NAME,
         LOAD_STATUS, STARTED_AT)
    VALUES
        (:V_ATTEMPT_ID, :P_BATCH_ID, 'ORDER_ITEMS', :V_FILE_NAME,
         '@ECOMMERCE_ANALYTICS_DB.BRONZE.ORDER_ITEMS_STAGE',
         'STARTED', CURRENT_TIMESTAMP());

    UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
       SET ORDER_ITEM_STATUS = 'RUNNING',
           UPDATED_AT = CURRENT_TIMESTAMP()
     WHERE BATCH_ID = :P_BATCH_ID;

    -- 5. COPY source fields plus Snowflake file metadata into the RAW table.
    V_COPY_SQL :=
        'COPY INTO ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_ORDER_ITEMS (' ||
        'ORDER_ITEM_ID,
        ORDER_ID,
        PRODUCT_ID,
        QUANTITY,
        UNIT_PRICE,
        ITEM_DISCOUNT,
        ITEM_TAX,
        BATCH_ID,
        SOURCE_FILE_NAME,
        LOADED_AT,
        SOURCE_ROW_NUMBER,
        INGESTION_RUN_ID' ||
        ') FROM (SELECT ' ||
        'T.$1::VARCHAR,
            T.$2::VARCHAR,
            T.$3::VARCHAR,
            T.$4::VARCHAR,
            T.$5::VARCHAR,
            T.$6::VARCHAR,
            T.$7::VARCHAR, ' ||
        '''' || P_BATCH_ID || '''::VARCHAR, ' ||
        'METADATA$FILENAME::VARCHAR, ' ||
        'METADATA$START_SCAN_TIME::TIMESTAMP_NTZ, ' ||
        'METADATA$FILE_ROW_NUMBER::NUMBER(38,0), ' ||
        '''' || V_RUN_ID || '''::VARCHAR ' ||
        'FROM @ECOMMERCE_ANALYTICS_DB.BRONZE.ORDER_ITEMS_STAGE T) ' ||
        'FILES = (''' || V_FILE_NAME || ''') ' ||
        'FILE_FORMAT = (FORMAT_NAME = ' ||
        '''ECOMMERCE_ANALYTICS_DB.BRONZE.ECOMMERCE_CSV_LOAD_FORMAT'') ' ||
        'ON_ERROR = ''ABORT_STATEMENT''';

    EXECUTE IMMEDIATE :V_COPY_SQL;
    V_COPY_QUERY_ID := SQLID;

    -- 6. Read the COPY command result.
    SELECT "status", "rows_parsed", "rows_loaded"
      INTO :V_COPY_STATUS, :V_ROWS_PARSED, :V_ROWS_LOADED
      FROM TABLE(RESULT_SCAN(:V_COPY_QUERY_ID));

    IF (V_COPY_STATUS = 'LOADED') THEN
        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
           SET LOAD_STATUS = 'SUCCESS',
               ROWS_PARSED = :V_ROWS_PARSED,
               ROWS_LOADED = :V_ROWS_LOADED,
               QUERY_ID = :V_COPY_QUERY_ID,
               COMPLETED_AT = CURRENT_TIMESTAMP()
         WHERE LOAD_ATTEMPT_ID = :V_ATTEMPT_ID;

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET ORDER_ITEM_STATUS = 'SUCCESS',
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'source_name', 'ORDER_ITEMS',
            'file_name', V_FILE_NAME,
            'status', 'SUCCESS',
            'rows_parsed', V_ROWS_PARSED,
            'rows_loaded', V_ROWS_LOADED,
            'copy_query_id', V_COPY_QUERY_ID,
            'ingestion_run_id', V_RUN_ID
        );

    ELSEIF (V_COPY_STATUS = 'LOAD_SKIPPED') THEN
        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
           SET LOAD_STATUS = 'SKIPPED',
               ROWS_PARSED = :V_ROWS_PARSED,
               ROWS_LOADED = :V_ROWS_LOADED,
               QUERY_ID = :V_COPY_QUERY_ID,
               ERROR_MESSAGE = 'Snowflake COPY history indicates this file was already loaded.',
               COMPLETED_AT = CURRENT_TIMESTAMP()
         WHERE LOAD_ATTEMPT_ID = :V_ATTEMPT_ID;

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET ORDER_ITEM_STATUS = 'SUCCESS',
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'source_name', 'ORDER_ITEMS',
            'file_name', V_FILE_NAME,
            'status', 'ALREADY_LOADED_BY_COPY_HISTORY',
            'rows_parsed', V_ROWS_PARSED,
            'rows_loaded', V_ROWS_LOADED,
            'copy_query_id', V_COPY_QUERY_ID
        );

    ELSE
        V_ERROR_MESSAGE := 'Unexpected COPY status: ' || COALESCE(V_COPY_STATUS, 'NULL');

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
           SET LOAD_STATUS = 'FAILED',
               ROWS_PARSED = :V_ROWS_PARSED,
               ROWS_LOADED = :V_ROWS_LOADED,
               QUERY_ID = :V_COPY_QUERY_ID,
               ERROR_MESSAGE = :V_ERROR_MESSAGE,
               COMPLETED_AT = CURRENT_TIMESTAMP()
         WHERE LOAD_ATTEMPT_ID = :V_ATTEMPT_ID;

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET ORDER_ITEM_STATUS = 'FAILED',
               LAST_ERROR_MESSAGE = :V_ERROR_MESSAGE,
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'source_name', 'ORDER_ITEMS',
            'file_name', V_FILE_NAME,
            'status', 'FAILED',
            'message', V_ERROR_MESSAGE,
            'copy_query_id', V_COPY_QUERY_ID
        );
    END IF;

EXCEPTION
    WHEN OTHER THEN
        V_ERROR_MESSAGE := SQLERRM;
        V_ERROR_CODE := SQLCODE::VARCHAR;
        V_ERROR_STATE := SQLSTATE;

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
           SET LOAD_STATUS = 'FAILED',
               ERROR_CODE = :V_ERROR_CODE,
               ERROR_STATE = :V_ERROR_STATE,
               ERROR_MESSAGE = :V_ERROR_MESSAGE,
               COMPLETED_AT = CURRENT_TIMESTAMP()
         WHERE LOAD_ATTEMPT_ID = :V_ATTEMPT_ID;

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET ORDER_ITEM_STATUS = 'FAILED',
               LAST_ERROR_MESSAGE = :V_ERROR_MESSAGE,
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'source_name', 'ORDER_ITEMS',
            'file_name', V_FILE_NAME,
            'status', 'FAILED',
            'error_code', V_ERROR_CODE,
            'error_state', V_ERROR_STATE,
            'error_message', V_ERROR_MESSAGE
        );
END;
$$;


-- ---------------------------------------------------------------------------
-- Verify the four procedures and the dedicated COPY file format.
-- ---------------------------------------------------------------------------
SHOW PROCEDURES LIKE 'SP_LOAD_%'
    IN SCHEMA ECOMMERCE_ANALYTICS_DB.BRONZE;

SHOW FILE FORMATS LIKE 'ECOMMERCE_CSV_LOAD_FORMAT'
    IN SCHEMA ECOMMERCE_ANALYTICS_DB.BRONZE;

-- Do not call these procedures until the intended batch files are uploaded.
*
€˜õŸ 7b81fa58ec7cc122185d94c3d61a29fa
ÆD
0Snowflakes/04_create_master_bronze_ingestion.sqlÕC/*=============================================================================
  E-COMMERCE ANALYTICS
  SCRIPT 04: MASTER BRONZE INGESTION PROCEDURE (SQL ONLY)

  Infrastructure:
    DATABASE  : ECOMMERCE_ANALYTICS_DB
    WAREHOUSE : E_COMMERCE_ANALYTICS_WH
    SCHEMA    : BRONZE

  Prerequisites:
    - Script 01: RAW_CUSTOMERS, RAW_PRODUCTS, RAW_ORDERS, RAW_ORDER_ITEMS
    - Script 02: FILE_LOAD_LOG, BATCH_CONTROL
    - Script 03: SP_LOAD_CUSTOMERS, SP_LOAD_PRODUCTS,
                 SP_LOAD_ORDERS, SP_LOAD_ORDER_ITEMS

  This procedure is the single entry point for one batch.
  It calls the four source procedures sequentially and collects their VARIANT
  results. Each source procedure independently checks its own stage/file.

  Batch outcome:
    BRONZE_COMPLETED  - all four modules loaded or were already loaded.
    BRONZE_INCOMPLETE - at least one expected file was missing.
    BRONZE_FAILED     - at least one source procedure reported a failure,
                        or the master procedure encountered an exception.

  This script creates the procedure only. It does NOT create a Snowflake Task.
  The Task will be created in Script 05 with a fixed batch ID in its SQL body.
=============================================================================*/

USE WAREHOUSE E_COMMERCE_ANALYTICS_WH;
USE DATABASE ECOMMERCE_ANALYTICS_DB;
USE SCHEMA BRONZE;

CREATE OR REPLACE PROCEDURE
    ECOMMERCE_ANALYTICS_DB.BRONZE.SP_BRONZE_INGESTION(P_BATCH_ID VARCHAR)
RETURNS VARIANT
LANGUAGE SQL
EXECUTE AS OWNER
AS
$$
DECLARE
    V_MASTER_RUN_ID       VARCHAR(100);

    V_CUSTOMER_RESULT     VARIANT;
    V_PRODUCT_RESULT      VARIANT;
    V_ORDER_RESULT        VARIANT;
    V_ORDER_ITEM_RESULT   VARIANT;

    V_CUSTOMER_STATUS     VARCHAR(100);
    V_PRODUCT_STATUS      VARCHAR(100);
    V_ORDER_STATUS        VARCHAR(100);
    V_ORDER_ITEM_STATUS   VARCHAR(100);

    V_BATCH_STATUS        VARCHAR(40);
    V_ERROR_MESSAGE       VARCHAR(5000);
BEGIN
    -- 1. Validate the requested batch before invoking any source procedure.
    IF (P_BATCH_ID IS NULL OR NOT REGEXP_LIKE(P_BATCH_ID, '^BATCH_[0-9][0-9][0-9]$')) THEN
        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'status', 'FAILED',
            'message', 'Invalid BATCH_ID. Expected format: BATCH_001.'
        );
    END IF;

    V_MASTER_RUN_ID := UUID_STRING();

    -- 2. Initialize or refresh the batch-level control record.
    MERGE INTO ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL T
    USING (SELECT :P_BATCH_ID AS BATCH_ID) S
       ON T.BATCH_ID = S.BATCH_ID
    WHEN MATCHED THEN UPDATE SET
        T.BATCH_STATUS = 'BRONZE_RUNNING',
        T.INGESTION_RUN_ID = :V_MASTER_RUN_ID,
        T.STARTED_AT = CURRENT_TIMESTAMP(),
        T.COMPLETED_AT = NULL,
        T.LAST_ERROR_MESSAGE = NULL,
        T.UPDATED_AT = CURRENT_TIMESTAMP()
    WHEN NOT MATCHED THEN INSERT
        (BATCH_ID, BATCH_STATUS,
         CUSTOMER_STATUS, PRODUCT_STATUS, ORDER_STATUS, ORDER_ITEM_STATUS,
         INGESTION_RUN_ID, STARTED_AT, CREATED_AT, UPDATED_AT)
    VALUES
        (:P_BATCH_ID, 'BRONZE_RUNNING',
         'PENDING', 'PENDING', 'PENDING', 'PENDING',
         :V_MASTER_RUN_ID, CURRENT_TIMESTAMP(),
         CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP());

    -- Reset module statuses for this orchestration attempt.
    -- The individual procedures will set their own status to RUNNING,
    -- SUCCESS, SKIPPED, or FAILED.
    UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
       SET CUSTOMER_STATUS = 'PENDING',
           PRODUCT_STATUS = 'PENDING',
           ORDER_STATUS = 'PENDING',
           ORDER_ITEM_STATUS = 'PENDING',
           UPDATED_AT = CURRENT_TIMESTAMP()
     WHERE BATCH_ID = :P_BATCH_ID;

    -- 3. Call each source procedure sequentially and capture its VARIANT result.
    CALL ECOMMERCE_ANALYTICS_DB.BRONZE.SP_LOAD_CUSTOMERS(:P_BATCH_ID)
        INTO :V_CUSTOMER_RESULT;

    CALL ECOMMERCE_ANALYTICS_DB.BRONZE.SP_LOAD_PRODUCTS(:P_BATCH_ID)
        INTO :V_PRODUCT_RESULT;

    CALL ECOMMERCE_ANALYTICS_DB.BRONZE.SP_LOAD_ORDERS(:P_BATCH_ID)
        INTO :V_ORDER_RESULT;

    CALL ECOMMERCE_ANALYTICS_DB.BRONZE.SP_LOAD_ORDER_ITEMS(:P_BATCH_ID)
        INTO :V_ORDER_ITEM_RESULT;

    -- 4. Extract the status returned by each source procedure.
    V_CUSTOMER_STATUS := GET(V_CUSTOMER_RESULT, 'status')::VARCHAR;
    V_PRODUCT_STATUS := GET(V_PRODUCT_RESULT, 'status')::VARCHAR;
    V_ORDER_STATUS := GET(V_ORDER_RESULT, 'status')::VARCHAR;
    V_ORDER_ITEM_STATUS := GET(V_ORDER_ITEM_RESULT, 'status')::VARCHAR;

    -- 5. Determine the overall batch outcome.
    -- A missing file is INCOMPLETE, not successful.
    -- A returned FAILED status makes the batch FAILED.
    IF (
        V_CUSTOMER_STATUS = 'FAILED'
        OR V_PRODUCT_STATUS = 'FAILED'
        OR V_ORDER_STATUS = 'FAILED'
        OR V_ORDER_ITEM_STATUS = 'FAILED'
    ) THEN
        V_BATCH_STATUS := 'BRONZE_FAILED';
        V_ERROR_MESSAGE := 'One or more source procedures failed. Review FILE_LOAD_LOG and the returned module results.';

    ELSEIF (
        V_CUSTOMER_STATUS = 'SKIPPED_MISSING_FILE'
        OR V_PRODUCT_STATUS = 'SKIPPED_MISSING_FILE'
        OR V_ORDER_STATUS = 'SKIPPED_MISSING_FILE'
        OR V_ORDER_ITEM_STATUS = 'SKIPPED_MISSING_FILE'
    ) THEN
        V_BATCH_STATUS := 'BRONZE_INCOMPLETE';
        V_ERROR_MESSAGE := 'One or more expected source files were not found in their stages. Upload missing files and rerun this batch.';

    ELSEIF (
        V_CUSTOMER_STATUS IN ('SUCCESS', 'ALREADY_LOADED', 'ALREADY_LOADED_BY_COPY_HISTORY')
        AND V_PRODUCT_STATUS IN ('SUCCESS', 'ALREADY_LOADED', 'ALREADY_LOADED_BY_COPY_HISTORY')
        AND V_ORDER_STATUS IN ('SUCCESS', 'ALREADY_LOADED', 'ALREADY_LOADED_BY_COPY_HISTORY')
        AND V_ORDER_ITEM_STATUS IN ('SUCCESS', 'ALREADY_LOADED', 'ALREADY_LOADED_BY_COPY_HISTORY')
    ) THEN
        V_BATCH_STATUS := 'BRONZE_COMPLETED';
        V_ERROR_MESSAGE := NULL;

    ELSE
        V_BATCH_STATUS := 'BRONZE_FAILED';
        V_ERROR_MESSAGE := 'Unexpected source-procedure status. Review the returned module results and FILE_LOAD_LOG.';
    END IF;

    -- 6. Persist the final batch status and module outcomes.
    UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
       SET BATCH_STATUS = :V_BATCH_STATUS,
           CUSTOMER_STATUS = COALESCE(:V_CUSTOMER_STATUS, 'FAILED'),
           PRODUCT_STATUS = COALESCE(:V_PRODUCT_STATUS, 'FAILED'),
           ORDER_STATUS = COALESCE(:V_ORDER_STATUS, 'FAILED'),
           ORDER_ITEM_STATUS = COALESCE(:V_ORDER_ITEM_STATUS, 'FAILED'),
           INGESTION_RUN_ID = :V_MASTER_RUN_ID,
           LAST_ERROR_MESSAGE = :V_ERROR_MESSAGE,
           COMPLETED_AT = CURRENT_TIMESTAMP(),
           UPDATED_AT = CURRENT_TIMESTAMP()
     WHERE BATCH_ID = :P_BATCH_ID;

    -- 7. Return a detailed execution summary to the caller / Snowflake Task.
    RETURN OBJECT_CONSTRUCT(
        'batch_id', P_BATCH_ID,
        'master_run_id', V_MASTER_RUN_ID,
        'batch_status', V_BATCH_STATUS,
        'message', V_ERROR_MESSAGE,
        'modules', OBJECT_CONSTRUCT(
            'customers', V_CUSTOMER_RESULT,
            'products', V_PRODUCT_RESULT,
            'orders', V_ORDER_RESULT,
            'order_items', V_ORDER_ITEM_RESULT
        )
    );

EXCEPTION
    WHEN OTHER THEN
        V_ERROR_MESSAGE := SQLERRM;

        -- Preserve a failed batch state if the batch-control row exists.
        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET BATCH_STATUS = 'BRONZE_FAILED',
               LAST_ERROR_MESSAGE = :V_ERROR_MESSAGE,
               INGESTION_RUN_ID = COALESCE(:V_MASTER_RUN_ID, INGESTION_RUN_ID),
               COMPLETED_AT = CURRENT_TIMESTAMP(),
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'master_run_id', V_MASTER_RUN_ID,
            'batch_status', 'BRONZE_FAILED',
            'error_message', V_ERROR_MESSAGE,
            'customer_result', V_CUSTOMER_RESULT,
            'product_result', V_PRODUCT_RESULT,
            'order_result', V_ORDER_RESULT,
            'order_item_result', V_ORDER_ITEM_RESULT
        );
END;
$$;

-- ---------------------------------------------------------------------------
-- Verify that the master procedure exists.
-- ---------------------------------------------------------------------------
SHOW PROCEDURES LIKE 'SP_BRONZE_INGESTION'
    IN SCHEMA ECOMMERCE_ANALYTICS_DB.BRONZE;

-- Do not execute the master procedure until Script 03 has compiled and
-- the intended batch files have been uploaded to their four stages.
*
€˜õŸ 8ef4a813a92720f66bad4c216abac2dc
˝
Snowflakes/Checks/Checks.sql∞select * from ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL;
select * from ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG;
select * from ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_CUSTOMERS;
select * from ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_PRODUCTS;
select * from ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_ORDERS;
select * from ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_ORDER_ITEMS;

list @ECOMMERCE_ANALYTICS_DB.BRONZE.PRODUCT_STAGE;

SELECT
    BATCH_ID,
    SOURCE_NAME,
    FILE_NAME,
    LOAD_STATUS,
    ROWS_PARSED,
    ROWS_LOADED,
    ERROR_CODE,
    ERROR_STATE,
    ERROR_MESSAGE,
    STARTED_AT,
    COMPLETED_AT
FROM ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
WHERE BATCH_ID = 'BATCH_001'
ORDER BY CREATED_AT DESC;

LIST @ECOMMERCE_ANALYTICS_DB.BRONZE.CUSTOMER_STAGE;

LIST @ECOMMERCE_ANALYTICS_DB.BRONZE.PRODUCT_STAGE;

LIST @ECOMMERCE_ANALYTICS_DB.BRONZE.ORDERS_STAGE;

LIST @ECOMMERCE_ANALYTICS_DB.BRONZE.ORDER_ITEMS_STAGE;


SELECT *
FROM ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
WHERE BATCH_ID = 'BATCH_001';

LIST @ECOMMERCE_ANALYTICS_DB.BRONZE.CUSTOMER_STAGE;

SELECT 'RAW_CUSTOMERS' AS TABLE_NAME, BATCH_ID, COUNT(*) AS ROW_COUNT
FROM ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_CUSTOMERS
GROUP BY BATCH_ID

UNION ALL

SELECT 'RAW_PRODUCTS', BATCH_ID, COUNT(*)
FROM ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_PRODUCTS
GROUP BY BATCH_ID

UNION ALL

SELECT 'RAW_ORDERS', BATCH_ID, COUNT(*)
FROM ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_ORDERS
GROUP BY BATCH_ID

UNION ALL

SELECT 'RAW_ORDER_ITEMS', BATCH_ID, COUNT(*)
FROM ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_ORDER_ITEMS
GROUP BY BATCH_ID

ORDER BY BATCH_ID, TABLE_NAME;*
€˜õŸ fa45425df791538b7ae838c68b80616b
âH
)Snowflakes/Checks/final_batch_1_check.sqlØGSELECT
    BATCH_ID,
    SOURCE_FILE_NAME,
    COUNT(*) AS LOADED_RECORDS
FROM ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_CUSTOMERS
WHERE BATCH_ID = 'BATCH_001'
GROUP BY BATCH_ID, SOURCE_FILE_NAME;

SELECT BATCH_ID, SOURCE_FILE_NAME, COUNT(*) AS LOADED_RECORDS
FROM ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_PRODUCTS
WHERE BATCH_ID = 'BATCH_001'
GROUP BY BATCH_ID, SOURCE_FILE_NAME;

SELECT BATCH_ID, SOURCE_FILE_NAME, COUNT(*) AS LOADED_RECORDS
FROM ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_ORDERS
WHERE BATCH_ID = 'BATCH_001'
GROUP BY BATCH_ID, SOURCE_FILE_NAME;

SELECT BATCH_ID, SOURCE_FILE_NAME, COUNT(*) AS LOADED_RECORDS
FROM ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_ORDER_ITEMS
WHERE BATCH_ID = 'BATCH_001'
GROUP BY BATCH_ID, SOURCE_FILE_NAME;

SELECT 'SILVER_CUSTOMERS' AS TABLE_NAME, COUNT(*) AS TOTAL_RECORDS
FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_CUSTOMERS

UNION ALL

SELECT 'SILVER_PRODUCTS', COUNT(*)
FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_PRODUCTS

UNION ALL

SELECT 'SILVER_ORDERS', COUNT(*)
FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_ORDERS

UNION ALL

SELECT 'SILVER_ORDER_ITEMS', COUNT(*)
FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_ORDER_ITEMS;

SELECT
    'CUSTOMERS' AS ENTITY,
    QUARANTINE_STATUS,
    REJECTION_TYPE,
    COUNT(*) AS TOTAL_RECORDS
FROM ECOMMERCE_ANALYTICS_DB.SILVER.QUARANTINE_CUSTOMERS
WHERE BATCH_ID = 'BATCH_001'
GROUP BY QUARANTINE_STATUS, REJECTION_TYPE

UNION ALL

SELECT
    'PRODUCTS',
    QUARANTINE_STATUS,
    REJECTION_TYPE,
    COUNT(*)
FROM ECOMMERCE_ANALYTICS_DB.SILVER.QUARANTINE_PRODUCTS
WHERE BATCH_ID = 'BATCH_001'
GROUP BY QUARANTINE_STATUS, REJECTION_TYPE

UNION ALL

SELECT
    'ORDERS',
    QUARANTINE_STATUS,
    REJECTION_TYPE,
    COUNT(*)
FROM ECOMMERCE_ANALYTICS_DB.SILVER.QUARANTINE_ORDERS
WHERE BATCH_ID = 'BATCH_001'
GROUP BY QUARANTINE_STATUS, REJECTION_TYPE

UNION ALL

SELECT
    'ORDER_ITEMS',
    QUARANTINE_STATUS,
    REJECTION_TYPE,
    COUNT(*)
FROM ECOMMERCE_ANALYTICS_DB.SILVER.QUARANTINE_ORDER_ITEMS
WHERE BATCH_ID = 'BATCH_001'
GROUP BY QUARANTINE_STATUS, REJECTION_TYPE

ORDER BY ENTITY, QUARANTINE_STATUS, REJECTION_TYPE;

SELECT CUSTOMER_ID, COUNT(*)
FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_CUSTOMERS
GROUP BY CUSTOMER_ID
HAVING COUNT(*) > 1;

SELECT PRODUCT_ID, COUNT(*)
FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_PRODUCTS
GROUP BY PRODUCT_ID
HAVING COUNT(*) > 1;

SELECT ORDER_ID, COUNT(*)
FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_ORDERS
GROUP BY ORDER_ID
HAVING COUNT(*) > 1;

SELECT ORDER_ITEM_ID, COUNT(*)
FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_ORDER_ITEMS
GROUP BY ORDER_ITEM_ID
HAVING COUNT(*) > 1;

SELECT o.ORDER_ID, o.CUSTOMER_ID
FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_ORDERS o
LEFT JOIN ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_CUSTOMERS c
    ON o.CUSTOMER_ID = c.CUSTOMER_ID
WHERE c.CUSTOMER_ID IS NULL;

SELECT
    i.ORDER_ITEM_ID,
    i.ORDER_ID,
    i.PRODUCT_ID
FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_ORDER_ITEMS i
LEFT JOIN ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_ORDERS o
    ON i.ORDER_ID = o.ORDER_ID
LEFT JOIN ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_PRODUCTS p
    ON i.PRODUCT_ID = p.PRODUCT_ID
WHERE o.ORDER_ID IS NULL
   OR p.PRODUCT_ID IS NULL;

   SELECT
    COUNT(*) AS SNAPSHOT_RECORDS,
    COUNT(DISTINCT CUSTOMER_ID) AS DISTINCT_CUSTOMERS,
    COUNT_IF(DBT_VALID_TO IS NULL) AS CURRENT_CUSTOMER_VERSIONS,
    COUNT_IF(LAST_UPDATED_AT IS NULL) AS NULL_UPDATE_TIMESTAMPS
FROM ECOMMERCE_ANALYTICS_DB.DBT_SNAPSHOTS.SNAP_CUSTOMERS;

SELECT
    BATCH_ID,
    SOURCE_FILE_NAME,
    COUNT(*) AS LOADED_RECORDS
FROM ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_ORDER_ITEMS
WHERE BATCH_ID = 'BATCH_001'
GROUP BY BATCH_ID, SOURCE_FILE_NAME;

SELECT
    'CUSTOMERS' AS ENTITY,
    CUSTOMER_ID AS BUSINESS_KEY,
    REJECTION_TYPE,
    REJECT_REASON,
    VALIDATION_STATUS,
    QUARANTINE_STATUS
FROM ECOMMERCE_ANALYTICS_DB.SILVER.QUARANTINE_CUSTOMERS
WHERE BATCH_ID = 'BATCH_001'

UNION ALL

SELECT
    'PRODUCTS',
    PRODUCT_ID,
    REJECTION_TYPE,
    REJECT_REASON,
    VALIDATION_STATUS,
    QUARANTINE_STATUS
FROM ECOMMERCE_ANALYTICS_DB.SILVER.QUARANTINE_PRODUCTS
WHERE BATCH_ID = 'BATCH_001'

UNION ALL

SELECT
    'ORDERS',
    ORDER_ID,
    REJECTION_TYPE,
    REJECT_REASON,
    VALIDATION_STATUS,
    QUARANTINE_STATUS
FROM ECOMMERCE_ANALYTICS_DB.SILVER.QUARANTINE_ORDERS
WHERE BATCH_ID = 'BATCH_001'

UNION ALL

SELECT
    'ORDER_ITEMS',
    ORDER_ITEM_ID,
    REJECTION_TYPE,
    REJECT_REASON,
    VALIDATION_STATUS,
    QUARANTINE_STATUS
FROM ECOMMERCE_ANALYTICS_DB.SILVER.QUARANTINE_ORDER_ITEMS
WHERE BATCH_ID = 'BATCH_001'

ORDER BY ENTITY, BUSINESS_KEY;

SELECT
    'BRONZE' AS LAYER,
    COUNT(*) AS TOTAL_RECORDS
FROM ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_ORDER_ITEMS
WHERE BATCH_ID = 'BATCH_001'

UNION ALL

SELECT
    'SILVER',
    COUNT(*)
FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_ORDER_ITEMS
WHERE BATCH_ID = 'BATCH_001'

UNION ALL

SELECT
    'QUARANTINE',
    COUNT(*)
FROM ECOMMERCE_ANALYTICS_DB.SILVER.QUARANTINE_ORDER_ITEMS
WHERE BATCH_ID = 'BATCH_001';

DESC TABLE ECOMMERCE_ANALYTICS_DB.SILVER.QUARANTINE_CUSTOMERS;

DESC TABLE ECOMMERCE_ANALYTICS_DB.SILVER.QUARANTINE_PRODUCTS;

DESC TABLE ECOMMERCE_ANALYTICS_DB.SILVER.QUARANTINE_ORDERS;

DESC TABLE ECOMMERCE_ANALYTICS_DB.SILVER.QUARANTINE_ORDER_ITEMS;

WITH ITEM_TOTALS AS (
    SELECT
        ORDER_ID,
        SUM(QUANTITY * UNIT_PRICE) AS GROSS_ITEM_AMOUNT,
        SUM(ITEM_DISCOUNT) AS TOTAL_ITEM_DISCOUNT,
        SUM(ITEM_TAX) AS TOTAL_ITEM_TAX,
        SUM(
            QUANTITY * UNIT_PRICE
            - ITEM_DISCOUNT
            + ITEM_TAX
        ) AS NET_ITEM_AMOUNT
    FROM ECOMMERCE_ANALYTICS_DB.GOLD.FACT_ORDER_ITEMS
    GROUP BY ORDER_ID
)

SELECT
    O.ORDER_ID,
    O.TOTAL_ORDER_AMOUNT AS HEADER_TOTAL,
    COALESCE(I.GROSS_ITEM_AMOUNT, 0) AS GROSS_ITEM_AMOUNT,
    COALESCE(I.TOTAL_ITEM_DISCOUNT, 0) AS ITEM_DISCOUNT,
    COALESCE(I.TOTAL_ITEM_TAX, 0) AS ITEM_TAX,
    COALESCE(I.NET_ITEM_AMOUNT, 0) AS NET_ITEM_AMOUNT,

    O.SHIPPING_FEE,
    O.DISCOUNT_AMOUNT,
    O.TAX_AMOUNT,

    COALESCE(I.NET_ITEM_AMOUNT, 0)
        + O.SHIPPING_FEE
        - O.DISCOUNT_AMOUNT
        + O.TAX_AMOUNT AS EXPECTED_ORDER_TOTAL,

    O.TOTAL_ORDER_AMOUNT -
    (
        COALESCE(I.NET_ITEM_AMOUNT, 0)
        + O.SHIPPING_FEE
        - O.DISCOUNT_AMOUNT
        + O.TAX_AMOUNT
    ) AS DIFFERENCE

FROM ECOMMERCE_ANALYTICS_DB.GOLD.FACT_ORDERS O
LEFT JOIN ITEM_TOTALS I
    ON O.ORDER_ID = I.ORDER_ID
ORDER BY O.ORDER_ID;

SELECT
    ORDER_ID,
    ORDER_ITEM_ID,
    PRODUCT_ID,
    QUANTITY,
    UNIT_PRICE,
    ITEM_DISCOUNT,
    ITEM_TAX,
    REJECTION_TYPE,
    REJECT_REASON,
    QUARANTINE_STATUS
FROM ECOMMERCE_ANALYTICS_DB.SILVER.QUARANTINE_ORDER_ITEMS
WHERE BATCH_ID = 'BATCH_001'
  AND ORDER_ID IN (
      'ORD0003',
      'ORD0004',
      'ORD0006',
      'ORD0007',
      'ORD0008',
      'ORD0010',
      'ORD0013',
      'ORD0015',
      'ORD0017',
      'ORD0020'
  )
ORDER BY ORDER_ID, ORDER_ITEM_ID;

SELECT
    ORDER_ID,
    ORDER_ITEM_ID,
    PRODUCT_ID,
    QUANTITY,
    UNIT_PRICE,
    ITEM_DISCOUNT,
    ITEM_TAX,
    REJECTION_TYPE,
    REJECT_REASON,
    QUARANTINE_STATUS
FROM ECOMMERCE_ANALYTICS_DB.SILVER.QUARANTINE_ORDER_ITEMS
WHERE BATCH_ID = 'BATCH_001'
  AND ORDER_ID IN (
      'ORD0006',
      'ORD0010',
      'ORD0015',
      'ORD0020'
  )
ORDER BY ORDER_ID, ORDER_ITEM_ID;

SELECT
    ORDER_ID,
    ORDER_ITEM_ID,
    PRODUCT_ID,
    QUANTITY,
    UNIT_PRICE,
    ITEM_DISCOUNT,
    ITEM_TAX,
    QUANTITY * UNIT_PRICE
        - ITEM_DISCOUNT
        + ITEM_TAX AS NET_ITEM_AMOUNT
FROM ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_ORDER_ITEMS
WHERE BATCH_ID = 'BATCH_001'
  AND ORDER_ID IN (
      'ORD0006',
      'ORD0010',
      'ORD0015',
      'ORD0020'
  )
ORDER BY ORDER_ID, ORDER_ITEM_ID;

SELECT
    ORDER_ID,
    TOTAL_ORDER_AMOUNT,
    SHIPPING_FEE,
    DISCOUNT_AMOUNT,
    TAX_AMOUNT
FROM ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_ORDERS
WHERE BATCH_ID = 'BATCH_001'
  AND ORDER_ID IN (
      'ORD0006',
      'ORD0010',
      'ORD0015',
      'ORD0020'
  )
ORDER BY ORDER_ID;

WITH ITEM_TOTALS AS (
    SELECT
        ORDER_ID,
        COUNT(*) AS SOURCE_ITEM_COUNT,
        SUM(QUANTITY * UNIT_PRICE) AS GROSS_ITEM_AMOUNT,
        SUM(ITEM_DISCOUNT) AS ITEM_DISCOUNT,
        SUM(ITEM_TAX) AS ITEM_TAX,
        SUM(
            QUANTITY * UNIT_PRICE
            - ITEM_DISCOUNT
            + ITEM_TAX
        ) AS NET_ITEM_AMOUNT
    FROM ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_ORDER_ITEMS
    WHERE BATCH_ID = 'BATCH_001'
    GROUP BY ORDER_ID
)

SELECT
    O.ORDER_ID,
    O.TOTAL_ORDER_AMOUNT AS HEADER_TOTAL,
    COALESCE(I.SOURCE_ITEM_COUNT, 0) AS SOURCE_ITEM_COUNT,
    COALESCE(I.NET_ITEM_AMOUNT, 0) AS NET_ITEM_AMOUNT,
    O.SHIPPING_FEE,
    O.DISCOUNT_AMOUNT,
    O.TAX_AMOUNT,

    COALESCE(I.NET_ITEM_AMOUNT, 0)
        + O.SHIPPING_FEE
        - O.DISCOUNT_AMOUNT
        + O.TAX_AMOUNT AS EXPECTED_TOTAL,

    O.TOTAL_ORDER_AMOUNT -
    (
        COALESCE(I.NET_ITEM_AMOUNT, 0)
        + O.SHIPPING_FEE
        - O.DISCOUNT_AMOUNT
        + O.TAX_AMOUNT
    ) AS DIFFERENCE

FROM ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_ORDERS O
LEFT JOIN ITEM_TOTALS I
    ON O.ORDER_ID = I.ORDER_ID
WHERE O.BATCH_ID = 'BATCH_001'
ORDER BY O.ORDER_ID;*
€˜õŸ 9f54cd5596476044f4ed0294cbf8c67c
åN
)Snowflakes/Checks/final_batch_2_check.sql≤MSELECT
    'CUSTOMERS' AS ENTITY,
    COUNT(*) AS TOTAL_RECORDS,
    COUNT(DISTINCT CUSTOMER_ID) AS DISTINCT_RECORDS
FROM ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_CUSTOMERS
WHERE BATCH_ID = 'BATCH_002'

UNION ALL

SELECT
    'PRODUCTS',
    COUNT(*),
    COUNT(DISTINCT PRODUCT_ID)
FROM ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_PRODUCTS
WHERE BATCH_ID = 'BATCH_002'

UNION ALL

SELECT
    'ORDERS',
    COUNT(*),
    COUNT(DISTINCT ORDER_ID)
FROM ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_ORDERS
WHERE BATCH_ID = 'BATCH_002'

UNION ALL

SELECT
    'ORDER_ITEMS',
    COUNT(*),
    COUNT(DISTINCT ORDER_ITEM_ID)
FROM ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_ORDER_ITEMS
WHERE BATCH_ID = 'BATCH_002';

------

SELECT *
FROM ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
WHERE BATCH_ID = 'BATCH_002'
ORDER BY SOURCE_FILE_NAME;

-------
SELECT 'SILVER_CUSTOMERS' AS TABLE_NAME, COUNT(*) AS TOTAL_RECORDS
FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_CUSTOMERS

UNION ALL

SELECT 'SILVER_PRODUCTS', COUNT(*)
FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_PRODUCTS

UNION ALL

SELECT 'SILVER_ORDERS', COUNT(*)
FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_ORDERS

UNION ALL

SELECT 'SILVER_ORDER_ITEMS', COUNT(*)
FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_ORDER_ITEMS;

-------
SELECT 'CUSTOMERS' AS ENTITY, CUSTOMER_ID AS BUSINESS_KEY, COUNT(*) AS RECORD_COUNT
FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_CUSTOMERS
GROUP BY CUSTOMER_ID
HAVING COUNT(*) > 1

UNION ALL

SELECT 'PRODUCTS', PRODUCT_ID, COUNT(*)
FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_PRODUCTS
GROUP BY PRODUCT_ID
HAVING COUNT(*) > 1

UNION ALL

SELECT 'ORDERS', ORDER_ID, COUNT(*)
FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_ORDERS
GROUP BY ORDER_ID
HAVING COUNT(*) > 1

UNION ALL

SELECT 'ORDER_ITEMS', ORDER_ITEM_ID, COUNT(*)
FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_ORDER_ITEMS
GROUP BY ORDER_ITEM_ID
HAVING COUNT(*) > 1;

------
SELECT
    'CUSTOMERS' AS ENTITY,
    COUNT(*) AS BATCH_001_RECORDS
FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_CUSTOMERS
WHERE BATCH_ID = 'BATCH_001'

UNION ALL

SELECT 'PRODUCTS', COUNT(*)
FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_PRODUCTS
WHERE BATCH_ID = 'BATCH_001'

UNION ALL

SELECT 'ORDERS', COUNT(*)
FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_ORDERS
WHERE BATCH_ID = 'BATCH_001'

UNION ALL

SELECT 'ORDER_ITEMS', COUNT(*)
FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_ORDER_ITEMS
WHERE BATCH_ID = 'BATCH_001';

-------
SELECT
'ORDERS' AS ENTITY,
    QUARANTINE_STATUS,
    REJECTION_TYPE,
    COUNT(*) AS TOTAL_RECORDS
FROM ECOMMERCE_ANALYTICS_DB.SILVER.QUARANTINE_ORDERS

GROUP BY  QUARANTINE_STATUS, REJECTION_TYPE

ORDER BY QUARANTINE_STATUS, REJECTION_TYPE;

-----
SELECT 'CUSTOMERS' AS ENTITY, QUARANTINE_STATUS, REJECTION_TYPE,
       COUNT(*) AS TOTAL_RECORDS
FROM ECOMMERCE_ANALYTICS_DB.SILVER.QUARANTINE_CUSTOMERS
GROUP BY QUARANTINE_STATUS, REJECTION_TYPE

UNION ALL

SELECT 'PRODUCTS', QUARANTINE_STATUS, REJECTION_TYPE, COUNT(*)
FROM ECOMMERCE_ANALYTICS_DB.SILVER.QUARANTINE_PRODUCTS
GROUP BY QUARANTINE_STATUS, REJECTION_TYPE

UNION ALL

SELECT 'ORDERS', QUARANTINE_STATUS, REJECTION_TYPE, COUNT(*)
FROM ECOMMERCE_ANALYTICS_DB.SILVER.QUARANTINE_ORDERS
GROUP BY QUARANTINE_STATUS, REJECTION_TYPE

UNION ALL

SELECT 'ORDER_ITEMS', QUARANTINE_STATUS, REJECTION_TYPE, COUNT(*)
FROM ECOMMERCE_ANALYTICS_DB.SILVER.QUARANTINE_ORDER_ITEMS
GROUP BY QUARANTINE_STATUS, REJECTION_TYPE

ORDER BY ENTITY, QUARANTINE_STATUS, REJECTION_TYPE;

-----
SELECT
    ENTITY,
    BUSINESS_KEY,
    REJECTION_TYPE,
    QUARANTINE_STATUS,
    RECOVERED_IN_BATCH_ID,
    RESOLVED_AT
FROM (
    SELECT
        'ORDERS' AS ENTITY,
        ORDER_ID AS BUSINESS_KEY,
        REJECTION_TYPE,
        QUARANTINE_STATUS,
        RECOVERED_IN_BATCH_ID,
        RESOLVED_AT
    FROM ECOMMERCE_ANALYTICS_DB.SILVER.QUARANTINE_ORDERS
    WHERE ORDER_ID IN ('ORD0001', 'ORD0012')

    UNION ALL

    SELECT
        'ORDER_ITEMS',
        ORDER_ITEM_ID,
        REJECTION_TYPE,
        QUARANTINE_STATUS,
        RECOVERED_IN_BATCH_ID,
        RESOLVED_AT
    FROM ECOMMERCE_ANALYTICS_DB.SILVER.QUARANTINE_ORDER_ITEMS
    WHERE ORDER_ITEM_ID IN (
        'ITEM00001',
        'ITEM00002',
        'ITEM00021',
        'ITEM00023',
        'ITEM00024',
        'ITEM00055'
    )
);


------
SELECT
    ORDER_ITEM_ID,
    ORDER_ID,
    PRODUCT_ID,
    REJECTION_TYPE,
    REJECT_REASON,
    QUARANTINE_STATUS
FROM ECOMMERCE_ANALYTICS_DB.SILVER.QUARANTINE_ORDER_ITEMS
WHERE ORDER_ITEM_ID = 'ITEM00004';

-------
SELECT
    ORDER_ID,
    CUSTOMER_ID,
    ORDER_DATE,
    TOTAL_ORDER_AMOUNT,
    BATCH_ID
FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_ORDERS
WHERE ORDER_ID IN ('ORD0001', 'ORD0012');

------
SELECT
    ORDER_ITEM_ID,
    ORDER_ID,
    PRODUCT_ID,
    QUANTITY,
    UNIT_PRICE
FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_ORDER_ITEMS
WHERE ORDER_ITEM_ID IN (
    'ITEM00001',
    'ITEM00002',
    'ITEM00021',
    'ITEM00023',
    'ITEM00024',
    'ITEM00055'
)
ORDER BY ORDER_ITEM_ID;

-------
SELECT
    o.ORDER_ID,
    o.CUSTOMER_ID
FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_ORDERS o
LEFT JOIN ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_CUSTOMERS c
    ON o.CUSTOMER_ID = c.CUSTOMER_ID
WHERE c.CUSTOMER_ID IS NULL;

--------
SELECT
    oi.ORDER_ITEM_ID,
    oi.PRODUCT_ID
FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_ORDER_ITEMS oi
LEFT JOIN ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_PRODUCTS p
    ON oi.PRODUCT_ID = p.PRODUCT_ID
WHERE p.PRODUCT_ID IS NULL;

------
SELECT
    oi.ORDER_ITEM_ID,
    oi.ORDER_ID
FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_ORDER_ITEMS oi
LEFT JOIN ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_ORDERS o
    ON oi.ORDER_ID = o.ORDER_ID
WHERE o.ORDER_ID IS NULL;

------
SELECT
    COUNT(*) AS TOTAL_SNAPSHOT_ROWS,
    COUNT(DISTINCT CUSTOMER_ID) AS DISTINCT_CUSTOMERS,
    COUNT_IF(DBT_VALID_TO IS NULL) AS CURRENT_RECORDS,
    COUNT_IF(DBT_VALID_FROM IS NULL) AS NULL_VALID_FROM
FROM ECOMMERCE_ANALYTICS_DB.DBT_SNAPSHOTS.SNAP_CUSTOMERS;


------
SELECT
    CUSTOMER_ID,
    CUSTOMER_NAME,
    LAST_UPDATED_AT,
    DBT_VALID_FROM,
    DBT_VALID_TO
FROM ECOMMERCE_ANALYTICS_DB.DBT_SNAPSHOTS.SNAP_CUSTOMERS
WHERE CUSTOMER_ID IN (
    'CUST026',
    'CUST027',
    'CUST028',
    'CUST029',
    'CUST031',
    'CUST032'
)
ORDER BY CUSTOMER_ID;


-----
SELECT 'DIM_CUSTOMER' AS TABLE_NAME, COUNT(*) AS TOTAL_RECORDS
FROM ECOMMERCE_ANALYTICS_DB.GOLD.DIM_CUSTOMER

UNION ALL

SELECT 'DIM_PRODUCT', COUNT(*)
FROM ECOMMERCE_ANALYTICS_DB.GOLD.DIM_PRODUCT

UNION ALL

SELECT 'FACT_ORDERS', COUNT(*)
FROM ECOMMERCE_ANALYTICS_DB.GOLD.FACT_ORDERS

UNION ALL

SELECT 'FACT_ORDER_ITEMS', COUNT(*)
FROM ECOMMERCE_ANALYTICS_DB.GOLD.FACT_ORDER_ITEMS;


-----
SELECT
    f.ORDER_ID,
    f.CUSTOMER_ID
FROM ECOMMERCE_ANALYTICS_DB.GOLD.FACT_ORDERS f
LEFT JOIN ECOMMERCE_ANALYTICS_DB.GOLD.DIM_CUSTOMER d
    ON f.CUSTOMER_ID = d.CUSTOMER_ID
WHERE d.CUSTOMER_ID IS NULL;

------
SELECT
    f.ORDER_ITEM_ID,
    f.ORDER_ID,
    f.PRODUCT_ID
FROM ECOMMERCE_ANALYTICS_DB.GOLD.FACT_ORDER_ITEMS f
LEFT JOIN ECOMMERCE_ANALYTICS_DB.GOLD.FACT_ORDERS o
    ON f.ORDER_ID = o.ORDER_ID
LEFT JOIN ECOMMERCE_ANALYTICS_DB.GOLD.DIM_PRODUCT p
    ON f.PRODUCT_ID = p.PRODUCT_ID
WHERE o.ORDER_ID IS NULL
   OR p.PRODUCT_ID IS NULL;

------
WITH ITEM_TOTALS AS (
    SELECT
        ORDER_ID,
        SUM(QUANTITY * UNIT_PRICE) AS GROSS_ITEM_AMOUNT,
        SUM(ITEM_DISCOUNT) AS ITEM_DISCOUNT,
        SUM(ITEM_TAX) AS ITEM_TAX,
        SUM(
            QUANTITY * UNIT_PRICE
            - ITEM_DISCOUNT
            + ITEM_TAX
        ) AS NET_ITEM_AMOUNT
    FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_ORDER_ITEMS
    GROUP BY ORDER_ID
)

SELECT
    o.ORDER_ID,
    o.TOTAL_ORDER_AMOUNT AS HEADER_TOTAL,
    i.GROSS_ITEM_AMOUNT,
    i.ITEM_DISCOUNT,
    i.ITEM_TAX,
    i.NET_ITEM_AMOUNT,
    o.SHIPPING_FEE,
    o.DISCOUNT_AMOUNT,
    o.TAX_AMOUNT,

    (
        i.NET_ITEM_AMOUNT
        + o.SHIPPING_FEE
        - o.DISCOUNT_AMOUNT
        + o.TAX_AMOUNT
    ) AS EXPECTED_ORDER_TOTAL,

    o.TOTAL_ORDER_AMOUNT -
    (
        i.NET_ITEM_AMOUNT
        + o.SHIPPING_FEE
        - o.DISCOUNT_AMOUNT
        + o.TAX_AMOUNT
    ) AS DIFFERENCE

FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_ORDERS o
JOIN ITEM_TOTALS i
    ON o.ORDER_ID = i.ORDER_ID

ORDER BY o.ORDER_ID;

-----
WITH ITEM_TOTALS AS (
    SELECT
        ORDER_ID,
        SUM(
            QUANTITY * UNIT_PRICE
            - ITEM_DISCOUNT
            + ITEM_TAX
        ) AS NET_ITEM_AMOUNT
    FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_ORDER_ITEMS
    GROUP BY ORDER_ID
),

RECONCILIATION AS (
    SELECT
        o.ORDER_ID,
        o.TOTAL_ORDER_AMOUNT -
        (
            i.NET_ITEM_AMOUNT
            + o.SHIPPING_FEE
            - o.DISCOUNT_AMOUNT
            + o.TAX_AMOUNT
        ) AS DIFFERENCE
    FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_ORDERS o
    JOIN ITEM_TOTALS i
        ON o.ORDER_ID = i.ORDER_ID
)

SELECT
    COUNT(*) AS RECONCILED_ORDERS,
    COUNT_IF(DIFFERENCE = 0) AS PASSED_ORDERS,
    COUNT_IF(DIFFERENCE <> 0) AS FAILED_ORDERS
FROM RECONCILIATION;

select customer_id from ECOMMERCE_ANALYTICS_DB.DBT_SNAPSHOTS.SNAP_CUSTOMERS group by customer_id having count(customer_id)>1;

SELECT
    CUSTOMER_ID,
    CUSTOMER_NAME,
    CITY,
    STATE,
    EMAIL,
    LAST_UPDATED_AT,
    BATCH_ID,
    SOURCE_FILE_NAME,
    SOURCE_ROW_NUMBER,
    INGESTION_RUN_ID
FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_CUSTOMERS
WHERE CUSTOMER_ID = 'CUST001';

SELECT *
FROM ECOMMERCE_ANALYTICS_DB.DBT_SNAPSHOTS.SNAP_CUSTOMERS
WHERE CUSTOMER_ID = 'CUST001'
ORDER BY DBT_VALID_FROM;

UPDATE ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_CUSTOMERS
SET
    CUSTOMER_NAME = 'Aarav Kumar Nair',
    CITY = 'Bengaluru',
    STATE = 'Karnataka',
    LAST_UPDATED_AT = '2026-12-19 10:00:00'
WHERE CUSTOMER_ID = 'CUST001';

SELECT
    CUSTOMER_ID,
    CUSTOMER_NAME,
    CITY,
    STATE,
    LAST_UPDATED_AT,
    DBT_VALID_FROM,
    DBT_VALID_TO
FROM ECOMMERCE_ANALYTICS_DB.DBT_SNAPSHOTS.SNAP_CUSTOMERS
WHERE CUSTOMER_ID = 'CUST001'
ORDER BY DBT_VALID_FROM;*
€˜õŸ 0e8f6edb51ce46a1687e5f0c8e6721c7
ò
!Snowflakes/CleanUp/DBTCleanUP.sql∆USE DATABASE ECOMMERCE_ANALYTICS_DB;

-- Staging
DROP VIEW IF EXISTS DBT_DEV.STG_CUSTOMERS;
DROP VIEW IF EXISTS DBT_DEV.STG_PRODUCTS;
DROP VIEW IF EXISTS DBT_DEV.STG_ORDERS;
DROP VIEW IF EXISTS DBT_DEV.STG_ORDER_ITEMS;

-- Customer intermediate
DROP VIEW IF EXISTS DBT_DEV.INT_CUSTOMERS_RANKED;
DROP VIEW IF EXISTS DBT_DEV.INT_CUSTOMERS_DEDUPLICATED;
DROP VIEW IF EXISTS DBT_DEV.INT_CUSTOMERS_VALIDATED;
DROP VIEW IF EXISTS DBT_DEV.INT_CUSTOMERS_REJECTED;

-- Product intermediate
DROP VIEW IF EXISTS DBT_DEV.INT_PRODUCTS_RANKED;
DROP VIEW IF EXISTS DBT_DEV.INT_PRODUCTS_DEDUPLICATED;
DROP VIEW IF EXISTS DBT_DEV.INT_PRODUCTS_VALIDATED;
DROP VIEW IF EXISTS DBT_DEV.INT_PRODUCTS_REJECTED;

-- Orders intermediate
DROP VIEW IF EXISTS DBT_DEV.INT_ORDERS_RANKED;
DROP VIEW IF EXISTS DBT_DEV.INT_ORDERS_DEDUPLICATED;
DROP VIEW IF EXISTS DBT_DEV.INT_ORDERS_VALIDATED;
DROP VIEW IF EXISTS DBT_DEV.INT_ORDERS_REJECTED;

-- Order items intermediate
DROP VIEW IF EXISTS DBT_DEV.INT_ORDER_ITEMS_RANKED;
DROP VIEW IF EXISTS DBT_DEV.INT_ORDER_ITEMS_DEDUPLICATED;
DROP VIEW IF EXISTS DBT_DEV.INT_ORDER_ITEMS_VALIDATED;
DROP VIEW IF EXISTS DBT_DEV.INT_ORDER_ITEMS_REJECTED;

-- Reprocessing intermediate
DROP VIEW IF EXISTS DBT_DEV.INT_NEW_CUSTOMER_KEYS;
DROP VIEW IF EXISTS DBT_DEV.INT_NEW_PRODUCT_KEYS;
DROP VIEW IF EXISTS DBT_DEV.INT_ORDERS_READY_FOR_REPROCESSING;
DROP VIEW IF EXISTS DBT_DEV.INT_ORDER_ITEMS_READY_FOR_REPROCESSING;

-- Customer
DROP TABLE IF EXISTS SILVER.SILVER_CUSTOMERS;
DROP TABLE IF EXISTS SILVER.QUARANTINE_CUSTOMERS;

-- Product
DROP TABLE IF EXISTS SILVER.SILVER_PRODUCTS;
DROP TABLE IF EXISTS SILVER.QUARANTINE_PRODUCTS;

-- Orders
DROP TABLE IF EXISTS SILVER.SILVER_ORDERS;
DROP TABLE IF EXISTS SILVER.QUARANTINE_ORDERS;

-- Order items
DROP TABLE IF EXISTS SILVER.SILVER_ORDER_ITEMS;
DROP TABLE IF EXISTS SILVER.QUARANTINE_ORDER_ITEMS;

DROP TABLE IF EXISTS DBT_SNAPSHOTS.SNAP_CUSTOMERS;

--GOLD ‚Äî Dimensions
DROP TABLE IF EXISTS GOLD.DIM_CUSTOMER;
DROP TABLE IF EXISTS GOLD.DIM_PRODUCT;
DROP TABLE IF EXISTS GOLD.DIM_DATE;

--GOLD ‚Äî Facts
DROP TABLE IF EXISTS GOLD.FACT_ORDERS;
DROP TABLE IF EXISTS GOLD.FACT_ORDER_ITEMS;

--GOLD ‚Äî Aggregates and enterprise view
DROP TABLE IF EXISTS GOLD.AGG_CUSTOMER_METRICS;
DROP TABLE IF EXISTS GOLD.AGG_PRODUCT_METRICS;
DROP TABLE IF EXISTS GOLD.AGG_ORDER_METRICS;
DROP TABLE IF EXISTS GOLD.VW_ENTERPRISE_SALES;
*
€˜õŸ 9b5d0e672f29b4e449b082d2c3b0259f
˜
VEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/macros/limit_zero.sql{% macro my_custom_macro() %}
    whatever
{% endmacro %}

{% macro limit_zero() %}
    {{ return(adapter.dispatch('limit_zero', 'dbt_utils')()) }}
{% endmacro %}

{% macro default__limit_zero() %}
    {{ return('limit 0') }}
{% endmacro %}*
⁄˜õŸ 1957561bf6ab4d18001fc89d012c014d
˚
QEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/macros/tests.sql˘
{% test assert_equal(model, actual, expected) %}
select * from {{ model }} where {{ actual }} != {{ expected }}

{% endtest %}


{% test not_empty_string(model, column_name) %}

select * from {{ model }} where {{ column_name }} = ''

{% endtest %}
*
⁄˜õŸ 0e8f09c90e1306a7c13321488f39700f
â
oEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/generic_tests/equality_less_columns.sqljwith data as (

    select * from {{ ref('data_test_equality_b') }}

)

select
    col_a, col_b
from data
*
⁄˜õŸ 40e122fced4065de6935b464f8e6ce87
ñ
oEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/generic_tests/recency_time_excluded.sqlˆwith yesterday_time as (
select
    1 as col1,
    2 as col2,
    {{ dbt.dateadd('day', -1, dbt.current_timestamp()) }} as created_at
)

select 
    col1, 
    col2, 
    {{ dbt.date_trunc('day', 'created_at') }} as created_at
from yesterday_time*
⁄˜õŸ 69efb75d5c8e319dd5e99a95d6058959
≥
oEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/generic_tests/recency_time_included.sqlìselect
    1 as col1,
    2 as col2,
    cast({{ dbt.dateadd('hour', -23, dbt.current_timestamp()) }} as {{ dbt.type_timestamp() }}) as created_at
*
⁄˜õŸ 1917f19bc283194dfb061ee86f82067b
î
rEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/generic_tests/test_equal_column_subset.sqlr{{ config(materialized='ephemeral') }}

select

  first_name,
  last_name,
  email

from {{ ref('data_people') }}
*
⁄˜õŸ b836b0b73c561e0f9cc21680ba344842
É
mEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/generic_tests/test_equal_rowcount.sqlfwith data as (

    select * from {{ ref('data_test_equal_rowcount') }}

)

select
    field
from data*
⁄˜õŸ 5e99fbc0099620284f9ece0fc9e9456e
Ì
uEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/generic_tests/test_equal_rowcount_empty_a.sqlHselect
    field
from {{ ref('data_test_equal_rowcount') }}
where 1 = 0
*
⁄˜õŸ e1355ac496ee2f5feb11634a49a46775
Ì
uEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/generic_tests/test_equal_rowcount_empty_b.sqlHselect
    field
from {{ ref('data_test_equal_rowcount') }}
where 1 = 0
*
⁄˜õŸ c8b546858735f43e4aa4f53d0763f221
ü
tEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/generic_tests/test_equal_rowcount_groups.sql{with data as (

    select * from {{ ref('data_test_equal_rowcount_groups_a') }}

)

select
    group_col, field
from data
*
⁄˜õŸ 1b830cb36c755ac00edc186ad0076d89
˛
vEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/generic_tests/test_fewer_rows_than_empty_b.sqlXselect
    col_a, field
from {{ ref('data_test_fewer_rows_than_table_1') }}
where 1 = 0
*
⁄˜õŸ 886d52a61afe3d83d4bd4fa53445fe8b
†
jEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/geo/test_haversine_distance_km.sqlÖwith data as (
    select * from {{ ref('data_haversine_km') }}
),
final as (
    select
        output as expected,
        cast(
            {{
                dbt_utils.haversine_distance(
                    lat1='lat_1',
                    lon1='lon_1',
                    lat2='lat_2',
                    lon2='lon_2',
                    unit='km'
                    )
            }} as {{ type_numeric() }}
        ) as actual
    from data
)
select
    expected,
    round(actual,0) as actual
from final
*
⁄˜õŸ d71420dbeb4fa97aa879142088c1910d
â
jEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/geo/test_haversine_distance_mi.sqlÓwith data as (
    select * from {{ ref('data_haversine_mi') }}
),
final as (
    select
        output as expected,
        cast(
            {{
                dbt_utils.haversine_distance(
                    lat1='lat_1',
                    lon1='lon_1',
                    lat2='lat_2',
                    lon2='lon_2',
                    unit='mi'
                    )
            }} as {{ type_numeric() }}
        ) as actual
    from data

    union all

    select
        output as expected,
        cast(
            {{
                dbt_utils.haversine_distance(
                    lat1='lat_1',
                    lon1='lon_1',
                    lat2='lat_2',
                    lon2='lon_2',
                    )
            }} as {{ type_numeric() }}
        ) as actual
    from data
)
select
    expected,
    round(actual,0) as actual
from final
*
⁄˜õŸ de3b50c5c7fc12553957d8b2fe0b2999
Ú
kEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/sql/test_generate_surrogate_key.sql÷
with data as (

    select * from {{ ref('data_generate_surrogate_key') }}

)

select
    {{ dbt_utils.generate_surrogate_key(['column_1']) }} as actual_column_1_only,
    expected_column_1_only,
    {{ dbt_utils.generate_surrogate_key(['column_1', 'column_2', 'column_3']) }} as actual_all_columns_list,
    expected_all_columns

from data
*
⁄˜õŸ b6a381cf532a0d6ae8d52c666ab7025f
≈
fEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/sql/test_get_column_values.sqlÆ
{% set column_values = dbt_utils.get_column_values(ref('data_get_column_values'), 'field', default=[], order_by="field") %}


{% if target.type == 'snowflake' %}

select
    {% for val in column_values -%}

        sum(case when field = '{{ val }}' then 1 else 0 end) as count_{{ val }}
        {%- if not loop.last %},{% endif -%}

    {%- endfor %}

from {{ ref('data_get_column_values') }}

{% else %}

select
    {% for val in column_values -%}

        {{ safe_cast("sum(case when field = '" ~ val ~ "' then 1 else 0 end)", type_string()) }} as count_{{ val }}
        {%- if not loop.last %},{% endif -%}

    {%- endfor %}

from {{ ref('data_get_column_values') }}

{% endif %}
*
⁄˜õŸ cbd366dcd25db1130604b9a425d7e3d9
∆
lEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/sql/test_get_column_values_where.sql©{% set column_values = dbt_utils.get_column_values(ref('data_get_column_values_where'), 'field', where="condition = 'left'") %}

-- Create a relation using the values
{% for val in column_values -%}
select {{ string_literal(val) }} as field {% if not loop.last %}union all{% endif %} 
{% endfor %}*
⁄˜õŸ aba0dc52fc5f37765d7c9a2c4c680e0a
·
uEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/sql/test_get_filtered_columns_in_relation.sqlª{% set exclude_field = 'field_1' %}
{% set column_names = dbt_utils.get_filtered_columns_in_relation(from= ref('data_filtered_columns_in_relation'), except=[exclude_field]) %}

with data as (

    select

        {% for column_name in column_names %}
            max({{ column_name }}) as {{ column_name }} {% if not loop.last %},{% endif %}
        {% endfor %}

    from {{ ref('data_filtered_columns_in_relation') }}

)

select * from data
*
⁄˜õŸ 477834a6d342b34dab39687734d27191
ó
mEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/sql/test_get_relations_by_pattern.sql˘{{ config(materialized = 'table') }}

-- depends_on: {{ ref('data_events_20180101') }}, {{ ref('data_events_20180102') }}, {{ ref('data_events_20180103') }}

{% set relations = dbt_utils.get_relations_by_pattern(target.schema ~ '%', 'data_events_%') %}

with unioned as (
    
    {{ dbt_utils.union_relations(relations) }}
    
)

select

    user_id,
    event

from unioned
*
⁄˜õŸ dfad253d55aca39d7a57dde0aadb478c
«
vEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/sql/test_get_relations_by_prefix_and_union.sql†{{ config(materialized = 'table') }}

-- depends_on: {{ ref('data_events_20180101') }}, {{ ref('data_events_20180102') }}, {{ ref('data_events_20180103') }}

{% set relations = dbt_utils.get_relations_by_prefix(target.schema, 'data_events_') %}
{{ dbt_utils.union_relations(relations) }}
*
⁄˜õŸ a4aa6c2977b9ae538dab972ade266669
™
eEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/sql/test_get_single_value.sqlî
{# 
    Dear future reader, 
    Before you go restructuring the delicate web of casts and quotes below, a warning:
    I once thought as you are thinking. Proceed with caution.
#}

{% set date_statement %}
    select date_value from {{ ref('data_get_single_value') }}
{% endset %}

{% set float_statement %}
    select float_value from {{ ref('data_get_single_value') }}
{% endset %}

{% set int_statement %}
    select int_value from {{ ref('data_get_single_value') }}
{% endset %}

{% set string_statement %}
    select string_value from {{ ref('data_get_single_value') }}
{% endset %}

with default_data as (

    select
        cast(date_value as {{ dbt.type_timestamp() }}) as date_expected, 
        cast({{ dbt.string_literal(dbt_utils.get_single_value(date_statement)) }} as {{ dbt.type_timestamp() }}) as date_actual,

        float_value as float_expected,
        {{ dbt_utils.get_single_value(float_statement) }} as float_actual,

        int_value as int_expected,
        {{ dbt_utils.get_single_value(int_statement) }} as int_actual,

        string_value as string_expected,    
        cast({{ dbt.string_literal(dbt_utils.get_single_value(string_statement)) }} as {{ dbt.type_string() }}) as string_actual

    from {{ ref('data_get_single_value') }}
)

select * 
from default_data*
⁄˜õŸ 0dba99c638f5621212b7f6915496ceb5
»
\Ecommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/sql/test_groupby.sqlªwith test_data as (
    
    select
    
        {{ safe_cast("'a'", type_string() )}} as column_1,
        {{ safe_cast("'b'", type_string() )}} as column_2
    
),

grouped as (

    select 
        *,
        count(*) as total

    from test_data
    {{ dbt_utils.group_by(2) }}
    
)

select * from grouped



*
⁄˜õŸ 392aad8f5fa2f09366a0f0f445276804
È
mEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/sql/test_not_empty_string_failing.sqlÀ-- dbt seed casts '' as NULL, so we need to select empty strings to enable testing

with blank_data as (

    select
        1 as id,
        'not an empty string' as string_trim_whitespace_true

    union all

    select
        2 as id,
        'also not an empty string' as string_trim_whitespace_true

    union all

    select
        3 as id,
        'string with trailing whitespace  ' as string_trim_whitespace_true

    union all

    select
        4 as id,
        '   ' as string_trim_whitespace_true

    union all

    select
        5 as id,
        '' as string_trim_whitespace_true

    union all

    select
        6 as id,
        null as string_trim_whitespace_true

)

select * from blank_data*
⁄˜õŸ 05b38d1613a50cd0978faea212b37791
Ë
dEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/sql/test_nullcheck_table.sql”{{ config( materialized = "table" ) }}
 
-- TO DO: remove if-statement
 
{% set tbl = ref('data_nullcheck_table') %}


with nulled as (

    {{ dbt_utils.nullcheck_table(tbl) }}

)

{% if target.type == 'snowflake' %}

select
    field_1::varchar as field_1,
    field_2::varchar as field_2,
    field_3::varchar as field_3

from nulled

{% else %}

select

    {{ safe_cast('field_1',
        type_string()
    )}} as field_1,

    {{ safe_cast('field_2',
        type_string()
    )}} as field_2,

    {{ safe_cast('field_3',
        type_string()
    )}} as field_3

from nulled

{% endif %}
*
⁄˜õŸ ddcc2700b51372bc59c1b10d6245018d
å
ZEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/sql/test_pivot.sqlÅ
-- TODO: How do we make this work nicely on Snowflake too?

{% if target.type == 'snowflake' %}
    {% set column_values = ['RED', 'BLUE'] %}
    {% set cmp = 'ilike' %}
{% else %}
    {% set column_values = ['red', 'blue'] %}
    {% set cmp = '=' %}
{% endif %}

select
    size,
    {{ dbt_utils.pivot('color', column_values, cmp=cmp) }}

from {{ ref('data_pivot') }}
group by size
*
⁄˜õŸ a07c8d92534281bf003129b75e1ee43d
ƒ
eEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/sql/test_pivot_apostrophe.sqlÆ
-- TODO: How do we make this work nicely on Snowflake too?

{% if target.type == 'snowflake' %}
    {% set column_values = ['RED', 'BLUE', "BLUE'S"] %}
    {% set cmp = 'ilike' %}
{% else %}
    {% set column_values = ['red', 'blue', "blue's"] %}
    {% set cmp = '=' %}
{% endif %}

select
    size,
    {{ dbt_utils.pivot('color', column_values, cmp=cmp, quote_identifiers=False) }}

from {{ ref('data_pivot') }}
group by size
*
⁄˜õŸ c373b8de18436de87ca7b28957bbc26f
∫
]Ecommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/sql/test_safe_add.sql¨
with data as (

    select * from {{ ref('data_safe_add') }}

)

select
    {{ dbt_utils.safe_add(['field_1', 'field_2', 'field_3']) }} as actual,
    expected

from data
*
⁄˜õŸ 4bfb25d73a92f50dd017007be286c546
≤
`Ecommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/sql/test_safe_divide.sql° 
with data_safe_divide as (

    select * from {{ ref('data_safe_divide') }}

),

data_safe_divide_numerator_expressions as (

    select * from {{ ref('data_safe_divide_numerator_expressions') }}
),

data_safe_divide_denominator_expressions as (

    select * from {{ ref('data_safe_divide_denominator_expressions') }}
)

select
    {{ dbt_utils.safe_divide('numerator', 'denominator') }} as actual,
    output as expected

from data_safe_divide

union all

select 
    {{ dbt_utils.safe_divide('numerator_1 * numerator_2', 'denominator') }} as actual,
    output as expected

from data_safe_divide_numerator_expressions

union all

select 
    {{ dbt_utils.safe_divide('numerator', 'denominator_1 * denominator_2') }} as actual,
    output as expected

from data_safe_divide_denominator_expressions*
⁄˜õŸ d5a5a2809d4780eb8393328c544d0cce
…
bEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/sql/test_safe_subtract.sql∂
with data as (

    select * from {{ ref('data_safe_subtract') }}

)

select
    {{ dbt_utils.safe_subtract(['field_1', 'field_2', 'field_3']) }} as actual,
    expected

from data
*
⁄˜õŸ d92f67ee9aee4a4c6b201435dc578330
œ
YEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/sql/test_star.sql≈{% set exclude_field = 'field_3' %}


with data as (

    select
        {{ dbt_utils.star(from=ref('data_star'), except=[exclude_field]) }}

    from {{ ref('data_star') }}

)

select * from data
*
⁄˜õŸ f784aa7b0cf2af98fc7ea6a7b8903562
–
cEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/sql/test_star_aggregate.sqlº/*This test checks that column aliases aren't applied unless there's a prefix/suffix necessary, to ensure that GROUP BYs keep working*/

{% set selected_columns = dbt_utils.star(from=ref('data_star_aggregate'), except=['value_field']) %}

with data as (

    select
        {{ selected_columns }},
        sum(value_field) as value_field_sum

    from {{ ref('data_star_aggregate') }}
    group by {{ selected_columns }}

)

select * from data
*
⁄˜õŸ 06486d9d764ecd2351a31303c79b884d
Ÿ
dEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/sql/test_star_no_columns.sqlƒwith data as (

    select
        {{ dbt_utils.star(from=ref('data_star'), except=['field_1', 'field_2', 'field_3']) }}
        -- if star() returns `*` or a list of columns, this query will fail because there's no comma between the columns
        1 as canary_column
    from {{ ref('data_star') }}

)

select * from data
*
⁄˜õŸ dd522b3c07677ba5e0cfaadaa97ebefe
”
kEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/sql/test_star_quote_identifiers.sql∑select
    {{ dbt.string_literal(adapter.quote("column_one")) | lower }} as expected,
    {{ dbt.string_literal(dbt_utils.star(from=ref('data_star_quote_identifiers'), quote_identifiers=True)) | trim | lower }} as actual

union all

select
    {{ dbt.string_literal("column_one") | lower }} as expected,
    {{ dbt.string_literal(dbt_utils.star(from=ref('data_star_quote_identifiers'), quote_identifiers=False)) | trim | lower }} as actual*
⁄˜õŸ 9a7c24caf9e5e5df6adaa403f5c79293
Ÿ
cEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/sql/test_star_uppercase.sql≈{% set exclude_field = 'FIELD_3' %}


with data as (

    select
        {{ dbt_utils.star(from=ref('data_star'), except=[exclude_field]) }}

    from {{ ref('data_star') }}

)

select * from data
*
⁄˜õŸ d7e17a8b9ff176180fd6b307a5e26de1
Ô
ZEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/sql/test_union.sqle
select
    id,
    name,
    favorite_color,
    favorite_number

from {{ ref('test_union_base') }}
*
⁄˜õŸ 46310a96dd18f9b192d3cd93f420c635
˙
_Ecommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/sql/test_union_base.sqlk
{{ dbt_utils.union_relations([
        ref('data_union_table_1'),
        ref('data_union_table_2')]
) }}
*
⁄˜õŸ 5f34fd5cda9ab8ac0c6788753828354b
∏
qEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/sql/test_union_exclude_base_lowercase.sqlñ
{{ dbt_utils.union_relations(
    relations=[
        ref('data_union_table_1'),
        ref('data_union_table_2'),
    ],
    exclude=['name']
) }}
*
⁄˜õŸ 2038c65aa014454e35de0300e68af477
∏
qEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/sql/test_union_exclude_base_uppercase.sqlñ
{{ dbt_utils.union_relations(
    relations=[
        ref('data_union_table_1'),
        ref('data_union_table_2'),
    ],
    exclude=['NAME']
) }}
*
⁄˜õŸ 87aa7e8ba9bdf771a7fd5a723a8aafbf
Ω
lEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/sql/test_union_exclude_lowercase.sql†select
    {{ dbt_utils.star(ref("test_union_exclude_base_lowercase"), except=["_dbt_source_relation"]) }}

from {{ ref("test_union_exclude_base_lowercase") }}
*
⁄˜õŸ bad61369734439c8465f34ba2d278159
•
kEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/sql/test_union_no_source_column.sqlâ{{ dbt_utils.union_relations([
       ref('data_union_table_1'),
       ref('data_union_table_2')
   ],
   source_column_name = none
) }}*
⁄˜õŸ 0342ec7c3b132d9b8701adf1d600935b
‚
`Ecommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/sql/test_union_where.sqlRselect 
    id, 
    favorite_number
from 
    {{ ref('test_union_where_base') }}
*
⁄˜õŸ 70fb587517eedd58ceafd491ec28db75
á
eEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/sql/test_union_where_base.sqlr{{ dbt_utils.union_relations(
    [ref('data_union_table_1'), ref('data_union_table_2')],
    where="id = 1"
) }}
*
⁄˜õŸ 602520405bd0957b3ea5a0446644ad6c
‘
\Ecommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/sql/test_unpivot.sql«
-- snowflake messes with these tests pretty badly since the
-- output of the macro considers the casing of the source
-- table columns. Using some hacks here to get this to work,
-- but we should consider lowercasing the unpivot macro output
-- at some point in the future for consistency

{% if target.name == 'snowflake' %}
    {% set exclude = ['CUSTOMER_ID', 'CREATED_AT'] %}
{% else %}
    {% set exclude = ['customer_id', 'created_at'] %}
{% endif %}


select
    customer_id,
    created_at,
    case
        when '{{ target.name }}' = 'snowflake' then lower(prop)
        else prop
    end as prop,
    val

from (
    {{ dbt_utils.unpivot(
        relation=ref('data_unpivot'),
        cast_to=type_string(),
        exclude=exclude,
        remove=['name'],
        field_name='prop',
        value_name='val'
    ) }}
) as sbq
*
⁄˜õŸ 3c57532a26380fc5bc69ab967726dc16
≈
aEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/sql/test_unpivot_bool.sql≥
-- snowflake messes with these tests pretty badly since the
-- output of the macro considers the casing of the source
-- table columns. Using some hacks here to get this to work,
-- but we should consider lowercasing the unpivot macro output
-- at some point in the future for consistency

{% if target.name == 'snowflake' %}
    {% set exclude = ['CUSTOMER_ID', 'CREATED_AT'] %}
{% else %}
    {% set exclude = ['customer_id', 'created_at'] %}
{% endif %}


select
    customer_id,
    created_at,
    case
        when '{{ target.name }}' = 'snowflake' then lower(prop)
        else prop
    end as prop,
    val

from (
    {{ dbt_utils.unpivot(
        relation=ref('data_unpivot_bool'),
        cast_to=type_string(),
        exclude=exclude,
        field_name='prop',
        value_name='val'
    ) }}
) as sbq
*
⁄˜õŸ 46a2361db5f7567fe39317945f9e9241
ü
bEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/sql/test_unpivot_quote.sqlå
    {{ dbt_utils.unpivot(
        relation=ref('data_unpivot_quote'),
        cast_to=type_string(),
        exclude=['Customer_Id', 'Created_At'],
        remove=['Name'],
        field_name='Prop',
        value_name='Val',
        quote_identifiers=True,
    ) }}
*
⁄˜õŸ 881de2d1dd1be5c0a30eb58da846e22b
‡
aEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/sql/test_width_bucket.sqlŒ
with data as (

    select * from {{ ref('data_width_bucket') }}

)

select
    {{ dbt_utils.width_bucket('amount', 'min_value', 'max_value', 'num_buckets') }} as actual,
    bucket as expected

from data
*
⁄˜õŸ ecfc9967faa7051ac6328affbd7e2b4b
¬
]Ecommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/web/test_url_host.sql¥with data as (
    
    select * from {{ref('data_url_host')}}
    
)

select

    {{ dbt_utils.get_url_host('original_url') }} as actual,
    parsed_url as expected
    
from data*
⁄˜õŸ 24091f0eedc66ef7286a57d0e2c71734
ﬂ
]Ecommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/web/test_url_path.sql—with data as (
    
    select * from {{ref('data_url_path')}}
    
)

select

    coalesce({{ dbt_utils.get_url_path('original_url') }}, '') as actual,
    coalesce(parsed_path, '') as expected
    
from data*
⁄˜õŸ 9dd3f712c30564297bca6eaa64640413
≤
YEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/web/test_urls.sql®
with data as (

    select * from {{ ref('data_urls') }}

)

select
    {{ dbt_utils.get_url_parameter('url', 'utm_medium') }} as actual,
    medium as expected

from data

union all

select
    {{ dbt_utils.get_url_parameter('url', 'utm_source') }} as actual,
    source as expected

from data
*
⁄˜õŸ 90aaf484017e733a69f5cb925d2e6ac3
Â
yEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/tests/assert_get_query_results_as_dict_objects_equal.sqlª-- depends_on: {{ ref('data_get_query_results_as_dict') }}

{% set expected_dictionary={
    'col_1': [1, 2, 3],
    'col_2': ['a', 'b', 'c'],
    'col_3': [True, False, none]
} %}

{#- Handle snowflake casing silliness -#}
{% if target.type == 'snowflake' %}
{% set expected_dictionary={
    'COL_1': [1, 2, 3],
    'COL_2': ['a', 'b', 'c'],
    'COL_3': [True, False, none]
} %}
{% endif %}


{% set actual_dictionary=dbt_utils.get_query_results_as_dict(
    "select * from " ~ ref('data_get_query_results_as_dict') ~ " order by 1"
) %}
{#-
For reasons that remain unclear, Jinja won't return True for actual_dictionary == expected_dictionary.
Instead, we'll manually check that the values of these dictionaries are equivalent.
-#}

{% set ns = namespace(
    pass=True,
    err_msg = ""
) %}
{% if execute %}
{#- Check that the dictionaries have the same keys -#}
{% set expected_keys=expected_dictionary.keys() | list | sort %}
{% set actual_keys=actual_dictionary.keys() | list | sort %}

{% if expected_keys != actual_keys %}
    {% set ns.pass=False %}
    {% set ns.err_msg %}
    The two dictionaries have different keys:
      expected_dictionary has keys: {{ expected_keys }}
      actual_dictionary has keys: {{ actual_keys }}
    {% endset %}

{% else %}

{% for key, value in expected_dictionary.items() %}
    {% set expected_length=expected_dictionary[key] | length %}
    {% set actual_length=actual_dictionary[key] | length %}

    {% if expected_length != actual_length %}
        {% set ns.pass=False %}
        {% set ns.err_msg %}
    The {{ key }} column has different lengths:
      expected_dictionary[{{ key }}] has length {{ expected_length }}
      actual_dictionary[{{ key }}] has length {{ actual_length }}
        {% endset %}

    {% else %}

        {% for i in range(value | length) %}
            {% set expected_value=expected_dictionary[key][i] %}
            {% set actual_value=actual_dictionary[key][i] %}
            {% if expected_value != actual_value %}
                {% set ns.pass=False %}
                {% set ns.err_msg %}
    The {{ key }} column has differing values:
      expected_dictionary[{{ key }}][{{ i }}] == {{ expected_value }}
      actual_dictionary[{{ key }}][{{ i }}] == {{ actual_value }}
                {% endset %}

            {% endif %}
        {% endfor %}
    {% endif %}

{% endfor %}

{% endif %}

{{ log(ns.err_msg, info=True) }}
select 1 as col_name {% if ns.pass %} {{ limit_zero() }} {% endif %}
{% endif %}
*
⁄˜õŸ 5e33597f87720680bbed8b633bad47ca
•
tEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/tests/generic/expect_table_columns_to_match_set.sqlÄ{#
    This macro is copied and slightly edited from the dbt_expectations package.
    At the time of this addition, dbt_expectations couldn't be added because
    integration_tests is installing dbt_utils from local without a hard-coded
    path. dbt is not able to resolve duplicate dependencies of dbt_utils
    due to this.
#}

{%- test expect_table_columns_to_match_set(model, column_list, transform="upper") -%}
{%- if execute -%}
    {%- set column_list = column_list | map(transform) | list -%}

    {# Replaces dbt_expectations._get_column_list() #}
    {%- set relation_column_names = adapter.get_columns_in_relation(model)
                                    | map(attribute="name")
                                    | map(transform)
                                    | list
    -%}

    {# Replaces dbt_expectations._list_intersect() #}
    {%- set matching_columns = [] -%}
    {%- for itm in column_list -%}
        {%- if itm in relation_column_names -%}
            {%- do matching_columns.append(itm) -%}
        {%- endif -%}
    {%- endfor -%}

    with relation_columns as (

        {% for col_name in relation_column_names %}
        select cast('{{ col_name }}' as {{ type_string() }}) as relation_column
        {% if not loop.last %}union all{% endif %}
        {% endfor %}
    ),
    input_columns as (

        {% for col_name in column_list %}
        select cast('{{ col_name }}' as {{ type_string() }}) as input_column
        {% if not loop.last %}union all{% endif %}
        {% endfor %}
    )
    select *
    from
        relation_columns r
        full outer join
        input_columns i on r.relation_column = i.input_column
    where
        -- catch any column in input list that is not in the list of table columns
        -- or any table column that is not in the input list
        r.relation_column is null or
        i.input_column is null

{%- endif -%}
{%- endtest -%}
*
⁄˜õŸ a752fc12efb0f3b381c6155e7804e4e5
à
{Ecommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/tests/jinja_helpers/assert_pretty_output_msg_is_string.sql‹{% if dbt_utils.pretty_log_format() is string %}
    {# Return 0 rows for the test to pass #}
    select 1 as col_name {{ limit_zero() }}
{% else %}
    {# Return >0 rows for the test to fail #}
    select 1
{% endif %}
*
⁄˜õŸ fea272159170a29e1099d26fc8f04682
¸
uEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/tests/jinja_helpers/assert_pretty_time_is_string.sql÷{% if dbt_utils.pretty_time() is string %}
    {# Return 0 rows for the test to pass #}
    select 1 as col_name {{ limit_zero() }}
{% else %}
    {# Return >0 rows for the test to fail #}
    select 1
{% endif %}
*
⁄˜õŸ c861fe4b4a81f3bb1a8785eb58d61f97
…
eEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/tests/jinja_helpers/test_slugify.sql≥with comparisons as (
  select '{{ dbt_utils.slugify("") }}' as output, '' as expected
  union all
  select '{{ dbt_utils.slugify(None) }}' as output, '' as expected
  union all
  select '{{ dbt_utils.slugify("!Hell0 world-hi") }}' as output, 'hell0_world_hi' as expected
  union all
  select '{{ dbt_utils.slugify("0Hell0 world-hi") }}' as output, '_0hell0_world_hi' as expected
)

select * 
from comparisons
where output != expected
*
⁄˜õŸ 53914445fb140a91231a254ce48467f2
á
{Ecommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/tests/sql/assert_equal_rowcount_groups_counts_not_null.sql€with test_output as (

    {{ dbt_utils.test_equal_rowcount(
        ref('data_test_equal_rowcount_groups_a'),
        ref('data_test_equal_rowcount_groups_b'),
        ['group_col']
    ) }}

)

select *
from test_output
where count_a is null
    or count_b is null

{#- Keep this config call last. The test macro called above also sets fail_calc via config(), and when the same config key is set more than once, the last call wins. -#}
{{ config(fail_calc = 'count(*)') }}
*
⁄˜õŸ 6fcc6774a0d8f9746b3c8aaf44dd87f2
¢
|Ecommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/tests/sql/assert_fewer_rows_than_groups_counts_not_null.sqlıwith test_output as (

    {{ dbt_utils.test_fewer_rows_than(
        ref('data_test_fewer_rows_than_groups_a'),
        ref('data_test_fewer_rows_than_groups_b'),
        ['group_col']
    ) }}

)

select *
from test_output
where count_our_model is null
    or count_comparison_model is null

{#- Keep this config call last. The test macro called above also sets fail_calc via config(), and when the same config key is set more than once, the last call wins. -#}
{{ config(fail_calc = 'count(*)') }}
*
⁄˜õŸ 0642ae2ae2d9557f10dc27b90009ab19
ı
rEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/tests/sql/test_get_single_value_multiple_rows.sql“{% set query %}
with input as (
    select 1 as id, 4 as di 
    union all 
    select 2 as id, 5 as di
    union all 
    select 3 as id, 6 as di
)
{% endset %}

with comparisons as (
    select {{ dbt_utils.get_single_value(query ~ " select min(id) from input") }} as output, 1 as expected
    union all
    select {{ dbt_utils.get_single_value(query ~ " select max(di) from input") }} as output, 6 as expected
)
select * 
from comparisons
where output != expected*
⁄˜õŸ 87bb72fa659300d78f081536cbc5ebd8
Â	
VEcommerce_analytics_dbt/dbt_packages/dbt_utils/macros/generic_tests/accepted_range.sqlﬁ{% test accepted_range(model, column_name, min_value=none, max_value=none, inclusive=true) %}
  {{ return(adapter.dispatch('test_accepted_range', 'dbt_utils')(model, column_name, min_value, max_value, inclusive)) }}
{% endtest %}

{% macro default__test_accepted_range(model, column_name, min_value=none, max_value=none, inclusive=true) %}

with meet_condition as(
  select *
  from {{ model }}
),

validation_errors as (
  select *
  from meet_condition
  where
    -- never true, defaults to an empty result set. Exists to ensure any combo of the `or` clauses below succeeds
    1 = 2

  {%- if min_value is not none %}
    -- records with a value >= min_value are permitted. The `not` flips this to find records that don't meet the rule.
    or not {{ column_name }} > {{- "=" if inclusive }} {{ min_value }}
  {%- endif %}

  {%- if max_value is not none %}
    -- records with a value <= max_value are permitted. The `not` flips this to find records that don't meet the rule.
    or not {{ column_name }} < {{- "=" if inclusive }} {{ max_value }}
  {%- endif %}
)

select *
from validation_errors

{% endmacro %}
*
⁄˜õŸ e13ca5151781d097542f64166d1d9682
Ú

TEcommerce_analytics_dbt/dbt_packages/dbt_utils/macros/generic_tests/at_least_one.sqlÌ	{% test at_least_one(model, column_name, group_by_columns = []) %}
  {{ return(adapter.dispatch('test_at_least_one', 'dbt_utils')(model, column_name, group_by_columns)) }}
{% endtest %}

{% macro default__test_at_least_one(model, column_name, group_by_columns) %}

{% set pruned_cols = [column_name] %}

{% if group_by_columns|length() > 0 %}

  {% set select_gb_cols = group_by_columns|join(' ,') + ', ' %}
  {% set groupby_gb_cols = 'group by ' + group_by_columns|join(',') %}
  {% set pruned_cols = group_by_columns %}

  {% if column_name not in pruned_cols %}
    {% do pruned_cols.append(column_name) %}
  {% endif %}

{% endif %}

{% set select_pruned_cols = pruned_cols|join(' ,') %}

select *
from (
    with pruned_rows as (
      select
        {{ select_pruned_cols }}
      from {{ model }}
      {% if group_by_columns|length() == 0 %}
        where {{ column_name }} is not null
        limit 1
      {% endif %}
    )
    select
        {# In TSQL, subquery aggregate columns need aliases #}
        {# thus: a filler col name, 'filler_column' #}
      {{select_gb_cols}}
      count({{ column_name }}) as filler_column

    from pruned_rows

    {{groupby_gb_cols}}

    having count({{ column_name }}) = 0

) validation_errors

{% endmacro %}
*
⁄˜õŸ e42b8b5da4175865b4b9b3afd4c1ddba
˜
\Ecommerce_analytics_dbt/dbt_packages/dbt_utils/macros/generic_tests/cardinality_equality.sqlÍ{% test cardinality_equality(model, column_name, to, field) %}
    {{ return(adapter.dispatch('test_cardinality_equality', 'dbt_utils')(model, column_name, to, field)) }}
{% endtest %}

{% macro default__test_cardinality_equality(model, column_name, to, field) %}

{# T-SQL does not let you use numbers as aliases for columns #}
{# Thus, no "GROUP BY 1" #}

with table_a as (
select
  {{ column_name }},
  count(*) as num_rows
from {{ model }}
group by {{ column_name }}
),

table_b as (
select
  {{ field }},
  count(*) as num_rows
from {{ to }}
group by {{ field }}
),

except_a as (
  select *
  from table_a
  {{ dbt.except() }}
  select *
  from table_b
),

except_b as (
  select *
  from table_b
  {{ dbt.except() }}
  select *
  from table_a
),

unioned as (
  select *
  from except_a
  union all
  select *
  from except_b
)

select *
from unioned

{% endmacro %}
*
⁄˜õŸ faf0fc0e1c403c6f1d32f0df89bb1b95
ç
VEcommerce_analytics_dbt/dbt_packages/dbt_utils/macros/generic_tests/equal_rowcount.sqlÜ{% test equal_rowcount(model, compare_model, group_by_columns = []) %}
  {{ return(adapter.dispatch('test_equal_rowcount', 'dbt_utils')(model, compare_model, group_by_columns)) }}
{% endtest %}

{% macro default__test_equal_rowcount(model, compare_model, group_by_columns) %}

{#-- Needs to be set at parse time, before we return '' below --#}
{{ config(fail_calc = 'coalesce(sum(diff_count), 0)') }}

{#-- Prevent querying of db in parsing mode. This works because this macro does not create any new refs. #}
{%- if not execute -%}
    {{ return('') }}
{% endif %}

{% if group_by_columns|length() > 0 %}
  {% set select_gb_cols = group_by_columns|join(', ') + ', ' %}
  {% set join_gb_cols %}
    {% for c in group_by_columns %}
      and (a.{{c}} = b.{{c}} or (a.{{c}} is null and b.{{c}} is null))
    {% endfor %}
  {% endset %}
  {% set groupby_gb_cols = 'group by ' + group_by_columns|join(',') %}
{% endif %}

{#-- We must add a fake join key in case additional grouping variables are not provided --#}
{#-- Redshift does not allow for dynamically created join conditions (e.g. full join on 1 = 1 --#}
{#-- The same logic is used in fewer_rows_than. In case of changes, maintain consistent logic --#}
{% set group_by_columns = ['id_dbtutils_test_equal_rowcount'] + group_by_columns %}
{% set groupby_gb_cols = 'group by ' + group_by_columns|join(',') %}

with a as (

    select 
      {{select_gb_cols}}
      1 as id_dbtutils_test_equal_rowcount,
      count(*) as count_a 
    from {{ model }}
    {{groupby_gb_cols}}


),
b as (

    select 
      {{select_gb_cols}}
      1 as id_dbtutils_test_equal_rowcount,
      count(*) as count_b 
    from {{ compare_model }}
    {{groupby_gb_cols}}

),
final as (

    select
    
        {% for c in group_by_columns -%}
          a.{{c}} as {{c}}_a,
          b.{{c}} as {{c}}_b,
        {% endfor %}

        coalesce(count_a, 0) as count_a,
        coalesce(count_b, 0) as count_b,
        abs(coalesce(count_a, 0) - coalesce(count_b, 0)) as diff_count

    from a
    full join b
    on
    a.id_dbtutils_test_equal_rowcount = b.id_dbtutils_test_equal_rowcount
    {{join_gb_cols}}


)

select * from final

{% endmacro %}
*
⁄˜õŸ 8ac1d10c81a1697a21c86f41d1a56a68
0
PEcommerce_analytics_dbt/dbt_packages/dbt_utils/macros/generic_tests/equality.sqlÔ/{% test equality(model, compare_model, compare_columns=None, exclude_columns=None, precision = None) %}
  {{ return(adapter.dispatch('test_equality', 'dbt_utils')(model, compare_model, compare_columns, exclude_columns, precision)) }}
{% endtest %}

{% macro default__test_equality(model, compare_model, compare_columns=None, exclude_columns=None, precision = None) %}

{%- if compare_columns and exclude_columns -%}
    {{ exceptions.raise_compiler_error("Both a compare and an ignore list were provided to the `equality` macro. Only one is allowed") }}
{%- endif -%}

{% set set_diff %}
    count(*) + coalesce(abs(
        sum(case when which_diff = 'a_minus_b' then 1 else 0 end) -
        sum(case when which_diff = 'b_minus_a' then 1 else 0 end)
    ), 0)
{% endset %}

{#-- Needs to be set at parse time, before we return '' below --#}
{{ config(fail_calc = set_diff) }}

{#-- Prevent querying of db in parsing mode. This works because this macro does not create any new refs. #}
{%- if not execute -%}
    {{ return('') }}
{% endif %}



-- setup
{%- do dbt_utils._is_relation(model, 'test_equality') -%}

{# Ensure there are no extra columns in the compare_model vs model #}
{%- if not compare_columns -%}
    {%- do dbt_utils._is_ephemeral(model, 'test_equality') -%}
    {%- do dbt_utils._is_ephemeral(compare_model, 'test_equality') -%}

    {%- set model_columns = adapter.get_columns_in_relation(model) -%}
    {%- set compare_model_columns = adapter.get_columns_in_relation(compare_model) -%}


    {%- if exclude_columns -%}
        {#-- Lower case ignore columns for easier comparison --#}
        {%- set exclude_columns = exclude_columns | map("lower") | list %}

        {# Filter out the excluded columns #}
        {%- set include_columns = [] %}
        {%- set include_model_columns = [] %}
        {%- for column in model_columns -%}
            {%- if column.name | lower not in exclude_columns -%}
                {% do include_columns.append(column) %}
            {%- endif %}
        {%- endfor %}
        {%- for column in compare_model_columns -%}
            {%- if column.name | lower not in exclude_columns -%}
                {% do include_model_columns.append(column) %}
            {%- endif %}
        {%- endfor %}

        {%- set compare_columns_set = set(include_columns | map(attribute='quoted') | map("lower")) %}
        {%- set compare_model_columns_set = set(include_model_columns | map(attribute='quoted') | map("lower")) %}
    {%- else -%}
        {%- set compare_columns_set = set(model_columns | map(attribute='quoted') | map("lower")) %}
        {%- set compare_model_columns_set = set(compare_model_columns | map(attribute='quoted') | map("lower")) %}
    {%- endif -%}

    {% if compare_columns_set != compare_model_columns_set %}
        {{ exceptions.raise_compiler_error(compare_model ~" has less columns than " ~ model ~ ", please ensure they have the same columns or use the `compare_columns` or `exclude_columns` arguments to subset them.") }}
    {% endif %}


{% endif %}

{%- if not precision -%}
    {%- if not compare_columns -%}
        {# 
            You cannot get the columns in an ephemeral model (due to not existing in the information schema),
            so if the user does not provide an explicit list of columns we must error in the case it is ephemeral
        #}
        {%- do dbt_utils._is_ephemeral(model, 'test_equality') -%}
        {%- set compare_columns = adapter.get_columns_in_relation(model)-%}

        {%- if exclude_columns -%}
            {#-- Lower case ignore columns for easier comparison --#}
            {%- set exclude_columns = exclude_columns | map("lower") | list %}

            {# Filter out the excluded columns #}
            {%- set include_columns = [] %}
            {%- for column in compare_columns -%}
                {%- if column.name | lower not in exclude_columns -%}
                    {% do include_columns.append(column) %}
                {%- endif %}
            {%- endfor %}

            {%- set compare_columns = include_columns | map(attribute='quoted') %}
        {%- else -%} {# Compare columns provided #}
            {%- set compare_columns = compare_columns | map(attribute='quoted') %}
        {%- endif -%}
    {%- endif -%}

    {% set compare_cols_csv = compare_columns | join(', ') %}

{% else %} {# Precision required #}
    {#-
        If rounding is required, we need to get the types, so it cannot be ephemeral even if they provide column names
    -#}
    {%- do dbt_utils._is_ephemeral(model, 'test_equality') -%}
    {%- set columns = adapter.get_columns_in_relation(model) -%}

    {% set columns_list = [] %}
    {%- for col in columns -%}
        {%- if (
                (col.name|lower in compare_columns|map('lower') or not compare_columns) and
                (col.name|lower not in exclude_columns|map('lower') or not exclude_columns)
                ) -%}
            {# Databricks double type is not picked up by any number type checks in dbt #}
            {%- if col.is_float() or col.is_numeric() or col.data_type == 'double' -%}
                {# Cast is required due to postgres not having round for a double precision number #}
                {%- do columns_list.append('round(cast(' ~ col.quoted ~ ' as ' ~ dbt.type_numeric() ~ '),' ~ precision ~ ') as ' ~ col.quoted) -%}
            {%- else -%} {# Non-numeric type #}
                {%- do columns_list.append(col.quoted) -%}
            {%- endif -%}
        {% endif %}
    {%- endfor -%}

    {% set compare_cols_csv = columns_list | join(', ') %}

{% endif %}

with a as (

    select * from {{ model }}

),

b as (

    select * from {{ compare_model }}

),

a_minus_b as (

    select {{compare_cols_csv}} from a
    {{ dbt.except() }}
    select {{compare_cols_csv}} from b

),

b_minus_a as (

    select {{compare_cols_csv}} from b
    {{ dbt.except() }}
    select {{compare_cols_csv}} from a

),

unioned as (

    select 'a_minus_b' as which_diff, a_minus_b.* from a_minus_b
    union all
    select 'b_minus_a' as which_diff, b_minus_a.* from b_minus_a

)

select * from unioned

{% endmacro %}
*
⁄˜õŸ 78f25f21e86f66d91d9ff25fa4a59608
ì
ZEcommerce_analytics_dbt/dbt_packages/dbt_utils/macros/generic_tests/expression_is_true.sqlà{% test expression_is_true(model, expression, column_name=None) %}
  {{ return(adapter.dispatch('test_expression_is_true', 'dbt_utils')(model, expression, column_name)) }}
{% endtest %}

{% macro default__test_expression_is_true(model, expression, column_name) %}

{% set column_list = '*' if should_store_failures() else "1" %}

select
    {{ column_list }}
from {{ model }}
{% if column_name is none %}
where not({{ expression }})
{%- else %}
where not({{ column_name }} {{ expression }})
{%- endif %}

{% endmacro %}
*
⁄˜õŸ 5ec8bd587d430a3aa73fcb91087c550d
◊
WEcommerce_analytics_dbt/dbt_packages/dbt_utils/macros/generic_tests/fewer_rows_than.sqlœ{% test fewer_rows_than(model, compare_model, group_by_columns = []) %}
  {{ return(adapter.dispatch('test_fewer_rows_than', 'dbt_utils')(model, compare_model, group_by_columns)) }}
{% endtest %}

{% macro default__test_fewer_rows_than(model, compare_model, group_by_columns) %}

{#-- When both models are empty there are no rows to sum, so sum() is NULL. Fall back to 1 so the test fails, matching the "same number of rows" case below. --#}
{{ config(fail_calc = 'coalesce(sum(row_count_delta), 1)') }}

{% if group_by_columns|length() > 0 %}
  {% set select_gb_cols = group_by_columns|join(' ,') + ', ' %}
  {% set join_gb_cols %}
    {% for c in group_by_columns %}
      and (a.{{c}} = b.{{c}} or (a.{{c}} is null and b.{{c}} is null))
    {% endfor %}
  {% endset %}
  {% set groupby_gb_cols = 'group by ' + group_by_columns|join(',') %}
{% endif %}

{#-- We must add a fake join key in case additional grouping variables are not provided --#}
{#-- Redshift does not allow for dynamically created join conditions (e.g. full join on 1 = 1 --#}
{#-- The same logic is used in equal_rowcount. In case of changes, maintain consistent logic --#}
{% set group_by_columns = ['id_dbtutils_test_fewer_rows_than'] + group_by_columns %}
{% set groupby_gb_cols = 'group by ' + group_by_columns|join(',') %}


with a as (

    select 
      {{select_gb_cols}}
      1 as id_dbtutils_test_fewer_rows_than,
      count(*) as count_our_model 
    from {{ model }}
    {{ groupby_gb_cols }}

),
b as (

    select 
      {{select_gb_cols}}
      1 as id_dbtutils_test_fewer_rows_than,
      count(*) as count_comparison_model 
    from {{ compare_model }}
    {{ groupby_gb_cols }}

),
counts as (

    select

        {% for c in group_by_columns -%}
          a.{{c}} as {{c}}_a,
          b.{{c}} as {{c}}_b,
        {% endfor %}

        coalesce(count_our_model, 0) as count_our_model,
        coalesce(count_comparison_model, 0) as count_comparison_model
    from a
    full join b on 
    a.id_dbtutils_test_fewer_rows_than = b.id_dbtutils_test_fewer_rows_than
    {{ join_gb_cols }}

),
final as (

    select *,
        case
            -- fail the test if we have more rows than the reference model and return the row count delta
            when count_our_model > count_comparison_model then (count_our_model - count_comparison_model)
            -- fail the test if they are the same number
            when count_our_model = count_comparison_model then 1
            -- pass the test if the delta is positive (i.e. return the number 0)
            else 0
    end as row_count_delta
    from counts

)

select * from final

{% endmacro %}
*
⁄˜õŸ 6be930a459750be1879f81c7179ed9d4
¡
aEcommerce_analytics_dbt/dbt_packages/dbt_utils/macros/generic_tests/mutually_exclusive_ranges.sqlØ{% test mutually_exclusive_ranges(model, lower_bound_column, upper_bound_column, partition_by=None, gaps='allowed', zero_length_range_allowed=False) %}
  {{ return(adapter.dispatch('test_mutually_exclusive_ranges', 'dbt_utils')(model, lower_bound_column, upper_bound_column, partition_by, gaps, zero_length_range_allowed)) }}
{% endtest %}

{% macro default__test_mutually_exclusive_ranges(model, lower_bound_column, upper_bound_column, partition_by=None, gaps='allowed', zero_length_range_allowed=False) %}
{% if gaps == 'not_allowed' %}
    {% set allow_gaps_operator='=' %}
    {% set allow_gaps_operator_in_words='equal_to' %}
{% elif gaps == 'allowed' %}
    {% set allow_gaps_operator='<=' %}
    {% set allow_gaps_operator_in_words='less_than_or_equal_to' %}
{% elif gaps == 'required' %}
    {% set allow_gaps_operator='<' %}
    {% set allow_gaps_operator_in_words='less_than' %}
{% else %}
    {{ exceptions.raise_compiler_error(
        "`gaps` argument for mutually_exclusive_ranges test must be one of ['not_allowed', 'allowed', 'required'] Got: '" ~ gaps ~"'.'"
    ) }}
{% endif %}
{% if not zero_length_range_allowed %}
    {% set allow_zero_length_operator='<' %}
    {% set allow_zero_length_operator_in_words='less_than' %}
{% elif zero_length_range_allowed %}
    {% set allow_zero_length_operator='<=' %}
    {% set allow_zero_length_operator_in_words='less_than_or_equal_to' %}
{% else %}
    {{ exceptions.raise_compiler_error(
        "`zero_length_range_allowed` argument for mutually_exclusive_ranges test must be one of [true, false] Got: '" ~ zero_length_range_allowed ~"'.'"
    ) }}
{% endif %}

{% set partition_clause="partition by " ~ partition_by if partition_by else '' %}

with window_functions as (

    select
        {% if partition_by %}
        {{ partition_by }} as partition_by_col,
        {% endif %}
        {{ lower_bound_column }} as lower_bound,
        {{ upper_bound_column }} as upper_bound,

        lead({{ lower_bound_column }}) over (
            {{ partition_clause }}
            order by {{ lower_bound_column }}, {{ upper_bound_column }}
        ) as next_lower_bound,

        row_number() over (
            {{ partition_clause }}
            order by {{ lower_bound_column }} desc, {{ upper_bound_column }} desc
        ) = 1 as is_last_record

    from {{ model }}

),

calc as (
    -- We want to return records where one of our assumptions fails, so we'll use
    -- the `not` function with `and` statements so we can write our assumptions more cleanly
    select
        *,

        -- For each record: lower_bound should be < upper_bound.
        -- Coalesce it to return an error on the null case (implicit assumption
        -- these columns are not_null)
        coalesce(
            lower_bound {{ allow_zero_length_operator }} upper_bound,
            false
        ) as lower_bound_{{ allow_zero_length_operator_in_words }}_upper_bound,

        -- For each record: upper_bound {{ allow_gaps_operator }} the next lower_bound.
        -- Coalesce it to handle null cases for the last record.
        coalesce(
            upper_bound {{ allow_gaps_operator }} next_lower_bound,
            is_last_record,
            false
        ) as upper_bound_{{ allow_gaps_operator_in_words }}_next_lower_bound

    from window_functions

),

validation_errors as (

    select
        *
    from calc

    where not(
        -- THE FOLLOWING SHOULD BE TRUE --
        lower_bound_{{ allow_zero_length_operator_in_words }}_upper_bound
        and upper_bound_{{ allow_gaps_operator_in_words }}_next_lower_bound
    )
)

select * from validation_errors
{% endmacro %}
*
⁄˜õŸ 7bb603ce38919be8b3a2d7791bc18f35
§
[Ecommerce_analytics_dbt/dbt_packages/dbt_utils/macros/generic_tests/not_accepted_values.sqlò{% test not_accepted_values(model, column_name, values, quote=True) %}
  {{ return(adapter.dispatch('test_not_accepted_values', 'dbt_utils')(model, column_name, values, quote)) }}
{% endtest %}

{% macro default__test_not_accepted_values(model, column_name, values, quote=True) %}
with all_values as (

    select distinct
        {{ column_name }} as value_field

    from {{ model }}

),

validation_errors as (

    select
        value_field

    from all_values
    where value_field in (
        {% for value in values -%}
            {% if quote -%}
            '{{ value }}'
            {%- else -%}
            {{ value }}
            {%- endif -%}
            {%- if not loop.last -%},{%- endif %}
        {%- endfor %}
        )

)

select *
from validation_errors

{% endmacro %}
*
⁄˜õŸ be897350efded55fb931606dff957cef
ˆ
TEcommerce_analytics_dbt/dbt_packages/dbt_utils/macros/generic_tests/not_constant.sqlÒ
{% test not_constant(model, column_name, group_by_columns = []) %}
  {{ return(adapter.dispatch('test_not_constant', 'dbt_utils')(model, column_name, group_by_columns)) }}
{% endtest %}

{% macro default__test_not_constant(model, column_name, group_by_columns) %}

{% if group_by_columns|length() > 0 %}
  {% set select_gb_cols = group_by_columns|join(' ,') + ', ' %}
  {% set groupby_gb_cols = 'group by ' + group_by_columns|join(',') %}
{% endif %}


select
    {# In TSQL, subquery aggregate columns need aliases #}
    {# thus: a filler col name, 'filler_column' #}
    {{select_gb_cols}}
    count(distinct {{ column_name }}) as filler_column

from {{ model }}

  {{groupby_gb_cols}}

having count(distinct {{ column_name }}) = 1


{% endmacro %}
*
⁄˜õŸ 813d31268ab6d2bf0fd8cca8853f8307
·	
[Ecommerce_analytics_dbt/dbt_packages/dbt_utils/macros/generic_tests/not_null_proportion.sql’{% macro test_not_null_proportion(model, group_by_columns = []) %}
  {{ return(adapter.dispatch('test_not_null_proportion', 'dbt_utils')(model, group_by_columns, **kwargs)) }}
{% endmacro %}

{% macro default__test_not_null_proportion(model, group_by_columns) %}

{% set column_name = kwargs.get('column_name', kwargs.get('arg')) %}
{% set at_least = kwargs.get('at_least', kwargs.get('arg')) %}
{% set at_most = kwargs.get('at_most', kwargs.get('arg', 1)) %}

{% if group_by_columns|length() > 0 %}
  {% set select_gb_cols = group_by_columns|join(' ,') + ', ' %}
  {% set groupby_gb_cols = 'group by ' + group_by_columns|join(',') %}
{% endif %}

with validation as (
  select
    {{select_gb_cols}}
    sum(case when {{ column_name }} is null then 0 else 1 end) / cast(count(*) as {{ dbt.type_numeric() }}) as not_null_proportion
  from {{ model }}
  {{groupby_gb_cols}}
),
validation_errors as (
  select
    {{select_gb_cols}}
    not_null_proportion
  from validation
  where not_null_proportion < {{ at_least }} or not_null_proportion > {{ at_most }}
)
select
  *
from validation_errors

{% endmacro %}
*
⁄˜õŸ 966bc256ff5c06e3339fc2084d70a6a7
ê
OEcommerce_analytics_dbt/dbt_packages/dbt_utils/macros/generic_tests/recency.sqlê
{% test recency(model, field, datepart, interval, ignore_time_component=False, group_by_columns = []) %}
  {{ return(adapter.dispatch('test_recency', 'dbt_utils')(model, field, datepart, interval, ignore_time_component, group_by_columns)) }}
{% endtest %}

{% macro default__test_recency(model, field, datepart, interval, ignore_time_component, group_by_columns) %}

{% set empty_invocation = flags.EMPTY is defined and flags.EMPTY %}

{% set threshold = 'cast(' ~ dbt.dateadd(datepart, interval * -1, dbt.current_timestamp()) ~ ' as ' ~ ('date' if ignore_time_component else dbt.type_timestamp()) ~ ')'  %}

{% if group_by_columns|length() > 0 %}
  {% set select_gb_cols = group_by_columns|join(' ,') + ', ' %}
  {% set groupby_gb_cols = 'group by ' + group_by_columns|join(',') %}
{% endif %}


with recency as (

    select 

      {{ select_gb_cols }}
      {% if ignore_time_component %}
        cast(max({{ field }}) as date) as most_recent
      {%- else %}
        max({{ field }}) as most_recent
      {%- endif %}

    from {{ model }}

    {{ groupby_gb_cols }}

)

select

    {{ select_gb_cols }}
    most_recent,
    {{ threshold }} as threshold

from recency
where most_recent < {{ threshold }}
{%- if not empty_invocation %}
   or most_recent is null
{%- endif %}

{% endmacro %}
*
⁄˜õŸ ee9e759d3553616aa6df34fd10be9400
˙
[Ecommerce_analytics_dbt/dbt_packages/dbt_utils/macros/generic_tests/relationships_where.sqlÓ{% test relationships_where(model, column_name, to, field, from_condition="1=1", to_condition="1=1") %}
  {{ return(adapter.dispatch('test_relationships_where', 'dbt_utils')(model, column_name, to, field, from_condition, to_condition)) }}
{% endtest %}

{% macro default__test_relationships_where(model, column_name, to, field, from_condition="1=1", to_condition="1=1") %}

{# T-SQL has no boolean data type so we use 1=1 which returns TRUE #}
{# ref https://stackoverflow.com/a/7170753/3842610 #}

with left_table as (

  select
    {{column_name}} as id

  from {{model}}

  where {{column_name}} is not null
    and {{from_condition}}

),

right_table as (

  select
    {{field}} as id

  from {{to}}

  where {{field}} is not null
    and {{to_condition}}

),

exceptions as (

  select
    left_table.id,
    right_table.id as right_id

  from left_table

  left join right_table
         on left_table.id = right_table.id

  where right_table.id is null

)

select * from exceptions

{% endmacro %}
*
⁄˜õŸ 4f570278c281ec1034a6180e94f04650
§
YEcommerce_analytics_dbt/dbt_packages/dbt_utils/macros/generic_tests/sequential_values.sqlö
{% test sequential_values(model, column_name, interval=1, datepart=None, group_by_columns = []) %}

  {{ return(adapter.dispatch('test_sequential_values', 'dbt_utils')(model, column_name, interval, datepart, group_by_columns)) }}

{% endtest %}

{% macro default__test_sequential_values(model, column_name, interval=1, datepart=None, group_by_columns = []) %}

{% set previous_column_name = "previous_" ~ dbt_utils.slugify(column_name) %}

{% if group_by_columns|length() > 0 %}
  {% set select_gb_cols = group_by_columns|join(',') + ', ' %}
  {% set partition_gb_cols = 'partition by ' + group_by_columns|join(',') %}
{% endif %}

with windowed as (

    select
        {{ select_gb_cols }}
        {{ column_name }},
        lag({{ column_name }}) over (
            {{partition_gb_cols}}
            order by {{ column_name }}
        ) as {{ previous_column_name }}
    from {{ model }}
),

validation_errors as (
    select
        *
    from windowed
    {% if datepart %}
    where not(cast({{ column_name }} as {{ dbt.type_timestamp() }})= cast({{ dbt.dateadd(datepart, interval, previous_column_name) }} as {{ dbt.type_timestamp() }}))
    {% else %}
    where not({{ column_name }} = {{ previous_column_name }} + {{ interval }})
    {% endif %}
)

select *
from validation_errors

{% endmacro %}
*
⁄˜õŸ 45ce3c5ffad9f1503b49e1d37cdacf3c
ª	
eEcommerce_analytics_dbt/dbt_packages/dbt_utils/macros/generic_tests/unique_combination_of_columns.sql•{% test unique_combination_of_columns(model, combination_of_columns, quote_columns=false) %}
  {{ return(adapter.dispatch('test_unique_combination_of_columns', 'dbt_utils')(model, combination_of_columns, quote_columns)) }}
{% endtest %}

{% macro default__test_unique_combination_of_columns(model, combination_of_columns, quote_columns=false) %}

{% if not quote_columns %}
    {%- set column_list=combination_of_columns %}
{% elif quote_columns %}
    {%- set column_list=[] %}
        {% for column in combination_of_columns -%}
            {% do column_list.append( adapter.quote(column) ) %}
        {%- endfor %}
{% else %}
    {{ exceptions.raise_compiler_error(
        "`quote_columns` argument for unique_combination_of_columns test must be one of [True, False] Got: '" ~ quote ~"'.'"
    ) }}
{% endif %}

{%- set columns_csv=column_list | join(', ') %}


with validation_errors as (

    select
        {{ columns_csv }}
    from {{ model }}
    group by {{ columns_csv }}
    having count(*) > 1

)

select *
from validation_errors


{% endmacro %}
*
⁄˜õŸ 69256dd37003e1d9a0af43d93b567d25
∫
UEcommerce_analytics_dbt/dbt_packages/dbt_utils/macros/jinja_helpers/_is_ephemeral.sql¥{% macro _is_ephemeral(obj, macro) %}
    {%- if obj.is_cte -%}
        {% set ephemeral_prefix = api.Relation.add_ephemeral_prefix('') %}
        {% if obj.name.startswith(ephemeral_prefix) %}
            {% set model_name = obj.name[(ephemeral_prefix|length):] %}
        {% else %}
            {% set model_name = obj.name %}
        {%- endif -%}
        {% set error_message %}
The `{{ macro }}` macro cannot be used with ephemeral models, as it relies on the information schema.

`{{ model_name }}` is an ephemeral model. Consider making it a view or table instead.
        {% endset %}
        {%- do exceptions.raise_compiler_error(error_message) -%}
    {%- endif -%}
{% endmacro %}
*
⁄˜õŸ e1dba88f75397142941457618887229d
≠
TEcommerce_analytics_dbt/dbt_packages/dbt_utils/macros/jinja_helpers/_is_relation.sql®{% macro _is_relation(obj, macro) %}
    {%- if not (obj is mapping and obj.get('metadata', {}).get('type', '').endswith('Relation')) -%}
        {%- do exceptions.raise_compiler_error("Macro " ~ macro ~ " expected a Relation but received the value: " ~ obj) -%}
    {%- endif -%}
{% endmacro %}
*
⁄˜õŸ 9acc2219f611751d7ae64604facacd58
È
PEcommerce_analytics_dbt/dbt_packages/dbt_utils/macros/jinja_helpers/log_info.sqlË{% macro log_info(message) %}
    {{ return(adapter.dispatch('log_info', 'dbt_utils')(message)) }}
{% endmacro %}

{% macro default__log_info(message) %}
    {{ log(dbt_utils.pretty_log_format(message), info=True) }}
{% endmacro %}
*
⁄˜õŸ 1f12063b60ab6e9cbf55d2026c5e2f8f
ã
YEcommerce_analytics_dbt/dbt_packages/dbt_utils/macros/jinja_helpers/pretty_log_format.sqlÅ{% macro pretty_log_format(message) %}
    {{ return(adapter.dispatch('pretty_log_format', 'dbt_utils')(message)) }}
{% endmacro %}

{% macro default__pretty_log_format(message) %}
    {{ return( dbt_utils.pretty_time() ~ ' + ' ~ message) }}
{% endmacro %}
*
⁄˜õŸ 7ffea7e0364e3d5b586d26e795013c1a
ä
OEcommerce_analytics_dbt/dbt_packages/dbt_utils/macros/jinja_helpers/slugify.sqlä{% macro slugify(string) %}

{% if not string %}
{{ return('') }}
{% endif %}

{#- Lower case the string -#}
{% set string = string | lower %}
{#- Replace spaces and dashes with underscores -#}
{% set string = modules.re.sub('[ -]+', '_', string) %}
{#- Only take letters, numbers, and underscores -#}
{% set string = modules.re.sub('[^a-z0-9_]+', '', string) %}
{#- Prepends "_" if string begins with a number -#}
{% set string = modules.re.sub('^[0-9]', '_' + string[0], string) %}

{{ return(string) }}

{% endmacro %}
*
⁄˜õŸ 7da542c02d5e37694f313379a6bb2e69
◊
HEcommerce_analytics_dbt/dbt_packages/dbt_utils/macros/sql/date_spine.sqlﬁ{% macro get_intervals_between(start_date, end_date, datepart) -%}
    {{ return(adapter.dispatch('get_intervals_between', 'dbt_utils')(start_date, end_date, datepart)) }}
{%- endmacro %}

{% macro default__get_intervals_between(start_date, end_date, datepart) -%}
    {%- call statement('get_intervals_between', fetch_result=True) %}

        select {{ dbt.datediff(start_date, end_date, datepart) }}

    {%- endcall -%}

    {%- set value_list = load_result('get_intervals_between') -%}

    {%- if value_list and value_list['data'] -%}
        {%- set values = value_list['data'] | map(attribute=0) | list %}
        {{ return(values[0]) }}
    {%- else -%}
        {{ return(1) }}
    {%- endif -%}

{%- endmacro %}




{% macro date_spine(datepart, start_date, end_date) %}
    {{ return(adapter.dispatch('date_spine', 'dbt_utils')(datepart, start_date, end_date)) }}
{%- endmacro %}

{% macro default__date_spine(datepart, start_date, end_date) %}


{# call as follows:

date_spine(
    "day",
    "to_date('01/01/2016', 'mm/dd/yyyy')",
    "dbt.dateadd(week, 1, current_date)"
) #}


with rawdata as (

    {{dbt_utils.generate_series(
        dbt_utils.get_intervals_between(start_date, end_date, datepart)
    )}}

),

all_periods as (

    select (
        {{
            dbt.dateadd(
                datepart,
                "row_number() over (order by generated_number) - 1",
                start_date
            )
        }}
    ) as date_{{datepart}}
    from rawdata

),

filtered as (

    select *
    from all_periods
    where date_{{datepart}} <= {{ end_date }}

)

select * from filtered

{% endmacro %}
*
⁄˜õŸ 78889dd77acea9c27cfeedaa838fe88d
™
IEcommerce_analytics_dbt/dbt_packages/dbt_utils/macros/sql/deduplicate.sql∞{%- macro deduplicate(relation, partition_by, order_by) -%}
    {{ return(adapter.dispatch('deduplicate', 'dbt_utils')(relation, partition_by, order_by)) }}
{% endmacro %}

{%- macro default__deduplicate(relation, partition_by, order_by) -%}

    with row_numbered as (
        select
            _inner.*,
            row_number() over (
                partition by {{ partition_by }}
                order by {{ order_by }}
            ) as rn
        from {{ relation }} as _inner
    )

    select
        distinct data.*
    from {{ relation }} as data
    {#
    -- Not all DBs will support natural joins but the ones that do include:
    -- Oracle, MySQL, SQLite, Redshift, Teradata, Materialize, Databricks
    -- Apache Spark, SingleStore, Vertica
    -- Those that do not appear to support natural joins include:
    -- SQLServer, Trino, Presto, Rockset, Athena
    #}
    natural join row_numbered
    where row_numbered.rn = 1

{%- endmacro -%}

-- Redshift has the `QUALIFY` syntax:
-- https://docs.aws.amazon.com/redshift/latest/dg/r_QUALIFY_clause.html
{% macro redshift__deduplicate(relation, partition_by, order_by) -%}

    select *
    from {{ relation }} as tt
    qualify
        row_number() over (
            partition by {{ partition_by }}
            order by {{ order_by }}
        ) = 1

{% endmacro %}

{#
-- Postgres has the `DISTINCT ON` syntax:
-- https://www.postgresql.org/docs/current/sql-select.html#SQL-DISTINCT
#}
{%- macro postgres__deduplicate(relation, partition_by, order_by) -%}

    select
        distinct on ({{ partition_by }}) *
    from {{ relation }}
    order by {{ partition_by }}{{ ',' ~ order_by }}

{%- endmacro -%}

{#
-- Snowflake has the `QUALIFY` syntax:
-- https://docs.snowflake.com/en/sql-reference/constructs/qualify.html
#}
{%- macro snowflake__deduplicate(relation, partition_by, order_by) -%}

    select *
    from {{ relation }}
    qualify
        row_number() over (
            partition by {{ partition_by }}
            order by {{ order_by }}
        ) = 1

{%- endmacro -%}

{#
-- Databricks also has the `QUALIFY` syntax:
-- https://docs.databricks.com/sql/language-manual/sql-ref-syntax-qry-select-qualify.html
#}
{%- macro databricks__deduplicate(relation, partition_by, order_by) -%}

    select *
    from {{ relation }}
    qualify
        row_number() over (
            partition by {{ partition_by }}
            order by {{ order_by }}
        ) = 1

{%- endmacro -%}

{#
--  It is more performant to deduplicate using `array_agg` with a limit
--  clause in BigQuery:
--  https://github.com/dbt-labs/dbt-utils/issues/335#issuecomment-788157572
#}
{%- macro bigquery__deduplicate(relation, partition_by, order_by) -%}

    select unique.*
    from (
        select
            array_agg (
                original
                order by {{ order_by }}
                limit 1
            )[offset(0)] unique
        from {{ relation }} original
        group by {{ partition_by }}
    )

{%- endmacro -%}
*
⁄˜õŸ a863f3f7ef135895dcafb2e09fbd7686
–

MEcommerce_analytics_dbt/dbt_packages/dbt_utils/macros/sql/generate_series.sql“	{% macro get_powers_of_two(upper_bound) %}
    {{ return(adapter.dispatch('get_powers_of_two', 'dbt_utils')(upper_bound)) }}
{% endmacro %}

{% macro default__get_powers_of_two(upper_bound) %}

    {% if upper_bound <= 0 %}
    {{ exceptions.raise_compiler_error("upper bound must be positive") }}
    {% endif %}

    {% for _ in range(1, 100) %}
       {% if upper_bound <= 2 ** loop.index %}{{ return(loop.index) }}{% endif %}
    {% endfor %}

{% endmacro %}


{% macro generate_series(upper_bound) %}
    {{ return(adapter.dispatch('generate_series', 'dbt_utils')(upper_bound)) }}
{% endmacro %}

{% macro default__generate_series(upper_bound) %}

    {% set n = dbt_utils.get_powers_of_two(upper_bound) %}

    with p as (
        select 0 as generated_number union all select 1
    ), unioned as (

    select

    {% for i in range(n) %}
    p{{i}}.generated_number * power(2, {{i}})
    {% if not loop.last %} + {% endif %}
    {% endfor %}
    + 1
    as generated_number

    from

    {% for i in range(n) %}
    p as p{{i}}
    {% if not loop.last %} cross join {% endif %}
    {% endfor %}

    )

    select *
    from unioned
    where generated_number <= {{upper_bound}}
    order by generated_number

{% endmacro %}
*
⁄˜õŸ 2f3fb2fd167899b8c1554c63aa3156c1
É
TEcommerce_analytics_dbt/dbt_packages/dbt_utils/macros/sql/generate_surrogate_key.sql˛{%- macro generate_surrogate_key(field_list) -%}
    {{ return(adapter.dispatch('generate_surrogate_key', 'dbt_utils')(field_list)) }}
{% endmacro %}

{%- macro default__generate_surrogate_key(field_list) -%}

{%- if var('surrogate_key_treat_nulls_as_empty_strings', False) -%}
    {%- set default_null_value = "" -%}
{%- else -%}
    {%- set default_null_value = '_dbt_utils_surrogate_key_null_' -%}
{%- endif -%}

{%- set fields = [] -%}

{%- for field in field_list -%}

    {%- do fields.append(
        "coalesce(cast(" ~ field ~ " as " ~ dbt.type_string() ~ "), '" ~ default_null_value  ~"')"
    ) -%}

    {%- if not loop.last %}
        {%- do fields.append("'-'") -%}
    {%- endif -%}

{%- endfor -%}

{{ dbt.hash(dbt.concat(fields)) }}

{%- endmacro -%}
*
⁄˜õŸ 917309922e63d00a6fc7833a8fcc5fed
Œ
^Ecommerce_analytics_dbt/dbt_packages/dbt_utils/macros/sql/get_filtered_columns_in_relation.sqlø{% macro get_filtered_columns_in_relation(from, except=[]) -%}
    {{ return(adapter.dispatch('get_filtered_columns_in_relation', 'dbt_utils')(from, except)) }}
{% endmacro %}

{% macro default__get_filtered_columns_in_relation(from, except=[]) -%}
    {%- do dbt_utils._is_relation(from, 'get_filtered_columns_in_relation') -%}
    {%- do dbt_utils._is_ephemeral(from, 'get_filtered_columns_in_relation') -%}

    {# -- Prevent querying of db in parsing mode. This works because this macro does not create any new refs. #}
    {%- if not execute -%}
        {{ return([]) }}
    {% endif %}

    {%- set include_cols = [] %}
    {%- set cols = adapter.get_columns_in_relation(from) -%}
    {%- set except = except | map("lower") | list %}
    {%- for col in cols -%}
        {%- if col.column|lower not in except -%}
            {% do include_cols.append(col.column) %}
        {%- endif %}
    {%- endfor %}

    {{ return(include_cols) }}

{%- endmacro %}
*
⁄˜õŸ 4e96cea4c5cef8cccf550d75dc434a29
è
WEcommerce_analytics_dbt/dbt_packages/dbt_utils/macros/sql/get_query_results_as_dict.sqlá{% macro get_query_results_as_dict(query) %}
    {{ return(adapter.dispatch('get_query_results_as_dict', 'dbt_utils')(query)) }}
{% endmacro %}

{% macro default__get_query_results_as_dict(query) %}

{# This macro returns a dictionary of the form {column_name: (tuple_of_results)} #}

    {%- call statement('get_query_results', fetch_result=True,auto_begin=false) -%}

        {{ query }}

    {%- endcall -%}

    {% set sql_results={} %}

    {%- if execute -%}
        {% set sql_results_table = load_result('get_query_results').table.columns %}
        {% for column_name, column in sql_results_table.items() %}
            {% do sql_results.update({column_name: column.values()}) %}
        {% endfor %}
    {%- endif -%}

    {{ return(sql_results) }}

{% endmacro %}
*
⁄˜õŸ 92eef7d2f35e7460a63b72ce896d2f86
é

VEcommerce_analytics_dbt/dbt_packages/dbt_utils/macros/sql/get_relations_by_pattern.sqlá	{% macro get_relations_by_pattern(schema_pattern, table_pattern, exclude='', database=target.database) %}
    {{ return(adapter.dispatch('get_relations_by_pattern', 'dbt_utils')(schema_pattern, table_pattern, exclude, database)) }}
{% endmacro %}

{% macro default__get_relations_by_pattern(schema_pattern, table_pattern, exclude='', database=target.database) %}

    {%- call statement('get_tables', fetch_result=True) %}

      {{ dbt_utils.get_tables_by_pattern_sql(schema_pattern, table_pattern, exclude, database) }}

    {%- endcall -%}

    {%- set table_list = load_result('get_tables') -%}

    {%- if table_list and table_list['table'] -%}
        {%- set tbl_relations = [] -%}
        {%- for row in table_list['table'] -%}
            {%- set tbl_relation = api.Relation.create(
                database=database,
                schema=row.table_schema,
                identifier=row.table_name,
                type=row.table_type
            ) -%}
            {%- do tbl_relations.append(tbl_relation) -%}
        {%- endfor -%}

        {{ return(tbl_relations) }}
    {%- else -%}
        {{ return([]) }}
    {%- endif -%}

{% endmacro %}
*
⁄˜õŸ cc56a8aeb6109f9bd8df995f681fe248
Õ	
UEcommerce_analytics_dbt/dbt_packages/dbt_utils/macros/sql/get_relations_by_prefix.sql«{% macro get_relations_by_prefix(schema, prefix, exclude='', database=target.database) %}
    {{ return(adapter.dispatch('get_relations_by_prefix', 'dbt_utils')(schema, prefix, exclude, database)) }}
{% endmacro %}

{% macro default__get_relations_by_prefix(schema, prefix, exclude='', database=target.database) %}

    {%- call statement('get_tables', fetch_result=True) %}

      {{ dbt_utils.get_tables_by_prefix_sql(schema, prefix, exclude, database) }}

    {%- endcall -%}

    {%- set table_list = load_result('get_tables') -%}

    {%- if table_list and table_list['table'] -%}
        {%- set tbl_relations = [] -%}
        {%- for row in table_list['table'] -%}
            {%- set tbl_relation = api.Relation.create(
                database=database,
                schema=row.table_schema,
                identifier=row.table_name,
                type=row.table_type
            ) -%}
            {%- do tbl_relations.append(tbl_relation) -%}
        {%- endfor -%}

        {{ return(tbl_relations) }}
    {%- else -%}
        {{ return([]) }}
    {%- endif -%}

{% endmacro %}
*
⁄˜õŸ 25c467726cf91f3f6235de70907c26a8
˛	
QEcommerce_analytics_dbt/dbt_packages/dbt_utils/macros/sql/get_table_types_sql.sql¸{%- macro get_table_types_sql() -%}
  {{ return(adapter.dispatch('get_table_types_sql', 'dbt_utils')()) }}
{%- endmacro -%}

{% macro default__get_table_types_sql() %}
            case table_type
                when 'BASE TABLE' then 'table'
                when 'EXTERNAL TABLE' then 'external'
                when 'MATERIALIZED VIEW' then 'materializedview'
                else lower(table_type)
            end as {{ adapter.quote('table_type') }}
{% endmacro %}


{% macro postgres__get_table_types_sql() %}
            case table_type
                when 'BASE TABLE' then 'table'
                when 'FOREIGN' then 'external'
                when 'MATERIALIZED VIEW' then 'materializedview'
                else lower(table_type)
            end as {{ adapter.quote('table_type') }}
{% endmacro %}


{% macro databricks__get_table_types_sql() %}
            case table_type
                when 'MANAGED' then 'table'
                when 'BASE TABLE' then 'table'
                when 'MATERIALIZED VIEW' then 'materializedview'
                else lower(table_type)
            end as {{ adapter.quote('table_type') }}
{% endmacro %}
*
⁄˜õŸ 72807788924fe52c4701668dcfeac59f
’
WEcommerce_analytics_dbt/dbt_packages/dbt_utils/macros/sql/get_tables_by_pattern_sql.sqlÕ{% macro get_tables_by_pattern_sql(schema_pattern, table_pattern, exclude='', database=target.database) %}
    {{ return(adapter.dispatch('get_tables_by_pattern_sql', 'dbt_utils')
        (schema_pattern, table_pattern, exclude, database)) }}
{% endmacro %}

{% macro default__get_tables_by_pattern_sql(schema_pattern, table_pattern, exclude='', database=target.database) %}

        select distinct
            table_schema as {{ adapter.quote('table_schema') }},
            table_name as {{ adapter.quote('table_name') }},
            {{ dbt_utils.get_table_types_sql() }}
        from {{ database }}.information_schema.tables
        where table_schema ilike '{{ schema_pattern }}'
        and table_name ilike '{{ table_pattern }}'
        and table_name not ilike '{{ exclude }}'

{% endmacro %}

{% macro redshift__get_tables_by_pattern_sql(schema_pattern, table_pattern, exclude='', database=target.database) %}

    {% set sql %}
        select distinct
            table_schema as {{ adapter.quote('table_schema') }},
            table_name as {{ adapter.quote('table_name') }},
            {{ dbt_utils.get_table_types_sql() }}
        from "{{ database }}"."information_schema"."tables"
        where table_schema ilike '{{ schema_pattern }}'
        and table_name ilike '{{ table_pattern }}'
        and table_name not ilike '{{ exclude }}'
        union all
        select distinct
            schemaname as {{ adapter.quote('table_schema') }},
            tablename as {{ adapter.quote('table_name') }},
            'external' as {{ adapter.quote('table_type') }}
        from svv_external_tables
        where redshift_database_name = '{{ database }}'
        and schemaname ilike '{{ schema_pattern }}'
        and table_name ilike '{{ table_pattern }}'
        and table_name not ilike '{{ exclude }}'
    {% endset %}

    {{ return(sql) }}
{% endmacro %}


{% macro bigquery__get_tables_by_pattern_sql(schema_pattern, table_pattern, exclude='', database=target.database) %}

    {% if '%' in schema_pattern %}
        {% set schemata=dbt_utils._bigquery__get_matching_schemata(schema_pattern, database) %}
    {% else %}
        {% set schemata=[schema_pattern] %}
    {% endif %}

    {% set sql %}
        {% for schema in schemata %}
            select distinct
                table_schema,
                table_name,
                {{ dbt_utils.get_table_types_sql() }}

            from {{ adapter.quote(database) }}.{{ schema }}.INFORMATION_SCHEMA.TABLES
            where lower(table_name) like lower ('{{ table_pattern }}')
                and lower(table_name) not like lower ('{{ exclude }}')

            {% if not loop.last %} union all {% endif %}

        {% endfor %}
    {% endset %}

    {{ return(sql) }}

{% endmacro %}


{% macro _bigquery__get_matching_schemata(schema_pattern, database) %}
    {% if execute %}

        {% set sql %}
        select schema_name from {{ adapter.quote(database) }}.INFORMATION_SCHEMA.SCHEMATA
        where lower(schema_name) like lower('{{ schema_pattern }}')
        {% endset %}

        {% set results=run_query(sql) %}

        {% set schemata=results.columns['schema_name'].values() %}

        {{ return(schemata) }}

    {% else %}

        {{ return([]) }}

    {% endif %}


{% endmacro %}
*
⁄˜õŸ 13b7f2eb2a988f11a5a5d039e50fc636
˝
EEcommerce_analytics_dbt/dbt_packages/dbt_utils/macros/sql/groupby.sqlá{%- macro group_by(n) -%}
    {{ return(adapter.dispatch('group_by', 'dbt_utils')(n)) }}
{% endmacro %}

{%- macro default__group_by(n) -%}

  group by {% for i in range(1, n + 1) -%}
      {{ i }}{{ ',' if not loop.last }}   
   {%- endfor -%}

{%- endmacro -%}
*
⁄˜õŸ 6804e77a081981a62b2943258c8201e7
Õ
PEcommerce_analytics_dbt/dbt_packages/dbt_utils/macros/sql/haversine_distance.sqlÃ{#
This calculates the distance between two sets of latitude and longitude.
The formula is from the following blog post:
http://daynebatten.com/2015/09/latitude-longitude-distance-sql/

The arguments should be float type.
#}

{% macro degrees_to_radians(degrees) -%}
    acos(-1) * {{degrees}} / 180
{%- endmacro %}

{% macro haversine_distance(lat1, lon1, lat2, lon2, unit='mi') -%}
    {{ return(adapter.dispatch('haversine_distance', 'dbt_utils')(lat1,lon1,lat2,lon2,unit)) }}
{% endmacro %}

{% macro default__haversine_distance(lat1, lon1, lat2, lon2, unit='mi') -%}
{%- if unit == 'mi' %}
    {% set conversion_rate = 1 %}
{% elif unit == 'km' %}
    {% set conversion_rate = 1.60934 %}
{% else %}
    {{ exceptions.raise_compiler_error("unit input must be one of 'mi' or 'km'. Got " ~ unit) }}
{% endif %}

    2 * 3961 * asin(sqrt(power((sin(radians(({{ lat2 }} - {{ lat1 }}) / 2))), 2) +
    cos(radians({{lat1}})) * cos(radians({{lat2}})) *
    power((sin(radians(({{ lon2 }} - {{ lon1 }}) / 2))), 2))) * {{ conversion_rate }}

{%- endmacro %}



{% macro bigquery__haversine_distance(lat1, lon1, lat2, lon2, unit='mi') -%}
{% set radians_lat1 = dbt_utils.degrees_to_radians(lat1) %}
{% set radians_lat2 = dbt_utils.degrees_to_radians(lat2) %}
{% set radians_lon1 = dbt_utils.degrees_to_radians(lon1) %}
{% set radians_lon2 = dbt_utils.degrees_to_radians(lon2) %}
{%- if unit == 'mi' %}
    {% set conversion_rate = 1 %}
{% elif unit == 'km' %}
    {% set conversion_rate = 1.60934 %}
{% else %}
    {{ exceptions.raise_compiler_error("unit input must be one of 'mi' or 'km'. Got " ~ unit) }}
{% endif %}
    2 * 3961 * asin(sqrt(power(sin(({{ radians_lat2 }} - {{ radians_lat1 }}) / 2), 2) +
    cos({{ radians_lat1 }}) * cos({{ radians_lat2 }}) *
    power(sin(({{ radians_lon2 }} - {{ radians_lon1 }}) / 2), 2))) * {{ conversion_rate }}

{%- endmacro %}

*
⁄˜õŸ b642bea646902a0e0cb6801f904613bc
Ô
GEcommerce_analytics_dbt/dbt_packages/dbt_utils/macros/sql/nullcheck.sql˜{% macro nullcheck(cols) %}
    {{ return(adapter.dispatch('nullcheck', 'dbt_utils')(cols)) }}
{% endmacro %}

{% macro default__nullcheck(cols) %}
{%- for col in cols %}

    {% if col.is_string() -%}

    nullif({{col.name}},'') as {{col.name}}

    {%- else -%}

    {{col.name}}

    {%- endif -%}

{%- if not loop.last -%} , {%- endif -%}

{%- endfor -%}
{% endmacro %}
*
⁄˜õŸ 60d510daea14d459c532ebac0d321484
ø
MEcommerce_analytics_dbt/dbt_packages/dbt_utils/macros/sql/nullcheck_table.sql¡{% macro nullcheck_table(relation) %}
    {{ return(adapter.dispatch('nullcheck_table', 'dbt_utils')(relation)) }}
{% endmacro %}

{% macro default__nullcheck_table(relation) %}

  {%- do dbt_utils._is_relation(relation, 'nullcheck_table') -%}
  {%- do dbt_utils._is_ephemeral(relation, 'nullcheck_table') -%}
  {% set cols = adapter.get_columns_in_relation(relation) %}

  select {{ dbt_utils.nullcheck(cols) }}
  from {{relation}}

{% endmacro %}
*
⁄˜õŸ 346fdef8d6777593e17bb1013c7c1edf
€
CEcommerce_analytics_dbt/dbt_packages/dbt_utils/macros/sql/pivot.sqlÁ{#
Pivot values from rows to columns.

Example:

    Input: `public.test`

    | size | color |
    |------+-------|
    | S    | red   |
    | S    | blue  |
    | S    | red   |
    | M    | red   |

    select
      size,
      {{ dbt_utils.pivot('color', dbt_utils.get_column_values('public.test',
                                                              'color')) }}
    from public.test
    group by size

    Output:

    | size | red | blue |
    |------+-----+------|
    | S    | 2   | 1    |
    | M    | 1   | 0    |

Arguments:
    column: Column name, required
    values: List of row values to turn into columns, required
    alias: Whether to create column aliases, default is True
    agg: SQL aggregation function, default is sum
    cmp: SQL value comparison, default is =
    prefix: Column alias prefix, default is blank
    suffix: Column alias postfix, default is blank
    then_value: Value to use if comparison succeeds, default is 1
    else_value: Value to use if comparison fails, default is 0
    quote_identifiers: Whether to surround column aliases with double quotes, default is true
    distinct: Whether to use distinct in the aggregation, default is False
#}

{% macro pivot(column,
               values,
               alias=True,
               agg='sum',
               cmp='=',
               prefix='',
               suffix='',
               then_value=1,
               else_value=0,
               quote_identifiers=True,
               distinct=False) %}
    {{ return(adapter.dispatch('pivot', 'dbt_utils')(column, values, alias, agg, cmp, prefix, suffix, then_value, else_value, quote_identifiers, distinct)) }}
{% endmacro %}

{% macro default__pivot(column,
               values,
               alias=True,
               agg='sum',
               cmp='=',
               prefix='',
               suffix='',
               then_value=1,
               else_value=0,
               quote_identifiers=True,
               distinct=False) %}
  {% for value in values %}
    {{ agg }}(
      {% if distinct %} distinct {% endif %}
      case
      when {{ column }} {{ cmp }} '{{ dbt.escape_single_quotes(value) }}'
        then {{ then_value }}
      else {{ else_value }}
      end
    )
    {% if alias %}
      {% if quote_identifiers %}
            as {{ adapter.quote(prefix ~ value ~ suffix) }}
      {% else %}
        as {{ dbt_utils.slugify(prefix ~ value ~ suffix) }}
      {% endif %}
    {% endif %}
    {% if not loop.last %},{% endif %}
  {% endfor %}
{% endmacro %}
*
⁄˜õŸ af2472a2ec88e22689bd0fe3eb200a62
±
FEcommerce_analytics_dbt/dbt_packages/dbt_utils/macros/sql/safe_add.sql∫{%- macro safe_add(field_list) -%}
    {{ return(adapter.dispatch('safe_add', 'dbt_utils')(field_list)) }}
{% endmacro %}

{%- macro default__safe_add(field_list) -%}

{%- if field_list is not iterable or field_list is string or field_list is mapping -%}

{%- set error_message = '
Warning: the `safe_add` macro now takes a single list argument instead of \
string arguments. The {}.{} model triggered this warning. \
'.format(model.package_name, model.name) -%}

{%- do exceptions.warn(error_message) -%}

{%- endif -%}

{% set fields = [] %}

{%- for field in field_list -%}

    {% do fields.append("coalesce(" ~ field ~ ", 0)") %}

{%- endfor -%}

{{ fields|join(' +\n  ') }}

{%- endmacro -%}
*
⁄˜õŸ fba3baa304d562d5d480bef73ddecd3c
î
IEcommerce_analytics_dbt/dbt_packages/dbt_utils/macros/sql/safe_divide.sqlö{% macro safe_divide(numerator, denominator) -%}
  {{ return(adapter.dispatch('safe_divide', 'dbt_utils')(numerator, denominator)) }}
{%- endmacro %}

{% macro default__safe_divide(numerator, denominator) %}
    ( {{ numerator }} ) / nullif( ( {{ denominator }} ), 0)
{% endmacro %}*
⁄˜õŸ de3f9d90cca1a4300712278f8cea715e
î
BEcommerce_analytics_dbt/dbt_packages/dbt_utils/macros/sql/star.sql°{% macro star(from, relation_alias=False, except=[], prefix='', suffix='', quote_identifiers=True, unquote_aliases=False, rename={}) -%}
    {{ return(adapter.dispatch('star', 'dbt_utils')(from, relation_alias, except, prefix, suffix, quote_identifiers, unquote_aliases, rename)) }}
{% endmacro %}

{% macro default__star(from, relation_alias=False, except=[], prefix='', suffix='', quote_identifiers=True, unquote_aliases=False, rename={}) -%}
    {%- do dbt_utils._is_relation(from, 'star') -%}
    {%- do dbt_utils._is_ephemeral(from, 'star') -%}

    {#-- Prevent querying of db in parsing mode. This works because this macro does not create any new refs. #}
    {%- if not execute -%}
        {% do return('*') %}
    {%- endif -%}

    {% set cols = dbt_utils.get_filtered_columns_in_relation(from, except) %}

    {%- set rename_lower = {} -%}
    {%- for key, val in rename.items() -%}
        {%- do rename_lower.update({key.lower(): val}) -%}
    {%- endfor -%}

    {%- if cols|length <= 0 -%}
        {% if flags.WHICH == 'compile' %}
            {% set response %}
*
/* No columns were returned. Maybe the relation doesn't exist yet
or all columns were excluded. This star is only output during
dbt compile, and exists to keep SQLFluff happy. */
            {% endset %}
            {% do return(response) %}
        {% else %}
            {% do return("/* no columns returned from star() macro */") %}
        {% endif %}
    {%- else -%}
        {%- for col in cols %}
            {%- if relation_alias %}{{ relation_alias }}.{% else %}{%- endif -%}
                {%- if quote_identifiers -%}
                    {{ adapter.quote(col)|trim }}
                    {%- if col.lower() in rename_lower %} as {{ rename_lower[col.lower()] }}
                    {%- elif unquote_aliases %} as {{ (prefix ~ col ~ suffix)|trim }}
                    {%- elif prefix!='' or suffix!='' %} as {{ adapter.quote(prefix ~ col ~ suffix)|trim }}
                    {%- endif -%}
                {%- else -%}
                    {{ col|trim }}
                    {%- if col.lower() in rename_lower %} as {{ rename_lower[col.lower()] }}
                    {%- elif prefix!='' or suffix!='' %} as {{ (prefix ~ col ~ suffix)|trim }}
                    {%- endif -%}
                {%- endif -%}
            {%- if not loop.last %},{{ '\n  ' }}{%- endif -%}
        {%- endfor -%}
    {% endif %}
{%- endmacro %}
*
⁄˜õŸ 67d247916f59aaf566cf597b9ec95669
†&
CEcommerce_analytics_dbt/dbt_packages/dbt_utils/macros/sql/union.sql¨%{%- macro union_relations(relations, column_override=none, include=[], exclude=[], source_column_name='_dbt_source_relation', where=none) -%}
    {{ return(adapter.dispatch('union_relations', 'dbt_utils')(relations, column_override, include, exclude, source_column_name, where)) }}
{% endmacro %}

{%- macro default__union_relations(relations, column_override=none, include=[], exclude=[], source_column_name='_dbt_source_relation', where=none) -%}

    {%- if exclude and include -%}
        {{ exceptions.raise_compiler_error("Both an exclude and include list were provided to the `union` macro. Only one is allowed") }}
    {%- endif -%}

    {#-- Prevent querying of db in parsing mode. This works because this macro does not create any new refs. -#}
    {%- if not execute %}
        {{ return('') }}
    {% endif -%}

    {%- set column_override = column_override if column_override is not none else {} -%}

    {%- set relation_columns = {} -%}
    {%- set column_superset = {} -%}
    {%- set all_excludes = [] -%}
    {%- set all_includes = [] -%}

    {%- if exclude -%}
        {%- for exc in exclude -%}
            {%- do all_excludes.append(exc | lower) -%}
        {%- endfor -%}
    {%- endif -%}

    {%- if include -%}
        {%- for inc in include -%}
            {%- do all_includes.append(inc | lower) -%}
        {%- endfor -%}
    {%- endif -%}

    {%- for relation in relations -%}

        {%- do relation_columns.update({relation: []}) -%}

        {%- do dbt_utils._is_relation(relation, 'union_relations') -%}
        {%- do dbt_utils._is_ephemeral(relation, 'union_relations') -%}
        {%- set cols = adapter.get_columns_in_relation(relation) -%}
        {%- for col in cols -%}

        {#- If an exclude list was provided and the column is in the list, do nothing -#}
        {%- if exclude and col.column | lower in all_excludes -%}

        {#- If an include list was provided and the column is not in the list, do nothing -#}
        {%- elif include and col.column | lower not in all_includes -%}

        {#- Otherwise add the column to the column superset -#}
        {%- else -%}

            {#- update the list of columns in this relation -#}
            {%- do relation_columns[relation].append(col.column) -%}

            {%- if col.column in column_superset -%}

                {%- set stored = column_superset[col.column] -%}
                {%- if col.is_string() and stored.is_string() and col.string_size() > stored.string_size() -%}

                    {%- do column_superset.update({col.column: col}) -%}

                {%- endif %}

            {%- else -%}

                {%- do column_superset.update({col.column: col}) -%}

            {%- endif -%}

        {%- endif -%}

        {%- endfor -%}
    {%- endfor -%}

    {%- set ordered_column_names = column_superset.keys() -%}
    {%- set dbt_command = flags.WHICH -%}


    {% if dbt_command in ['run', 'build'] %}
    {% if (include | length > 0 or exclude | length > 0) and not column_superset.keys() %}
        {%- set relations_string -%}
            {%- for relation in relations -%}
                {{ relation.name }}
            {%- if not loop.last %}, {% endif -%}
            {%- endfor -%}
        {%- endset -%}

        {%- set error_message -%}
            There were no columns found to union for relations {{ relations_string }}
        {%- endset -%}

        {{ exceptions.raise_compiler_error(error_message) }}
    {%- endif -%}
    {%- endif -%}

    {%- for relation in relations %}

        (
            select

                {%- if source_column_name is not none %}
                cast({{ dbt.string_literal(relation.render()) }} as {{ dbt.type_string() }}) as {{ source_column_name }},
                {%- endif %}

                /* No columns from any of the relations.
                   This star is only output during dbt compile, and exists to keep SQLFluff happy. */
                {% if dbt_command == 'compile' and ordered_column_names|length == 0 %}
                    *
                {% endif %}

                {% for col_name in ordered_column_names -%}

                    {%- set col = column_superset[col_name] %}
                    {%- set col_type = column_override.get(col.column, col.data_type) %}
                    {%- set col_name = adapter.quote(col_name) if col_name in relation_columns[relation] else 'null' %}
                    cast({{ col_name }} as {{ col_type }}) as {{ col.quoted }} {% if not loop.last %},{% endif -%}

                {%- endfor %}

            from {{ relation }}

            {% if where -%}
            where {{ where }}
            {%- endif %}
        )

        {% if not loop.last -%}
            union all
        {% endif -%}

    {%- endfor -%}

{%- endmacro -%}
*
⁄˜õŸ ada4f0bfa20529964e66e42dcca36de6
õ
EEcommerce_analytics_dbt/dbt_packages/dbt_utils/macros/sql/unpivot.sql•{#
Pivot values from columns to rows. Similar to pandas DataFrame melt() function.

Example Usage: {{ unpivot(relation=ref('users'), cast_to='integer', exclude=['id','created_at']) }}

Arguments:
    relation: Relation object, required.
    cast_to: The datatype to cast all unpivoted columns to. Default is varchar.
    exclude: A list of columns to keep but exclude from the unpivot operation. Default is none.
    remove: A list of columns to remove from the resulting table. Default is none.
    field_name: Destination table column name for the source table column names.
    value_name: Destination table column name for the pivoted values
#}

{% macro unpivot(relation=none, cast_to='varchar', exclude=none, remove=none, field_name='field_name', value_name='value', quote_identifiers=False) -%}
    {{ return(adapter.dispatch('unpivot', 'dbt_utils')(relation, cast_to, exclude, remove, field_name, value_name, quote_identifiers)) }}
{% endmacro %}

{% macro default__unpivot(relation=none, cast_to='varchar', exclude=none, remove=none, field_name='field_name', value_name='value', quote_identifiers=False) -%}

    {% if not relation %}
        {{ exceptions.raise_compiler_error("Error: argument `relation` is required for `unpivot` macro.") }}
    {% endif %}

  {%- set exclude = exclude if exclude is not none else [] %}
  {%- set remove = remove if remove is not none else [] %}

  {%- set include_cols = [] %}

  {%- set table_columns = {} %}

  {%- do table_columns.update({relation: []}) %}

  {%- do dbt_utils._is_relation(relation, 'unpivot') -%}
  {%- do dbt_utils._is_ephemeral(relation, 'unpivot') -%}
  {%- set cols = adapter.get_columns_in_relation(relation) %}

  {%- for col in cols -%}
    {%- if col.column.lower() not in remove|map('lower') and col.column.lower() not in exclude|map('lower') -%}
      {% do include_cols.append(col) %}
    {%- endif %}
  {%- endfor %}


  {%- for col in include_cols -%}
    {%- set current_col_name = adapter.quote(col.column) if quote_identifiers else col.column -%}
    select
      {%- for exclude_col in exclude %}
        {{ adapter.quote(exclude_col) if quote_identifiers else exclude_col }},
      {%- endfor %}

      cast('{{ col.column }}' as {{ dbt.type_string() }}) as {{ adapter.quote(field_name) if quote_identifiers else field_name  }},
      cast(  {% if col.data_type == 'boolean' %}
           {{ dbt.cast_bool_to_text(current_col_name) }}
             {% else %}
           {{ current_col_name }}
             {% endif %}
           as {{ cast_to }}) as {{ adapter.quote(value_name) if quote_identifiers else value_name }}

    from {{ relation }}

    {% if not loop.last -%}
      union all
    {% endif -%}
  {%- endfor -%}

{%- endmacro %}
*
⁄˜õŸ 0d62aa27e6d481d84ca21603ead52add
ø	
JEcommerce_analytics_dbt/dbt_packages/dbt_utils/macros/sql/width_bucket.sqlƒ{% macro width_bucket(expr, min_value, max_value, num_buckets) %}
  {{ return(adapter.dispatch('width_bucket', 'dbt_utils') (expr, min_value, max_value, num_buckets)) }}
{% endmacro %}


{% macro default__width_bucket(expr, min_value, max_value, num_buckets) -%}

    {% set bin_size -%}
    (( {{ max_value }} - {{ min_value }} ) / {{ num_buckets }} )
    {%- endset %}
    (
        -- to break ties when the amount is eaxtly at the bucket egde
        case
            when
                mod(
                    {{ dbt.safe_cast(expr, dbt.type_numeric() ) }},
                    {{ dbt.safe_cast(bin_size, dbt.type_numeric() ) }}
                ) = 0
            then 1
            else 0
        end
    ) +
      -- Anything over max_value goes the N+1 bucket
    least(
        ceil(
            ({{ expr }} - {{ min_value }})/{{ bin_size }}
        ),
        {{ num_buckets }} + 1
    )
{%- endmacro %}

{% macro snowflake__width_bucket(expr, min_value, max_value, num_buckets) %}
    width_bucket({{ expr }}, {{ min_value }}, {{ max_value }}, {{ num_buckets }} )
{% endmacro %}
*
⁄˜õŸ 43fcf0b8f4e76764e833a8860e2522ff
∂
JEcommerce_analytics_dbt/dbt_packages/dbt_utils/macros/web/get_url_host.sqlª{% macro get_url_host(field) -%}
    {{ return(adapter.dispatch('get_url_host', 'dbt_utils')(field)) }}
{% endmacro %}

{% macro default__get_url_host(field) -%}

{%- set parsed =
    dbt.split_part(
        dbt.split_part(
            dbt.replace(
                dbt.replace(
                    dbt.replace(field, "'android-app://'", "''"
                    ), "'http://'", "''"
                ), "'https://'", "''"
            ), "'/'", 1
        ), "'?'", 1
    )

-%}


    {{ dbt.safe_cast(
        parsed,
        dbt.type_string()
        )}}

{%- endmacro %}
*
⁄˜õŸ d95df83e7e49a1b65d6a77ffb72a1d51
Ø
JEcommerce_analytics_dbt/dbt_packages/dbt_utils/macros/web/get_url_path.sql¥{% macro get_url_path(field) -%}
    {{ return(adapter.dispatch('get_url_path', 'dbt_utils')(field)) }}
{% endmacro %}

{% macro default__get_url_path(field) -%}

    {%- set stripped_url =
        dbt.replace(
            dbt.replace(field, "'http://'", "''"), "'https://'", "''")
    -%}

    {%- set first_slash_pos -%}
        coalesce(
            nullif({{ dbt.position("'/'", stripped_url) }}, 0),
            {{ dbt.position("'?'", stripped_url) }} - 1
            )
    {%- endset -%}

    {%- set parsed_path =
        dbt.split_part(
            dbt.right(
                stripped_url,
                dbt.length(stripped_url) ~ "-" ~ first_slash_pos
                ),
            "'?'", 1
            )
    -%}

    {{ dbt.safe_cast(
        parsed_path,
        dbt.type_string()
    )}}

{%- endmacro %}
*
⁄˜õŸ c61cf3407688545c23ad37621f1bf0cb
Æ
EEcommerce_analytics_dbt/models/gold/customer/agg_customer_metrics.sql∏
{{
    config(
        materialized='table'
    )
}}

WITH current_customers AS (

    SELECT
        CUSTOMER_KEY,
        CUSTOMER_ID,
        CUSTOMER_NAME,
        CITY,
        STATE
    FROM {{ ref('dim_customer') }}
    WHERE IS_CURRENT = TRUE

),

customer_order_metrics AS (

    SELECT
        CUSTOMER_ID,

        COUNT(DISTINCT ORDER_ID) AS TOTAL_ORDERS,

        SUM(TOTAL_ORDER_AMOUNT) AS TOTAL_ORDER_AMOUNT,

        AVG(TOTAL_ORDER_AMOUNT) AS AVERAGE_ORDER_VALUE,

        MIN(ORDER_DATE) AS FIRST_ORDER_DATE,

        MAX(ORDER_DATE) AS LAST_ORDER_DATE

    FROM {{ ref('silver_orders') }}

    GROUP BY CUSTOMER_ID

),

customer_item_metrics AS (

    SELECT
        o.CUSTOMER_ID,

        COUNT(DISTINCT i.ORDER_ITEM_ID) AS TOTAL_ORDER_ITEMS,

        SUM(i.QUANTITY) AS TOTAL_QUANTITY_PURCHASED

    FROM {{ ref('silver_orders') }} o

    INNER JOIN {{ ref('silver_order_items') }} i
        ON o.ORDER_ID = i.ORDER_ID

    GROUP BY o.CUSTOMER_ID

),

final AS (

    SELECT
        c.CUSTOMER_KEY,
        c.CUSTOMER_ID,
        c.CUSTOMER_NAME,
        c.CITY,
        c.STATE,

        COALESCE(
            o.TOTAL_ORDERS, 0
        ) AS TOTAL_ORDERS,

        COALESCE(
            o.TOTAL_ORDER_AMOUNT, 0
        ) AS TOTAL_ORDER_AMOUNT,

        COALESCE(
            o.AVERAGE_ORDER_VALUE, 0
        ) AS AVERAGE_ORDER_VALUE,

        o.FIRST_ORDER_DATE,
        o.LAST_ORDER_DATE,

        COALESCE(
            i.TOTAL_ORDER_ITEMS, 0
        ) AS TOTAL_ORDER_ITEMS,

        COALESCE(
            i.TOTAL_QUANTITY_PURCHASED, 0
        ) AS TOTAL_QUANTITY_PURCHASED,

        CASE
            WHEN COALESCE(o.TOTAL_ORDERS, 0) = 0
                THEN 'NO ORDERS'

            WHEN COALESCE(i.TOTAL_ORDER_ITEMS, 0) = 0
                THEN 'ORDERS WITHOUT ACCEPTED ITEMS'

            ELSE 'ORDERS WITH ACCEPTED ITEMS'
        END AS CUSTOMER_ORDER_CATEGORY

    FROM current_customers c

    LEFT JOIN customer_order_metrics o
        ON c.CUSTOMER_ID = o.CUSTOMER_ID

    LEFT JOIN customer_item_metrics i
        ON c.CUSTOMER_ID = i.CUSTOMER_ID

)

SELECT *
FROM final
*
⁄˜õŸ 50843d5ae98a53705e3d661bc709418e
è

=Ecommerce_analytics_dbt/models/gold/customer/dim_customer.sql°	
{{
    config(
        materialized='table'
    )
}}

WITH customer_snapshot AS (

    SELECT
        CUSTOMER_ID,
        CUSTOMER_NAME,
        GENDER,
        DATE_OF_BIRTH,
        EMAIL,
        CITY,
        STATE,
        POSTAL_CODE,
        REGISTRATION_DATE,
        PREFERRED_PAYMENT_METHOD,
        LAST_UPDATED_AT,
        DBT_VALID_FROM,
        DBT_VALID_TO,
        DBT_SCD_ID

    FROM {{ ref('snap_customers') }}

),

customer_dimension AS (

    SELECT
        cs.DBT_SCD_ID AS CUSTOMER_KEY,

        cs.CUSTOMER_ID,
        cs.CUSTOMER_NAME,
        cs.GENDER,
        cs.DATE_OF_BIRTH,
        cs.EMAIL,
        cs.CITY,
        cs.STATE,
        cs.POSTAL_CODE,

        cs.REGISTRATION_DATE,
        dd.DATE_KEY AS REGISTRATION_DATE_KEY,

        cs.PREFERRED_PAYMENT_METHOD,

        cs.LAST_UPDATED_AT,

        cs.DBT_VALID_FROM AS EFFECTIVE_FROM,
        cs.DBT_VALID_TO AS EFFECTIVE_TO,

        CASE
            WHEN cs.DBT_VALID_TO IS NULL THEN TRUE
            ELSE FALSE
        END AS IS_CURRENT

    FROM customer_snapshot cs

    LEFT JOIN {{ ref('dim_date') }} dd
        ON cs.REGISTRATION_DATE = dd.FULL_DATE

)

SELECT *
FROM customer_dimension
*
⁄˜õŸ 2587d6a0a4a979374295d2b6f2e8f843
©
@Ecommerce_analytics_dbt/models/gold/orders/agg_order_metrics.sql∏
{{
    config(
        materialized='table'
    )
}}

WITH order_item_metrics AS (

    SELECT
        ORDER_ID,

        COUNT(DISTINCT ORDER_ITEM_ID) AS TOTAL_ORDER_ITEMS,
        SUM(QUANTITY) AS TOTAL_QUANTITY,

        SUM(GROSS_ITEM_AMOUNT) AS GROSS_ITEM_AMOUNT,
        SUM(ITEM_DISCOUNT) AS ITEM_DISCOUNT_AMOUNT,
        SUM(ITEM_TAX) AS ITEM_TAX_AMOUNT,
        SUM(NET_ITEM_AMOUNT) AS NET_ITEM_AMOUNT

    FROM {{ ref('fact_order_items') }}

    GROUP BY ORDER_ID

),

final AS (

    SELECT
        fo.ORDER_ID,
        fo.CUSTOMER_KEY,
        fo.CUSTOMER_ID,
        fo.ORDER_DATE_KEY,
        fo.ORDER_DATE,

        fo.ORDER_STATUS,
        fo.PAYMENT_STATUS,
        fo.PAYMENT_METHOD,
        fo.ORDER_CHANNEL,

        fo.SHIPPING_CITY,
        fo.SHIPPING_STATE,
        fo.SHIPPING_POSTAL_CODE,

        fo.CURRENCY_CODE,

        fo.SHIPPING_FEE,
        fo.DISCOUNT_AMOUNT,
        fo.TAX_AMOUNT,
        fo.TOTAL_ORDER_AMOUNT,

        COALESCE(oi.TOTAL_ORDER_ITEMS, 0) AS TOTAL_ORDER_ITEMS,
        COALESCE(oi.TOTAL_QUANTITY, 0) AS TOTAL_QUANTITY,

        COALESCE(oi.GROSS_ITEM_AMOUNT, 0) AS GROSS_ITEM_AMOUNT,
        COALESCE(oi.ITEM_DISCOUNT_AMOUNT, 0) AS ITEM_DISCOUNT_AMOUNT,
        COALESCE(oi.ITEM_TAX_AMOUNT, 0) AS ITEM_TAX_AMOUNT,
        COALESCE(oi.NET_ITEM_AMOUNT, 0) AS NET_ITEM_AMOUNT

    FROM {{ ref('fact_orders') }} fo

    LEFT JOIN order_item_metrics oi
        ON fo.ORDER_ID = oi.ORDER_ID

)

SELECT *
FROM final
*
⁄˜õŸ 98bff2c16aedab2c886b19cce5f5f53a
°
:Ecommerce_analytics_dbt/models/gold/orders/fact_orders.sql∂
{{
    config(
        materialized='table'
    )
}}

WITH order_fact AS (

    SELECT
        o.ORDER_ID,

        c.CUSTOMER_KEY,
        o.CUSTOMER_ID,

        d.DATE_KEY AS ORDER_DATE_KEY,
        o.ORDER_DATE,

        o.ORDER_STATUS,
        o.PAYMENT_STATUS,
        o.PAYMENT_METHOD,

        o.SHIPPING_CITY,
        o.SHIPPING_STATE,
        o.SHIPPING_POSTAL_CODE,

        o.SHIPPING_FEE,
        o.DISCOUNT_AMOUNT,
        o.ORDER_CHANNEL,
        o.TAX_AMOUNT,
        o.TOTAL_ORDER_AMOUNT,
        o.CURRENCY_CODE,

        o.ORDER_UPDATED_AT

    FROM {{ ref('silver_orders') }} o

    INNER JOIN {{ ref('dim_customer') }} c
        ON o.CUSTOMER_ID = c.CUSTOMER_ID
        AND c.IS_CURRENT = TRUE

    LEFT JOIN {{ ref('dim_date') }} d
        ON o.ORDER_DATE = d.FULL_DATE

)

SELECT *
FROM order_fact
*
⁄˜õŸ 03b8074b6ef500b693474183b1b25333
í
CEcommerce_analytics_dbt/models/gold/product/agg_product_metrics.sqlû
{{
    config(
        materialized='table'
    )
}}

WITH product_item_metrics AS (

    SELECT
        oi.PRODUCT_ID,

        COUNT(DISTINCT o.ORDER_ID) AS TOTAL_ORDERS,

        COUNT(DISTINCT oi.ORDER_ITEM_ID) AS TOTAL_ORDER_ITEMS,

        SUM(oi.QUANTITY) AS TOTAL_UNITS_SOLD,

        SUM(
            oi.QUANTITY * oi.UNIT_PRICE
        ) AS TOTAL_GROSS_SALES,

        SUM(oi.ITEM_DISCOUNT) AS TOTAL_DISCOUNT_AMOUNT,

        SUM(oi.ITEM_TAX) AS TOTAL_TAX_AMOUNT,

        SUM(
            oi.QUANTITY * oi.UNIT_PRICE
            - oi.ITEM_DISCOUNT
            + oi.ITEM_TAX
        ) AS TOTAL_NET_SALES,

        SUM(
            oi.QUANTITY * oi.UNIT_PRICE
        ) / NULLIF(SUM(oi.QUANTITY), 0)
            AS AVERAGE_SELLING_PRICE,

        COUNT(DISTINCT o.CUSTOMER_ID) AS TOTAL_CUSTOMERS,

        MIN(o.ORDER_DATE) AS FIRST_SALE_DATE,

        MAX(o.ORDER_DATE) AS LAST_SALE_DATE

    FROM {{ ref('silver_order_items') }} oi

    INNER JOIN {{ ref('silver_orders') }} o
        ON oi.ORDER_ID = o.ORDER_ID

    GROUP BY oi.PRODUCT_ID

),

final AS (

    SELECT
        p.PRODUCT_ID,
        p.PRODUCT_NAME,
        p.BRAND,
        p.CATEGORY,
        p.SUB_CATEGORY,

        COALESCE(m.TOTAL_ORDERS, 0) AS TOTAL_ORDERS,

        COALESCE(m.TOTAL_ORDER_ITEMS, 0) AS TOTAL_ORDER_ITEMS,

        COALESCE(m.TOTAL_UNITS_SOLD, 0) AS TOTAL_UNITS_SOLD,

        COALESCE(m.TOTAL_GROSS_SALES, 0) AS TOTAL_GROSS_SALES,

        COALESCE(m.TOTAL_DISCOUNT_AMOUNT, 0) AS TOTAL_DISCOUNT_AMOUNT,

        COALESCE(m.TOTAL_TAX_AMOUNT, 0) AS TOTAL_TAX_AMOUNT,

        COALESCE(m.TOTAL_NET_SALES, 0) AS TOTAL_NET_SALES,

        COALESCE(m.AVERAGE_SELLING_PRICE, 0) AS AVERAGE_SELLING_PRICE,

        COALESCE(m.TOTAL_CUSTOMERS, 0) AS TOTAL_CUSTOMERS,

        m.FIRST_SALE_DATE,

        m.LAST_SALE_DATE

    FROM {{ ref('dim_product') }} p

    LEFT JOIN product_item_metrics m
        ON p.PRODUCT_ID = m.PRODUCT_ID

)

SELECT *
FROM final
*
⁄˜õŸ 5ed9d43e9a8dda9c9884323303526a93
ï
7Ecommerce_analytics_dbt/models/gold/shared/dim_date.sql≠
{{
    config(
        materialized='table'
    )
}}

WITH all_business_dates AS (

    SELECT REGISTRATION_DATE AS BUSINESS_DATE
    FROM {{ ref('silver_customers') }}
    WHERE REGISTRATION_DATE IS NOT NULL

    UNION ALL

    SELECT LAUNCH_DATE AS BUSINESS_DATE
    FROM {{ ref('silver_products') }}
    WHERE LAUNCH_DATE IS NOT NULL

    UNION ALL

    SELECT ORDER_DATE AS BUSINESS_DATE
    FROM {{ ref('silver_orders') }}
    WHERE ORDER_DATE IS NOT NULL

),

date_range AS (

    SELECT
        DATE_FROM_PARTS(
            YEAR(MIN(BUSINESS_DATE)), 1, 1
        ) AS MIN_DATE,

        DATE_FROM_PARTS(
            YEAR(MAX(BUSINESS_DATE)), 12, 31
        ) AS MAX_DATE

    FROM all_business_dates

),

date_spine AS (

    SELECT
        DATEADD(
            DAY,
            ROW_NUMBER() OVER (ORDER BY SEQ4()) - 1,
            MIN_DATE
        )::DATE AS FULL_DATE

    FROM date_range,
         TABLE(GENERATOR(ROWCOUNT => 10000))

    QUALIFY FULL_DATE <= MAX_DATE

),

date_dimension AS (

    SELECT
        TO_NUMBER(TO_CHAR(FULL_DATE, 'YYYYMMDD')) AS DATE_KEY,

        FULL_DATE,

        DAY(FULL_DATE) AS DAY,

        DAYNAME(FULL_DATE) AS DAY_NAME,

        DAYOFWEEKISO(FULL_DATE) AS DAY_OF_WEEK,

        WEEKISO(FULL_DATE) AS WEEK_OF_YEAR,

        MONTH(FULL_DATE) AS MONTH,

        MONTHNAME(FULL_DATE) AS MONTH_NAME,

        QUARTER(FULL_DATE) AS QUARTER,

        YEAR(FULL_DATE) AS YEAR,

        TO_CHAR(FULL_DATE, 'YYYY-MM') AS YEAR_MONTH,

        CASE
            WHEN DAYOFWEEKISO(FULL_DATE) IN (6, 7)
                THEN TRUE
            ELSE FALSE
        END AS IS_WEEKEND,

        CASE
            WHEN FULL_DATE = DATE_TRUNC('MONTH', FULL_DATE)
                THEN TRUE
            ELSE FALSE
        END AS IS_MONTH_START,

        CASE
            WHEN FULL_DATE = LAST_DAY(FULL_DATE)
                THEN TRUE
            ELSE FALSE
        END AS IS_MONTH_END

    FROM date_spine

)

SELECT *
FROM date_dimension
*
⁄˜õŸ 7ad2ff4e88686068ed1499bc15a90c10
ﬁ
SEcommerce_analytics_dbt/models/intermediate/customer/int_customers_deduplicated.sql[
SELECT
    * EXCLUDE (ROW_NUM)

FROM {{ ref('int_customers_ranked') }}

WHERE ROW_NUM = 1
*
⁄˜õŸ 0c250a6cd7cd71ee53ae55c50ecea8bb
¬
MEcommerce_analytics_dbt/models/intermediate/customer/int_customers_ranked.sqlƒ
WITH valid_customers AS (

    SELECT
        CUSTOMER_ID,
        CUSTOMER_NAME,
        GENDER,
        DATE_OF_BIRTH,
        EMAIL,
        CITY,
        STATE,
        POSTAL_CODE,
        REGISTRATION_DATE,
        PREFERRED_PAYMENT_METHOD,
        LAST_UPDATED_AT,

        BATCH_ID,
        SOURCE_FILE_NAME,
        LOADED_AT,
        SOURCE_ROW_NUMBER,
        INGESTION_RUN_ID

    FROM {{ ref('int_customers_validated') }}

    WHERE VALIDATION_STATUS = 'VALID'

),

ranked_customers AS (

    SELECT
        *,

        ROW_NUMBER() OVER (
            PARTITION BY CUSTOMER_ID
            ORDER BY
                LAST_UPDATED_AT DESC NULLS LAST,
                LOADED_AT DESC NULLS LAST,
                SOURCE_ROW_NUMBER DESC NULLS LAST
        ) AS ROW_NUM

    FROM valid_customers

)

SELECT *
FROM ranked_customers
*
⁄˜õŸ 5b91bfd578f8fc32d199eba2f6c4d4d9
Á

OEcommerce_analytics_dbt/models/intermediate/customer/int_customers_rejected.sqlÁ	
WITH invalid_customers AS (

    SELECT
        CUSTOMER_ID,
        CUSTOMER_NAME,
        GENDER,
        DATE_OF_BIRTH,
        EMAIL,
        CITY,
        STATE,
        POSTAL_CODE,
        REGISTRATION_DATE,
        PREFERRED_PAYMENT_METHOD,
        LAST_UPDATED_AT,

        BATCH_ID,
        SOURCE_FILE_NAME,
        LOADED_AT,
        SOURCE_ROW_NUMBER,
        INGESTION_RUN_ID,

        REJECT_REASON,
        VALIDATION_STATUS,

        'INVALID' AS REJECTION_TYPE

    FROM {{ ref('int_customers_validated') }}

    WHERE VALIDATION_STATUS = 'INVALID'

),

duplicate_customers AS (

    SELECT
        CUSTOMER_ID,
        CUSTOMER_NAME,
        GENDER,
        DATE_OF_BIRTH,
        EMAIL,
        CITY,
        STATE,
        POSTAL_CODE,
        REGISTRATION_DATE,
        PREFERRED_PAYMENT_METHOD,
        LAST_UPDATED_AT,

        BATCH_ID,
        SOURCE_FILE_NAME,
        LOADED_AT,
        SOURCE_ROW_NUMBER,
        INGESTION_RUN_ID,

        'DUPLICATE_CUSTOMER_ID_IN_BATCH' AS REJECT_REASON,
        'VALID' AS VALIDATION_STATUS,

        'DUPLICATE' AS REJECTION_TYPE

    FROM {{ ref('int_customers_ranked') }}

    WHERE ROW_NUM > 1

)

SELECT *
FROM invalid_customers

UNION ALL BY NAME

SELECT *
FROM duplicate_customers
*
⁄˜õŸ c637119bcf77dd177283b1315fbf8859
£
MEcommerce_analytics_dbt/models/intermediate/orders/int_order_items_ranked.sql•
WITH valid_order_items AS (

    SELECT
        ORDER_ITEM_ID,
        ORDER_ID,
        PRODUCT_ID,
        QUANTITY,
        UNIT_PRICE,
        ITEM_DISCOUNT,
        ITEM_TAX,

        BATCH_ID,
        SOURCE_FILE_NAME,
        LOADED_AT,
        SOURCE_ROW_NUMBER,
        INGESTION_RUN_ID

    FROM {{ ref('int_order_items_validated') }}

    WHERE VALIDATION_STATUS = 'VALID'

),

ranked_order_items AS (

    SELECT
        *,

        ROW_NUMBER() OVER (
            PARTITION BY ORDER_ITEM_ID
            ORDER BY
                LOADED_AT DESC NULLS LAST,
                SOURCE_ROW_NUMBER DESC NULLS LAST,
                SOURCE_FILE_NAME DESC NULLS LAST,
                INGESTION_RUN_ID DESC NULLS LAST
        ) AS ROW_NUM

    FROM valid_order_items

)

SELECT *
FROM ranked_order_items
*
⁄˜õŸ f6a20f8f8f81d1f1c1fc7c8854e2bdf8
û
OEcommerce_analytics_dbt/models/intermediate/orders/int_order_items_rejected.sqlû

WITH invalid_and_pending_items AS (

    SELECT
        ORDER_ITEM_ID,
        ORDER_ID,
        PRODUCT_ID,
        QUANTITY,
        UNIT_PRICE,
        ITEM_DISCOUNT,
        ITEM_TAX,

        BATCH_ID,
        SOURCE_FILE_NAME,
        LOADED_AT,
        SOURCE_ROW_NUMBER,
        INGESTION_RUN_ID,

        REJECT_REASON,
        VALIDATION_STATUS,

        CASE
            WHEN VALIDATION_STATUS = 'INVALID'
                THEN 'INVALID'

            WHEN VALIDATION_STATUS = 'PENDING_REFERENCE'
                THEN 'PENDING_REFERENCE'
        END AS REJECTION_TYPE

    FROM {{ ref('int_order_items_validated') }}

    WHERE VALIDATION_STATUS IN (
        'INVALID',
        'PENDING_REFERENCE'
    )

),

duplicate_items AS (

    SELECT
        ORDER_ITEM_ID,
        ORDER_ID,
        PRODUCT_ID,
        QUANTITY,
        UNIT_PRICE,
        ITEM_DISCOUNT,
        ITEM_TAX,

        BATCH_ID,
        SOURCE_FILE_NAME,
        LOADED_AT,
        SOURCE_ROW_NUMBER,
        INGESTION_RUN_ID,

        'DUPLICATE_ORDER_ITEM_ID_IN_BATCH' AS REJECT_REASON,
        'VALID' AS VALIDATION_STATUS,
        'DUPLICATE' AS REJECTION_TYPE

    FROM {{ ref('int_order_items_ranked') }}

    WHERE ROW_NUM > 1

)

SELECT *
FROM invalid_and_pending_items

UNION ALL BY NAME

SELECT *
FROM duplicate_items
*
⁄˜õŸ 7deca7e30c25c0682f67e0eb649909e3
Â'
PEcommerce_analytics_dbt/models/intermediate/orders/int_order_items_validated.sql‰&
WITH source_data AS (

    SELECT *
    FROM {{ ref('stg_order_items') }}

),

business_validation AS (

    SELECT
        s.*,

        COALESCE(
            ARRAY_TO_STRING(
                ARRAY_CONSTRUCT_COMPACT(

                    IFF(
                        s.ORDER_ITEM_ID IS NULL,
                        'MISSING_ORDER_ITEM_ID',
                        NULL
                    ),

                    IFF(
                        s.ORDER_ID IS NULL,
                        'MISSING_ORDER_ID',
                        NULL
                    ),

                    IFF(
                        s.PRODUCT_ID IS NULL,
                        'MISSING_PRODUCT_ID',
                        NULL
                    ),

                    IFF(
                        s.QUANTITY IS NULL,
                        'MISSING_OR_INVALID_QUANTITY',
                        NULL
                    ),

                    IFF(
                        s.QUANTITY <= 0,
                        'NON_POSITIVE_QUANTITY',
                        NULL
                    ),

                    IFF(
                        EXISTS (
                            SELECT 1
                            FROM {{ source('bronze', 'raw_order_items') }} AS raw
                            WHERE raw.BATCH_ID = s.BATCH_ID
                              AND raw.SOURCE_FILE_NAME = s.SOURCE_FILE_NAME
                              AND raw.SOURCE_ROW_NUMBER = s.SOURCE_ROW_NUMBER
                              AND raw.INGESTION_RUN_ID = s.INGESTION_RUN_ID
                              AND NULLIF(TRIM(raw.QUANTITY), '') IS NOT NULL
                              AND NOT REGEXP_LIKE(
                                  TRIM(raw.QUANTITY),
                                  '^[0-9]+$'
                              )
                        ),
                        'INVALID_QUANTITY_FORMAT',
                        NULL
                    ),

                    IFF(
                        s.UNIT_PRICE IS NULL,
                        'MISSING_OR_INVALID_UNIT_PRICE',
                        NULL
                    ),

                    IFF(
                        s.UNIT_PRICE < 0,
                        'NEGATIVE_UNIT_PRICE',
                        NULL
                    ),

                    IFF(
                        s.ITEM_DISCOUNT IS NULL,
                        'MISSING_OR_INVALID_ITEM_DISCOUNT',
                        NULL
                    ),

                    IFF(
                        s.ITEM_DISCOUNT < 0,
                        'NEGATIVE_ITEM_DISCOUNT',
                        NULL
                    ),

                    IFF(
                        s.ITEM_TAX IS NULL,
                        'MISSING_OR_INVALID_ITEM_TAX',
                        NULL
                    ),

                    IFF(
                        s.ITEM_TAX < 0,
                        'NEGATIVE_ITEM_TAX',
                        NULL
                    )

                ),
                '; '
            ),
            ''
        ) AS BUSINESS_REJECT_REASON

    FROM source_data AS s

),

reference_validation AS (

    SELECT
        b.*,

        EXISTS (
            SELECT 1
            FROM {{ ref('silver_orders') }} AS orders
            WHERE orders.ORDER_ID = b.ORDER_ID
        ) AS ORDER_REFERENCE_EXISTS,

        EXISTS (
            SELECT 1
            FROM {{ ref('silver_products') }} AS products
            WHERE products.PRODUCT_ID = b.PRODUCT_ID
        ) AS PRODUCT_REFERENCE_EXISTS

    FROM business_validation AS b

),

final_validation AS (

    SELECT
        *,

        CASE
            WHEN BUSINESS_REJECT_REASON <> ''
                THEN 'INVALID'

            WHEN NOT ORDER_REFERENCE_EXISTS
              OR NOT PRODUCT_REFERENCE_EXISTS
                THEN 'PENDING_REFERENCE'

            ELSE 'VALID'
        END AS VALIDATION_STATUS,

        CASE
            WHEN BUSINESS_REJECT_REASON <> ''
                THEN BUSINESS_REJECT_REASON

            ELSE COALESCE(
                ARRAY_TO_STRING(
                    ARRAY_CONSTRUCT_COMPACT(

                        IFF(
                            NOT ORDER_REFERENCE_EXISTS,
                            'MISSING_ORDER_REFERENCE',
                            NULL
                        ),

                        IFF(
                            NOT PRODUCT_REFERENCE_EXISTS,
                            'MISSING_PRODUCT_REFERENCE',
                            NULL
                        )

                    ),
                    '; '
                ),
                ''
            )
        END AS REJECT_REASON

    FROM reference_validation

)

SELECT
    ORDER_ITEM_ID,
    ORDER_ID,
    PRODUCT_ID,
    QUANTITY,
    UNIT_PRICE,
    ITEM_DISCOUNT,
    ITEM_TAX,

    BATCH_ID,
    SOURCE_FILE_NAME,
    LOADED_AT,
    SOURCE_ROW_NUMBER,
    INGESTION_RUN_ID,

    REJECT_REASON,
    VALIDATION_STATUS

FROM final_validation
*
⁄˜õŸ 7c58ef7f500cbe2505d2e59a2a6904f7
÷
NEcommerce_analytics_dbt/models/intermediate/orders/int_orders_deduplicated.sqlX
SELECT
    * EXCLUDE (ROW_NUM)

FROM {{ ref('int_orders_ranked') }}

WHERE ROW_NUM = 1
*
⁄˜õŸ ba96032e16c9e56a6d232ad88d04db5a
∑
HEcommerce_analytics_dbt/models/intermediate/orders/int_orders_ranked.sqlæ
WITH valid_orders AS (

    SELECT
        ORDER_ID,
        CUSTOMER_ID,
        ORDER_DATE,
        ORDER_STATUS,
        PAYMENT_STATUS,
        PAYMENT_METHOD,
        SHIPPING_CITY,
        SHIPPING_STATE,
        SHIPPING_POSTAL_CODE,
        SHIPPING_FEE,
        DISCOUNT_AMOUNT,
        ORDER_CHANNEL,
        TAX_AMOUNT,
        TOTAL_ORDER_AMOUNT,
        CURRENCY_CODE,
        ORDER_UPDATED_AT,

        BATCH_ID,
        SOURCE_FILE_NAME,
        LOADED_AT,
        SOURCE_ROW_NUMBER,
        INGESTION_RUN_ID

    FROM {{ ref('int_orders_validated') }}

    WHERE VALIDATION_STATUS = 'VALID'

),

ranked_orders AS (

    SELECT
        *,

        ROW_NUMBER() OVER (
            PARTITION BY ORDER_ID
            ORDER BY
                ORDER_UPDATED_AT DESC NULLS LAST,
                LOADED_AT DESC NULLS LAST,
                SOURCE_ROW_NUMBER DESC NULLS LAST
        ) AS ROW_NUM

    FROM valid_orders

)

SELECT *
FROM ranked_orders
*
⁄˜õŸ 7b73a908df718116ebaef464d5b99571
‡
JEcommerce_analytics_dbt/models/intermediate/orders/int_orders_rejected.sqlÂ
WITH invalid_and_pending_orders AS (

    SELECT
        ORDER_ID,
        CUSTOMER_ID,
        ORDER_DATE,
        ORDER_STATUS,
        PAYMENT_STATUS,
        PAYMENT_METHOD,
        SHIPPING_CITY,
        SHIPPING_STATE,
        SHIPPING_POSTAL_CODE,
        SHIPPING_FEE,
        DISCOUNT_AMOUNT,
        ORDER_CHANNEL,
        TAX_AMOUNT,
        TOTAL_ORDER_AMOUNT,
        CURRENCY_CODE,
        ORDER_UPDATED_AT,

        BATCH_ID,
        SOURCE_FILE_NAME,
        LOADED_AT,
        SOURCE_ROW_NUMBER,
        INGESTION_RUN_ID,

        REJECT_REASON,
        VALIDATION_STATUS,

        CASE
            WHEN VALIDATION_STATUS = 'INVALID'
                THEN 'INVALID'

            WHEN VALIDATION_STATUS = 'PENDING_REFERENCE'
                THEN 'PENDING_REFERENCE'
        END AS REJECTION_TYPE

    FROM {{ ref('int_orders_validated') }}

    WHERE VALIDATION_STATUS IN (
        'INVALID',
        'PENDING_REFERENCE'
    )

),

duplicate_orders AS (

    SELECT
        ORDER_ID,
        CUSTOMER_ID,
        ORDER_DATE,
        ORDER_STATUS,
        PAYMENT_STATUS,
        PAYMENT_METHOD,
        SHIPPING_CITY,
        SHIPPING_STATE,
        SHIPPING_POSTAL_CODE,
        SHIPPING_FEE,
        DISCOUNT_AMOUNT,
        ORDER_CHANNEL,
        TAX_AMOUNT,
        TOTAL_ORDER_AMOUNT,
        CURRENCY_CODE,
        ORDER_UPDATED_AT,

        BATCH_ID,
        SOURCE_FILE_NAME,
        LOADED_AT,
        SOURCE_ROW_NUMBER,
        INGESTION_RUN_ID,

        'DUPLICATE_ORDER_ID_IN_BATCH' AS REJECT_REASON,
        'VALID' AS VALIDATION_STATUS,
        'DUPLICATE' AS REJECTION_TYPE

    FROM {{ ref('int_orders_ranked') }}

    WHERE ROW_NUM > 1

)

SELECT *
FROM invalid_and_pending_orders

UNION ALL BY NAME

SELECT *
FROM duplicate_orders
*
⁄˜õŸ a73e9a2000b5316803ada59c25d470d1
˙
KEcommerce_analytics_dbt/models/intermediate/orders/int_orders_validated.sql˛
WITH source_data AS (

    SELECT *
    FROM {{ ref('stg_orders') }}

),

business_validation AS (

    SELECT
        s.*,

        COALESCE(
            ARRAY_TO_STRING(
                ARRAY_CONSTRUCT_COMPACT(

                    IFF(ORDER_ID IS NULL, 'MISSING_ORDER_ID', NULL),

                    IFF(CUSTOMER_ID IS NULL, 'MISSING_CUSTOMER_ID', NULL),

                    IFF(ORDER_DATE IS NULL, 'MISSING_OR_INVALID_ORDER_DATE', NULL),

                    IFF(ORDER_STATUS IS NULL, 'MISSING_ORDER_STATUS', NULL),

                    IFF(PAYMENT_STATUS IS NULL, 'MISSING_PAYMENT_STATUS', NULL),

                    IFF(PAYMENT_METHOD IS NULL, 'MISSING_PAYMENT_METHOD', NULL),

                    IFF(SHIPPING_CITY IS NULL, 'MISSING_SHIPPING_CITY', NULL),

                    IFF(SHIPPING_STATE IS NULL, 'MISSING_SHIPPING_STATE', NULL),

                    IFF(SHIPPING_POSTAL_CODE IS NULL, 'MISSING_SHIPPING_POSTAL_CODE', NULL),

                    IFF(SHIPPING_FEE IS NULL, 'MISSING_OR_INVALID_SHIPPING_FEE', NULL),

                    IFF(SHIPPING_FEE < 0, 'NEGATIVE_SHIPPING_FEE', NULL),

                    IFF(DISCOUNT_AMOUNT IS NULL, 'MISSING_OR_INVALID_DISCOUNT_AMOUNT', NULL),

                    IFF(DISCOUNT_AMOUNT < 0, 'NEGATIVE_DISCOUNT_AMOUNT', NULL),

                    IFF(ORDER_CHANNEL IS NULL, 'MISSING_ORDER_CHANNEL', NULL),

                    IFF(TAX_AMOUNT IS NULL, 'MISSING_OR_INVALID_TAX_AMOUNT', NULL),

                    IFF(TAX_AMOUNT < 0, 'NEGATIVE_TAX_AMOUNT', NULL),

                    IFF(TOTAL_ORDER_AMOUNT IS NULL, 'MISSING_OR_INVALID_TOTAL_ORDER_AMOUNT', NULL),

                    IFF(TOTAL_ORDER_AMOUNT < 0, 'NEGATIVE_TOTAL_ORDER_AMOUNT', NULL),

                    IFF(CURRENCY_CODE IS NULL, 'MISSING_CURRENCY_CODE', NULL),

                    IFF(ORDER_UPDATED_AT IS NULL, 'MISSING_OR_INVALID_ORDER_UPDATED_AT', NULL)

                ),
                '; '
            ),
            ''
        ) AS BUSINESS_REJECT_REASON

    FROM source_data AS s

),

reference_validation AS (

    SELECT
        b.*,

        CASE
            WHEN b.BUSINESS_REJECT_REASON <> ''
                THEN 'INVALID'

            WHEN NOT EXISTS (

                SELECT 1
                FROM {{ ref('silver_customers') }} AS customer
                WHERE customer.CUSTOMER_ID = b.CUSTOMER_ID

            )
                THEN 'PENDING_REFERENCE'

            ELSE 'VALID'
        END AS VALIDATION_STATUS

    FROM business_validation AS b

)

SELECT
    ORDER_ID,
    CUSTOMER_ID,
    ORDER_DATE,
    ORDER_STATUS,
    PAYMENT_STATUS,
    PAYMENT_METHOD,
    SHIPPING_CITY,
    SHIPPING_STATE,
    SHIPPING_POSTAL_CODE,
    SHIPPING_FEE,
    DISCOUNT_AMOUNT,
    ORDER_CHANNEL,
    TAX_AMOUNT,
    TOTAL_ORDER_AMOUNT,
    CURRENCY_CODE,
    ORDER_UPDATED_AT,

    BATCH_ID,
    SOURCE_FILE_NAME,
    LOADED_AT,
    SOURCE_ROW_NUMBER,
    INGESTION_RUN_ID,

    CASE
        WHEN VALIDATION_STATUS = 'INVALID'
            THEN BUSINESS_REJECT_REASON

        WHEN VALIDATION_STATUS = 'PENDING_REFERENCE'
            THEN 'MISSING_CUSTOMER_REFERENCE'

        ELSE ''
    END AS REJECT_REASON,

    VALIDATION_STATUS

FROM reference_validation
*
⁄˜õŸ 583ada9a04d3feda0f374714a798723e
€
QEcommerce_analytics_dbt/models/intermediate/product/int_products_deduplicated.sqlZ
SELECT
    * EXCLUDE (ROW_NUM)

FROM {{ ref('int_products_ranked') }}

WHERE ROW_NUM = 1
*
⁄˜õŸ f2d878d99650f11f370e6404c5a200a4
£
KEcommerce_analytics_dbt/models/intermediate/product/int_products_ranked.sqlß
WITH valid_products AS (

    SELECT
        PRODUCT_ID,
        PRODUCT_NAME,
        BRAND,
        CATEGORY,
        SUB_CATEGORY,
        COST_PRICE,
        SELLING_PRICE,
        LAUNCH_DATE,
        WARRANTY_MONTHS,
        LAST_UPDATED_AT,

        BATCH_ID,
        SOURCE_FILE_NAME,
        LOADED_AT,
        SOURCE_ROW_NUMBER,
        INGESTION_RUN_ID

    FROM {{ ref('int_products_validated') }}

    WHERE VALIDATION_STATUS = 'VALID'

),

ranked_products AS (

    SELECT
        *,

        ROW_NUMBER() OVER (
            PARTITION BY PRODUCT_ID
            ORDER BY
                LAST_UPDATED_AT DESC NULLS LAST,
                LOADED_AT DESC NULLS LAST,
                SOURCE_ROW_NUMBER DESC NULLS LAST
        ) AS ROW_NUM

    FROM valid_products

)

SELECT *
FROM ranked_products
*
⁄˜õŸ 71c2eead3a470127d1ab7566acb68f2e
¬
NEcommerce_analytics_dbt/models/intermediate/product/int_products_validated.sql√
WITH source_data AS (

    SELECT *
    FROM {{ ref('stg_products') }}

),

validation AS (

    SELECT
        s.*,

        COALESCE(
            ARRAY_TO_STRING(
                ARRAY_CONSTRUCT_COMPACT(

                    IFF(
                        s.PRODUCT_ID IS NULL,
                        'MISSING_PRODUCT_ID',
                        NULL
                    ),

                    IFF(
                        s.PRODUCT_NAME IS NULL,
                        'MISSING_PRODUCT_NAME',
                        NULL
                    ),

                    IFF(
                        s.CATEGORY IS NULL,
                        'MISSING_CATEGORY',
                        NULL
                    ),

                    IFF(
                        s.COST_PRICE IS NULL,
                        'MISSING_OR_INVALID_COST_PRICE',
                        NULL
                    ),

                    IFF(
                        s.COST_PRICE < 0,
                        'NEGATIVE_COST_PRICE',
                        NULL
                    ),

                    IFF(
                        s.SELLING_PRICE IS NULL,
                        'MISSING_OR_INVALID_SELLING_PRICE',
                        NULL
                    ),

                    IFF(
                        s.SELLING_PRICE <= 0,
                        'NON_POSITIVE_SELLING_PRICE',
                        NULL
                    ),

                    IFF(
                        s.LAUNCH_DATE IS NULL,
                        'MISSING_OR_INVALID_LAUNCH_DATE',
                        NULL
                    ),

                    IFF(
                        s.LAST_UPDATED_AT IS NULL,
                        'MISSING_OR_INVALID_LAST_UPDATED_AT',
                        NULL
                    ),

                    IFF(
                        EXISTS (
                            SELECT 1
                            FROM {{ source('bronze', 'raw_products') }} AS raw
                            WHERE raw.BATCH_ID = s.BATCH_ID
                              AND raw.SOURCE_FILE_NAME = s.SOURCE_FILE_NAME
                              AND raw.SOURCE_ROW_NUMBER = s.SOURCE_ROW_NUMBER
                              AND raw.INGESTION_RUN_ID = s.INGESTION_RUN_ID
                              AND NULLIF(TRIM(raw.WARRANTY_MONTHS), '') IS NOT NULL
                              AND NOT REGEXP_LIKE(
                                  TRIM(raw.WARRANTY_MONTHS),
                                  '^[0-9]+$'
                              )
                        ),
                        'INVALID_WARRANTY_MONTHS',
                        NULL
                    )

                ),
                '; '
            ),
            ''
        ) AS REJECT_REASON

    FROM source_data AS s

),

standardized AS (

    SELECT
        * REPLACE (

            COALESCE(BRAND, 'UNKNOWN') AS BRAND,
            COALESCE(SUB_CATEGORY, 'UNKNOWN') AS SUB_CATEGORY

        )

    FROM validation

)

SELECT
    *,

    CASE
        WHEN REJECT_REASON = '' THEN 'VALID'
        ELSE 'INVALID'
    END AS VALIDATION_STATUS

FROM standardized
*
⁄˜õŸ d6f3c764a9aa9513a704261d0dc7d159
õ
REcommerce_analytics_dbt/models/intermediate/reprocessing/int_new_customer_keys.sqlò
WITH current_batch_customers AS (

    SELECT DISTINCT
        CUSTOMER_ID,
        BATCH_ID
    FROM {{ ref('int_customers_deduplicated') }}
    WHERE CUSTOMER_ID IS NOT NULL

),

available_customer_keys AS (

    SELECT
        incoming.CUSTOMER_ID,
        incoming.BATCH_ID AS AVAILABLE_IN_BATCH

    FROM current_batch_customers AS incoming

    INNER JOIN {{ ref('silver_customers') }} AS silver
        ON incoming.CUSTOMER_ID = silver.CUSTOMER_ID

)

SELECT
    CUSTOMER_ID,
    AVAILABLE_IN_BATCH
FROM available_customer_keys
*
⁄˜õŸ 529262eee47df6e92b4019f6e3506181
é
QEcommerce_analytics_dbt/models/intermediate/reprocessing/int_new_product_keys.sqlå
WITH current_batch_products AS (

    SELECT DISTINCT
        PRODUCT_ID,
        BATCH_ID
    FROM {{ ref('int_products_deduplicated') }}
    WHERE PRODUCT_ID IS NOT NULL

),

available_product_keys AS (

    SELECT
        incoming.PRODUCT_ID,
        incoming.BATCH_ID AS AVAILABLE_IN_BATCH

    FROM current_batch_products AS incoming

    INNER JOIN {{ ref('silver_products') }} AS silver
        ON incoming.PRODUCT_ID = silver.PRODUCT_ID

)

SELECT
    PRODUCT_ID,
    AVAILABLE_IN_BATCH
FROM available_product_keys
*
⁄˜õŸ bf787832f112c38961716e2aab8115a9
Â

cEcommerce_analytics_dbt/models/intermediate/reprocessing/int_order_items_ready_for_reprocessing.sql—	
WITH open_pending_order_items AS (

    SELECT
        ORDER_ITEM_ID,
        ORDER_ID,
        PRODUCT_ID,
        QUANTITY,
        UNIT_PRICE,
        ITEM_DISCOUNT,
        ITEM_TAX,

        BATCH_ID,
        SOURCE_FILE_NAME,
        LOADED_AT,
        SOURCE_ROW_NUMBER,
        INGESTION_RUN_ID

    FROM {{ ref('quarantine_order_items') }}

    WHERE QUARANTINE_STATUS = 'OPEN'
      AND VALIDATION_STATUS = 'PENDING_REFERENCE'
      AND REJECTION_TYPE = 'PENDING_REFERENCE'

),

eligible_order_items AS (

    SELECT
        quarantined.ORDER_ITEM_ID,
        quarantined.ORDER_ID,
        quarantined.PRODUCT_ID,
        quarantined.QUANTITY,
        quarantined.UNIT_PRICE,
        quarantined.ITEM_DISCOUNT,
        quarantined.ITEM_TAX,

        quarantined.BATCH_ID,
        quarantined.SOURCE_FILE_NAME,
        quarantined.LOADED_AT,
        quarantined.SOURCE_ROW_NUMBER,
        quarantined.INGESTION_RUN_ID

    FROM open_pending_order_items AS quarantined

    INNER JOIN {{ ref('silver_orders') }} AS orders
        ON quarantined.ORDER_ID = orders.ORDER_ID

    INNER JOIN {{ ref('silver_products') }} AS products
        ON quarantined.PRODUCT_ID = products.PRODUCT_ID

)

SELECT *
FROM eligible_order_items
*
⁄˜õŸ 81e0d223ebdb4a68c47e9facf449cc71
ﬂ
^Ecommerce_analytics_dbt/models/intermediate/reprocessing/int_orders_ready_for_reprocessing.sql–
WITH open_pending_orders AS (

    SELECT
        ORDER_ID,
        CUSTOMER_ID,
        ORDER_DATE,
        ORDER_STATUS,
        PAYMENT_STATUS,
        PAYMENT_METHOD,
        SHIPPING_CITY,
        SHIPPING_STATE,
        SHIPPING_POSTAL_CODE,
        SHIPPING_FEE,
        DISCOUNT_AMOUNT,
        ORDER_CHANNEL,
        TAX_AMOUNT,
        TOTAL_ORDER_AMOUNT,
        CURRENCY_CODE,
        ORDER_UPDATED_AT,

        BATCH_ID,
        SOURCE_FILE_NAME,
        LOADED_AT,
        SOURCE_ROW_NUMBER,
        INGESTION_RUN_ID

    FROM {{ ref('quarantine_orders') }}

    WHERE QUARANTINE_STATUS = 'OPEN'
      AND VALIDATION_STATUS = 'PENDING_REFERENCE'
      AND REJECTION_TYPE = 'PENDING_REFERENCE'
      AND REJECT_REASON LIKE '%MISSING_CUSTOMER_REFERENCE%'

),

eligible_orders AS (

    SELECT
        quarantined.ORDER_ID,
        quarantined.CUSTOMER_ID,
        quarantined.ORDER_DATE,
        quarantined.ORDER_STATUS,
        quarantined.PAYMENT_STATUS,
        quarantined.PAYMENT_METHOD,
        quarantined.SHIPPING_CITY,
        quarantined.SHIPPING_STATE,
        quarantined.SHIPPING_POSTAL_CODE,
        quarantined.SHIPPING_FEE,
        quarantined.DISCOUNT_AMOUNT,
        quarantined.ORDER_CHANNEL,
        quarantined.TAX_AMOUNT,
        quarantined.TOTAL_ORDER_AMOUNT,
        quarantined.CURRENCY_CODE,
        quarantined.ORDER_UPDATED_AT,

        quarantined.BATCH_ID,
        quarantined.SOURCE_FILE_NAME,
        quarantined.LOADED_AT,
        quarantined.SOURCE_ROW_NUMBER,
        quarantined.INGESTION_RUN_ID

    FROM open_pending_orders AS quarantined

    INNER JOIN {{ ref('silver_customers') }} AS customers
        ON quarantined.CUSTOMER_ID = customers.CUSTOMER_ID

)

SELECT *
FROM eligible_orders
*
⁄˜õŸ 434e48c5da7ccf60a23bebbf47d2d979
Ω
GEcommerce_analytics_dbt/models/silver/customer/quarantine_customers.sql≈{{
    config(
        materialized = 'incremental',
        incremental_strategy = 'merge',
        unique_key = [
            'BATCH_ID',
            'SOURCE_FILE_NAME',
            'SOURCE_ROW_NUMBER',
            'INGESTION_RUN_ID'
        ]
    )
}}

WITH rejected_customers AS (

    SELECT
        CUSTOMER_ID,
        CUSTOMER_NAME,
        GENDER,
        DATE_OF_BIRTH,
        EMAIL,
        CITY,
        STATE,
        POSTAL_CODE,
        REGISTRATION_DATE,
        PREFERRED_PAYMENT_METHOD,
        LAST_UPDATED_AT,

        BATCH_ID,
        SOURCE_FILE_NAME,
        LOADED_AT,
        SOURCE_ROW_NUMBER,
        INGESTION_RUN_ID,

        REJECT_REASON,
        VALIDATION_STATUS,
        REJECTION_TYPE

    FROM {{ ref('int_customers_rejected') }}

),

new_quarantine_records AS (

    SELECT
        rejected.*,

        CAST(
            CASE
                WHEN rejected.REJECTION_TYPE = 'PENDING_REFERENCE'
                    THEN 'OPEN'
                ELSE 'CLOSED'
            END
            AS VARCHAR(20)
        ) AS QUARANTINE_STATUS,

        CURRENT_TIMESTAMP()::TIMESTAMP_NTZ AS QUARANTINED_AT

    FROM rejected_customers AS rejected

    {% if is_incremental() %}

    WHERE NOT EXISTS (

        SELECT 1
        FROM {{ this }} AS existing

        WHERE existing.BATCH_ID = rejected.BATCH_ID
          AND existing.SOURCE_FILE_NAME = rejected.SOURCE_FILE_NAME
          AND existing.SOURCE_ROW_NUMBER = rejected.SOURCE_ROW_NUMBER
          AND existing.INGESTION_RUN_ID = rejected.INGESTION_RUN_ID

    )

    {% endif %}

)

SELECT *
FROM new_quarantine_records
*
⁄˜õŸ adbc7c4a6e791157295753fcb3c0891b
ô	
CEcommerce_analytics_dbt/models/silver/customer/silver_customers.sql•
{{
    config(
        materialized = 'incremental',
        incremental_strategy = 'merge',
        unique_key = 'CUSTOMER_ID'
    )
}}

WITH incoming_customers AS (

    SELECT
        CUSTOMER_ID,
        CUSTOMER_NAME,
        GENDER,
        DATE_OF_BIRTH,
        EMAIL,
        CITY,
        STATE,
        POSTAL_CODE,
        REGISTRATION_DATE,
        PREFERRED_PAYMENT_METHOD,
        LAST_UPDATED_AT,

        BATCH_ID,
        SOURCE_FILE_NAME,
        LOADED_AT,
        SOURCE_ROW_NUMBER,
        INGESTION_RUN_ID

    FROM {{ ref('int_customers_deduplicated') }}

),

eligible_customers AS (

    SELECT
        incoming.*

    FROM incoming_customers AS incoming

    {% if is_incremental() %}

    WHERE NOT EXISTS (

        SELECT 1
        FROM {{ this }} AS existing

        WHERE existing.CUSTOMER_ID = incoming.CUSTOMER_ID

          AND (
              existing.LAST_UPDATED_AT IS NOT NULL
              AND incoming.LAST_UPDATED_AT <= existing.LAST_UPDATED_AT
          )

    )

    {% endif %}

)

SELECT *
FROM eligible_customers
*
⁄˜õŸ 61aeed32f995e5dfc9b4241feafbf8ab
√
GEcommerce_analytics_dbt/models/silver/orders/quarantine_order_items.sqlÀ{{
    config(
        materialized = 'incremental',
        incremental_strategy = 'merge',
        unique_key = [
            'BATCH_ID',
            'SOURCE_FILE_NAME',
            'SOURCE_ROW_NUMBER',
            'INGESTION_RUN_ID'
        ]
    )
}}

WITH rejected_order_items AS (

    SELECT
        ORDER_ITEM_ID,
        ORDER_ID,
        PRODUCT_ID,
        QUANTITY,
        UNIT_PRICE,
        ITEM_DISCOUNT,
        ITEM_TAX,

        BATCH_ID,
        SOURCE_FILE_NAME,
        LOADED_AT,
        SOURCE_ROW_NUMBER,
        INGESTION_RUN_ID,

        REJECT_REASON,
        VALIDATION_STATUS,
        REJECTION_TYPE

    FROM {{ ref('int_order_items_rejected') }}

),

new_quarantine_records AS (

    SELECT
        rejected.*,

        CAST(
            CASE
                WHEN rejected.REJECTION_TYPE = 'PENDING_REFERENCE'
                    THEN 'OPEN'
                ELSE 'CLOSED'
            END
            AS VARCHAR(20)
        ) AS QUARANTINE_STATUS,

        CURRENT_TIMESTAMP()::TIMESTAMP_NTZ AS QUARANTINED_AT,

        NULL::VARCHAR AS RECOVERED_IN_BATCH_ID,

        NULL::TIMESTAMP_NTZ AS RESOLVED_AT

    FROM rejected_order_items AS rejected

    {% if is_incremental() %}

    WHERE NOT EXISTS (

        SELECT 1
        FROM {{ this }} AS existing

        WHERE existing.BATCH_ID = rejected.BATCH_ID
          AND existing.SOURCE_FILE_NAME = rejected.SOURCE_FILE_NAME
          AND existing.SOURCE_ROW_NUMBER = rejected.SOURCE_ROW_NUMBER
          AND existing.INGESTION_RUN_ID = rejected.INGESTION_RUN_ID

    )

    {% endif %}

)

SELECT *
FROM new_quarantine_records
*
⁄˜õŸ 784e19932114b93c51dbbea46edcd1f0
ò
BEcommerce_analytics_dbt/models/silver/orders/quarantine_orders.sql•{{
    config(
        materialized = 'incremental',
        incremental_strategy = 'merge',
        unique_key = [
            'BATCH_ID',
            'SOURCE_FILE_NAME',
            'SOURCE_ROW_NUMBER',
            'INGESTION_RUN_ID'
        ]
    )
}}

WITH rejected_orders AS (

    SELECT
        ORDER_ID,
        CUSTOMER_ID,
        ORDER_DATE,
        ORDER_STATUS,
        PAYMENT_STATUS,
        PAYMENT_METHOD,
        SHIPPING_CITY,
        SHIPPING_STATE,
        SHIPPING_POSTAL_CODE,
        SHIPPING_FEE,
        DISCOUNT_AMOUNT,
        ORDER_CHANNEL,
        TAX_AMOUNT,
        TOTAL_ORDER_AMOUNT,
        CURRENCY_CODE,
        ORDER_UPDATED_AT,

        BATCH_ID,
        SOURCE_FILE_NAME,
        LOADED_AT,
        SOURCE_ROW_NUMBER,
        INGESTION_RUN_ID,

        REJECT_REASON,
        VALIDATION_STATUS,
        REJECTION_TYPE

    FROM {{ ref('int_orders_rejected') }}

),

new_quarantine_records AS (

    SELECT
        rejected.*,

        CAST(
            CASE
                WHEN rejected.REJECTION_TYPE = 'PENDING_REFERENCE'
                    THEN 'OPEN'
                ELSE 'CLOSED'
            END
            AS VARCHAR(20)
        ) AS QUARANTINE_STATUS,

        CURRENT_TIMESTAMP()::TIMESTAMP_NTZ AS QUARANTINED_AT,

        NULL::VARCHAR AS RECOVERED_IN_BATCH_ID,

        NULL::TIMESTAMP_NTZ AS RESOLVED_AT

    FROM rejected_orders AS rejected

    {% if is_incremental() %}

    WHERE NOT EXISTS (

        SELECT 1
        FROM {{ this }} AS existing

        WHERE existing.BATCH_ID = rejected.BATCH_ID
          AND existing.SOURCE_FILE_NAME = rejected.SOURCE_FILE_NAME
          AND existing.SOURCE_ROW_NUMBER = rejected.SOURCE_ROW_NUMBER
          AND existing.INGESTION_RUN_ID = rejected.INGESTION_RUN_ID

    )

    {% endif %}

)

SELECT *
FROM new_quarantine_records
*
⁄˜õŸ a3e39e5e7f7a8b4ab343e86feac60379
“
>Ecommerce_analytics_dbt/models/silver/orders/silver_orders.sql„
{{
    config(
        materialized = 'incremental',
        incremental_strategy = 'merge',
        unique_key = 'ORDER_ID',

        post_hook = [
            "UPDATE {{ ref('quarantine_orders') }} AS q
             SET
                QUARANTINE_STATUS = 'RESOLVED',
                RECOVERED_IN_BATCH_ID = '{{ var(\"batch_id\") }}',
                RESOLVED_AT = CURRENT_TIMESTAMP()::TIMESTAMP_NTZ
             FROM {{ this }} AS s
             WHERE q.ORDER_ID = s.ORDER_ID
               AND q.BATCH_ID = s.BATCH_ID
               AND q.SOURCE_FILE_NAME = s.SOURCE_FILE_NAME
               AND q.SOURCE_ROW_NUMBER = s.SOURCE_ROW_NUMBER
               AND q.INGESTION_RUN_ID = s.INGESTION_RUN_ID
               AND q.QUARANTINE_STATUS = 'OPEN'
               AND q.VALIDATION_STATUS = 'PENDING_REFERENCE'
               AND q.REJECTION_TYPE = 'PENDING_REFERENCE'"
        ]
    )
}}

WITH current_batch_orders AS (

    SELECT
        ORDER_ID,
        CUSTOMER_ID,
        ORDER_DATE,
        ORDER_STATUS,
        PAYMENT_STATUS,
        PAYMENT_METHOD,
        SHIPPING_CITY,
        SHIPPING_STATE,
        SHIPPING_POSTAL_CODE,
        SHIPPING_FEE,
        DISCOUNT_AMOUNT,
        ORDER_CHANNEL,
        TAX_AMOUNT,
        TOTAL_ORDER_AMOUNT,
        CURRENCY_CODE,
        ORDER_UPDATED_AT,

        BATCH_ID,
        SOURCE_FILE_NAME,
        LOADED_AT,
        SOURCE_ROW_NUMBER,
        INGESTION_RUN_ID

    FROM {{ ref('int_orders_deduplicated') }}

),

recovered_orders AS (

    SELECT
        ORDER_ID,
        CUSTOMER_ID,
        ORDER_DATE,
        ORDER_STATUS,
        PAYMENT_STATUS,
        PAYMENT_METHOD,
        SHIPPING_CITY,
        SHIPPING_STATE,
        SHIPPING_POSTAL_CODE,
        SHIPPING_FEE,
        DISCOUNT_AMOUNT,
        ORDER_CHANNEL,
        TAX_AMOUNT,
        TOTAL_ORDER_AMOUNT,
        CURRENCY_CODE,
        ORDER_UPDATED_AT,

        BATCH_ID,
        SOURCE_FILE_NAME,
        LOADED_AT,
        SOURCE_ROW_NUMBER,
        INGESTION_RUN_ID

    FROM {{ ref('int_orders_ready_for_reprocessing') }}

),

combined_orders AS (

    SELECT * FROM current_batch_orders

    UNION ALL

    SELECT * FROM recovered_orders

),

ranked_orders AS (

    SELECT
        *,

        ROW_NUMBER() OVER (
            PARTITION BY ORDER_ID
            ORDER BY
                ORDER_UPDATED_AT DESC NULLS LAST,
                LOADED_AT DESC NULLS LAST,
                SOURCE_ROW_NUMBER DESC NULLS LAST,
                SOURCE_FILE_NAME DESC NULLS LAST,
                INGESTION_RUN_ID DESC NULLS LAST
        ) AS ROW_NUM

    FROM combined_orders

),

deduplicated_orders AS (

    SELECT
        ORDER_ID,
        CUSTOMER_ID,
        ORDER_DATE,
        ORDER_STATUS,
        PAYMENT_STATUS,
        PAYMENT_METHOD,
        SHIPPING_CITY,
        SHIPPING_STATE,
        SHIPPING_POSTAL_CODE,
        SHIPPING_FEE,
        DISCOUNT_AMOUNT,
        ORDER_CHANNEL,
        TAX_AMOUNT,
        TOTAL_ORDER_AMOUNT,
        CURRENCY_CODE,
        ORDER_UPDATED_AT,

        BATCH_ID,
        SOURCE_FILE_NAME,
        LOADED_AT,
        SOURCE_ROW_NUMBER,
        INGESTION_RUN_ID

    FROM ranked_orders

    WHERE ROW_NUM = 1

),

eligible_orders AS (

    SELECT
        incoming.*

    FROM deduplicated_orders AS incoming

    {% if is_incremental() %}

    WHERE NOT EXISTS (

        SELECT 1
        FROM {{ this }} AS existing

        WHERE existing.ORDER_ID = incoming.ORDER_ID
          AND existing.ORDER_UPDATED_AT IS NOT NULL
          AND (
            incoming.ORDER_UPDATED_AT IS NULL
            OR incoming.ORDER_UPDATED_AT <= existing.ORDER_UPDATED_AT
        )

    )

    {% endif %}

)

SELECT *
FROM eligible_orders
*
⁄˜õŸ d87d6827b92e0e1994ccb809b85acfac
°
EEcommerce_analytics_dbt/models/silver/product/quarantine_products.sql´{{
    config(
        materialized = 'incremental',
        incremental_strategy = 'merge',
        unique_key = [
            'BATCH_ID',
            'SOURCE_FILE_NAME',
            'SOURCE_ROW_NUMBER',
            'INGESTION_RUN_ID'
        ]
    )
}}

WITH rejected_products AS (

    SELECT
        PRODUCT_ID,
        PRODUCT_NAME,
        BRAND,
        CATEGORY,
        SUB_CATEGORY,
        COST_PRICE,
        SELLING_PRICE,
        LAUNCH_DATE,
        WARRANTY_MONTHS,
        LAST_UPDATED_AT,

        BATCH_ID,
        SOURCE_FILE_NAME,
        LOADED_AT,
        SOURCE_ROW_NUMBER,
        INGESTION_RUN_ID,

        REJECT_REASON,
        VALIDATION_STATUS,
        REJECTION_TYPE

    FROM {{ ref('int_products_rejected') }}

),

new_quarantine_records AS (

    SELECT
        rejected.*,

        CAST(
            CASE
                WHEN rejected.REJECTION_TYPE = 'PENDING_REFERENCE'
                    THEN 'OPEN'
                ELSE 'CLOSED'
            END
            AS VARCHAR(20)
        ) AS QUARANTINE_STATUS,

        CURRENT_TIMESTAMP()::TIMESTAMP_NTZ AS QUARANTINED_AT

    FROM rejected_products AS rejected

    {% if is_incremental() %}

    WHERE NOT EXISTS (

        SELECT 1
        FROM {{ this }} AS existing

        WHERE existing.BATCH_ID = rejected.BATCH_ID
          AND existing.SOURCE_FILE_NAME = rejected.SOURCE_FILE_NAME
          AND existing.SOURCE_ROW_NUMBER = rejected.SOURCE_ROW_NUMBER
          AND existing.INGESTION_RUN_ID = rejected.INGESTION_RUN_ID

    )

    {% endif %}

)

SELECT *
FROM new_quarantine_records
*
⁄˜õŸ 7d599aadd26ec6f4ae995864b5d40961
¯
AEcommerce_analytics_dbt/models/silver/product/silver_products.sqlÜ
{{
    config(
        materialized = 'incremental',
        incremental_strategy = 'merge',
        unique_key = 'PRODUCT_ID'
    )
}}

WITH incoming_products AS (

    SELECT
        PRODUCT_ID,
        PRODUCT_NAME,
        BRAND,
        CATEGORY,
        SUB_CATEGORY,
        COST_PRICE,
        SELLING_PRICE,
        LAUNCH_DATE,
        WARRANTY_MONTHS,
        LAST_UPDATED_AT,

        BATCH_ID,
        SOURCE_FILE_NAME,
        LOADED_AT,
        SOURCE_ROW_NUMBER,
        INGESTION_RUN_ID

    FROM {{ ref('int_products_deduplicated') }}

),

eligible_products AS (

    SELECT
        incoming.*

    FROM incoming_products AS incoming

    {% if is_incremental() %}

    WHERE NOT EXISTS (

        SELECT 1
        FROM {{ this }} AS existing

        WHERE existing.PRODUCT_ID = incoming.PRODUCT_ID

          AND (
              existing.LAST_UPDATED_AT IS NOT NULL
              AND incoming.LAST_UPDATED_AT <= existing.LAST_UPDATED_AT
          )

    )

    {% endif %}

)

SELECT *
FROM eligible_products
*
⁄˜õŸ 7975cdf2b6b7e4fe66953a649b5a038a
ª
AEcommerce_analytics_dbt/models/staging/customer/stg_customers.sql…
WITH source_data AS (

    SELECT *
    FROM {{ source('bronze', 'raw_customers') }}
    WHERE BATCH_ID = '{{ var("batch_id") }}'

)

SELECT
    NULLIF(TRIM(CUSTOMER_ID), '') AS CUSTOMER_ID,
    NULLIF(TRIM(CUSTOMER_NAME), '') AS CUSTOMER_NAME,
    UPPER(NULLIF(TRIM(GENDER), '')) AS GENDER,

    TRY_TO_DATE(DATE_OF_BIRTH) AS DATE_OF_BIRTH,

    {{ normalize_email('EMAIL') }} AS EMAIL,

    NULLIF(TRIM(CITY), '') AS CITY,
    NULLIF(TRIM(STATE), '') AS STATE,
    NULLIF(TRIM(POSTAL_CODE), '') AS POSTAL_CODE,

    TRY_TO_DATE(REGISTRATION_DATE) AS REGISTRATION_DATE,

    UPPER(NULLIF(TRIM(PREFERRED_PAYMENT_METHOD), ''))
        AS PREFERRED_PAYMENT_METHOD,

    TRY_TO_TIMESTAMP_NTZ(LAST_UPDATED_AT) AS LAST_UPDATED_AT,

    BATCH_ID,
    SOURCE_FILE_NAME,
    LOADED_AT,
    SOURCE_ROW_NUMBER,
    INGESTION_RUN_ID

FROM source_data
*
⁄˜õŸ a3f1a1067f8ead47bc1b21178a9dcbc2
Ÿ
AEcommerce_analytics_dbt/models/staging/orders/stg_order_items.sqlÁ
WITH source_data AS (

    SELECT *
    FROM {{ source('bronze', 'raw_order_items') }}
    WHERE BATCH_ID = '{{ var("batch_id") }}'

)

SELECT
    NULLIF(TRIM(ORDER_ITEM_ID), '') AS ORDER_ITEM_ID,
    NULLIF(TRIM(ORDER_ID), '') AS ORDER_ID,
    NULLIF(TRIM(PRODUCT_ID), '') AS PRODUCT_ID,

    TRY_TO_NUMBER(QUANTITY, 38, 0) AS QUANTITY,

    TRY_TO_DECIMAL(UNIT_PRICE, 18, 2) AS UNIT_PRICE,
    TRY_TO_DECIMAL(ITEM_DISCOUNT, 18, 2) AS ITEM_DISCOUNT,
    TRY_TO_DECIMAL(ITEM_TAX, 18, 2) AS ITEM_TAX,

    BATCH_ID,
    SOURCE_FILE_NAME,
    LOADED_AT,
    SOURCE_ROW_NUMBER,
    INGESTION_RUN_ID

FROM source_data
*
⁄˜õŸ 7561baf8be9d1b6cd0ad57682d6065e0
ö

<Ecommerce_analytics_dbt/models/staging/orders/stg_orders.sql≠	
WITH source_data AS (

    SELECT *
    FROM {{ source('bronze', 'raw_orders') }}
    WHERE BATCH_ID = '{{ var("batch_id") }}'

)

SELECT
    NULLIF(TRIM(ORDER_ID), '') AS ORDER_ID,
    NULLIF(TRIM(CUSTOMER_ID), '') AS CUSTOMER_ID,

    TRY_TO_DATE(ORDER_DATE) AS ORDER_DATE,

    UPPER(NULLIF(TRIM(ORDER_STATUS), '')) AS ORDER_STATUS,
    UPPER(NULLIF(TRIM(PAYMENT_STATUS), '')) AS PAYMENT_STATUS,
    UPPER(NULLIF(TRIM(PAYMENT_METHOD), '')) AS PAYMENT_METHOD,

    NULLIF(TRIM(SHIPPING_CITY), '') AS SHIPPING_CITY,
    NULLIF(TRIM(SHIPPING_STATE), '') AS SHIPPING_STATE,
    NULLIF(TRIM(SHIPPING_POSTAL_CODE), '') AS SHIPPING_POSTAL_CODE,

    TRY_TO_DECIMAL(SHIPPING_FEE, 18, 2) AS SHIPPING_FEE,
    TRY_TO_DECIMAL(DISCOUNT_AMOUNT, 18, 2) AS DISCOUNT_AMOUNT,

    UPPER(NULLIF(TRIM(ORDER_CHANNEL), '')) AS ORDER_CHANNEL,

    TRY_TO_DECIMAL(TAX_AMOUNT, 18, 2) AS TAX_AMOUNT,
    TRY_TO_DECIMAL(TOTAL_ORDER_AMOUNT, 18, 2)
        AS TOTAL_ORDER_AMOUNT,

    UPPER(NULLIF(TRIM(CURRENCY_CODE), '')) AS CURRENCY_CODE,

    TRY_TO_TIMESTAMP_NTZ(ORDER_UPDATED_AT) AS ORDER_UPDATED_AT,

    BATCH_ID,
    SOURCE_FILE_NAME,
    LOADED_AT,
    SOURCE_ROW_NUMBER,
    INGESTION_RUN_ID

FROM source_data
*
⁄˜õŸ d4a5b073fbf83c64bd59b8bc2c023a92
Ù
?Ecommerce_analytics_dbt/models/staging/product/stg_products.sqlÑ
WITH source_data AS (

    SELECT *
    FROM {{ source('bronze', 'raw_products') }}
    WHERE BATCH_ID = '{{ var("batch_id") }}'

)

SELECT
    NULLIF(TRIM(PRODUCT_ID), '') AS PRODUCT_ID,
    NULLIF(TRIM(PRODUCT_NAME), '') AS PRODUCT_NAME,
    NULLIF(TRIM(BRAND), '') AS BRAND,
    NULLIF(TRIM(CATEGORY), '') AS CATEGORY,
    NULLIF(TRIM(SUB_CATEGORY), '') AS SUB_CATEGORY,

    TRY_TO_DECIMAL(COST_PRICE, 18, 2) AS COST_PRICE,
    TRY_TO_DECIMAL(SELLING_PRICE, 18, 2) AS SELLING_PRICE,

    TRY_TO_DATE(LAUNCH_DATE) AS LAUNCH_DATE,
    TRY_TO_NUMBER(WARRANTY_MONTHS, 38, 0) AS WARRANTY_MONTHS,
    TRY_TO_TIMESTAMP_NTZ(LAST_UPDATED_AT) AS LAST_UPDATED_AT,

    BATCH_ID,
    SOURCE_FILE_NAME,
    LOADED_AT,
    SOURCE_ROW_NUMBER,
    INGESTION_RUN_ID

FROM source_data
*
⁄˜õŸ e9c992adc00d6ca91c446d3fe57ca746
™
=Ecommerce_analytics_dbt/snapshots/customer/snap_customers.sqlº
{% snapshot snap_customers %}

{{
    config(
        target_schema='DBT_SNAPSHOTS',
        unique_key='CUSTOMER_ID',
        strategy='check',
        check_cols=['CITY', 'STATE']
    )
}}

SELECT
    CUSTOMER_ID,
    CUSTOMER_NAME,
    GENDER,
    DATE_OF_BIRTH,
    EMAIL,
    CITY,
    STATE,
    POSTAL_CODE,
    REGISTRATION_DATE,
    PREFERRED_PAYMENT_METHOD,
    LAST_UPDATED_AT

FROM {{ ref('silver_customers') }}

{% endsnapshot %}
*
⁄˜õŸ 6ce61fbc9efe3b07c4d68820256ef5a6
ã
YEcommerce_analytics_dbt/tests/customer/assert_customer_no_duplicate_snapshot_versions.sqlÅ
SELECT
    DBT_SCD_ID,
    COUNT(*) AS DUPLICATE_COUNT
FROM {{ ref('snap_customers') }}
GROUP BY DBT_SCD_ID
HAVING COUNT(*) > 1
*
⁄˜õŸ 3b336c057137ceba81872e25abe08525
À
OEcommerce_analytics_dbt/tests/customer/assert_customer_quarantine_integrity.sqlÀ-- Invalid and duplicate customers are terminal rejections.
-- They must never be OPEN or marked RESOLVED.

SELECT
    CUSTOMER_ID,
    QUARANTINE_STATUS,
    REJECTION_TYPE,
    REJECT_REASON
FROM {{ ref('quarantine_customers') }}
WHERE REJECTION_TYPE IN ('INVALID', 'DUPLICATE')
  AND COALESCE(QUARANTINE_STATUS, '') <> 'CLOSED'
*
⁄˜õŸ f267461da47387682c7dc968463e4c7b
ñ
PEcommerce_analytics_dbt/tests/customer/assert_customer_silver_business_rules.sqlï
SELECT
    CUSTOMER_ID,
    CUSTOMER_NAME,
    EMAIL,
    REGISTRATION_DATE,
    LAST_UPDATED_AT
FROM {{ ref('silver_customers') }}
WHERE
       CUSTOMER_ID IS NULL
    OR TRIM(CUSTOMER_ID) = ''
    OR CUSTOMER_NAME IS NULL
    OR TRIM(CUSTOMER_NAME) = ''
    OR REGISTRATION_DATE IS NULL
    OR LAST_UPDATED_AT IS NULL
    OR (
        EMAIL IS NOT NULL
        AND UPPER(TRIM(EMAIL)) <> 'UNKNOWN'
        AND NOT REGEXP_LIKE(
            TRIM(EMAIL),
            '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'
        )
    )
*
⁄˜õŸ fb15c16275df613c9344ab337a55c930
û
UEcommerce_analytics_dbt/tests/customer/assert_customer_silver_gold_reconciliation.sqlò
WITH silver_customers AS (
    SELECT CUSTOMER_ID
    FROM {{ ref('silver_customers') }}
),

gold_customers AS (
    SELECT CUSTOMER_ID
    FROM {{ ref('dim_customer') }}
)

SELECT
    'MISSING_IN_GOLD' AS ISSUE,
    s.CUSTOMER_ID
FROM silver_customers s
LEFT JOIN gold_customers g
    ON s.CUSTOMER_ID = g.CUSTOMER_ID
WHERE g.CUSTOMER_ID IS NULL

UNION ALL

SELECT
    'UNEXPECTED_IN_GOLD' AS ISSUE,
    g.CUSTOMER_ID
FROM gold_customers g
LEFT JOIN silver_customers s
    ON g.CUSTOMER_ID = s.CUSTOMER_ID
WHERE s.CUSTOMER_ID IS NULL
*
⁄˜õŸ 40610558a60952dfc03392fb134f71fe
π
VEcommerce_analytics_dbt/tests/customer/assert_customer_snapshot_silver_consistency.sql≤-- The snapshot is configured to create versions only when CITY or STATE
-- changes. Therefore compare only those tracked attributes here.

SELECT
    s.CUSTOMER_ID,
    s.CITY AS SILVER_CITY,
    snap.CITY AS SNAPSHOT_CITY,
    s.STATE AS SILVER_STATE,
    snap.STATE AS SNAPSHOT_STATE
FROM {{ ref('silver_customers') }} s
LEFT JOIN {{ ref('snap_customers') }} snap
    ON s.CUSTOMER_ID = snap.CUSTOMER_ID
   AND snap.DBT_VALID_TO IS NULL
WHERE
       snap.CUSTOMER_ID IS NULL
    OR s.CITY IS DISTINCT FROM snap.CITY
    OR s.STATE IS DISTINCT FROM snap.STATE
*
⁄˜õŸ 3afcdfbbf5743c34003f8b03d763c073
°
SEcommerce_analytics_dbt/tests/customer/assert_customer_snapshot_validity_period.sqlù
WITH snapshot_history AS (
    SELECT
        CUSTOMER_ID,
        DBT_VALID_FROM,
        DBT_VALID_TO,
        LAG(DBT_VALID_TO) OVER (
            PARTITION BY CUSTOMER_ID
            ORDER BY DBT_VALID_FROM
        ) AS PREVIOUS_VALID_TO
    FROM {{ ref('snap_customers') }}
)

SELECT *
FROM snapshot_history
WHERE
       DBT_VALID_FROM IS NULL
    OR (
        DBT_VALID_TO IS NOT NULL
        AND DBT_VALID_TO <= DBT_VALID_FROM
    )
    OR (
        PREVIOUS_VALID_TO IS NOT NULL
        AND PREVIOUS_VALID_TO > DBT_VALID_FROM
    )
*
⁄˜õŸ 7839e56a0365cdc4697846bba7ced603
˝	
QEcommerce_analytics_dbt/tests/financial/assert_order_financial_reconciliation.sql˚
WITH incomplete_orders AS (
    SELECT DISTINCT ORDER_ID
    FROM {{ ref('quarantine_order_items') }}
    WHERE QUARANTINE_STATUS = 'OPEN'
      AND REJECTION_TYPE = 'PENDING_REFERENCE'
),

order_item_totals AS (
    SELECT
        ORDER_ID,
        SUM(
            QUANTITY * UNIT_PRICE
            - ITEM_DISCOUNT
            + ITEM_TAX
        ) AS ITEMS_TOTAL
    FROM {{ ref('silver_order_items') }}
    GROUP BY ORDER_ID
),

order_reconciliation AS (
    SELECT
        o.ORDER_ID,
        o.TOTAL_ORDER_AMOUNT AS SOURCE_ORDER_TOTAL,
        COALESCE(i.ITEMS_TOTAL, 0)
            + o.SHIPPING_FEE
            - o.DISCOUNT_AMOUNT
            + o.TAX_AMOUNT AS CALCULATED_ORDER_TOTAL
    FROM {{ ref('silver_orders') }} o
    LEFT JOIN order_item_totals i
        ON o.ORDER_ID = i.ORDER_ID
    WHERE NOT EXISTS (
        SELECT 1
        FROM incomplete_orders p
        WHERE p.ORDER_ID = o.ORDER_ID
    )
)

SELECT
    ORDER_ID,
    SOURCE_ORDER_TOTAL,
    CALCULATED_ORDER_TOTAL,
    SOURCE_ORDER_TOTAL - CALCULATED_ORDER_TOTAL AS DIFFERENCE
FROM order_reconciliation
WHERE ABS(
    SOURCE_ORDER_TOTAL - CALCULATED_ORDER_TOTAL
) > 0.01
*
⁄˜õŸ 505d1f89d65f9e308d71ed6dc568e99f
ﬁ
QEcommerce_analytics_dbt/tests/financial/assert_order_item_financial_integrity.sql‹
SELECT
    ORDER_ITEM_ID,
    QUANTITY,
    UNIT_PRICE,
    ITEM_DISCOUNT,
    ITEM_TAX
FROM {{ ref('silver_order_items') }}
WHERE
       QUANTITY <= 0
    OR UNIT_PRICE < 0
    OR ITEM_DISCOUNT < 0
    OR ITEM_TAX < 0
*
⁄˜õŸ deb86aa556a046b2358ba19cd0d1285c
’
UEcommerce_analytics_dbt/tests/orders/assert_fact_order_item_referential_integrity.sqlœ
SELECT
    i.ORDER_ITEM_ID,
    i.ORDER_ID,
    i.PRODUCT_ID,
    'MISSING_ORDER' AS ISSUE
FROM {{ ref('fact_order_items') }} i
LEFT JOIN {{ ref('fact_orders') }} o
    ON i.ORDER_ID = o.ORDER_ID
WHERE o.ORDER_ID IS NULL

UNION ALL

SELECT
    i.ORDER_ITEM_ID,
    i.ORDER_ID,
    i.PRODUCT_ID,
    'MISSING_PRODUCT' AS ISSUE
FROM {{ ref('fact_order_items') }} i
LEFT JOIN {{ ref('dim_product') }} p
    ON i.PRODUCT_ID = p.PRODUCT_ID
WHERE p.PRODUCT_ID IS NULL
*
⁄˜õŸ bd378d19ad12f85c46e649e9563090a8
¶
JEcommerce_analytics_dbt/tests/orders/assert_order_items_business_rules.sql´
SELECT
    ORDER_ITEM_ID,
    ORDER_ID,
    PRODUCT_ID,
    QUANTITY,
    UNIT_PRICE,
    ITEM_DISCOUNT,
    ITEM_TAX
FROM {{ ref('silver_order_items') }}
WHERE
       ORDER_ITEM_ID IS NULL
    OR TRIM(ORDER_ITEM_ID) = ''
    OR ORDER_ID IS NULL
    OR TRIM(ORDER_ID) = ''
    OR PRODUCT_ID IS NULL
    OR TRIM(PRODUCT_ID) = ''
    OR QUANTITY IS NULL
    OR QUANTITY <= 0
    OR QUANTITY <> FLOOR(QUANTITY)
    OR UNIT_PRICE IS NULL
    OR UNIT_PRICE < 0
    OR ITEM_DISCOUNT IS NULL
    OR ITEM_DISCOUNT < 0
    OR ITEM_TAX IS NULL
    OR ITEM_TAX < 0
*
⁄˜õŸ 15696e0e45b25c65a6ade20c09660eb4
è
VEcommerce_analytics_dbt/tests/orders/assert_order_items_no_duplicate_business_keys.sqlà
SELECT
    ORDER_ITEM_ID,
    COUNT(*) AS RECORD_COUNT
FROM {{ ref('silver_order_items') }}
GROUP BY ORDER_ITEM_ID
HAVING COUNT(*) > 1
*
⁄˜õŸ 3ace8461432ca8057e759064fafe5466
∫
WEcommerce_analytics_dbt/tests/orders/assert_order_items_order_referential_integrity.sql≤
SELECT
    i.ORDER_ITEM_ID,
    i.ORDER_ID
FROM {{ ref('silver_order_items') }} i
LEFT JOIN {{ ref('silver_orders') }} o
    ON i.ORDER_ID = o.ORDER_ID
WHERE o.ORDER_ID IS NULL
*
⁄˜õŸ 3396331131a6a3d73facd17a8f76f19a
∆
YEcommerce_analytics_dbt/tests/orders/assert_order_items_product_referential_integrity.sqlº
SELECT
    i.ORDER_ITEM_ID,
    i.PRODUCT_ID
FROM {{ ref('silver_order_items') }} i
LEFT JOIN {{ ref('silver_products') }} p
    ON i.PRODUCT_ID = p.PRODUCT_ID
WHERE p.PRODUCT_ID IS NULL
*
⁄˜õŸ 8c1032049305220add560243c1662fe8
ˇ
PEcommerce_analytics_dbt/tests/orders/assert_order_items_quarantine_integrity.sql˛-- A pending order item must not remain OPEN after that exact source row
-- has been successfully inserted into Silver. Match source identity,
-- not ORDER_ITEM_ID alone, because duplicate rows legitimately share the key.

SELECT
    q.ORDER_ITEM_ID,
    q.REJECTION_TYPE,
    q.REJECT_REASON,
    q.QUARANTINE_STATUS,
    'OPEN_PENDING_SOURCE_ROW_ALREADY_IN_SILVER' AS ISSUE
FROM {{ ref('quarantine_order_items') }} q
INNER JOIN {{ ref('silver_order_items') }} i
    ON q.BATCH_ID = i.BATCH_ID
   AND q.SOURCE_FILE_NAME = i.SOURCE_FILE_NAME
   AND q.SOURCE_ROW_NUMBER = i.SOURCE_ROW_NUMBER
   AND q.INGESTION_RUN_ID = i.INGESTION_RUN_ID
WHERE q.QUARANTINE_STATUS = 'OPEN'
  AND q.VALIDATION_STATUS = 'PENDING_REFERENCE'
  AND q.REJECTION_TYPE = 'PENDING_REFERENCE'
*
⁄˜õŸ 554dc221a45966baa3cbd58f124e1ffc
Á
WEcommerce_analytics_dbt/tests/orders/assert_order_items_quarantine_status_integrity.sqlﬂ-- Invalid and duplicate order items are terminal rejections.
-- Pending-reference order items may be OPEN or RESOLVED only.

SELECT
    ORDER_ITEM_ID,
    REJECTION_TYPE,
    REJECT_REASON,
    QUARANTINE_STATUS
FROM {{ ref('quarantine_order_items') }}
WHERE
       (
           REJECTION_TYPE IN ('INVALID', 'DUPLICATE')
           AND COALESCE(QUARANTINE_STATUS, '') <> 'CLOSED'
       )
    OR (
           REJECTION_TYPE = 'PENDING_REFERENCE'
           AND COALESCE(QUARANTINE_STATUS, '') NOT IN ('OPEN', 'RESOLVED')
       )
    OR REJECTION_TYPE NOT IN ('INVALID', 'DUPLICATE', 'PENDING_REFERENCE')
*
⁄˜õŸ 4ca7e6c1ad682956cdf45357a0fa11f2
Ü
EEcommerce_analytics_dbt/tests/orders/assert_orders_business_rules.sqlê
SELECT
    ORDER_ID,
    CUSTOMER_ID,
    SHIPPING_FEE,
    DISCOUNT_AMOUNT,
    TAX_AMOUNT,
    TOTAL_ORDER_AMOUNT
FROM {{ ref('silver_orders') }}
WHERE
       ORDER_ID IS NULL
    OR TRIM(ORDER_ID) = ''
    OR CUSTOMER_ID IS NULL
    OR TRIM(CUSTOMER_ID) = ''
    OR ORDER_DATE IS NULL
    OR ORDER_STATUS IS NULL
    OR PAYMENT_STATUS IS NULL
    OR PAYMENT_METHOD IS NULL
    OR SHIPPING_CITY IS NULL
    OR SHIPPING_STATE IS NULL
    OR SHIPPING_POSTAL_CODE IS NULL
    OR SHIPPING_FEE IS NULL
    OR SHIPPING_FEE < 0
    OR DISCOUNT_AMOUNT IS NULL
    OR DISCOUNT_AMOUNT < 0
    OR ORDER_CHANNEL IS NULL
    OR TAX_AMOUNT IS NULL
    OR TAX_AMOUNT < 0
    OR TOTAL_ORDER_AMOUNT IS NULL
    OR TOTAL_ORDER_AMOUNT < 0
    OR CURRENCY_CODE IS NULL
    OR ORDER_UPDATED_AT IS NULL
*
⁄˜õŸ 47890805a20329c8e15911c9b0d5e666
Ω
UEcommerce_analytics_dbt/tests/orders/assert_orders_customer_referential_integrity.sql∑
SELECT
    o.ORDER_ID,
    o.CUSTOMER_ID
FROM {{ ref('silver_orders') }} o
LEFT JOIN {{ ref('silver_customers') }} c
    ON o.CUSTOMER_ID = c.CUSTOMER_ID
WHERE c.CUSTOMER_ID IS NULL
*
⁄˜õŸ 516081d2b7da829e4e3c5b7d3a407ec0
⁄
NDatasets/DOCUMENTATION/assert_customer_snapshot_silver_consistency_REVISED.sql€-- Compare only attributes tracked by the snapshot check strategy.
-- Expected after BATCH_002: 43 snapshot rows, 40 current rows.
WITH current_silver AS (
    SELECT CUSTOMER_ID, CITY, STATE
    FROM {{ ref('silver_customers') }}
),
current_snapshot AS (
    SELECT CUSTOMER_ID, CITY, STATE
    FROM {{ ref('snap_customers') }}
    WHERE DBT_VALID_TO IS NULL
)
SELECT s.CUSTOMER_ID
FROM current_silver s
LEFT JOIN current_snapshot h
    ON s.CUSTOMER_ID = h.CUSTOMER_ID
WHERE h.CUSTOMER_ID IS NULL
   OR COALESCE(s.CITY, '') <> COALESCE(h.CITY, '')
   OR COALESCE(s.STATE, '') <> COALESCE(h.STATE, '')
*
Ÿ˜õŸ bbdb2382e2de1c7818d6b59b4c17badb
√
Untitled.sqlÜ-- BRONZE
SELECT * FROM ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL ;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG ;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_CUSTOMERS;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_ORDERS ;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_ORDER_ITEMS ;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_PRODUCTS ;

select * from ECOMMERCE_ANALYTICS_DB.DBT_DEV.INT_CUSTOMERS_RANKED;

-- SILVER
SELECT * FROM ECOMMERCE_ANALYTICS_DB.SILVER.QUARANTINE_CUSTOMERS LIMIT 100;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.SILVER.QUARANTINE_ORDERS LIMIT 100;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.SILVER.QUARANTINE_ORDER_ITEMS LIMIT 100;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.SILVER.QUARANTINE_PRODUCTS LIMIT 100;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_CUSTOMERS LIMIT 100;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_ORDERS LIMIT 100;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_ORDER_ITEMS LIMIT 100;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_PRODUCTS LIMIT 100;

-- GOLD
SELECT * FROM ECOMMERCE_ANALYTICS_DB.GOLD.AGG_CUSTOMER_METRICS LIMIT 100;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.GOLD.AGG_ORDER_METRICS LIMIT 100;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.GOLD.AGG_PRODUCT_METRICS LIMIT 100;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.GOLD.DIM_CUSTOMER LIMIT 100;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.GOLD.DIM_DATE LIMIT 100;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.GOLD.DIM_PRODUCT LIMIT 100;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.GOLD.FACT_ORDERS LIMIT 100;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.GOLD.FACT_ORDER_ITEMS LIMIT 100;

-- DBT_SNAPSHOTS
SELECT * FROM ECOMMERCE_ANALYTICS_DB.DBT_SNAPSHOTS.SNAP_CUSTOMERS order by customer_id;

-- DBT_DEV (views)
SELECT * FROM ECOMMERCE_ANALYTICS_DB.DBT_DEV.STG_CUSTOMERS;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.DBT_DEV.STG_ORDERS LIMIT 100;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.DBT_DEV.STG_ORDER_ITEMS LIMIT 100;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.DBT_DEV.STG_PRODUCTS LIMIT 100;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.DBT_DEV.INT_CUSTOMERS_RANKED LIMIT 100;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.DBT_DEV.INT_CUSTOMERS_DEDUPLICATED LIMIT 100;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.DBT_DEV.INT_CUSTOMERS_VALIDATED LIMIT 100;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.DBT_DEV.INT_CUSTOMERS_REJECTED LIMIT 100;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.DBT_DEV.INT_NEW_CUSTOMER_KEYS LIMIT 100;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.DBT_DEV.INT_PRODUCTS_RANKED LIMIT 100;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.DBT_DEV.INT_PRODUCTS_DEDUPLICATED LIMIT 100;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.DBT_DEV.INT_PRODUCTS_VALIDATED LIMIT 100;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.DBT_DEV.INT_PRODUCTS_REJECTED LIMIT 100;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.DBT_DEV.INT_NEW_PRODUCT_KEYS LIMIT 100;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.DBT_DEV.INT_ORDERS_RANKED LIMIT 100;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.DBT_DEV.INT_ORDERS_DEDUPLICATED LIMIT 100;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.DBT_DEV.INT_ORDERS_VALIDATED LIMIT 100;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.DBT_DEV.INT_ORDERS_REJECTED LIMIT 100;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.DBT_DEV.INT_ORDERS_READY_FOR_REPROCESSING LIMIT 100;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.DBT_DEV.INT_ORDER_ITEMS_RANKED LIMIT 100;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.DBT_DEV.INT_ORDER_ITEMS_DEDUPLICATED LIMIT 100;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.DBT_DEV.INT_ORDER_ITEMS_VALIDATED LIMIT 100;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.DBT_DEV.INT_ORDER_ITEMS_REJECTED LIMIT 100;
SELECT * FROM ECOMMERCE_ANALYTICS_DB.DBT_DEV.INT_ORDER_ITEMS_READY_FOR_REPROCESSING LIMIT 100;*
∆õŸ a9eb1049f52182c01973f4372ff05098
î4
Untitled 1.sql’3SELECT
    q.ORDER_ID,
    q.BATCH_ID,
    q.SOURCE_FILE_NAME,
    q.SOURCE_ROW_NUMBER,
    q.INGESTION_RUN_ID,
    q.REJECTION_TYPE,
    q.REJECT_REASON,
    q.QUARANTINE_STATUS,
    s.ORDER_ID AS SILVER_ORDER_ID
FROM ECOMMERCE_ANALYTICS_DB.SILVER.QUARANTINE_ORDERS q
INNER JOIN ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_ORDERS s
    ON q.ORDER_ID = s.ORDER_ID
WHERE q.QUARANTINE_STATUS = 'OPEN'
ORDER BY q.ORDER_ID;

WITH order_item_totals AS (

    SELECT
        ORDER_ID,
        COUNT(*) AS SILVER_ITEM_COUNT,

        SUM(
            QUANTITY * UNIT_PRICE
            - ITEM_DISCOUNT
            + ITEM_TAX
        ) AS ITEMS_TOTAL

    FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_ORDER_ITEMS
    GROUP BY ORDER_ID

),

order_reconciliation AS (

    SELECT
        o.ORDER_ID,
        o.TOTAL_ORDER_AMOUNT AS SOURCE_ORDER_TOTAL,

        COALESCE(i.SILVER_ITEM_COUNT, 0) AS SILVER_ITEM_COUNT,

        COALESCE(i.ITEMS_TOTAL, 0) AS ITEMS_TOTAL,

        o.SHIPPING_FEE,
        o.DISCOUNT_AMOUNT,
        o.TAX_AMOUNT,

        COALESCE(i.ITEMS_TOTAL, 0)
        + o.SHIPPING_FEE
        - o.DISCOUNT_AMOUNT
        + o.TAX_AMOUNT AS CALCULATED_ORDER_TOTAL,

        o.TOTAL_ORDER_AMOUNT
        - (
            COALESCE(i.ITEMS_TOTAL, 0)
            + o.SHIPPING_FEE
            - o.DISCOUNT_AMOUNT
            + o.TAX_AMOUNT
        ) AS DIFFERENCE

    FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_ORDERS o

    LEFT JOIN order_item_totals i
        ON o.ORDER_ID = i.ORDER_ID

)

SELECT *
FROM order_reconciliation
WHERE ABS(DIFFERENCE) > 0.01
ORDER BY ORDER_ID;

SELECT
    REJECTION_TYPE,
    REJECT_REASON,
    QUARANTINE_STATUS,
    COUNT(*) AS RECORD_COUNT
FROM ECOMMERCE_ANALYTICS_DB.SILVER.QUARANTINE_ORDER_ITEMS
GROUP BY
    REJECTION_TYPE,
    REJECT_REASON,
    QUARANTINE_STATUS
ORDER BY
    REJECTION_TYPE,
    QUARANTINE_STATUS;


SELECT
    q.PRODUCT_ID,
    COUNT(*) AS QUARANTINED_ITEM_COUNT,
    COUNT_IF(p.PRODUCT_ID IS NOT NULL) AS NOW_FOUND_IN_SILVER
FROM ECOMMERCE_ANALYTICS_DB.SILVER.QUARANTINE_ORDER_ITEMS q
LEFT JOIN ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_PRODUCTS p
    ON q.PRODUCT_ID = p.PRODUCT_ID
WHERE q.QUARANTINE_STATUS = 'OPEN'
  AND q.REJECTION_TYPE = 'PENDING_REFERENCE'
  AND q.REJECT_REASON LIKE '%MISSING_PRODUCT_REFERENCE%'
GROUP BY q.PRODUCT_ID
ORDER BY QUARANTINED_ITEM_COUNT DESC;

SELECT
    BATCH_ID,
    COUNT(*) AS PRODUCT_ROWS,
    COUNT(DISTINCT PRODUCT_ID) AS DISTINCT_PRODUCTS
FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_PRODUCTS
GROUP BY BATCH_ID
ORDER BY BATCH_ID;

SELECT
    PRODUCT_ID,
    BATCH_ID
FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_PRODUCTS
ORDER BY PRODUCT_ID;

WITH incomplete_orders AS (

    SELECT DISTINCT
        ORDER_ID

    FROM ECOMMERCE_ANALYTICS_DB.SILVER.QUARANTINE_ORDER_ITEMS

    WHERE QUARANTINE_STATUS = 'OPEN'
      AND REJECTION_TYPE = 'PENDING_REFERENCE'

),

order_item_totals AS (

    SELECT
        ORDER_ID,

        SUM(
            QUANTITY * UNIT_PRICE
            - ITEM_DISCOUNT
            + ITEM_TAX
        ) AS ITEMS_TOTAL

    FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_ORDER_ITEMS

    GROUP BY ORDER_ID

),

order_reconciliation AS (

    SELECT
        o.ORDER_ID,
        o.TOTAL_ORDER_AMOUNT AS SOURCE_ORDER_TOTAL,

        COALESCE(i.ITEMS_TOTAL, 0)
        + o.SHIPPING_FEE
        - o.DISCOUNT_AMOUNT
        + o.TAX_AMOUNT AS CALCULATED_ORDER_TOTAL

    FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_ORDERS o

    LEFT JOIN order_item_totals i
        ON o.ORDER_ID = i.ORDER_ID

    WHERE NOT EXISTS (

        SELECT 1
        FROM incomplete_orders p
        WHERE p.ORDER_ID = o.ORDER_ID

    )

)

SELECT
    ORDER_ID,
    SOURCE_ORDER_TOTAL,
    CALCULATED_ORDER_TOTAL,

    SOURCE_ORDER_TOTAL - CALCULATED_ORDER_TOTAL AS DIFFERENCE

FROM order_reconciliation

WHERE ABS(
    SOURCE_ORDER_TOTAL - CALCULATED_ORDER_TOTAL
) > 0.01


SELECT
    COUNT(*) AS TOTAL_SILVER_ORDERS,

    COUNT_IF(
        EXISTS (
            SELECT 1
            FROM ECOMMERCE_ANALYTICS_DB.SILVER.QUARANTINE_ORDER_ITEMS q
            WHERE q.ORDER_ID = o.ORDER_ID
              AND q.QUARANTINE_STATUS = 'OPEN'
              AND q.REJECTION_TYPE = 'PENDING_REFERENCE'
        )
    ) AS INCOMPLETE_ORDERS,

    COUNT_IF(
        NOT EXISTS (
            SELECT 1
            FROM ECOMMERCE_ANALYTICS_DB.SILVER.QUARANTINE_ORDER_ITEMS q
            WHERE q.ORDER_ID = o.ORDER_ID
              AND q.QUARANTINE_STATUS = 'OPEN'
              AND q.REJECTION_TYPE = 'PENDING_REFERENCE'
        )
    ) AS ELIGIBLE_ORDERS

FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_ORDERS o;

SELECT
    q.ORDER_ID,
    COUNT(*) AS PENDING_ITEM_ROWS,
    LISTAGG(DISTINCT q.PRODUCT_ID, ', ')
        AS PENDING_PRODUCT_IDS

FROM ECOMMERCE_ANALYTICS_DB.SILVER.QUARANTINE_ORDER_ITEMS q

WHERE q.QUARANTINE_STATUS = 'OPEN'
  AND q.REJECTION_TYPE = 'PENDING_REFERENCE'

GROUP BY q.ORDER_ID
ORDER BY q.ORDER_ID;

SELECT
    COUNT(*) AS SILVER_ORDERS,
    COUNT_IF(
        EXISTS (
            SELECT 1
            FROM ECOMMERCE_ANALYTICS_DB.SILVER.QUARANTINE_ORDER_ITEMS q
            WHERE q.ORDER_ID = o.ORDER_ID
              AND q.QUARANTINE_STATUS = 'OPEN'
              AND q.REJECTION_TYPE = 'PENDING_REFERENCE'
        )
    ) AS ORDERS_WITH_PENDING_ITEMS,
    COUNT_IF(
        NOT EXISTS (
            SELECT 1
            FROM ECOMMERCE_ANALYTICS_DB.SILVER.QUARANTINE_ORDER_ITEMS q
            WHERE q.ORDER_ID = o.ORDER_ID
              AND q.QUARANTINE_STATUS = 'OPEN'
              AND q.REJECTION_TYPE = 'PENDING_REFERENCE'
        )
    ) AS ELIGIBLE_ORDERS
FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_ORDERS o;

SELECT 'CUSTOMERS' AS ENTITY,
       COUNT(*) AS SILVER_RECORDS
FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_CUSTOMERS

UNION ALL

SELECT 'PRODUCTS',
       COUNT(*)
FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_PRODUCTS

UNION ALL

SELECT 'ORDERS',
       COUNT(*)
FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_ORDERS

UNION ALL

SELECT 'ORDER_ITEMS',
       COUNT(*)
FROM ECOMMERCE_ANALYTICS_DB.SILVER.SILVER_ORDER_ITEMS;

SELECT
    QUARANTINE_STATUS,
    REJECTION_TYPE,
    COUNT(*) AS RECORD_COUNT,
    COUNT_IF(RECOVERED_IN_BATCH_ID IS NOT NULL)
        AS RECOVERED_RECORDS
FROM ECOMMERCE_ANALYTICS_DB.SILVER.QUARANTINE_ORDER_ITEMS
GROUP BY
    QUARANTINE_STATUS,
    REJECTION_TYPE
ORDER BY
    QUARANTINE_STATUS,
    REJECTION_TYPE;

    SELECT
    ORDER_ID,
    CUSTOMER_ID,
    REJECTED_REASON,
    BATCH_ID,
    SOURCE_FILE_NAME,
    SOURCE_ROW_NUMBER,
    QUARANTINE_STATUS
FROM ECOMMERCE_ANALYTICS_DB.SILVER.QUARANTINE_ORDERS
WHERE QUARANTINE_STATUS = 'OPEN'
  AND REJECTION_TYPE = 'PENDING_REFERENCE'
ORDER BY ORDER_ID;*
æÔõŸ 75adf912de6f248d670d7fa383a69a59
ß9
.Snowflakes/05_create_bronze_ingestion_task.sql»8-- ============================================================
-- SCRIPT 05: CREATE THE BRONZE INGESTION TASK
-- Project: E-commerce Analytics
-- Database: ECOMMERCE_ANALYTICS_DB
-- Schema:   BRONZE
-- Warehouse: E_COMMERCE_ANALYTICS_WH
--
-- Purpose:
--   Create one manually-triggered Snowflake Task that calls
--   SP_BRONZE_INGESTION for BATCH_001.
--
-- Important:
--   - This task is intentionally created WITHOUT a schedule.
--   - Newly created tasks are suspended by default.
--   - Run it manually with EXECUTE TASK ... AWAIT after
--     confirming Scripts 02, 03 and 04 compiled successfully.
-- ============================================================

-- USE DATABASE ECOMMERCE_ANALYTICS_DB;
-- USE SCHEMA BRONZE;

-- 1. Create the task.
--    CREATE OR REPLACE makes this script rerunnable.
-- CREATE OR REPLACE TASK TASK_BRONZE_INGESTION
--     WAREHOUSE = E_COMMERCE_ANALYTICS_WH
--     COMMENT = 'Runs the Bronze ingestion master procedure for a specified batch'
-- AS
--     CALL ECOMMERCE_ANALYTICS_DB.BRONZE.SP_BRONZE_INGESTION('BATCH_001');
--------------------------
CREATE OR REPLACE TASK
    ECOMMERCE_ANALYTICS_DB.BRONZE.TASK_BRONZE_INGESTION
    WAREHOUSE = E_COMMERCE_ANALYTICS_WH
AS
DECLARE
    V_BATCH_ID VARCHAR;
BEGIN
    V_BATCH_ID :=
        SYSTEM$GET_TASK_GRAPH_CONFIG('batch_id')::VARCHAR;

    CALL ECOMMERCE_ANALYTICS_DB.BRONZE.SP_BRONZE_INGESTION(
        :V_BATCH_ID
    );
END;


-- 2. Confirm that the task exists.
-- SHOW TASKS LIKE 'TASK_BRONZE_INGESTION'
--     IN SCHEMA ECOMMERCE_ANALYTICS_DB.BRONZE;


-- 3. Inspect the task definition and properties.
-- DESCRIBE TASK ECOMMERCE_ANALYTICS_DB.BRONZE.TASK_BRONZE_INGESTION;


-- ============================================================
-- MANUAL EXECUTION (RUN ONLY AFTER THE PROCEDURES ARE READY)
-- ============================================================
-- EXECUTE TASK starts the task. AWAIT makes Snowflake wait for
-- the task run to finish before returning control.
--
-- Uncomment and run this statement only when ready:
--
-- EXECUTE TASK
--     ECOMMERCE_ANALYTICS_DB.BRONZE.TASK_BRONZE_INGESTION
-- USING CONFIG = $${"batch_id":"BATCH_001"}$$
-- AWAIT;


-- ============================================================
-- CHECK TASK RUN HISTORY AFTER EXECUTION
-- ============================================================
-- SELECT
--     NAME,
--     STATE,
--     SCHEDULED_TIME,
--     QUERY_START_TIME,
--     COMPLETED_TIME,
--     ERROR_CODE,
--     ERROR_MESSAGE
-- FROM TABLE(
--     ECOMMERCE_ANALYTICS_DB.INFORMATION_SCHEMA.TASK_HISTORY(
--         TASK_NAME => 'TASK_BRONZE_INGESTION',
--         SCHEDULED_TIME_RANGE_START => DATEADD('HOUR', -2, CURRENT_TIMESTAMP())
--     )
-- )
-- ORDER BY SCHEDULED_TIME DESC;


-- ============================================================
-- FOR BATCH_002 LATER
-- ============================================================
-- The same task can be reused. First suspend it (safe even if
-- it is already suspended), then change its CALL statement.
--
-- ALTER TASK ECOMMERCE_ANALYTICS_DB.BRONZE.TASK_BRONZE_INGESTION SUSPEND;
--
-- ALTER TASK ECOMMERCE_ANALYTICS_DB.BRONZE.TASK_BRONZE_INGESTION
--     MODIFY AS
--     CALL ECOMMERCE_ANALYTICS_DB.BRONZE.SP_BRONZE_INGESTION('BATCH_002');
-- --
-- EXECUTE TASK ECOMMERCE_ANALYTICS_DB.BRONZE.TASK_BRONZE_INGESTION AWAIT;
--
-- No RESUME is needed for these one-time manual executions.
-- If a recurring schedule is added in the future, configure
-- SCHEDULE and then ALTER TASK ... RESUME.
-- ============================================================

--creat the dbt object
CREATE OR REPLACE DBT PROJECT
    ECOMMERCE_ANALYTICS_DB.DBT_DEV.ECOMMERCE_ANALYTICS_DBT
FROM
    'snow://workspace/USER$.PUBLIC."E-commerce-Analytics"/versions/live/Ecommerce_analytics_dbt'
DBT_VERSION = '2.0.0';

--check if the object is created
DESCRIBE DBT PROJECT
    ECOMMERCE_ANALYTICS_DB.DBT_DEV.ECOMMERCE_ANALYTICS_DBT;

--before creating the task make sure teh project is running
EXECUTE DBT PROJECT
    ECOMMERCE_ANALYTICS_DB.DBT_DEV.ECOMMERCE_ANALYTICS_DBT

    ARGS = 'build --target dev'

    ENV_VARS = (
        'DBT_BATCH_ID' = 'BATCH_002'
    );

--createing the task to run the dbt project 
CREATE OR REPLACE TASK
    ECOMMERCE_ANALYTICS_DB.BRONZE.DBT_BUILD_TASK
    WAREHOUSE = E_COMMERCE_ANALYTICS_WH
    AFTER ECOMMERCE_ANALYTICS_DB.BRONZE.TASK_BRONZE_INGESTION
AS
EXECUTE DBT PROJECT
    ECOMMERCE_ANALYTICS_DB.DBT_DEV.ECOMMERCE_ANALYTICS_DBT
    ARGS = 'build --target dev'
    ENV_VARS = (
        'DBT_BATCH_ID' =
        '{{ select SYSTEM$GET_TASK_GRAPH_CONFIG(\'batch_id\')::string }}'
    );

--check the taks
SHOW TASKS 
IN SCHEMA ECOMMERCE_ANALYTICS_DB.BRONZE;

--Resume the child Task because when the job is running it resuems only the root TASK
--and if the child task are suspended it will skip so we will resume the child task
ALTER TASK
    ECOMMERCE_ANALYTICS_DB.BRONZE.DBT_BUILD_TASK
SUSPEND;

--execute the task
EXECUTE TASK
    ECOMMERCE_ANALYTICS_DB.BRONZE.TASK_BRONZE_INGESTION
USING CONFIG = $${"batch_id":"BATCH_001"}$$
AWAIT;


--check the task executon status
SELECT
    NAME,
    STATE,
    SCHEDULED_TIME,
    QUERY_START_TIME,
    COMPLETED_TIME,
    ERROR_CODE,
    ERROR_MESSAGE,
    QUERY_ID,
    GRAPH_RUN_GROUP_ID,
    ROOT_TASK_ID
FROM TABLE(
    ECOMMERCE_ANALYTICS_DB.INFORMATION_SCHEMA.TASK_HISTORY(
        SCHEDULED_TIME_RANGE_START =>
            DATEADD('HOUR', -2, CURRENT_TIMESTAMP()),
        RESULT_LIMIT => 100
    )
)
WHERE GRAPH_RUN_GROUP_ID =
    '5aa151f8-d774-4e28-860f-bfe6d7bef4b1'
ORDER BY SCHEDULED_TIME;
------now
SELECT
    'CUSTOMERS' AS SOURCE,
    BATCH_ID,
    SOURCE_FILE_NAME,
    COUNT(*) AS ROW_COUNT
FROM ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_CUSTOMERS
GROUP BY BATCH_ID, SOURCE_FILE_NAME

UNION ALL

SELECT
    'PRODUCTS',
    BATCH_ID,
    SOURCE_FILE_NAME,
    COUNT(*)
FROM ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_PRODUCTS
GROUP BY BATCH_ID, SOURCE_FILE_NAME

UNION ALL

SELECT
    'ORDERS',
    BATCH_ID,
    SOURCE_FILE_NAME,
    COUNT(*)
FROM ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_ORDERS
GROUP BY BATCH_ID, SOURCE_FILE_NAME

UNION ALL

SELECT
    'ORDER_ITEMS',
    BATCH_ID,
    SOURCE_FILE_NAME,
    COUNT(*)
FROM ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_ORDER_ITEMS
GROUP BY BATCH_ID, SOURCE_FILE_NAME

ORDER BY BATCH_ID, SOURCE;

SELECT *
FROM ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
ORDER BY STARTED_AT DESC;

SELECT GET_DDL(
    'TASK',
    'ECOMMERCE_ANALYTICS_DB.BRONZE.TASK_BRONZE_INGESTION'
);


SELECT GET_DDL(
    'PROCEDURE',
    'ECOMMERCE_ANALYTICS_DB.BRONZE.SP_BRONZE_INGESTION(VARCHAR)'
);

--------
CREATE OR REPLACE TASK
    ECOMMERCE_ANALYTICS_DB.BRONZE.TASK_BRONZE_INGESTION
    WAREHOUSE = E_COMMERCE_ANALYTICS_WH
    COMMENT = 'Runs Bronze ingestion for the batch specified in task graph configuration'
AS
DECLARE
    V_BATCH_ID VARCHAR;
BEGIN
    V_BATCH_ID :=
        SYSTEM$GET_TASK_GRAPH_CONFIG('batch_id')::VARCHAR;

    CALL ECOMMERCE_ANALYTICS_DB.BRONZE.SP_BRONZE_INGESTION(
        :V_BATCH_ID
    );
END;
--------
SELECT GET_DDL(
    'TASK',
    'ECOMMERCE_ANALYTICS_DB.BRONZE.TASK_BRONZE_INGESTION'
);


EXECUTE TASK
    ECOMMERCE_ANALYTICS_DB.BRONZE.TASK_BRONZE_INGESTION
USING CONFIG = $${"batch_id":"BATCH_002"}$$
AWAIT;*
ÖÓõŸ e16c72ee7aa5b1ae91d2c322bfcd0286
å
$Snowflakes/CleanUp/BronzeCleanUp.sql∑USE DATABASE ECOMMERCE_ANALYTICS_DB;
USE SCHEMA BRONZE;

-- Step 1: Suspend the task to prevent accidental execution.
-- ALTER TASK TASK_BRONZE_INGESTION SUSPEND;

-- Step 2: Clear the four Bronze raw tables.
TRUNCATE TABLE RAW_ORDER_ITEMS;
TRUNCATE TABLE RAW_ORDERS;
TRUNCATE TABLE RAW_PRODUCTS;
TRUNCATE TABLE RAW_CUSTOMERS;

-- Step 3: Clear ingestion audit history.
TRUNCATE TABLE FILE_LOAD_LOG;

-- Step 4: Clear batch control records.
TRUNCATE TABLE BATCH_CONTROL;

REMOVE @CUSTOMER_STAGE;
REMOVE @PRODUCT_STAGE;
REMOVE @ORDERS_STAGE;
REMOVE @ORDER_ITEMS_STAGE;*
ıÁõŸ 4734eb7f3d92a00bda564ce68820f6be
µ
CEcommerce_analytics_dbt/dbt_packages/dbt_utils/dev-requirements.txt¡pytest
pytest-dotenv
dbt-core@git+https://github.com/dbt-labs/dbt-core.git@1.latest#subdirectory=core
dbt-tests-adapter@git+https://github.com/dbt-labs/dbt-adapters.git#subdirectory=dbt-tests-adapter
dbt-postgres@git+https://github.com/dbt-labs/dbt-adapters.git#subdirectory=dbt-postgres
dbt-redshift@git+https://github.com/dbt-labs/dbt-adapters.git#subdirectory=dbt-redshift
dbt-snowflake@git+https://github.com/dbt-labs/dbt-adapters.git#subdirectory=dbt-snowflake
dbt-bigquery@git+https://github.com/dbt-labs/dbt-adapters.git#subdirectory=dbt-bigquery
pytest-xdist
tox>=3.13
*
Ÿ˜õŸ 8f538107688e267adbf741d8a6c35e9f
Â
Snowflakes/E_setup.ipynbú{
  "metadata": {
    "kernelspec": {
      "display_name": "Jupyter Notebook",
      "name": "jupyter"
    }
  },
  "nbformat_minor": 5,
  "nbformat": 4,
  "cells": [
    {
      "cell_type": "code",
      "id": "90835df0-70ad-4273-8769-61f3529ab1b6",
      "metadata": {
        "language": "sql",
        "resultVariableName": "dataframe_1",
        "collapsed": false,
        "codeCollapsed": false
      },
      "source": "%%sql -r dataframe_1\n-- 1. Create the project warehouse\nCREATE WAREHOUSE IF NOT EXISTS E_COMMERCE_ANALYTICS_WH\nWITH\n    WAREHOUSE_SIZE = 'XSMALL'\n    AUTO_SUSPEND = 60\n    AUTO_RESUME = TRUE\n    INITIALLY_SUSPENDED = TRUE;\n\nUSE WAREHOUSE E_COMMERCE_ANALYTICS_WH;\n\n\n-- 2. Create the project database\nCREATE DATABASE IF NOT EXISTS ECOMMERCE_ANALYTICS_DB;\n\nUSE DATABASE ECOMMERCE_ANALYTICS_DB;\n",
      "outputs": [],
      "execution_count": null
    },
    {
      "id": "73ed9cf4-5ce0-4ac1-81a5-6a693acb4ccd",
      "cell_type": "code",
      "metadata": {
        "language": "sql",
        "resultVariableName": "dataframe_2",
        "collapsed": true,
        "codeCollapsed": true
      },
      "source": "USE DATABASE ECOMMERCE_ANALYTICS_DB;\n\nCREATE SCHEMA IF NOT EXISTS BRONZE;\nCREATE SCHEMA IF NOT EXISTS DBT_DEV;\nCREATE SCHEMA IF NOT EXISTS SILVER;\nCREATE SCHEMA IF NOT EXISTS GOLD;\nCREATE SCHEMA IF NOT EXISTS DBT_SNAPSHOTS;\n",
      "outputs": [],
      "execution_count": null
    },
    {
      "id": "623e0db8-2873-482a-ac7f-745194b12e96",
      "cell_type": "code",
      "metadata": {
        "language": "sql",
        "resultVariableName": "dataframe_3",
        "collapsed": false,
        "codeCollapsed": false
      },
      "source": "%%sql -r dataframe_3\nCREATE OR REPLACE FILE FORMAT\n    BRONZE.ECOMMERCE_CSV_FORMAT\n    TYPE = CSV\n    FIELD_DELIMITER = ','\n    FIELD_OPTIONALLY_ENCLOSED_BY = '\"'\n    PARSE_HEADER = TRUE\n    ERROR_ON_COLUMN_COUNT_MISMATCH = FALSE\n    EMPTY_FIELD_AS_NULL = TRUE\n    NULL_IF = ('NULL', 'null');\n",
      "outputs": [],
      "execution_count": null
    },
    {
      "id": "f8d8f1c0-92d0-4699-9eaf-9e7337c518df",
      "cell_type": "code",
      "metadata": {
        "language": "sql",
        "resultVariableName": "dataframe_4",
        "collapsed": false,
        "codeCollapsed": false
      },
      "source": "%%sql -r dataframe_4\nCREATE STAGE IF NOT EXISTS\n    BRONZE.CUSTOMER_STAGE\n    FILE_FORMAT = BRONZE.ECOMMERCE_CSV_FORMAT;\n\nCREATE STAGE IF NOT EXISTS\n    BRONZE.PRODUCT_STAGE\n    FILE_FORMAT = BRONZE.ECOMMERCE_CSV_FORMAT;\n\nCREATE STAGE IF NOT EXISTS\n    BRONZE.ORDERS_STAGE\n    FILE_FORMAT = BRONZE.ECOMMERCE_CSV_FORMAT;\n\nCREATE STAGE IF NOT EXISTS\n    BRONZE.ORDER_ITEMS_STAGE\n    FILE_FORMAT = BRONZE.ECOMMERCE_CSV_FORMAT;\n",
      "outputs": [],
      "execution_count": null
    }
  ]
}*
€˜õŸ a3ee26ec3ec703fb2ada4b217b3716a2
ñ
[Ecommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/datetime/schema.ymläversion: 2

models:
  - name: test_date_spine
    data_tests:
      - dbt_utils.equality:
          compare_model: ref('data_date_spine')
*
⁄˜õŸ a58a0dee9925f6642c2ef5607dc539a0
ıN
`Ecommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/generic_tests/schema.yml‰Mversion: 2

seeds:
  - name: data_test_not_constant
    columns:
      - name: field
        data_tests:
          - dbt_utils.not_constant
          - dbt_utils.not_constant:
              group_by_columns: ['col_a']

  - name: data_test_at_least_one
    columns:
      - name: field
        data_tests:
          - dbt_utils.at_least_one
      - name: value
        data_tests:
          - dbt_utils.at_least_one:
              group_by_columns: ['field']
              error_if: "<1"
              warn_if: "<0"

  - name: data_test_expression_is_true
    data_tests:
      - dbt_utils.expression_is_true:
          expression: col_a + col_b = 1
      - dbt_utils.expression_is_true:
          expression: col_a = 0.5
          config:
            where: col_b = 0.5
    columns:
      - name: col_a
        data_tests:
          - dbt_utils.expression_is_true:
              expression: + col_b = 1
      - name: col_b
        data_tests:
          - dbt_utils.expression_is_true:
              expression: = 0.5
              config:
                where: col_a = 0.5

  - name: data_people
    columns:
      - name: is_active
        data_tests:
          - dbt_utils.cardinality_equality:
              field: is_active
              to: ref('data_people')

  - name: data_test_not_accepted_values
    columns:
      - name: city
        data_tests:
          - dbt_utils.not_accepted_values:
              values: ['Madrid', 'Berlin']

  - name: data_test_relationships_where_table_2
    columns:
      - name: id
        data_tests:
          - dbt_utils.relationships_where:
              to: ref('data_test_relationships_where_table_1')
              field: id
              from_condition: id <> 4

  - name: data_test_mutually_exclusive_ranges_no_gaps
    data_tests:
      - dbt_utils.mutually_exclusive_ranges:
          lower_bound_column: lower_bound
          upper_bound_column: upper_bound
          gaps: not_allowed

  - name: data_test_mutually_exclusive_ranges_with_gaps
    data_tests:
      - dbt_utils.mutually_exclusive_ranges:
          lower_bound_column: valid_from
          upper_bound_column: coalesce(valid_to, '2099-01-01')
          partition_by: subscription_id
          gaps: allowed

      - dbt_utils.mutually_exclusive_ranges:
          lower_bound_column: valid_from
          upper_bound_column: coalesce(valid_to, '2099-01-01')
          partition_by: subscription_id
          gaps: required

  - name: data_test_mutually_exclusive_ranges_with_gaps_zero_length
    data_tests:
      - dbt_utils.mutually_exclusive_ranges:
          lower_bound_column: valid_from
          upper_bound_column: valid_to
          partition_by: subscription_id
          zero_length_range_allowed: true

  - name: data_unique_combination_of_columns
    data_tests:
      - dbt_utils.unique_combination_of_columns:
          combination_of_columns:
            - month
            - product

  - name: data_cardinality_equality_a
    columns:
      - name: same_name
        data_tests:
          - dbt_utils.cardinality_equality:
              to: ref('data_cardinality_equality_b')
              field: same_name
          - dbt_utils.cardinality_equality:
              to: ref('data_cardinality_equality_b')
              field: different_name

  - name: data_test_accepted_range
    columns:
      - name: id
        data_tests:
          - dbt_utils.accepted_range:
              min_value: -1
              max_value: 11
              inclusive: true

          - dbt_utils.accepted_range:
              min_value: -2
              max_value: 11.1
              inclusive: false

          - dbt_utils.accepted_range:
              min_value: 0
              inclusive: true
              where: "id <> -1"

  - name: data_not_null_proportion
    columns:
      - name: point_5
        data_tests:
          - dbt_utils.not_null_proportion:
              at_least: 0.5
              at_most: 0.5
          - dbt_utils.not_null_proportion:
              at_least: 0
              group_by_columns: ['point_9']
      - name: point_9
        data_tests:
          - dbt_utils.not_null_proportion:
              at_least: 0.9

  - name: data_test_equality_a
    data_tests:
      - dbt_utils.equality:
          compare_model: ref('data_test_equality_a')
      - dbt_utils.equality:
          compare_model: ref('data_test_equality_b')
          error_if: "<1" #sneaky way to ensure that the test is returning failing rows
          warn_if: "<0"
      - dbt_utils.equality:
          compare_model: ref('data_test_equality_b')
          compare_columns:
            - col_a
            - col_b
      - dbt_utils.equality:
          compare_model: ref('data_test_equality_b')
          exclude_columns:
            - col_c

  - name: data_test_equality_floats_a
    data_tests:
      # test precision only
      - dbt_utils.equality:
          compare_model: ref('data_test_equality_floats_b')
          precision: 4
      - dbt_utils.equality:
          compare_model: ref('data_test_equality_floats_b')
          precision: 8
          error_if: "<1" #sneaky way to ensure that the test is returning failing rows
          warn_if: "<0"

  - name: data_test_equality_floats_columns_a
    data_tests:
    # Positive assertion tests
      - dbt_utils.equality:
          compare_model: ref('data_test_equality_floats_columns_b')
          compare_columns:
            - id
            - float_number
          precision: 4
      - dbt_utils.equality:
          compare_model: ref('data_test_equality_floats_columns_b')
          exclude_columns:
            - to_ignore
          precision: 4
    # all columns should fail even with rounding
      - dbt_utils.equality:
          compare_model: ref('data_test_equality_floats_columns_b')
          precision: 4
          error_if: "<1" #sneaky way to ensure that the test is returning failing rows
          warn_if: "<0"

  - name: data_test_fewer_rows_than_groups_a
    data_tests:
      - dbt_utils.fewer_rows_than:
          compare_model: ref('data_test_fewer_rows_than_groups_b')
          group_by_columns: ['group_col']
          error_if: "<1"
          warn_if: "<0"

  - name: data_test_fewer_rows_than_null_groups_a
    data_tests:
      - dbt_utils.fewer_rows_than:
          compare_model: ref('data_test_fewer_rows_than_null_groups_b')
          group_by_columns: ['group_col']
      - dbt_utils.fewer_rows_than:
          compare_model: ref('data_test_fewer_rows_than_null_groups_only_b')
          group_by_columns: ['group_col']
          error_if: "!=1"
          warn_if: "<0"

  - name: data_test_fewer_rows_than_null_groups_equal_a
    data_tests:
      - dbt_utils.fewer_rows_than:
          compare_model: ref('data_test_fewer_rows_than_null_groups_b')
          group_by_columns: ['group_col']
          error_if: "!=1"
          warn_if: "<0"

  - name: data_test_equal_rowcount_null_groups_a
    data_tests:
      - dbt_utils.equal_rowcount:
          compare_model: ref('data_test_equal_rowcount_null_groups_b')
          group_by_columns: ['group_col']
      - dbt_utils.equal_rowcount:
          compare_model: ref('data_test_equal_rowcount_null_groups_diff_b')
          group_by_columns: ['group_col']
          error_if: "!=1"
          warn_if: "<0"

  - name: data_test_equal_rowcount_null_groups_only_a
    data_tests:
      - dbt_utils.equal_rowcount:
          compare_model: ref('data_test_equal_rowcount_null_groups_only_b')
          group_by_columns: ['group_col']
          error_if: "!=1"
          warn_if: "<0"

models:
  - name: recency_time_included
    data_tests:
      - dbt_utils.recency:
          datepart: day
          field: created_at
          interval: 1
      - dbt_utils.recency:
          datepart: day
          field: created_at
          interval: 1
          group_by_columns: ['col1']
      - dbt_utils.recency:
          datepart: day
          field: created_at
          interval: 1
          group_by_columns: ['col1', 'col2']

  - name: recency_time_excluded
    data_tests:
      - dbt_utils.recency:
          datepart: day
          field: created_at
          interval: 1
          ignore_time_component: true
      - dbt_utils.recency:
          datepart: day
          field: created_at
          interval: 1
          ignore_time_component: false
          error_if: "<1" #sneaky way to ensure that the test is returning failing rows
          warn_if: "<0"

  - name: test_equal_rowcount
    data_tests:
      - dbt_utils.equal_rowcount:
          compare_model: ref('test_equal_rowcount')
      - dbt_utils.equal_rowcount:
          compare_model: ref('test_equal_rowcount')
          group_by_columns: ['field']

  - name: test_equal_rowcount_empty_a
    data_tests:
      - dbt_utils.equal_rowcount:
          compare_model: ref('test_equal_rowcount_empty_b')
  - name: test_equal_rowcount_groups
    data_tests:
      - dbt_utils.equal_rowcount:
          compare_model: ref('data_test_equal_rowcount_groups_b')
          group_by_columns: ['group_col']
          error_if: "<1"
          warn_if: "<0"

  - name: test_equal_column_subset
    data_tests:
      - dbt_utils.equality:
          compare_model: ref('data_people')
          compare_columns:
            - first_name
            - last_name
            - email

  - name: test_fewer_rows_than
    data_tests:
      - dbt_utils.fewer_rows_than:
          compare_model: ref('data_test_fewer_rows_than_table_2')
      - dbt_utils.fewer_rows_than:
          compare_model: ref('data_test_fewer_rows_than_table_2')
          group_by_columns: ['col_a']

  - name: test_fewer_rows_than_empty_a
    data_tests:
      - dbt_utils.fewer_rows_than:
          compare_model: ref('test_fewer_rows_than_empty_b')
          error_if: "<1"
          warn_if: "<0"

  - name: equality_less_columns
    data_tests:
      - dbt_utils.equality:
          compare_model: ref('data_test_equality_a')
          exclude_columns:
            - col_c
*
⁄˜õŸ bf69a757a19f8a3359250ad5bc3f7176
∂6
VEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/models/sql/schema.ymlØ5version: 2

models:
  - name: test_get_single_value
    data_tests:
      - assert_equal:
          actual: date_actual
          expected: date_expected
      - assert_equal:
          actual: float_actual
          expected: float_expected
      - assert_equal:
          actual: int_actual
          expected: int_expected
      - assert_equal:
          actual: string_actual
          expected: string_expected

  - name: test_get_single_value_default
    data_tests:
      - assert_equal:
          actual: date_actual
          expected: date_expected
      - assert_equal:
          actual: float_actual
          expected: float_expected
      - assert_equal:
          actual: int_actual
          expected: int_expected
      - assert_equal:
          actual: string_actual
          expected: string_expected

  - name: test_generate_series
    data_tests:
      - dbt_utils.equality:
          compare_model: ref('data_generate_series')

  - name: test_get_column_values
    columns:
      - name: count_a
        data_tests:
          - accepted_values:
              values:
                - '1'

      - name: count_b
        data_tests:
          - accepted_values:
              values:
                - '1'

      - name: count_c
        data_tests:
          - accepted_values:
              values:
                - '1'

      - name: count_d
        data_tests:
          - accepted_values:
              values:
                - '1'

      - name: count_e
        data_tests:
          - accepted_values:
              values:
                - '1'

      - name: count_f
        data_tests:
          - accepted_values:
              values:
                - '1'

      - name: count_g
        data_tests:
          - accepted_values:
              values:
                - '5'

  - name: test_get_column_values_where
    data_tests:
      - dbt_utils.equality:
          compare_model: ref('data_get_column_values_where_expected')

  - name: test_get_filtered_columns_in_relation
    data_tests:
      - dbt_utils.equality:
          compare_model: ref('data_filtered_columns_in_relation_expected')

  - name: test_get_relations_by_prefix_and_union
    columns:
      - name: event
        data_tests:
          - not_null
      - name: user_id
        data_tests:
          - dbt_utils.at_least_one
          - not_null
          - unique

  - name: test_nullcheck_table
    columns:
      - name: field_1
        data_tests:
          - not_empty_string

      - name: field_2
        data_tests:
          - not_empty_string

      - name: field_3
        data_tests:
          - not_empty_string

  - name: test_safe_add
    data_tests:
      - assert_equal:
          actual: actual
          expected: expected
  
  - name: test_safe_subtract
    data_tests:
      - assert_equal:
          actual: actual
          expected: expected

  - name: test_safe_divide
    data_tests:
      - assert_equal:
          actual: actual
          expected: expected

  - name: test_pivot
    data_tests:
      - dbt_utils.equality:
          compare_model: ref('data_pivot_expected')

  - name: test_pivot_apostrophe
    data_tests:
      - dbt_utils.equality:
          compare_model: ref('data_pivot_expected_apostrophe')

  - name: test_unpivot_original_api
    data_tests:
      - dbt_utils.equality:
          compare_model: ref('data_unpivot_original_api_expected')

  - name: test_unpivot
    data_tests:
      - dbt_utils.equality:
          compare_model: ref('data_unpivot_expected')

  - name: test_unpivot_bool
    data_tests:
      - dbt_utils.equality:
          compare_model: ref('data_unpivot_bool_expected')

  - name: test_unpivot_quote
    data_tests:
      - dbt_utils.equality:
          compare_model: ref('data_unpivot_quote_expected')

  - name: test_star
    data_tests:
      - dbt_utils.equality:
          compare_model: ref('data_star_expected')

  - name: test_star_quote_identifiers
    data_tests:
      - assert_equal:
          actual: actual
          expected: expected

  - name: test_star_prefix_suffix
    data_tests:
      - dbt_utils.equality:
          compare_model: ref('data_star_prefix_suffix_expected')

  - name: test_star_aggregate
    data_tests:
      - dbt_utils.equality:
          compare_model: ref('data_star_aggregate_expected')

  - name: test_star_uppercase
    data_tests:
      - dbt_utils.equality:
          compare_model: ref('data_star_expected')

  - name: test_star_unquote_aliases
    data_tests:
      - assert_equal:
          actual: actual
          expected: expected

  - name: test_star_no_columns
    columns: 
      - name: canary_column #If the no-columns state isn't hit, this table won't be queryable because there will be a missing comma
        data_tests: 
          - not_null

  - name: test_generate_surrogate_key
    data_tests:
      - assert_equal:
          actual: actual_column_1_only
          expected: expected_column_1_only
      - assert_equal:
          actual: actual_all_columns_list
          expected: expected_all_columns

  - name: test_union
    data_tests:
      - dbt_utils.equality:
          compare_model: ref('data_union_expected')

  - name: test_union_where
    columns:
      - name: id
        data_tests:
          - dbt_utils.expression_is_true:
              expression: "= 1"
      - name: favorite_number
        data_tests:
          - dbt_utils.not_constant
  
  - name: test_union_no_source_column
    data_tests:
      - expect_table_columns_to_match_set:
          column_list: ["id", "name", "favorite_color", "favorite_number"]

  - name: test_union_exclude_lowercase
    data_tests:
      - dbt_utils.equality:
          compare_model: ref('data_union_exclude_expected')

  - name: test_union_exclude_uppercase
    data_tests:
      - dbt_utils.equality:
          compare_model: ref('data_union_exclude_expected')

  - name: test_get_relations_by_pattern
    data_tests:
      - dbt_utils.equality:
          compare_model: ref('data_union_events_expected')

  - name: test_deduplicate
    data_tests:
      - dbt_utils.equality:
          compare_model: ref('data_deduplicate_expected')

  - name: test_not_empty_string_failing
    columns:
      - name: string_trim_whitespace_true
        data_tests:
          - dbt_utils.not_empty_string:
              config:
                severity: error
                error_if: "<1"
                warn_if: "<0"

  - name: test_not_empty_string_passing
    columns:
      - name: string_trim_whitespace_true
        data_tests:
          - dbt_utils.not_empty_string
      - name: string_trim_whitespace_false
        data_tests:
          - dbt_utils.not_empty_string:
              trim_whitespace: false

  - name: test_width_bucket
    data_tests:
      - assert_equal:
          actual: actual
          expected: expected
*
⁄˜õŸ d4066fc346209d9d35f4b78c82a1837c
ô
MEcommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/packages.yml
packages:
    - local: ../
*
⁄˜õŸ bb9be3baa0a3f66ef883066ffde6c579
ã	
'Ecommerce_analytics_dbt/dbt_project.yml≥
name: 'Ecommerce_analytics_dbt'
version: '1.0.0'
config-version: 2

profile: 'Ecommerce_analytics_dbt'

vars:
  batch_id: "{{ env_var('DBT_BATCH_ID', 'Batch_01') }}"

model-paths: ["models"]
analysis-paths: ["analyses"]
test-paths: ["tests"]
seed-paths: ["seeds"]
macro-paths: ["macros"]
snapshot-paths: ["snapshots"]

target-path: "target"

clean-targets:
  - "target"
  - "dbt_packages"

models:
  Ecommerce_analytics_dbt:

    # STAGING
    # All staging models are views in DBT_DEV.
    staging:
      +schema: DBT_DEV
      +materialized: view

    # INTERMEDIATE
    # All intermediate models are views in DBT_DEV.
    intermediate:
      +schema: DBT_DEV
      +materialized: view

    # SILVER
    # All Silver models use incremental MERGE.
    silver:
      +schema: SILVER
      +materialized: incremental
      +incremental_strategy: merge

    # GOLD
    # All Gold models are rebuilt as tables.
    gold:
      +schema: GOLD
      +materialized: table

# CUSTOMER SNAPSHOT
snapshots:
  Ecommerce_analytics_dbt:
    customer:
      +target_schema: DBT_SNAPSHOTS
*
⁄˜õŸ 17471c7eb83d30e2c8832ce611434489
ˆ
?Ecommerce_analytics_dbt/models/gold/customer/customer_tests.ymlÜ
version: 2

models:
  - name: dim_customer
    description: "Data quality tests for the Gold customer dimension."

    columns:
      - name: CUSTOMER_KEY
        description: "Customer business key."
        data_tests:
          - not_null
          - unique
*
⁄˜õŸ 59fed5b167126e140bdefa575a717690
º
;Ecommerce_analytics_dbt/models/gold/orders/orders_tests.yml–
version: 2

models:
  - name: fact_orders
    description: "Data quality tests for the Gold order fact."

    columns:
      - name: ORDER_ID
        data_tests:
          - not_null
          - unique

      - name: CUSTOMER_ID
        data_tests:
          - not_null
          - relationships:
              arguments:
                to: ref('dim_customer')
                field: CUSTOMER_ID

  - name: fact_order_items
    description: "Data quality tests for the Gold order item fact."

    columns:
      - name: ORDER_ITEM_ID
        data_tests:
          - not_null
          - unique

      - name: ORDER_ID
        data_tests:
          - not_null
          - relationships:
              arguments:
                to: ref('fact_orders')
                field: ORDER_ID

      - name: PRODUCT_ID
        data_tests:
          - not_null
          - relationships:
              arguments:
                to: ref('dim_product')
                field: PRODUCT_ID
*
⁄˜õŸ 6aac275af8d832d25929cd9de2638359
˝
=Ecommerce_analytics_dbt/models/gold/product/product_tests.ymlè
version: 2

models:
  - name: dim_product
    description: "Data quality tests for the Gold product dimension."

    columns:
      - name: PRODUCT_ID
        description: "Unique product business identifier."
        data_tests:
          - not_null
          - unique
*
⁄˜õŸ da16ae21efd5e6f1f392bc670e5400d3
Ô
AEcommerce_analytics_dbt/models/silver/customer/customer_tests.yml˝
version: 2

models:
  - name: silver_customers
    description: "Data quality tests for accepted Silver customer records."

    columns:
      - name: CUSTOMER_ID
        description: "Unique business identifier for each customer."
        data_tests:
          - not_null
          - unique

      - name: CUSTOMER_NAME
        data_tests:
          - not_null

      - name: REGISTRATION_DATE
        data_tests:
          - not_null

      - name: LAST_UPDATED_AT
        data_tests:
          - not_null
*
⁄˜õŸ 6ba63d4c2bf9280eaff0ffb962511d51
º
=Ecommerce_analytics_dbt/models/silver/orders/orders_tests.ymlŒ
version: 2

models:
  - name: silver_orders
    description: "Data quality tests for accepted Silver orders."

    columns:
      - name: ORDER_ID
        data_tests:
          - not_null
          - unique

      - name: CUSTOMER_ID
        data_tests:
          - not_null

      - name: ORDER_DATE
        data_tests:
          - not_null

      - name: ORDER_STATUS
        data_tests:
          - not_null

      - name: PAYMENT_STATUS
        data_tests:
          - not_null

      - name: PAYMENT_METHOD
        data_tests:
          - not_null

      - name: SHIPPING_CITY
        data_tests:
          - not_null

      - name: SHIPPING_STATE
        data_tests:
          - not_null

      - name: SHIPPING_POSTAL_CODE
        data_tests:
          - not_null

      - name: SHIPPING_FEE
        data_tests:
          - not_null

      - name: DISCOUNT_AMOUNT
        data_tests:
          - not_null

      - name: ORDER_CHANNEL
        data_tests:
          - not_null

      - name: TAX_AMOUNT
        data_tests:
          - not_null

      - name: TOTAL_ORDER_AMOUNT
        data_tests:
          - not_null

      - name: CURRENCY_CODE
        data_tests:
          - not_null

      - name: ORDER_UPDATED_AT
        data_tests:
          - not_null

  - name: silver_order_items
    description: "Data quality tests for accepted Silver order items."

    columns:
      - name: ORDER_ITEM_ID
        data_tests:
          - not_null
          - unique

      - name: ORDER_ID
        data_tests:
          - not_null

      - name: PRODUCT_ID
        data_tests:
          - not_null

      - name: QUANTITY
        data_tests:
          - not_null

      - name: UNIT_PRICE
        data_tests:
          - not_null

      - name: ITEM_DISCOUNT
        data_tests:
          - not_null

      - name: ITEM_TAX
        data_tests:
          - not_null
*
⁄˜õŸ 561f13ef9bb5b186571ea50b336e8faa
£
?Ecommerce_analytics_dbt/models/silver/product/product_tests.yml≥
version: 2

models:
  - name: silver_products
    description: "Data quality tests for accepted Silver product records."

    columns:
      - name: PRODUCT_ID
        description: "Unique product business identifier."
        data_tests:
          - not_null
          - unique

      - name: PRODUCT_NAME
        data_tests:
          - not_null

      - name: CATEGORY
        data_tests:
          - not_null

      - name: COST_PRICE
        data_tests:
          - not_null

      - name: SELLING_PRICE
        data_tests:
          - not_null

      - name: LAUNCH_DATE
        data_tests:
          - not_null

      - name: LAST_UPDATED_AT
        data_tests:
          - not_null
*
⁄˜õŸ f69c4fb55e21f58f6852367620425064
◊
(Ecommerce_analytics_dbt/package-lock.ymlpackages:
- package: dbt-labs/dbt_utils
  name: dbt_utils
  version: 1.4.2
sha1_hash: 324340f91fa6209d83effd377f2cbe828d3bd667
*
⁄˜õŸ 72dd648d5d5690689da44b4daff723ea
ï
$Ecommerce_analytics_dbt/packages.ymlApackages:
  - package: dbt-labs/dbt_utils
    version: ">=1.3.0"
*
⁄˜õŸ 50c661de7811dc9d92e7f882753a2eee
›
GEcommerce_analytics_dbt/dbt_packages/dbt_utils/.github/workflows/ci.ymlÂ# **what?**
# Run tests for dbt-utils against supported adapters

# **why?**
# To ensure that dbt-utils works as expected with all supported adapters

# **when?**
# On every PR, and every push to main and when manually triggered

name: Package Integration Tests

on:
    push:
        branches:
            - main
    pull_request_target:
        types: [opened, reopened, synchronize, labeled]
    workflow_dispatch:


env:
  CI_LABEL: "ci:approve-public-fork-ci"

jobs:
  check-run-approval:
    # Job-level `if` cannot read `env`, so the label is spelled out here.
    if: >-
      github.event.action != 'labeled'
      || (github.event.label.name == 'ci:approve-public-fork-ci'
          && github.event.pull_request.head.repo.full_name != github.repository)
    permissions:
      pull-requests: write
      contents: read
    runs-on: ubuntu-latest
    steps:
      - name: "If the event is to synchronize, remove the label from the PR"
        if: ${{ github.event_name == 'pull_request_target' && (github.event.action == 'synchronize' || github.event.action == 'reopened') && github.event.pull_request.head.repo.full_name != github.repository && contains(github.event.pull_request.labels.*.name, env.CI_LABEL) }}
        run: |
          echo "Synchronizing PR, removing '${{ env.CI_LABEL }}' label"
          gh pr edit ${{ github.event.pull_request.number }} --remove-label ${{ env.CI_LABEL }} --repo ${{ github.repository }}
          msg="All pull request updates require re-approval of CI. No CI will be run."
          echo "::error::$msg"
          exit 1
        env:
          GH_TOKEN: ${{ secrets.GITHUB_TOKEN }}

      - name: "Check that forks have the '${{ env.CI_LABEL }}' label"
        if: ${{ github.event_name == 'pull_request_target' && github.event.pull_request.head.repo.full_name != github.repository && !contains(github.event.pull_request.labels.*.name, env.CI_LABEL) }}
        run: |
          msg="Pull request is from a public fork but does not have the '${{ env.CI_LABEL }}' label. No CI will be run."
          echo "::error::$msg"
          exit 1

  run-tests:
      needs: check-run-approval
      uses: dbt-labs/dbt-package-testing/.github/workflows/run_tox.yml@v2
      with:
        ref: ${{ github.event.pull_request.head.sha }}
        # no need to pass postgres vars in.  We can just use the defaults in the local container
        # redshift
        REDSHIFT_HOST: ${{ vars.REDSHIFT_HOST }}
        REDSHIFT_USER: ${{ vars.REDSHIFT_USER }}
        REDSHIFT_DATABASE: ${{ vars.REDSHIFT_DATABASE }}
        REDSHIFT_SCHEMA: "dbt_utils_integration_tests_redshift_${{ github.run_number }}"
        REDSHIFT_PORT: 5439
        # bigquery
        BIGQUERY_PROJECT: ${{ vars.BIGQUERY_PROJECT }}
        BIGQUERY_SCHEMA: "dbt_utils_integration_tests_bigquery_${{ github.run_number }}"
        # snowflake
        SNOWFLAKE_USER: ${{ vars.SNOWFLAKE_USER }}
        SNOWFLAKE_ROLE: ${{ vars.SNOWFLAKE_ROLE }}
        SNOWFLAKE_DATABASE: ${{ vars.SNOWFLAKE_DATABASE }}
        SNOWFLAKE_WAREHOUSE: ${{ vars.SNOWFLAKE_WAREHOUSE }}
        SNOWFLAKE_SCHEMA: "dbt_utils_integration_tests_snowflake_${{ github.run_number }}"
      secrets:
        DBT_ENV_SECRET_REDSHIFT_PASS: ${{ secrets.REDSHIFT_PASS }}
        BIGQUERY_KEYFILE_JSON: ${{ secrets.BIGQUERY_KEYFILE_JSON }}
        SNOWFLAKE_ACCOUNT: ${{ secrets.SNOWFLAKE_ACCOUNT }}
        DBT_ENV_SECRET_SNOWFLAKE_PRIVATE_KEY: ${{ secrets.SNOWFLAKE_PRIVATE_KEY }}
        DBT_ENV_SECRET_SNOWFLAKE_PRIVATE_KEY_PASSPHRASE: ${{ secrets.SNOWFLAKE_PRIVATE_KEY_PASSPHRASE }}
*
Ÿ˜õŸ 198ccb8d0ad94f647a08caf47429091b
ç
JEcommerce_analytics_dbt/dbt_packages/dbt_utils/.github/workflows/stale.ymlí# **what?**
# For issues that have been open for awhile without activity, label
# them as stale with a warning that they will be closed out. If
# anyone comments to keep the issue open, it will automatically
# remove the stale label and keep it open.

# Stale label rules:
# awaiting_response, more_information_needed -> 90 days
# good_first_issue, help_wanted -> 360 days (a year)
# tech_debt -> 720 (2 years)
# all else defaults -> 180 days (6 months)

# **why?**
# To keep the repo in a clean state from issues that aren't relevant anymore

# **when?**
# Once a day

name: "Close stale issues and PRs"
on:
  schedule:
    - cron: "30 1 * * *"

permissions:
  issues: write
  pull-requests: write

jobs:
  stale:
    uses: dbt-labs/actions/.github/workflows/stale-bot-matrix.yml@main
*
Ÿ˜õŸ 87d70bb613b1dd6873ae07c88f10f667
ä
REcommerce_analytics_dbt/dbt_packages/dbt_utils/.github/workflows/triage-labels.ymlá# **what?**
# When we triage issues, we sometimes need more information from the issue creator.  In
# those cases we remove the `triage` label and add the `awaiting_response` label.  Once we
# receive a response in the form of a comment, we want the `awaiting_response` label removed
# in favor of the `triage` label so we are aware that the issue needs action.

# **why?**
# To help with out team triage issue tracking

# **when?**
# This will run when a comment is added to an issue and that issue has the `awaiting_response` label.

name: Update Triage Label

on: issue_comment

defaults:
  run:
    shell: bash

permissions:
  issues: write

jobs:
  triage_label:
    if: contains(github.event.issue.labels.*.name, 'awaiting_response')
    uses: dbt-labs/actions/.github/workflows/swap-labels.yml@main
    with:
      add_label: "triage"
      remove_label: "awaiting_response"
    secrets: inherit
*
Ÿ˜õŸ a3ef6d169be3c3d443255aa7793cf9a3
 
>Ecommerce_analytics_dbt/dbt_packages/dbt_utils/dbt_project.yml€name: 'dbt_utils'
version: '0.1.0'

require-dbt-version: [">=1.3.0", "<3.0.0"]

config-version: 2

target-path: "target"
clean-targets: ["target", "dbt_modules", "dbt_packages"]
macro-paths: ["macros"]
log-path: "logs"
*
Ÿ˜õŸ 70de1864fe4702e2d22a0d63ba2281a5
î
AEcommerce_analytics_dbt/dbt_packages/dbt_utils/docker-compose.yml¢services:
  postgres:
    image: cimg/postgres:17.5
    environment:
      - POSTGRES_USER=root
      - POSTGRES_DB=dbt_utils_test
    ports:
      - "5432:5432"
*
Ÿ˜õŸ 6c9ac647f34d3c698e6ebd62fecc8522
Å
]Ecommerce_analytics_dbt/dbt_packages/dbt_utils/integration_tests/data/schema_tests/schema.ymlÛversion: 2

seeds:
  - name: data_test_sequential_values
    columns:
      - name: my_even_sequence
        data_tests:
          - dbt_utils.sequential_values:
              interval: 2
          - dbt_utils.sequential_values:
              interval: 2
              group_by_columns: ['col_a']


  - name: data_test_sequential_timestamps
    columns:
      - name: my_timestamp
        data_tests:
          - dbt_utils.sequential_values:
              interval: 1
              datepart: 'hour'
*
Ÿ˜õŸ 1b95179790362c032a05f7ba67164144