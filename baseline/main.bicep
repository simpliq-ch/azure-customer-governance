targetScope = 'subscription'

@description('Azure region used for deployment metadata and policy assignment location.')
param location string

@description('Baseline version from baseline.config.json.')
param baselineVersion string

@description('Azure regions approved for the customer.')
param allowedLocations array

@description('Business tags required by the baseline.')
param requiredTags array

@allowed([
  'Default'
  'DoNotEnforce'
])
@description('Policy assignment enforcement mode.')
param enforcementMode string = 'DoNotEnforce'

@description('Effective policy effects merged from baseline and customer overrides.')
param policyEffects object

module definitions 'modules/policy-definitions.bicep' = {
  name: 'msp-policy-definitions-${uniqueString(subscription().id)}'
  params: {
    baselineVersion: baselineVersion
  }
}

module initiative 'modules/policy-initiative.bicep' = {
  name: 'msp-policy-initiative-${uniqueString(subscription().id)}'
  params: {
    baselineVersion: baselineVersion
    allowedLocations: allowedLocations
    requiredTags: requiredTags
    policyDefinitionIds: definitions.outputs.policyDefinitionIds
    policyEffects: policyEffects
  }
}

module assignment 'modules/policy-assignment.bicep' = {
  name: 'msp-policy-assignment-${uniqueString(subscription().id)}'
  params: {
    initiativeId: initiative.outputs.initiativeId
    location: location
    allowedLocations: allowedLocations
    requiredTags: requiredTags
    policyEffects: policyEffects
    enforcementMode: enforcementMode
  }
}

output baselineVersion string = baselineVersion
output initiativeName string = initiative.outputs.initiativeName
output assignmentName string = assignment.outputs.assignmentName

