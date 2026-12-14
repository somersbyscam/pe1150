import api

proc construct(self: var MobSpawnerData, entityType: EntityType, weight: int32, minCount: int32, maxCount: int32, onSpawnHerd: proc (a0: var seq[Mob], a1: var Random) {.closure, raises: [].}, onSelectEntity: proc (a0: var Random): EntityDefinitionIdentifier {.closure, raises: [].}, a6: bool) {.impl: "mobspawnerdata_construct".} =
  self.weight = weight
  construct(self.identifier)
  self.entityType = entityType
  self.minCount = minCount
  self.maxCount = maxCount
  self.unk1c = a6
  self.onSpawnHerd = onSpawnHerd
  self.onSelectEntity = onSelectEntity

proc destruct(self: var MobSpawnerData) {.impl: "mobspawnerdata_destruct".} =
  discard

proc assign(self: var MobSpawnerData, other: MobSpawnerData): MobSpawnerData {.impl: "mobspawnerdata_assign".} =
  self = other
  self

proc construct(self: var MobSpawnerData, other: MobSpawnerData) {.impl: "mobspawnerdata_constructV2".} =
  self = other

proc assign2(self: var MobSpawnerData, other: MobSpawnerData): MobSpawnerData {.impl: "mobspawnerdata_assign2".} =
  self = other
  self
