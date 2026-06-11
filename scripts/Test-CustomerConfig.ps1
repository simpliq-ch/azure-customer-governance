[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string]$Customer
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Read-JsonFile {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path
    )

    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw "Required file not found: $Path"
    }

    Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json
}

function Get-ArrayOrDefault {
    param(
        $Candidate,
        $Default
    )

    $values = @($Candidate)
    if ($null -ne $Candidate -and $values.Count -gt 0) {
        return $values
    }

    return @($Default)
}

function Get-PolicyEffects {
    param(
        [Parameter(Mandatory = $true)]
        $Baseline,

        $CustomerConfig
    )

    $effects = [ordered]@{}

    foreach ($policy in $Baseline.policies.PSObject.Properties) {
        if ($policy.Value.enabled -eq $true) {
            $effects[$policy.Name] = [string]$policy.Value.effect
        }
    }

    if ($null -ne $CustomerConfig.policyOverrides) {
        foreach ($override in $CustomerConfig.policyOverrides.PSObject.Properties) {
            if ($override.Value -is [string]) {
                $effects[$override.Name] = $override.Value
            }
            elseif ($null -ne $override.Value.effect) {
                $effects[$override.Name] = [string]$override.Value.effect
            }
        }
    }

    return $effects
}

$repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$baselinePath = Join-Path (Join-Path $repoRoot 'baseline') 'baseline.config.json'
$customerPath = Join-Path (Join-Path (Join-Path $repoRoot 'customers') $Customer) 'customer.config.json'

$baseline = Read-JsonFile -Path $baselinePath
$customerConfig = Read-JsonFile -Path $customerPath

if ([string]::IsNullOrWhiteSpace($customerConfig.tenantId)) {
    throw "Customer tenantId is required in $customerPath"
}

$enabledSubscriptions = @($customerConfig.subscriptions | Where-Object { $_.enabled -eq $true })
if ($enabledSubscriptions.Count -eq 0) {
    throw "At least one enabled subscription is required in $customerPath"
}

$allowedLocations = Get-ArrayOrDefault -Candidate $customerConfig.overrides.allowedLocations -Default $baseline.allowedLocations
if ($allowedLocations.Count -eq 0) {
    throw "Effective allowedLocations must not be empty."
}

$requiredTags = Get-ArrayOrDefault -Candidate $customerConfig.overrides.requiredTags -Default $baseline.requiredTags
if ($requiredTags.Count -eq 0) {
    throw "Effective requiredTags must not be empty."
}

$defaultLocation = if (-not [string]::IsNullOrWhiteSpace($customerConfig.defaultLocation)) {
    $customerConfig.defaultLocation
}
else {
    $baseline.defaultLocation
}

$enforcementMode = if (-not [string]::IsNullOrWhiteSpace($customerConfig.overrides.enforcementMode)) {
    $customerConfig.overrides.enforcementMode
}
else {
    'DoNotEnforce'
}

$effectiveConfig = [ordered]@{
    customerKey          = $customerConfig.customerKey
    customerName         = $customerConfig.customerName
    tenantId             = $customerConfig.tenantId
    baselineVersion      = $baseline.baselineVersion
    defaultLocation      = $defaultLocation
    allowedLocations     = @($allowedLocations)
    requiredTags         = @($requiredTags)
    enforcementMode      = $enforcementMode
    enabledSubscriptions = @($enabledSubscriptions | ForEach-Object {
            [ordered]@{
                subscriptionName = $_.subscriptionName
                subscriptionId   = $_.subscriptionId
            }
        })
    policyEffects        = Get-PolicyEffects -Baseline $baseline -CustomerConfig $customerConfig
    exemptions           = @($customerConfig.exemptions)
}

Write-Host "Customer configuration is valid: $Customer"
$effectiveConfig | ConvertTo-Json -Depth 10

