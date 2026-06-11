targetScope = 'subscription'

@description('Policy set definition ID to assign.')
param initiativeId string

@description('Azure region used for policy assignment metadata.')
param location string

@description('Azure regions approved for the customer.')
param allowedLocations array

@description('Business tags required by the baseline.')
param requiredTags array

@description('Effective policy effects merged from baseline and customer overrides.')
param policyEffects object

@allowed([
  'Default'
  'DoNotEnforce'
])
@description('Policy assignment enforcement mode.')
param enforcementMode string = 'DoNotEnforce'

resource assignment 'Microsoft.Authorization/policyAssignments@2022-06-01' = {
  name: 'msp-governance-baseline-assignment'
  location: location
  properties: {
    displayName: 'MSP Governance Baseline'
    description: 'Assignment for the standard MSP Azure governance baseline.'
    policyDefinitionId: initiativeId
    enforcementMode: enforcementMode
    parameters: {
      allowedLocations: {
        value: allowedLocations
      }
      requiredTags: {
        value: requiredTags
      }
      allowedLocationsEffect: {
        value: policyEffects.allowedLocations
      }
      requiredTagsEffect: {
        value: policyEffects.requiredTags
      }
      publicIpAuditEffect: {
        value: policyEffects.publicIpAudit
      }
      nsgOpenManagementPortsEffect: {
        value: policyEffects.nsgOpenManagementPorts
      }
    }
  }
}

output assignmentId string = assignment.id
output assignmentName string = assignment.name

