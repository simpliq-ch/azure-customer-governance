# Policies

The baseline is audit-first. It is intended to show governance findings before enforcing hard controls.

## Default Effects

- `Audit` records non-compliance without blocking deployment.
- `AuditIfNotExists` records missing related resources, such as diagnostic settings, when a matching resource is found.
- `Deny` blocks non-compliant requests and is intentionally not used in the default rollout.
- `DeployIfNotExists` can deploy related resources but requires managed identity and remediation planning. It is not used in the initial baseline.

## Included Baseline Controls

### Required Tags

Audits resources that are missing required business tags. The required tag list comes from the baseline and can be overridden per customer.

### Public IP Audit

Audits public IP address resources so engineers can review internet exposure.

### NSG Open Management Ports

Audits NSG security rules that allow SSH or RDP from broad internet sources.

### Allowed Locations

Audits resources deployed outside approved Azure regions. The baseline allows Swiss regions by default, and customers can extend the list through overrides.

### Storage HTTPS

Baseline control for storage accounts that do not enforce HTTPS-only traffic.

TODO: Verify the preferred Azure built-in policy definition ID or add a custom policy before enabling this control in the active initiative.

### Key Vault Soft Delete

Baseline control for Key Vaults without soft delete enabled.

TODO: Verify the current Azure built-in policy definition ID and whether this control is still required for current Key Vault API behavior before enabling it in the active initiative.

### Diagnostics Audit

Baseline control for resources without diagnostic settings.

TODO: Define the exact resource types and destination requirements, then either add verified built-in policies or customer-specific custom policies. Generic diagnostics audit policies are usually too broad for a first rollout.

## Rollout Guidance

The first rollout should use audit effects and `DoNotEnforce` assignment mode. Review compliance findings with the customer before introducing deny policies or remediation deployments.

