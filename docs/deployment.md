# Deployment

This guide describes the initial manual deployment process for MSP engineers.

## Prerequisites

- PowerShell 7 or Windows PowerShell 5.1.
- Az PowerShell modules:
  - `Az.Accounts`
  - `Az.Resources`
  - `Az.PolicyInsights` for compliance export only.
- Azure Bicep support through Az PowerShell or Azure CLI.
- Sufficient permissions in the customer tenant and target subscriptions to create policy definitions, initiatives, and assignments.

## Steps

1. Clone the repository.

```powershell
git clone https://github.com/simpliq-ch/azure-customer-governance.git
cd azure-customer-governance
```

2. Validate the customer configuration.

```powershell
./scripts/Test-CustomerConfig.ps1 -Customer simpliq-test
```

3. Sign in to the customer tenant.

```powershell
Connect-AzAccount -Tenant <tenantId>
```

4. Run a What-If deployment.

```powershell
./scripts/Deploy-CustomerBaseline.ps1 -Customer simpliq-test -WhatIfOnly
```

5. Deploy the baseline.

```powershell
./scripts/Deploy-CustomerBaseline.ps1 -Customer simpliq-test
```

6. Export non-compliant policy states.

```powershell
./scripts/Export-PolicyCompliance.ps1 -Customer simpliq-test -OutputPath ./policy-compliance.csv
```

## Notes

The deployment script checks for an existing Azure context and does not start an Azure login flow. If no context exists, it prints the tenant-specific `Connect-AzAccount` command to run first.

The initial assignment should use `DoNotEnforce` unless the customer has explicitly approved enforcement. The default baseline effects are audit-oriented and do not contain hard deny policies.

