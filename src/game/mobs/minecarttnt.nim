import api
import game/mobs/gamemobsutil

proc construct(self: MinecartTNT, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "minecarttnt_construct".} =
  construct(Minecart(self), definitions, identifier)
  self.defineData(0x38, 99'i32)

proc normalTick(self: MinecartTNT) {.impl: "minecarttnt_normalTick".} =
  template rules: untyped = self.level.getGameRules()
  if not self.level.isClientSide():
    if rules.hasRule(GameRules.ALLOW_DESTRUCTIVE_OBJECTS) and
        not rules.getBool(GameRules.ALLOW_DESTRUCTIVE_OBJECTS):
      if self.explodeComponent != nil and self.explodeComponent[].isPrimed():
        self.remove()
  Minecart_normalTick(self)
  if self.explodeComponent != nil:
    if self.explodeComponent[].getFuse() > 0 and self.explodeComponent[].isPrimed():
      discard self.getLevel().addParticle(ParticleType(4),
        Vec3(x: self.pos.x, y: self.pos.y + 0.5'f32, z: self.pos.z), Vec3.ZERO, 0)

proc hurtImpl(self: MinecartTNT, source: EntityDamageSource, damage: int32, knock: bool, ignite: bool): bool {.impl: "minecarttnt_hurtImpl".} =
  let cause = int32(source.getCause())
  let direct = source.isEntitySource()
  var blocked: bool
  if cause == 3 and direct:
    let projectile = source.getDamagingEntity()
    blocked = true
    if EntityClassTree.isInstanceOf(projectile, EntityType(0x400050)):
      blocked = not projectile.isOnFire()
  else:
    blocked = not (cause == 8 or cause == 6)
  template rules: untyped = self.level.getGameRules()
  if not blocked:
    if not rules.hasRule(GameRules.ALLOW_DESTRUCTIVE_OBJECTS) or
        rules.getBool(GameRules.ALLOW_DESTRUCTIVE_OBJECTS):
      self.primeFuse()
  if self.isIgnited():
    return true
  Minecart_hurtImpl(self, source, damage, knock, ignite)

proc primeFuse(self: MinecartTNT) {.impl: "minecarttnt_primeFuse".} =
  if not self.isIgnited():
    self.fireImmune = true
    if self.description != nil:
      self.description[].executeEvent(self, "minecraft:on_prime", VariantParameterList())
      self.updateDescription()
      self.reload()
    if not self.getLevel().isClientSide():
      self.getLevel().broadcastEntityEvent(self, EntityEvent(0x1f), 0)
    self.getLevel().broadcastDimensionEvent(self.getRegion(), LevelEvent(0x3ed), self.pos, 0, nil)

proc destroy(self: MinecartTNT, source: EntityDamageSource, dropMinecartComponents: bool) {.impl: "minecarttnt_destroy".} =
  if (uint32(source.getCause()) and 0xfffffffe'u32) == 10:
    self.primeFuse()
    if self.explodeComponent != nil:
      let r = self.getLevel().getRandom().genrand_int32()
      self.explodeComponent[].setFuseLength(int32(r mod 20 + 10))
  else:
    if dropMinecartComponents:
      discard self.spawnAtLocation(initItemInstance(Block.mTNT), 1.0'f32)
    Minecart_destroy(self, source, dropMinecartComponents)

proc handleEntityEvent(self: MinecartTNT, event: EntityEvent, data: int32) {.impl: "minecarttnt_handleEntityEvent".} =
  if self.getLevel().isClientSide():
    if int32(event) == 0x1f:
      self.primeFuse()
    else:
      Entity_handleEntityEvent(self, event, data)

proc getFuse(self: MinecartTNT): int32 {.impl: "minecarttnt_getFuse".} =
  self.entityData.getInt(0x38)

proc getType(self: MinecartTNT): int32 {.impl: "minecarttnt_getType".} =
  3

proc getDefaultDisplayBlock(self: MinecartTNT): Block {.impl: "minecarttnt_getDefaultDisplayBlock".} =
  Block.mTNT

proc getEntityTypeId(self: MinecartTNT): int32 {.impl: "minecarttnt_getEntityTypeId".} =
  0x80061

proc destruct(self: MinecartTNT) {.impl: "minecarttnt_destruct".} =
  Minecart_destruct(self)
