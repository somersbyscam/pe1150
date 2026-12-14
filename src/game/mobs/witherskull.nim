import api
import game/mobs/gamemobsutil

proc construct(self: WitherSkull, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "witherskull_construct".} =
  construct(Fireball(self), definitions, identifier)
  self.defineData(0x10, 0'i8)
  self.unkf4 = 0x42
  self.setSize(0.3125'f32, 0.3125'f32)

proc initializeComponents(self: WitherSkull, initMethod: EntityInitializationMethod, params: VariantParameterList) {.impl: "witherskull_initializeComponents".} =
  Entity_initializeComponents(self, initMethod, params)
  if not self.initialized:
    var explode: ref ExplodeComponent
    new(explode)
    construct(explode[], self)
    self.explodeComponent = explode
    self.unkd18 = 200
  if self.projectileComponent != nil:
    self.setData(0x10, int8(self.projectileComponent.getIsDangerous()))

proc setDangerous(self: WitherSkull, dangerous: bool) {.impl: "witherskull_setDangerous".} =
  self.setData(0x10, int8(dangerous))

proc getEntityTypeId(self: WitherSkull): int32 {.impl: "witherskull_getEntityTypeId".} =
  0x400059

proc hurtImpl(self: WitherSkull, source: EntityDamageSource, damage: int32, knock: bool, ignite: bool): bool {.impl: "witherskull_hurtImpl".} =
  if self.entityData.getInt8(0x10) < 1:
    return false
  Entity_hurtImpl(self, source, damage, knock, ignite)

proc isDangerous(self: WitherSkull): bool {.impl: "witherskull_isDangerous".} =
  self.entityData.getInt8(0x10) > 0

proc onHit(self: WitherSkull, hit: HitResult) {.impl: "witherskull_onHit".} =
  if self.getLevel().isClientSide():
    return
  let target = hit.entity
  if target == nil:
    self.explodeComponent[].explode(self.getRegion(), self.pos, 1.0'f32)
    if self.entityData.getInt8(0x10) > 0:
      let owner = self.getLevel().fetchEntity(self.getSourceUniqueID(), false)
      if owner != nil and EntityClassTree.isInstanceOf(owner, EntityType(0x10b34)) and
          cast[WitherBoss](owner).canSummonSkeleton():
        let spawner = self.getLevel().getSpawner()
        let region = self.getRegion()
        let identifier = initEntityDefinitionIdentifier(EntityType(0x110b30))
        let mob = spawner[].spawnMob(region, identifier, self, self.getPos(), false, true, false)
        if mob != nil:
          cast[Skeleton](mob).setWitherParent(cast[WitherBoss](owner))
          mob.invulnerableTime = 0x3c
          cast[WitherBoss](owner).addSkeleton()
    return
  if EntityClassTree.isInstanceOf(target, EntityType(0x100)):
    let owner = self.getLevel().fetchEntity(self.getSourceUniqueID(), false)
    if owner == nil:
      discard hit.entity.hurt(newEntityDamageByEntitySource(self, EntityDamageCause(0xe)), 5, true, false)
    elif target.isAlive():
      self.doEnchantDamageEffects(cast[Mob](owner), cast[Mob](target))
    else:

      cast[Mob](owner).heal(5)
    if EntityClassTree.isInstanceOf(target, EntityType(0x100)):
      let difficulty = int32(self.getLevel().getDifficulty())
      let seconds = if difficulty == 2: 10'i32 elif difficulty == 3: 40'i32 else: 0'i32
      if seconds != 0:
        let effect = initMobEffectInstance(MobEffect.WITHER.getId(), seconds * 20, 1)
        cast[Mob](target).addEffect(effect)
  self.explodeComponent[].explode(self.getRegion(), self.pos, 1.0'f32)

proc isOnFire(self: WitherSkull): bool {.impl: "witherskull_isOnFire".} =
  false

proc isPickable(self: WitherSkull): bool {.impl: "witherskull_isPickable".} =
  true

proc canDestroyBlock(self: WitherSkull, blk: Block): bool {.impl: "witherskull_canDestroyBlock".} =
  WitherBoss.canDestroy(blk)

proc getInertia(self: WitherSkull): float32 {.impl: "witherskull_getInertia".} =
  if self.entityData.getInt8(0x10) < 1:
    return Fireball_getInertia(self)
  0.7300000190734863'f32

proc destruct(self: WitherSkull) {.impl: "witherskull_destruct".} =
  Entity_destruct(self)
