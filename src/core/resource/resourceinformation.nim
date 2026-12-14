import api

proc destruct(self: var ResourceInformation) {.impl: "resourceinformation_destruct".} =
  discard

proc construct(self: var ResourceInformation, other: ResourceInformation) {.impl: "resourceinformation_construct".} =
  self = other

proc StringFromResourceType(T: typedesc[ResourceInformation], resourceType: ResourceInformationResourceType): string {.impl: "resourceinformation_StringFromResourceType".} =
  let i = int32(resourceType)
  if i < 0 or i > 6:
    ResourceInformation.sResourceTypeNames[0]
  else:
    ResourceInformation.sResourceTypeNames[i]

proc ResourceTypeFromString(T: typedesc[ResourceInformation], name: string): ResourceInformationResourceType {.impl: "resourceinformation_ResourceTypeFromString".} =
  for i in 0 ..< 7:
    if ResourceInformation.sResourceTypeNames[i] == name:
      return ResourceInformationResourceType(i)
  ResourceInformationResourceType(0)

proc construct(self: var ResourceInformation, description: string, version: SemVersion, uuid: MceUUID, resourceType: string, entry: string) {.impl: "resourceinformation_constructV2".} =
  self.description = description
  self.version = version
  self.uuid = uuid
  self.resourceType = ResourceInformation.ResourceTypeFromString(resourceType)
  self.entry = entry

proc construct(self: var ResourceInformation, description: string, version: SemVersion, uuid: MceUUID, resourceType: ResourceInformationResourceType, entry: string) {.impl: "resourceinformation_constructV3".} =
  self.description = description
  self.version = version
  self.uuid = uuid
  self.resourceType = resourceType
  self.entry = entry

proc satisfies(self: ResourceInformation, identity: PackIdVersion): bool {.impl: "resourceinformation_satisfies".} =
  if self.uuid.hi == identity.id.hi and self.uuid.lo == identity.id.lo:
    self.version.satisfies(identity.version)
  else:
    false
