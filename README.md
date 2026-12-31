# Cloud Security Fundamentals

A hands-on study of cloud security: theory, a least-privilege IAM example, and Terraform misconfigurations found and fixed with Checkov.

## Shared responsibility
```mermaid
flowchart TB
  C["Customer: data, identities, access, configuration"] --> P["Provider: hardware, data centres, virtualisation"]
```
The split moves with the service model (IaaS, PaaS, SaaS). Data and access always stay with the customer.

## CIA triad
| Principle | Example controls |
|---|---|
| Confidentiality | Encryption, IAM, MFA |
| Integrity | Versioning, hashing, audit logs |
| Availability | Backups, multi-AZ, DDoS protection |

## Common threats
| Threat | Mitigation |
|---|---|
| Public storage | Block public access |
| Leaked access keys | Secret scanning, temporary credentials |
| Over-broad roles | Least privilege |
| SSRF to metadata service | Require IMDSv2 |

## Repo layout
- `iam/` over-permissive vs least-privilege policy
- `terraform/insecure/` deliberately vulnerable (**never apply**)
- `terraform/secure/` hardened version
- `docs/` compliance mapping
- `.github/workflows/` Checkov and Gitleaks in CI

## Run locally
```bash
pip install checkov
checkov -d terraform/insecure
checkov -d terraform/secure
```
No AWS account is needed; this is static analysis only.

## Scan results (Checkov, local run)
| Folder | Passed | Failed | Skipped |
|---|---|---|---|
| insecure | 9 | 14 | 0 |
| secure | 18 | 0 | 5 (reasons in code) |

Results can change with newer Checkov versions.
