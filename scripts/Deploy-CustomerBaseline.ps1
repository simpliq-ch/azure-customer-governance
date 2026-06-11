[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string]$Customer,

    [switch]$WhatIfOnly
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

if (-not (Get-Command Get-AzContext -ErrorAction SilentlyContinue)) {
    throw "Az.Accounts is required. Install the Az PowerShell module before running this script."
}

if (-not (Get-Command New-AzSubscriptionDeployment -ErrorAction SilentlyContinue)) {
    throw "Az.Resources is required. Install the Az PowerShell module before running this script."
}

$repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$baselinePath = Join-Path (Join-Path $repoRoot 'baseline') 'baseline.config.json'
$templatePath = Join-Path (Join-Path $repoRoot 'baseline') 'main.bicep'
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

$context = Get-AzContext -ErrorAction SilentlyContinue
if ($null -eq $context) {
    throw "Bitte zuerst mit Connect-AzAccount -Tenant $($customerConfig.tenantId) anmelden."
}

$allowedLocations = Get-ArrayOrDefault -Candidate $customerConfig.overrides.allowedLocations -Default $baseline.allowedLocations
$requiredTags = Get-ArrayOrDefault -Candidate $customerConfig.overrides.requiredTags -Default $baseline.requiredTags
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
$policyEffects = Get-PolicyEffects -Baseline $baseline -CustomerConfig $customerConfig

$templateParameters = @{
    location         = $defaultLocation
    baselineVersion  = $baseline.baselineVersion
    allowedLocations = @($allowedLocations)
    requiredTags     = @($requiredTags)
    enforcementMode  = $enforcementMode
    policyEffects    = $policyEffects
}

foreach ($subscription in $enabledSubscriptions) {
    Write-Host "Processing subscription '$($subscription.subscriptionName)' ($($subscription.subscriptionId)) for customer '$($customerConfig.customerName)'."
    Set-AzContext -Tenant $customerConfig.tenantId -SubscriptionId $subscription.subscriptionId | Out-Null

    $deploymentName = 'msp-governance-baseline-{0}-{1}' -f $Customer, (Get-Date -Format 'yyyyMMddHHmmss')
    $deploymentParams = @{
        Name                    = $deploymentName
        Location                = $defaultLocation
        TemplateFile            = $templatePath
        TemplateParameterObject = $templateParameters
    }

    if ($WhatIfOnly.IsPresent) {
        Write-Host "Running What-If deployment '$deploymentName'."
        New-AzSubscriptionDeployment @deploymentParams -WhatIf
    }
    else {
        Write-Host "Running deployment '$deploymentName'."
        New-AzSubscriptionDeployment @deploymentParams
    }
}

