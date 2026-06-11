# Architecture

This repository is designed as a single MSP governance repository for multiple Azure customers.

## Goals

- One repository for all customers.
- One central baseline in `baseline/`.
- Customer folders contain only subscriptions, overrides, and exemptions.
- Manual deployment by MSP engineers today.
- GitHub Actions deployment can be enabled later.
- Azure Lighthouse Reader access is used only for compliance visibility and reporting.

## Flow

```text
+-------------------------------+
| MSP Governance Repository      |
|                               |
|  baseline/                    |
|  - policy definitions         |
|  - policy initiative          |
|  - policy assignment          |
|                               |
|  customers/                   |
|  - customer config            |
|  - overrides                  |
|  - exemptions                 |
+---------------+---------------+
                |
                | Manual PowerShell deployment
                v
+---------------+---------------+
| Customer Tenant               |
|                               |
|  Enabled subscriptions        |
|  receive baseline assignment  |
+---------------+---------------+
                |
                | Compliance visibility
                v
+---------------+---------------+
| MSP Reporting                 |
| Azure Lighthouse Reader       |
| or direct customer context    |
+-------------------------------+
```

## Deployment Model

MSP engineers sign in directly to the customer tenant and run the deployment script from this repository. The script reads the central baseline, merges customer overrides, and deploys the Bicep template to each enabled subscription.

Future GitHub Actions deployments should use workload identity federation or OIDC per customer. Secrets or customer credentials must not be stored in the repository.

## Customer Model

Each customer folder contains a `customer.config.json` file. The file should define:

- Customer metadata.
- Tenant ID.
- Enabled subscriptions.
- Overrides for allowed locations, required tags, enforcement mode, or policy effects.
- Exemptions, when needed.

The customer config should not duplicate the full baseline.

