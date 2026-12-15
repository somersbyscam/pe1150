import api

proc construct(self: SpawnData) {.impl: "spawndata_construct".} =
  self.weight = -128
  self.entityType = 0x130c
  self.tag = nil

proc construct(self: SpawnData, tag: CompoundTag) {.impl: "spawndata_constructV2".} =
  self.weight = tag.getInt("Weight")
  self.entityType = tag.getInt("Type")
  self.tag = nil
  let properties = tag.getCompound("Properties")
  if properties != nil:
    self.tag = properties.clone()

proc construct(self: SpawnData, weight: int32, entityType: EntityType) {.impl: "spawndata_constructV3".} =
  self.weight = weight
  self.entityType = int32(entityType)
  self.tag = nil

proc construct(self: SpawnData, other: SpawnData) {.impl: "spawndata_constructV4".} =
  self.weight = other.weight
  self.entityType = other.entityType
  self.tag = nil
  if other.tag != nil:
    self.tag = CompoundTag(other.tag.copy())

proc save(self: SpawnData): CompoundTag {.impl: "spawndata_save".} =
  result = newCompoundTag()
  if self.tag == nil:
    result.put("Properties", newCompoundTag())
  else:
    result.put("Properties", self.tag.copy())
  result.putInt("Type", self.entityType)
  result.putInt("Weight", self.weight)

proc destruct(self: SpawnData) {.impl: "spawndata_destruct".} = discard
