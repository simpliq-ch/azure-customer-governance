[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string]$Customer,

    [string]$OutputPath = './policy-compliance.csv'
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

if (-not (Get-Command Get-AzContext -ErrorAction SilentlyContinue)) {
    throw "Az.Accounts is required. Install the Az PowerShell module before running this script."
}

if (-not (Get-Command Get-AzPolicyState -ErrorAction SilentlyContinue)) {
    throw "Az.PolicyInsights is required. Install it with: Install-Module Az.PolicyInsights"
}

$repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$customerPath = Join-Path (Join-Path (Join-Path $repoRoot 'customers') $Customer) 'customer.config.json'
$customerConfig = Read-JsonFile -Path $customerPath

$enabledSubscriptions = @($customerConfig.subscriptions | Where-Object { $_.enabled -eq $true })
if ($enabledSubscriptions.Count -eq 0) {
    throw "At least one enabled subscription is required in $customerPath"
}

$context = Get-AzContext -ErrorAction SilentlyContinue
if ($null -eq $context) {
    throw "Bitte zuerst mit Connect-AzAccount -Tenant $($customerConfig.tenantId) anmelden."
}

$rows = foreach ($subscription in $enabledSubscriptions) {
    Write-Host "Exporting non-compliant policy states from '$($subscription.subscriptionName)' ($($subscription.subscriptionId))."
    Set-AzContext -Tenant $customerConfig.tenantId -SubscriptionId $subscription.subscriptionId | Out-Null

    $states = Get-AzPolicyState -Filter "ComplianceState eq 'NonCompliant'"
    foreach ($state in $states) {
        [pscustomobject]@{
            CustomerName         = $customerConfig.customerName
            SubscriptionName     = $subscription.subscriptionName
            SubscriptionId       = $subscription.subscriptionId
            ResourceId           = $state.ResourceId
            PolicyAssignmentName = $state.PolicyAssignmentName
            PolicyDefinitionName = $state.PolicyDefinitionName
            ComplianceState      = $state.ComplianceState
            Timestamp            = (Get-Date).ToString('o')
        }
    }
}

$resolvedOutputPath = if ([System.IO.Path]::IsPathRooted($OutputPath)) {
    $OutputPath
}
else {
    Join-Path (Get-Location) $OutputPath
}

$outputDirectory = Split-Path -Parent $resolvedOutputPath
if (-not [string]::IsNullOrWhiteSpace($outputDirectory) -and -not (Test-Path -LiteralPath $outputDirectory)) {
    New-Item -ItemType Directory -Path $outputDirectory | Out-Null
}

$rows | Export-Csv -LiteralPath $resolvedOutputPath -NoTypeInformation -Encoding UTF8
Write-Host "Exported policy compliance to $resolvedOutputPath"

