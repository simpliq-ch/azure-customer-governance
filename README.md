# Azure Customer Governance

This repository contains a simple MSP governance baseline for Azure customers. It keeps the standard Azure Policy baseline in one central location and lets each customer define only the values that differ from the standard.

The initial deployment model is manual: an MSP engineer signs in to the customer tenant and runs the PowerShell deployment script. The repository is also structured so a GitHub Actions deployment workflow can be enabled later. Azure Lighthouse Reader access can be used separately for visibility and compliance reporting, but policy deployment is not performed through Lighthouse Reader access.

## Repository Model

- `baseline/` contains the shared Azure Policy baseline.
- `customers/<customer-key>/` contains customer-specific subscriptions, overrides, and exemptions.
- `scripts/` contains validation, deployment, and compliance export helpers.
- `.github/workflows/validate.yml` validates repository changes without Azure sign-in.
- `.github/workflows/deploy-customer.yml.disabled` is an inactive template for future GitHub Actions deployments.

Customer configuration should only contain deviations from the shared baseline. The baseline remains the default source for policy effects, required tags, allowed locations, and deployment behavior.

## Quickstart

Validate the sample customer configuration:

```powershell
./scripts/Test-CustomerConfig.ps1 -Customer simpliq-test
```

Run a subscription deployment What-If:

```powershell
./scripts/Deploy-CustomerBaseline.ps1 -Customer simpliq-test -WhatIfOnly
```

Deploy the baseline:

```powershell
./scripts/Deploy-CustomerBaseline.ps1 -Customer simpliq-test
```

Before deployment, sign in to the customer tenant with `Connect-AzAccount -Tenant <tenantId>`. The deployment script intentionally does not force device code or any other interactive login method.

## Current Policy Scope

The deployable Bicep baseline creates custom policies for allowed locations, required tags, public IP audit, and NSG management port exposure. Storage HTTPS, Key Vault soft delete, and generic diagnostics audit are documented as baseline controls, but their built-in policy definition IDs must be verified before they are added to the active initiative.

