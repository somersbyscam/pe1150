import api
import game/entity/entitytypes

proc construct(self: LavaSlime, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "lavaslime_construct".} =
  construct(Slime(self), definitions, identifier)
  self.unkf4 = 0x12
  self.unkfa4 = 7

proc reloadHardcoded(self: LavaSlime, initMethod: EntityInitializationMethod, params: VariantParameterList) {.impl: "lavaslime_reloadHardcoded".} =
  if int32(initMethod) != 3:
    if int32(initMethod) == 2:
      self.setSlimeSize(1'i32 shl int32(self.random.genrand_int32() mod 3))
    return
  if not params.hasParameter("other"):
    return
  var other: Entity = nil
  if params.hasParameter("other"):
    other = params.getEntityParameter("other")
  if other != nil and other.hasType(EntityType(0xb2a)):
    self.setSlimeSize(cast[Slime](other).getSlimeSize() div 2)

proc getEntityTypeId(self: LavaSlime): int32 {.impl: "lavaslime_getEntityTypeId".} =
  0xb2a

proc checkSpawnRules(self: LavaSlime, fromSpawner: bool): bool {.impl: "lavaslime_checkSpawnRules".} =
  let region = self.getRegion()
  if int32(self.getLevel().getDifficulty()) == 0:
    return false
  if not region.isUnobstructedByEntities(self.aabb, nil):
    return false
  not region.containsAnyLiquid(self.aabb)

proc getArmorValue(self: LavaSlime): int32 {.impl: "lavaslime_getArmorValue".} =
  self.getSlimeSize() *% 3

proc getBrightness(self: LavaSlime, alpha: float32): float32 {.impl: "lavaslime_getBrightness".} =
  1.0'f32

proc doPlayLandSound(self: LavaSlime): bool {.impl: "lavaslime_doPlayLandSound".} =
  true

proc createChild(self: LavaSlime, size: int32): Slime {.impl: "lavaslime_createChild".} =
  let name = GlobalScope.entityTypeToString(EntityType(0xb2a), EntityTypeNamespaceRules(1))
  Slime(EntityFactory.createBornEntity(initEntityDefinitionIdentifier(name), self))

proc isOnFire(self: LavaSlime): bool {.impl: "lavaslime_isOnFire".} =
  false

proc decreaseSquish(self: LavaSlime) {.impl: "lavaslime_decreaseSquish".} =
  self.targetSquish = self.targetSquish * 0.9'f32

proc jumpFromGround(self: LavaSlime) {.impl: "lavaslime_jumpFromGround".} =
  self.velocity.y = float32(self.getSlimeSize()) * 0.10000000149011612'f32 + 0.41999998688697815'f32

proc canDealDamage(self: LavaSlime): bool {.impl: "lavaslime_canDealDamage".} =
  true

proc isInLava(self: LavaSlime): bool {.impl: "lavaslime_isInLava".} =
  false

proc destruct(self: LavaSlime) {.impl: "lavaslime_destruct".} =
  Mob_destruct(self)
