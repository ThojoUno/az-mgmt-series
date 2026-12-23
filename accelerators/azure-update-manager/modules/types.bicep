metadata description = 'Shared types for the Azure Update Manager accelerator.'

@export()
@description('A tag that a machine must carry. Matching is case sensitive.')
type machineTagType = {
  key: string
  value: string
}

@export()
@description('One patch ring: a maintenance schedule plus the policy that attaches machines to it.')
type patchRingType = {
  @description('Short ring name, for example dev or prod. Used in resource names.')
  @minLength(1)
  @maxLength(20)
  name: string

  @description('Recurrence. To follow Patch Tuesday, offset from a Tuesday: "Month Second Tuesday Offset1" is the day after. Do not use "Month Second Wednesday", which falls before Patch Tuesday in months that start on a Wednesday.')
  recurEvery: string

  @description('First start, as yyyy-MM-dd HH:mm. Use a fixed date at least 15 minutes in the future at first deployment.')
  @minLength(16)
  @maxLength(16)
  startDateTime: string

  @description('Window length as HH:mm. Azure allows 01:30 to 03:55 for guest patching.')
  @minLength(5)
  @maxLength(5)
  duration: string

  @description('Windows time zone name, for example Central Standard Time.')
  timeZone: string

  @description('Operating systems this ring patches.')
  operatingSystems: ('Windows' | 'Linux')[]

  @description('Whether machines may reboot during the window.')
  rebootSetting: 'IfRequired' | 'Never' | 'Always'

  @description('Windows update classifications. Defaults to Critical, Security and UpdateRollup.')
  windowsClassifications: (
    | 'Critical'
    | 'Security'
    | 'UpdateRollup'
    | 'FeaturePack'
    | 'ServicePack'
    | 'Definition'
    | 'Tools'
    | 'Updates')[]?

  @description('Linux package classifications. Defaults to Critical and Security.')
  linuxClassifications: ('Critical' | 'Security' | 'Other')[]?

  @description('Only patch machines with these tags. Leave out to patch every machine in the subscription.')
  machineTags: machineTagType[]?

  @description('Whether a machine must match any tag or all tags. Defaults to Any.')
  tagOperator: ('Any' | 'All')?
}

@export()
@description('One subscription to onboard.')
type subscriptionConfigType = {
  subscriptionId: string

  @description('Short workload name used in resource names, for example corp-dev.')
  @minLength(1)
  @maxLength(30)
  name: string

  @description('Patch rings in this subscription.')
  @minLength(1)
  patchRings: patchRingType[]

  @description('Addresses that receive patching alerts.')
  @minLength(1)
  alertEmailAddresses: string[]

  tags: object?
}
