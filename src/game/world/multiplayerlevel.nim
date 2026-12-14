import api

proc construct(self: MultiPlayerLevel, soundPlayer: SoundPlayer, levelName: string, settings: LevelSettings, eventing: MinecraftEventing, resourcePackManager: ResourcePackManager, structureManager: var StructureManager) {.impl: "multiplayerlevel_construct".} =
  construct(Level(self), soundPlayer, nil, levelName, settings, true, eventing, resourcePackManager, structureManager)
  self.ownedEntities = @[]

proc destruct(self: MultiPlayerLevel) {.impl: "multiplayerlevel_destruct".} =
  for e in self.ownedEntities:
    self.levelCleanupQueueEntityRemoval(e, false)
  self.ownedEntities.setLen(0)
  Level_destruct(self)

proc tick(self: MultiPlayerLevel) {.impl: "multiplayerlevel_tick".} =
  Level_tick(self)
  if self.getGameRules().getBool(GameRules.DO_DAYLIGHT_CYCLE):
    self.setTime(self.getTime() +% 1)

proc addEntity(self: MultiPlayerLevel, region: BlockSource, entity: Entity): Entity {.impl: "multiplayerlevel_addEntity".} =
  let id = entity.getUniqueID()
  let runtimeId = self.getNextRuntimeID()
  self.putEntity(region, id, runtimeId, entity)

proc putEntity(self: MultiPlayerLevel, region: BlockSource, id: EntityUniqueID, entity: Entity): Entity {.impl: "multiplayerlevel_putEntity".} =
  let runtimeId = self.getNextRuntimeID()
  self.putEntity(region, id, runtimeId, entity)

proc putEntity(self: MultiPlayerLevel, region: BlockSource, id: EntityUniqueID, runtimeId: EntityRuntimeID, entity: Entity): Entity {.impl: "multiplayerlevel_putEntityV2".} =
  entity.level = region.getLevel2()
  entity.setRegion(region)
  let old = self.takeEntity(id)
  if not old.isNil:
    self.queueEntityRemoval(old, false)
  entity.setUniqueID(id)
  entity.setRuntimeID(runtimeId)
  if entity.isGlobal():
    self.getGlobalEntities().add unowned(entity)
  let dim = region.getDimension2()
  self.runtimeIdMap.emplace(entity.getRuntimeID(), entity.getUniqueID())
  dim.getEntityIdMap()[].emplace(entity.getUniqueID(), unowned(entity))
  self.ownedEntities.add entity
  entity.added = true
  entity.initialized = true
  entity.initMethod = EntityInitializationMethod(5)
  entity.reload()
  entity

proc disconnect(self: MultiPlayerLevel) {.impl: "multiplayerlevel_disconnect".} =
  discard

proc directTickEntities(self: MultiPlayerLevel, region: BlockSource) {.impl: "multiplayerlevel_directTickEntities".} =
  for e in region.getDimensionConst().getEntityIdMapConst()[].values:
    if not e.isNil and not e.isRemoved() and not e.isGlobal():
      discard e.tick(region)

proc takeEntity(self: MultiPlayerLevel, id: EntityUniqueID): Entity {.impl: "multiplayerlevel_takeEntity".} =
  let e = self.fetchEntity(id, true)
  if not e.isNil:
    if not e.isRemoved():
      e.remove()
    let at = self.ownedEntities.find(e)
    if at >= 0:
      self.ownedEntities[at] = self.ownedEntities[^1]
      self.ownedEntities.setLen(self.ownedEntities.len - 1)
      return e
  nil

proc borrowEntity(self: MultiPlayerLevel, id: EntityUniqueID, chunk: LevelChunk): Entity {.impl: "multiplayerlevel_borrowEntity".} =
  let e = self.fetchEntity(id, true)
  if not e.isNil:
    let at = self.ownedEntities.find(e)
    if at >= 0:
      self.ownedEntities[at] = self.ownedEntities[^1]
      self.ownedEntities.setLen(self.ownedEntities.len - 1)
      return e
  nil
