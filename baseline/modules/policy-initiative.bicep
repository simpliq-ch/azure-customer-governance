targetScope = 'subscription'

@description('Baseline version stored in policy metadata.')
param baselineVersion string

@description('Azure regions approved for the customer.')
param allowedLocations array

@description('Business tags required by the baseline.')
param requiredTags array

@description('Policy definition IDs produced by policy-definitions.bicep.')
param policyDefinitionIds object

@description('Effective policy effects merged from baseline and customer overrides.')
param policyEffects object

var category = 'MSP Governance'
var allowedLocationsInitiativeParameter = format('[parameters(\'{0}\')]', 'allowedLocations')
var requiredTagsInitiativeParameter = format('[parameters(\'{0}\')]', 'requiredTags')
var allowedLocationsEffectInitiativeParameter = format('[parameters(\'{0}\')]', 'allowedLocationsEffect')
var requiredTagsEffectInitiativeParameter = format('[parameters(\'{0}\')]', 'requiredTagsEffect')
var publicIpAuditEffectInitiativeParameter = format('[parameters(\'{0}\')]', 'publicIpAuditEffect')
var nsgOpenManagementPortsEffectInitiativeParameter = format('[parameters(\'{0}\')]', 'nsgOpenManagementPortsEffect')

resource initiative 'Microsoft.Authorization/policySetDefinitions@2021-06-01' = {
  name: 'msp-governance-baseline'
  properties: {
    displayName: 'MSP Governance Baseline'
    policyType: 'Custom'
    description: 'Standard MSP Azure governance baseline.'
    metadata: {
      category: category
      version: baselineVersion
    }
    parameters: {
      allowedLocations: {
        type: 'Array'
        defaultValue: allowedLocations
        metadata: {
          displayName: 'Allowed locations'
          description: 'Azure regions approved for resource deployment.'
        }
      }
      requiredTags: {
        type: 'Array'
        defaultValue: requiredTags
        metadata: {
          displayName: 'Required tags'
          description: 'Tag names that must be present on resources.'
        }
      }
      allowedLocationsEffect: {
        type: 'String'
        allowedValues: [
          'Audit'
          'Disabled'
        ]
        defaultValue: policyEffects.allowedLocations
        metadata: {
          displayName: 'Allowed locations effect'
          description: 'Effect for allowed locations policy.'
        }
      }
      requiredTagsEffect: {
        type: 'String'
        allowedValues: [
          'Audit'
          'Disabled'
        ]
        defaultValue: policyEffects.requiredTags
        metadata: {
          displayName: 'Required tags effect'
          description: 'Effect for required tags policy.'
        }
      }
      publicIpAuditEffect: {
        type: 'String'
        allowedValues: [
          'Audit'
          'Disabled'
        ]
        defaultValue: policyEffects.publicIpAudit
        metadata: {
          displayName: 'Public IP audit effect'
          description: 'Effect for public IP audit policy.'
        }
      }
      nsgOpenManagementPortsEffect: {
        type: 'String'
        allowedValues: [
          'Audit'
          'Disabled'
        ]
        defaultValue: policyEffects.nsgOpenManagementPorts
        metadata: {
          displayName: 'NSG management ports effect'
          description: 'Effect for NSG management port exposure policy.'
        }
      }
    }
    policyDefinitions: [
      {
        policyDefinitionReferenceId: 'msp-audit-allowed-locations'
        policyDefinitionId: policyDefinitionIds.allowedLocations
        parameters: {
          allowedLocations: {
            value: allowedLocationsInitiativeParameter
          }
          effect: {
            value: allowedLocationsEffectInitiativeParameter
          }
        }
      }
      {
        policyDefinitionReferenceId: 'msp-audit-required-tags'
        policyDefinitionId: policyDefinitionIds.requiredTags
        parameters: {
          requiredTags: {
            value: requiredTagsInitiativeParameter
          }
          effect: {
            value: requiredTagsEffectInitiativeParameter
          }
        }
      }
      {
        policyDefinitionReferenceId: 'msp-audit-public-ip-addresses'
        policyDefinitionId: policyDefinitionIds.publicIpAudit
        parameters: {
          effect: {
            value: publicIpAuditEffectInitiativeParameter
          }
        }
      }
      {
        policyDefinitionReferenceId: 'msp-audit-nsg-open-management-ports'
        policyDefinitionId: policyDefinitionIds.nsgOpenManagementPorts
        parameters: {
          effect: {
            value: nsgOpenManagementPortsEffectInitiativeParameter
          }
        }
      }
    ]
  }
}

// TODO: Add Storage HTTPS, Key Vault soft delete, and diagnostics audit references after policy IDs are verified.

output initiativeId string = initiative.id
output initiativeName string = initiative.name
