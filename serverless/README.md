# Serverless Event-Driven Order Pipeline (`serverless/`)

Step #7 decouples order processing from the EC2 web tier using managed AWS messaging and orchestration.

## Planned Layout
- `lambdas/` — Order processor and fulfillment Lambda handlers (using `policies/iam/lambda-trust-policy.json`)
- `step-functions/` — Order workflow Amazon States Language (ASL) JSON definitions
- `api-gateway/` — REST/HTTP API configuration and route documentation

## Flow
`API Gateway` → `SQS Order Queue` (+ DLQ) → `Lambda` → `Step Functions` → `SNS Notifications`
