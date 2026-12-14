import api
import game/achievements/progress
import game/entity/entitytypes

proc markDirty(d: var SynchedEntityData, id: uint16) {.inline, raises: [].} =
  if id < d.minDirty: d.minDirty = id
  if id > d.maxDirty: d.maxDirty = id

proc defineData(self: Entity, id: uint16, v: int64) {.raises: [].} =
  if self.entityData.find(id) == nil:
    self.entityData.resizeToContain(id)
    self.entityData.items[id] = DataItemInt64(kind: DataItemType.Int64, id: id, dirty: true, data: v)
    markDirty(self.entityData, id)

proc setData(self: Entity, id: uint16, v: int64) {.raises: [].} =
  let item = self.entityData.get(id)
  if item.kind == DataItemType.Int64 and DataItemInt64(item).data != v:
    DataItemInt64(item).data = v
    item.dirty = true
    markDirty(self.entityData, item.id)

proc construct(self: Skeleton, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "skeleton_construct".} =
  construct(HumanoidMonster(self), definitions, identifier)
  self.witherParent = nil
  self.unkf4 = 0x15
  self.categories = self.categories or 0x4004
  self.defineData(6, 0'i64)
  let entityType = int32(GlobalScope.entityTypeFromString(identifier.identifier))
  if entityType == 0x110b30:
    self.setVariant(1)
  elif entityType == 0x110b2e:
    self.setVariant(2)
  elif entityType == 0x110b22:
    self.setVariant(0)
  self.unke78 = 1.6'f32

proc setSkeletonType(self: Skeleton, skeletonType: SkeletonSkeletonType) {.impl: "skeleton_setSkeletonType".} =
  self.setVariant(int32(ord(skeletonType)))

proc rideTick(self: Skeleton) {.impl: "skeleton_rideTick".} =
  Mob_rideTick(self)
  if self.ride != nil and self.ride.hasCategory(EntityCategory(2)):
    self.yBodyRot = Mob(self.ride).yBodyRot

proc useNewAi(self: Skeleton): bool {.impl: "skeleton_useNewAi".} =
  true

proc getEntityTypeId(self: Skeleton): int32 {.impl: "skeleton_getEntityTypeId".} =
  case self.getVariant()
  of 0: 0x110b22
  of 1: 0x110b30
  of 2: 0x110b2e
  else: 1

proc getSkeletonType(self: Skeleton): SkeletonSkeletonType {.impl: "skeleton_getSkeletonType".} =
  SkeletonSkeletonType(self.getVariant())

proc doHurtTarget(self: Skeleton, target: Entity): bool {.impl: "skeleton_doHurtTarget".} =
  if not HumanoidMonster_doHurtTarget(self, target):
    return false
  if self.getVariant() == 1:
    if target.hasCategory(EntityCategory(2)):
      Mob(target).addEffect(initMobEffectInstance(MobEffect.WITHER.getId(), 200, 0))
  true

proc die(self: Skeleton, source: EntityDamageSource) {.impl: "skeleton_die".} =
  Mob_die(self, source)
  if self.witherParent != nil:
    self.witherParent.removeSkeleton()
  let killer = source.getEntity()
  if killer == nil:
    return
  if EntityClassTree.isInstanceOf(killer, EntityType(0xb21)) and killer.isPowered() and
      self.getLevel().getGameRules().getBool(GameRules.DO_MOB_LOOT):
    let aux = if self.getVariant() != 0: 1'i32 else: 0'i32
    discard self.spawnAtLocation(initItemInstance(Item.mSkull, 1, aux), 1.0'f32)
    return
  if source.isChildEntitySource() and killer.hasCategory(EntityCategory(1)):
    let dist = self.distanceTo(killer.getPos())
    if int32(source.getCause()) == 3:
      let isArrow = EntityClassTree.isInstanceOf(source.getDamagingEntity(), EntityType(0x400050))
      if dist >= 50.0'f32 and isArrow:
        let player = Player(killer)
        player.sendEventPacket(newEventPacket(player, MinecraftEventingAchievementIds(0x26), true))
        achievementsGrant(player, achSnipeSkeleton)

proc getRidingHeight(self: Skeleton): float32 {.impl: "skeleton_getRidingHeight".} =
  Entity_getRidingHeight(self) + -0.5'f32

proc normalTick(self: Skeleton) {.impl: "skeleton_normalTick".} =
  Monster_normalTick(self)
  if not self.getLevel().isClientSide():
    var id = 0'i64
    if self.getTarget() != nil:
      id = self.getTarget().getUniqueID().id
    self.setData(6, id)
  if cast[pointer](self.getTarget()) == cast[pointer](self.witherParent):
    self.setTarget(nil)

proc setTarget(self: Skeleton, target: Entity) {.impl: "skeleton_setTarget".} =
  Entity_setTarget(self, target)

proc setWitherParent(self: Skeleton, wither: WitherBoss) {.impl: "skeleton_setWitherParent".} =
  self.witherParent = wither

proc getDebugText(self: Skeleton, lines: var seq[string]) {.impl: "skeleton_getDebugText".} =
  var typeLine = "Entity type: " & GlobalScope.entityTypeToString(EntityType(self.getEntityTypeId()), EntityTypeNamespaceRules(0))
  let variant = self.getVariant()
  if variant == 2:
    typeLine.add("[stray]")
  elif variant == 1:
    typeLine.add("[wither]")
  lines.add(typeLine)
  lines.add("Entity Pos: " & self.getBlockOnPos().toString())

proc destruct(self: Skeleton) {.impl: "skeleton_destruct".} =
  Mob_destruct(self)
