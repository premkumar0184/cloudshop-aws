# Analytics Pipeline (`analytics/`)

Step #9 streams application/order events into S3 for serverless SQL analytics.

## Planned Layout
- `athena-queries/` — Saved Athena SQL queries for revenue, product views, and order funnel analysis

## Flow
`Application / Events` → `Kinesis Data Firehose` → `S3 (cloudshop-analytics-*)` → `AWS Glue Data Catalog` → `Amazon Athena`
