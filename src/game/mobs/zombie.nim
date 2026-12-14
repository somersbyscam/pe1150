import api
import game/entity/entitytypes

staticinit 971:
  let name = Zombie.SPAWN_REINFORCEMENTS_CHANCE.name
  construct(Zombie.SPAWN_REINFORCEMENTS_CHANCE, name, Zombie.SPAWN_REINFORCEMENTS_CHANCE.redefinitionMode, Zombie.SPAWN_REINFORCEMENTS_CHANCE.syncable)

proc nextFloat(r: var Random): float32 {.inline, raises: [].} =
  float32(float64(r.genrand_int32()) * 2.3283064365386963e-10)

proc markDirty(d: var SynchedEntityData, id: uint16) {.inline, raises: [].} =
  if id < d.minDirty: d.minDirty = id
  if id > d.maxDirty: d.maxDirty = id

proc defineData(self: Entity, id: uint16, v: int16) {.raises: [].} =
  if self.entityData.find(id) == nil:
    self.entityData.resizeToContain(id)
    self.entityData.items[id] = DataItemShort(kind: DataItemType.Short, id: id, dirty: true, data: v)
    markDirty(self.entityData, id)

proc setData(self: Entity, id: uint16, v: int16) {.raises: [].} =
  let item = self.entityData.get(id)
  if item.kind == DataItemType.Short and DataItemShort(item).data != v:
    DataItemShort(item).data = v
    item.dirty = true
    markDirty(self.entityData, item.id)

proc useNewAi(self: Zombie): bool {.impl: "zombie_useNewAi".} =
  true

proc construct(self: Zombie, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "zombie_construct".} =
  construct(HumanoidMonster(self), definitions, identifier)
  self.unkf4 = 0x10
  self.categories = self.categories or 0x8004
  self.defineData(0x25, 0'i16)
  let entityType = int32(GlobalScope.entityTypeFromString(identifier.identifier))
  if entityType == 0x30b2f:
    self.setData(0x25, 2'i16)
  elif entityType == 0x30b20:
    self.setData(0x25, 0'i16)
  self.unke78 = 1.0'f32

proc setZombieType(self: Zombie, zombieType: ZombieZombieType) {.impl: "zombie_setZombieType".} =
  self.setData(0x25, int16(ord(zombieType)))

proc reloadHardcoded(self: Zombie, initMethod: EntityInitializationMethod, params: VariantParameterList) {.impl: "zombie_reloadHardcoded".} =
  if int32(initMethod) == 2:
    var knockback = self.random.nextFloat() * 0.05'f32
    var follow = self.random.nextFloat() * 1.5'f32
    self.getMutableAttribute(SharedAttributes.KNOCKBACK_RESISTANCE).addModifier(
      newAttributeModifier(Zombie.SPAWN_BONUS_UUID, "RandomSpawnBonus", knockback, 0, 2, true))
    if not (follow <= 1.0'f32):
      self.getMutableAttribute(SharedAttributes.FOLLOW_RANGE).addModifier(
        newAttributeModifier(Zombie.SPAWN_BONUS_UUID, "RandomSpawnBonus", follow, 2, 2, true))

proc getExperienceReward(self: Zombie): int32 {.impl: "zombie_getExperienceReward".} =
  if self.unkd04 > 0:
    let base = if self.isBaby(): 12'i32 else: 5'i32
    let count = self.getEquipmentCount()
    let r = self.getLevelConst().getRandom().genrand_int32()
    return (int32(r and 1) +% 1) *% count +% base
  0

proc getEntityTypeId(self: Zombie): int32 {.impl: "zombie_getEntityTypeId".} =
  let variant = self.getVariant()
  if variant == 2: 0x30b2f
  elif variant == 0: 0x30b20
  else: 1

proc getZombieType(self: Zombie): ZombieZombieType {.impl: "zombie_getZombieType".} =
  ZombieZombieType(self.getVariant())

proc getArmorValue(self: Zombie): int32 {.impl: "zombie_getArmorValue".} =
  min(Mob_getArmorValue(self) +% 2, 20)

proc die(self: Zombie, source: EntityDamageSource) {.impl: "zombie_die".} =
  let killer = source.getEntity()
  if killer != nil and EntityClassTree.isInstanceOf(killer, EntityType(0xb21)) and killer.isPowered() and
      self.getLevel().getGameRules().getBool(GameRules.DO_MOB_LOOT):
    discard self.spawnAtLocation(initItemInstance(Item.mSkull, 1, 2), 1.0'f32)
  Mob_die(self, source)

proc getRidingHeight(self: Zombie): float32 {.impl: "zombie_getRidingHeight".} =
  let baby = self.isBaby()
  result = Entity_getRidingHeight(self)
  if not baby:
    result = result + -0.5'f32

proc destruct(self: Zombie) {.impl: "zombie_destruct".} =
  Mob_destruct(self)
