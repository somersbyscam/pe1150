import api

proc construct(self: ZombieVillager, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "zombievillager_construct".} =
  construct(Zombie(self), definitions, identifier)
  self.unkfa0 = 0
  self.spawnedFromVillage = false
  self.categories = self.categories or 0x4004
  self.setZombieType(ZombieZombieType.Villager)
  self.unke78 = 1.2'f32

proc getEntityTypeId(self: ZombieVillager): int32 {.impl: "zombievillager_getEntityTypeId".} =
  0x30b2c

proc addAdditionalSaveData(self: ZombieVillager, tag: CompoundTag) {.impl: "zombievillager_addAdditionalSaveData".} =
  HumanoidMonster_addAdditionalSaveData(self, tag)
  tag.putBoolean("SpawnedFromVillage", self.spawnedFromVillage)

proc readAdditionalSaveData(self: ZombieVillager, tag: CompoundTag) {.impl: "zombievillager_readAdditionalSaveData".} =
  HumanoidMonster_readAdditionalSaveData(self, tag)
  if tag.getBoolean("SpawnedFromVillage"):
    self.spawnedFromVillage = true

proc setSpawnedFromVillage(self: ZombieVillager) {.impl: "zombievillager_setSpawnedFromVillage".} =
  self.spawnedFromVillage = true

proc isConverting(self: ZombieVillager): bool {.impl: "zombievillager_isConverting".} =
  self.description[].hasComponent("minecraft:transformation")

proc handleEntityEvent(self: ZombieVillager, event: EntityEvent, data: int32) {.impl: "zombievillager_handleEntityEvent".} =
  if int32(event) == 0x10:
    let p = self.getPos()
    self.playSynchronizedSound(LevelSoundEvent(0x35), Vec3(x: p.x + 0.5'f32, y: p.y + 0.5'f32, z: 0.5'f32 + p.z), -1, false)
  else:
    Mob_handleEntityEvent(self, event, data)

proc setProfession(self: ZombieVillager, profession: Profession) {.impl: "zombievillager_setProfession".} =
  self.setVariant(int32(profession))

proc getProfession(self: ZombieVillager): Profession {.impl: "zombievillager_getProfession".} =
  Profession(self.getVariant())

proc destruct(self: ZombieVillager) {.impl: "zombievillager_destruct".} =
  Mob_destruct(self)
