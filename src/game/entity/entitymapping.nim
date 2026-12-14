import api

proc construct(self: var EntityMapping, primaryName: string, alternateName: string) {.impl: "entitymapping_construct".} =
  self.namespace = "minecraft"
  self.primaryName = primaryName
  self.alternateName = alternateName

proc getMappingName(self: EntityMapping, rules: EntityTypeNamespaceRules): string {.impl: "entitymapping_getMappingName".} =
  if int32(rules) == 1:
    return self.namespace & ":" & self.primaryName
  self.primaryName

proc construct(self: var EntityMapping, namespace: string, primaryName: string, alternateName: string) {.impl: "entitymapping_constructV2".} =
  self.namespace = namespace
  self.primaryName = primaryName
  self.alternateName = alternateName

proc construct(self: var EntityMapping, other: EntityMapping) {.impl: "entitymapping_constructV3".} =
  self.namespace = other.namespace
  self.primaryName = other.primaryName
  self.alternateName = other.alternateName
