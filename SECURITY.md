# Security & Repository Hygiene

This repository documents a real AWS architecture build (`CloudShop`). To keep the public repo safe while preserving authenticity:

## Never Commit
- AWS access keys, secret keys, or session tokens (`~/.aws/credentials`)
- Database passwords or raw `aws secretsmanager get-secret-value` output
- Private SSH keys (`*.pem`, `*.key`) or `.env` files
- Unredacted AWS account IDs or billing statements
- Third-party course/lab text (`guide.md` is excluded via `.gitignore`)

## Before Every Push
Run a quick check on staged changes:
```bash
git diff --cached | grep -iE "(AKIA|ASIA|aws_secret_access_key|DB_PASS=.+)" || echo "Clean"
```

## Screenshot Redaction Checklist
Before committing any image to `docs/screenshots/`, blur or crop:
- 12-digit AWS account ID (top-right console menu, ARNs, IAM sign-in URLs)
- Personal email addresses, phone numbers, or billing card details
- Secret Manager secret values or connection passwords
- Access key IDs or MFA QR codes
