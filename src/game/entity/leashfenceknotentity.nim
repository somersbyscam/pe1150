import api

proc construct(self: LeashFenceKnotEntity, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "leashfenceknotentity_construct".} =
  construct(HangingEntity(self), definitions, identifier)
  self.unkf4 = 0x3c

proc reloadHardcoded(self: LeashFenceKnotEntity, a0: EntityInitializationMethod, a1: VariantParameterList) {.impl: "leashfenceknotentity_reloadHardcoded".} =
  if not self.initialized:
    self.aabb.set(Vec3(x: self.pos.x + -0.1875'f32, y: -0.125'f32 + self.pos.y, z: -0.1875'f32 + self.pos.z), Vec3(x: self.pos.x + 0.1875'f32, y: self.pos.y + 0.375'f32, z: self.pos.z + 0.1875'f32))

proc setDir(self: LeashFenceKnotEntity, dir: int32) {.impl: "leashfenceknotentity_setDir".} =
  discard

proc getWidth(self: LeashFenceKnotEntity): int32 {.impl: "leashfenceknotentity_getWidth".} =
  9

proc getHeight(self: LeashFenceKnotEntity): int32 {.impl: "leashfenceknotentity_getHeight".} =
  9

proc getEyeHeight(self: LeashFenceKnotEntity): float32 {.impl: "leashfenceknotentity_getEyeHeight".} =
  -0.0625

proc dropItem(self: LeashFenceKnotEntity) {.impl: "leashfenceknotentity_dropItem".} =
  discard

proc getShadowRadius(self: LeashFenceKnotEntity): float32 {.impl: "leashfenceknotentity_getShadowRadius".} =
  0

proc getEntityTypeId(self: LeashFenceKnotEntity): int32 {.impl: "leashfenceknotentity_getEntityTypeId".} =
  0x400058

proc isPickable(self: LeashFenceKnotEntity): bool {.impl: "leashfenceknotentity_isPickable".} =
  true

proc shouldRenderAtSqrDistance(self: LeashFenceKnotEntity, distance: float64): bool {.impl: "leashfenceknotentity_shouldRenderAtSqrDistance".} =
  distance < 4096.0

proc addAdditionalSaveData(self: LeashFenceKnotEntity, a0: CompoundTag) {.impl: "leashfenceknotentity_addAdditionalSaveData".} =
  discard

proc readAdditionalSaveData(self: LeashFenceKnotEntity, a0: CompoundTag) {.impl: "leashfenceknotentity_readAdditionalSaveData".} =
  discard

proc remove(self: LeashFenceKnotEntity) {.impl: "leashfenceknotentity_remove".} =
  Entity_remove(self)
  self.removeAnimals(nil)

proc removeAnimals(self: LeashFenceKnotEntity, player: Player) {.impl: "leashfenceknotentity_removeAnimals".} =
  let pos = self.getPos()
  let region = self.getRegion()
  let box = initAABB(pos.x + -7.0'f32, pos.y + -7.0'f32, -7.0'f32 + pos.z, pos.x + 7.0'f32, pos.y + 7.0'f32, pos.z + 7.0'f32)
  let hits = region.getEntities(EntityType(0x100), box, nil)
  var i = 0
  while i < hits[].len:
    let e = hits[][i]
    if e.isLeashed():
      if e.getLeashHolder().id == self.getUniqueID().id:
        if player == nil:
          e.dropLeash(true, false)
        else:
          e.dropLeash(not player.abilities.getBool("instabuild"), false)
    inc i

proc numberofAnimalsAttached(self: LeashFenceKnotEntity): int32 {.impl: "leashfenceknotentity_numberofAnimalsAttached".} =
  let pos = self.getPos()
  let region = self.getRegion()
  let box = initAABB(pos.x + -7.0'f32, pos.y + -7.0'f32, -7.0'f32 + pos.z, pos.x + 7.0'f32, pos.y + 7.0'f32, pos.z + 7.0'f32)
  let hits = region.getEntities(EntityType(0x100), box, nil)
  var i = 0
  while i < hits[].len:
    if hits[][i].isLeashed():
      if hits[][i].getLeashHolder().id == self.getUniqueID().id:
        result += 1
    inc i

proc wouldSurvive(self: LeashFenceKnotEntity, region: BlockSource): bool {.impl: "leashfenceknotentity_wouldSurvive".} =
  region.getBlock(initBlockPos(self.getPos())).hasProperty(BlockProperty(0x80))

proc recalculateBoundingBox(T: typedesc[LeashFenceKnotEntity]) {.impl: "leashfenceknotentity_recalculateBoundingBox".} =
  discard

proc destruct(self: LeashFenceKnotEntity) {.impl: "leashfenceknotentity_destruct".} =
  Entity_destruct(self)
