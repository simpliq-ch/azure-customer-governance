# Customer Onboarding

Use this process when adding a new customer.

1. Create a customer folder.

```powershell
New-Item -ItemType Directory -Path ./customers/<customer-key>
```

2. Copy the template.

```powershell
Copy-Item ./customers/customer-template/customer.config.json ./customers/<customer-key>/customer.config.json
```

3. Fill in customer metadata.

Update `customerName`, `tenantId`, and the `subscriptions` array.

4. Define only deviations from the baseline.

Use `overrides` for customer-specific allowed locations, required tags, default location, or enforcement mode. Use `policyOverrides` only when a policy effect differs from the baseline.

5. Validate the configuration.

```powershell
./scripts/Test-CustomerConfig.ps1 -Customer <customer-key>
```

6. Run What-If.

```powershell
./scripts/Deploy-CustomerBaseline.ps1 -Customer <customer-key> -WhatIfOnly
```

7. Deploy.

```powershell
./scripts/Deploy-CustomerBaseline.ps1 -Customer <customer-key>
```

Keep customer files small. Do not copy the full baseline into each customer folder.

