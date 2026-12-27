metadata name = 'Episode 1 blocked rule'
metadata description = 'Opens RDP to the internet. The landing zone should refuse it. If this deploys, delete it straight away: the policy is not working.'

param location string = resourceGroup().location

// A separate group, attached to nothing, so a policy gap never exposes the demo VM.
module openRdp 'br/public:avm/res/network/network-security-group:0.5.4' = {
  name: 'open-rdp'
  params: {
    name: 'nsg-ep01-blocked'
    location: location
    securityRules: [
      {
        name: 'allow-rdp-from-internet'
        properties: {
          access: 'Allow'
          direction: 'Inbound'
          priority: 100
          protocol: 'Tcp'
          sourceAddressPrefix: 'Internet'
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '3389'
        }
      }
    ]
  }
}
