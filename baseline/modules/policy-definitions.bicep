targetScope = 'subscription'

@description('Baseline version stored in policy metadata.')
param baselineVersion string

var category = 'MSP Governance'
var allowedLocationsPolicyParameter = format('[parameters(\'{0}\')]', 'allowedLocations')
var requiredTagsPolicyParameter = format('[parameters(\'{0}\')]', 'requiredTags')
var effectPolicyParameter = format('[parameters(\'{0}\')]', 'effect')
var currentTagFieldExpression = format('[concat(\'tags[\', current(\'{0}\'), \']\')]', 'tagName')

resource allowedLocations 'Microsoft.Authorization/policyDefinitions@2021-06-01' = {
  name: 'msp-audit-allowed-locations'
  properties: {
    displayName: 'MSP Audit allowed locations'
    policyType: 'Custom'
    mode: 'Indexed'
    description: 'Audit resources deployed outside approved Azure regions.'
    metadata: {
      category: category
      version: baselineVersion
    }
    parameters: {
      allowedLocations: {
        type: 'Array'
        metadata: {
          displayName: 'Allowed locations'
          description: 'Azure regions approved for resource deployment.'
        }
      }
      effect: {
        type: 'String'
        allowedValues: [
          'Audit'
          'Disabled'
        ]
        defaultValue: 'Audit'
        metadata: {
          displayName: 'Effect'
          description: 'Policy effect.'
        }
      }
    }
    policyRule: {
      if: {
        allOf: [
          {
            field: 'location'
            exists: 'true'
          }
          {
            field: 'location'
            notIn: allowedLocationsPolicyParameter
          }
          {
            field: 'location'
            notEquals: 'global'
          }
        ]
      }
      then: {
        effect: effectPolicyParameter
      }
    }
  }
}

resource requiredTags 'Microsoft.Authorization/policyDefinitions@2021-06-01' = {
  name: 'msp-audit-required-tags'
  properties: {
    displayName: 'MSP Audit required tags'
    policyType: 'Custom'
    mode: 'Indexed'
    description: 'Audit resources missing required business tags.'
    metadata: {
      category: category
      version: baselineVersion
    }
    parameters: {
      requiredTags: {
        type: 'Array'
        metadata: {
          displayName: 'Required tags'
          description: 'Tag names that must be present on resources.'
        }
      }
      effect: {
        type: 'String'
        allowedValues: [
          'Audit'
          'Disabled'
        ]
        defaultValue: 'Audit'
        metadata: {
          displayName: 'Effect'
          description: 'Policy effect.'
        }
      }
    }
    policyRule: {
      if: {
        count: {
          value: requiredTagsPolicyParameter
          name: 'tagName'
          where: {
            field: currentTagFieldExpression
            exists: 'false'
          }
        }
        greater: 0
      }
      then: {
        effect: effectPolicyParameter
      }
    }
  }
}

resource publicIpAddresses 'Microsoft.Authorization/policyDefinitions@2021-06-01' = {
  name: 'msp-audit-public-ip-addresses'
  properties: {
    displayName: 'MSP Audit public IP addresses'
    policyType: 'Custom'
    mode: 'Indexed'
    description: 'Audit public IP address resources.'
    metadata: {
      category: category
      version: baselineVersion
    }
    parameters: {
      effect: {
        type: 'String'
        allowedValues: [
          'Audit'
          'Disabled'
        ]
        defaultValue: 'Audit'
        metadata: {
          displayName: 'Effect'
          description: 'Policy effect.'
        }
      }
    }
    policyRule: {
      if: {
        field: 'type'
        equals: 'Microsoft.Network/publicIPAddresses'
      }
      then: {
        effect: effectPolicyParameter
      }
    }
  }
}

resource nsgOpenManagementPorts 'Microsoft.Authorization/policyDefinitions@2021-06-01' = {
  name: 'msp-audit-nsg-open-management-ports'
  properties: {
    displayName: 'MSP Audit NSG open management ports'
    policyType: 'Custom'
    mode: 'All'
    description: 'Audit NSG rules exposing SSH or RDP from internet sources.'
    metadata: {
      category: category
      version: baselineVersion
    }
    parameters: {
      effect: {
        type: 'String'
        allowedValues: [
          'Audit'
          'Disabled'
        ]
        defaultValue: 'Audit'
        metadata: {
          displayName: 'Effect'
          description: 'Policy effect.'
        }
      }
    }
    policyRule: {
      if: {
        allOf: [
          {
            field: 'type'
            equals: 'Microsoft.Network/networkSecurityGroups/securityRules'
          }
          {
            field: 'Microsoft.Network/networkSecurityGroups/securityRules/access'
            equals: 'Allow'
          }
          {
            field: 'Microsoft.Network/networkSecurityGroups/securityRules/direction'
            equals: 'Inbound'
          }
          {
            anyOf: [
              {
                field: 'Microsoft.Network/networkSecurityGroups/securityRules/destinationPortRange'
                in: [
                  '22'
                  '3389'
                ]
              }
              {
                field: 'Microsoft.Network/networkSecurityGroups/securityRules/destinationPortRanges[*]'
                in: [
                  '22'
                  '3389'
                ]
              }
            ]
          }
          {
            anyOf: [
              {
                field: 'Microsoft.Network/networkSecurityGroups/securityRules/sourceAddressPrefix'
                in: [
                  '*'
                  'Internet'
                ]
              }
              {
                field: 'Microsoft.Network/networkSecurityGroups/securityRules/sourceAddressPrefixes[*]'
                in: [
                  '*'
                  'Internet'
                ]
              }
            ]
          }
        ]
      }
      then: {
        effect: effectPolicyParameter
      }
    }
  }
}

// TODO: Add Storage HTTPS, Key Vault soft delete, and diagnostics audit after verifying built-in policy IDs or adding tested custom definitions.

output policyDefinitionIds object = {
  allowedLocations: allowedLocations.id
  requiredTags: requiredTags.id
  publicIpAudit: publicIpAddresses.id
  nsgOpenManagementPorts: nsgOpenManagementPorts.id
}
