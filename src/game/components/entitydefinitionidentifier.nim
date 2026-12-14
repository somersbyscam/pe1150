import api
import std/strutils
import game/components/componentstypes

proc subLen(full: string, start: int, n: uint32): string =
  let stop = if uint64(n) >= uint64(full.len - start): full.len else: start + int(n)
  full[start ..< stop]

proc parseFullName(self: var EntityDefinitionIdentifier, full: string) =
  let sepPos = full.find(EntityDefinitionIdentifier.NAMESPACE_SEPARATOR)
  let beginPos = full.find(EntityDefinitionIdentifier.EVENT_BEGIN)
  let endPos = full.find(EntityDefinitionIdentifier.EVENT_END)
  if sepPos == -1:
    self.namespace = "ERROR"
  else:
    self.namespace = full[0 ..< sepPos]
  let start = sepPos + 1
  if beginPos == -1 or endPos == -1:
    doAssert start <= full.len
    self.identifier = full[start .. ^1]
  else:
    doAssert start <= full.len
    self.identifier = subLen(full, start, cast[uint32](int32(beginPos - sepPos - 1)))
    let start2 = beginPos + 1
    doAssert start2 <= full.len
    self.initEvent = subLen(full, start2, cast[uint32](int32(endPos - beginPos - 1)))

proc getCanonicalName(self: EntityDefinitionIdentifier): string {.impl: "entitydefinitionidentifier_getCanonicalName".} =
  self.namespace & EntityDefinitionIdentifier.NAMESPACE_SEPARATOR & self.identifier

proc construct(self: var EntityDefinitionIdentifier) {.impl: "entitydefinitionidentifier_construct".} =
  self.namespace = ""
  self.identifier = ""
  self.initEvent = ""

proc construct(self: var EntityDefinitionIdentifier, namespace: string, identifier: string, initEvent: string) {.impl: "entitydefinitionidentifier_constructV2".} =
  self.namespace = namespace
  self.identifier = identifier
  self.initEvent = initEvent

proc construct(self: var EntityDefinitionIdentifier, other: EntityDefinitionIdentifier) {.impl: "entitydefinitionidentifier_constructV3".} =
  self.namespace = other.namespace
  self.identifier = other.identifier
  self.initEvent = other.initEvent

proc construct2(self: var EntityDefinitionIdentifier, other: var EntityDefinitionIdentifier) {.impl: "entitydefinitionidentifier_construct2".} =
  self.namespace = move(other.namespace)
  self.identifier = move(other.identifier)
  self.initEvent = move(other.initEvent)

proc construct(self: var EntityDefinitionIdentifier, fullName: cstring) {.impl: "entitydefinitionidentifier_constructV4".} =
  self.parseFullName($fullName)

proc construct(self: var EntityDefinitionIdentifier, fullName: string) {.impl: "entitydefinitionidentifier_constructV5".} =
  self.parseFullName(fullName)

proc construct(self: var EntityDefinitionIdentifier, entityType: EntityType) {.impl: "entitydefinitionidentifier_constructV6".} =
  self.namespace = "minecraft"
  self.identifier = GlobalScope.entityTypeIdWithoutCategories(entityType, EntityTypeNamespaceRules(0))

proc assign(self: var EntityDefinitionIdentifier, other: EntityDefinitionIdentifier): var EntityDefinitionIdentifier {.impl: "entitydefinitionidentifier_assign".} =
  self.namespace = other.namespace
  self.identifier = other.identifier
  self.initEvent = other.initEvent
  self

proc `==`(self: EntityDefinitionIdentifier, other: EntityDefinitionIdentifier): bool {.impl: "entitydefinitionidentifier_operator".} = self.getFullName() == other.getFullName()

proc getFullName(self: EntityDefinitionIdentifier): string {.impl: "entitydefinitionidentifier_getFullName".} =
  self.namespace & EntityDefinitionIdentifier.NAMESPACE_SEPARATOR & self.identifier & EntityDefinitionIdentifier.EVENT_BEGIN & self.initEvent & EntityDefinitionIdentifier.EVENT_END
