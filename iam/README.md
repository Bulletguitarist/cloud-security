# IAM: least privilege
An app only needs to read reports from one bucket.

- `over-permissive.json`: every S3 action on every bucket. A stolen credential could read or delete everything.
- `least-privilege.json`: read objects in one bucket only, which limits the blast radius.
