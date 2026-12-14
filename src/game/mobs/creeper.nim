import api

proc markDirty(d: var SynchedEntityData, id: uint16) {.inline, raises: [].} =
  if id < d.minDirty: d.minDirty = id
  if id > d.maxDirty: d.maxDirty = id

proc defineData(self: Entity, id: uint16, v: int8) {.raises: [].} =
  if self.entityData.find(id) == nil:
    self.entityData.resizeToContain(id)
    self.entityData.items[id] = DataItemInt8(kind: DataItemType.Byte, id: id, dirty: true, data: v)
    markDirty(self.entityData, id)

proc setData(self: Entity, id: uint16, v: int8) {.raises: [].} =
  let item = self.entityData.get(id)
  if item.kind == DataItemType.Byte and DataItemInt8(item).data != v:
    DataItemInt8(item).data = v
    item.dirty = true
    markDirty(self.entityData, item.id)

proc construct(self: Creeper, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "creeper_construct".} =
  construct(Monster(self), definitions, identifier)
  self.unkf4 = 0x18
  self.defineData(0x15, -1'i8)
  self.defineData(0x13, 0'i8)
  self.defineData(0x14, 0'i8)
  self.unke78 = 1.8'f32

proc normalTick(self: Creeper) {.impl: "creeper_normalTick".} =
  if self.isAlive():
    if not self.getLevel().isClientSide():
      let swell = self.entityData.getInt8(0x13)
      self.setData(0x14, swell)
      if self.isIgnited():
        self.setData(0x15, 1'i8)
      let sum = int32(self.entityData.getInt8(0x15)) + int32(swell)
      var next = if sum < 1: 0'i8 else: cast[int8](sum and 0xff)
      if sum >= 0x1f:
        next = 30
      self.setData(0x13, next)
    if self.entityData.getInt8(0x15) > 0 and self.entityData.getInt8(0x14) == 0:
      self.playSynchronizedSound(LevelSoundEvent(0x30), self.getAttachPos(EntityLocation(3)), -1, false)
  Monster_normalTick(self)

proc getSwell(self: Creeper): int32 {.impl: "creeper_getSwell".} =
  int32(self.entityData.getInt8(0x13))

proc setOldSwell(self: Creeper, swell: int32) {.impl: "creeper_setOldSwell".} =
  self.setData(0x14, cast[int8](swell and 0xff))

proc setSwellDir(self: Creeper, dir: int32) {.impl: "creeper_setSwellDir".} =
  self.setData(0x15, cast[int8](dir and 0xff))

proc getSwellDir(self: Creeper): int32 {.impl: "creeper_getSwellDir".} =
  int32(self.entityData.getInt8(0x15))

proc setSwell(self: Creeper, swell: int32) {.impl: "creeper_setSwell".} =
  self.setData(0x13, cast[int8](swell and 0xff))

proc getOldSwell(self: Creeper): int32 {.impl: "creeper_getOldSwell".} =
  int32(self.entityData.getInt8(0x14))

proc getSwelling(self: Creeper, a: float32): float32 {.impl: "creeper_getSwelling".} =
  if self.explodeComponent == nil:
    let swell = int32(self.entityData.getInt8(0x13))
    let old = int32(self.entityData.getInt8(0x14))
    (float32(swell - old) * a + float32(old)) * 0.0357142873108387'f32
  else:
    let fuse = self.explodeComponent[].getFuse()
    let maxFuse = self.explodeComponent[].getMaxFuse()
    1.0'f32 - float32(fuse) / float32(maxFuse)

proc getEntityTypeId(self: Creeper): int32 {.impl: "creeper_getEntityTypeId".} =
  0xb21

proc die(self: Creeper, source: EntityDamageSource) {.impl: "creeper_die".} =
  Mob_die(self, source)
  let killer = source.getEntity()
  if killer != nil and EntityClassTree.isInstanceOf(killer, EntityType(0xb21)) and killer.isPowered() and
      self.getLevel().getGameRules().getBool(GameRules.DO_MOB_LOOT):
    discard self.spawnAtLocation(initItemInstance(Item.mSkull, 1, 4), 1.0'f32)

proc useNewAi(self: Creeper): bool {.impl: "creeper_useNewAi".} =
  true

proc destruct(self: Creeper) {.impl: "creeper_destruct".} =
  Mob_destruct(self)
