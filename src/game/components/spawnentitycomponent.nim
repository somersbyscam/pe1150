import api
import game/components/componentstypes

proc construct(self: SpawnEntityComponent, entity: Entity) {.impl: "spawnentitycomponent_construct".} =
  self.entity = entity
  self.spawnsItem = true
  self.minWaitTime = 6000
  self.maxWaitTime = 12000
  self.spawnTimer = 12000
  self.spawnItem = Item.mEgg
  self.spawnEntity = ""
  self.spawnMethod = ""
  self.spawnEvent = ""

proc initFromDefinition(self: SpawnEntityComponent) {.impl: "spawnentitycomponent_initFromDefinition".} =
  let d = self.entity.description.spawnEntity
  self.minWaitTime = d.minWaitTime *% 20
  self.maxWaitTime = d.maxWaitTime *% 20
  self.spawnTimer = 0
  self.spawnsItem = d.shouldSpawnEntity
  self.spawnItem = d.spawnItem
  self.spawnEntity = d.spawnEntity
  self.spawnSound = GlobalScope.soundEventFromString(d.spawnSound)
  self.spawnMethod = d.spawnMethod
  self.spawnEvent = d.spawnEvent

proc tick(self: SpawnEntityComponent) {.impl: "spawnentitycomponent_tick".} =
  if self.entity.riders.len == 0:
    var timer = self.spawnTimer
    if timer == 0:
      let level = self.entity.getLevel()
      let maxWait = self.maxWaitTime
      let minWait = self.minWaitTime
      var r = 0'u32
      if maxWait -% minWait != 0:
        r = level.getRandom().genrand_int32() mod cast[uint32](maxWait -% minWait)
      timer = cast[int32](cast[uint32](self.minWaitTime) + r)
      self.spawnTimer = timer
    self.spawnTimer = timer -% 1
    let level = self.entity.getLevel()
    if not level.isClientSide() and self.spawnTimer < 1:
      let pos = self.entity.getAttachPos(EntityLocation(1))
      self.entity.playSynchronizedSound(self.spawnSound, pos, -1, false)
      self.spawnEntity()

proc spawnEntity(self: SpawnEntityComponent) {.impl: "spawnentitycomponent_spawnEntity".} =
  let entity = self.entity
  if not self.spawnsItem:
    let level = entity.getLevel()
    let region = self.entity.getRegion()
    var identifier: EntityDefinitionIdentifier
    construct(identifier, "minecraft", self.spawnEntity, self.spawnEvent)
    let summoner = self.entity
    let created = EntityFactory.createEntity(self.spawnMethod, identifier, summoner, summoner.getPos(), summoner.getRotation())
    discard level.addEntity(region, created)
  else:
    discard entity.spawnAtLocation(int32(self.spawnItem.id), 1)

proc addAdditionalSaveData(self: SpawnEntityComponent, tag: CompoundTag) {.impl: "spawnentitycomponent_addAdditionalSaveData".} =
  tag.putInt("SpawnTimer", self.spawnTimer)

proc readAdditionalSaveData(self: SpawnEntityComponent, tag: CompoundTag) {.impl: "spawnentitycomponent_readAdditionalSaveData".} =
  self.spawnTimer = tag.getInt("SpawnTimer")
