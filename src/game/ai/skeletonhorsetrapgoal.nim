import api
import game/entity/entitytypes
import game/mobs/gamemobsutil

proc construct(self: SkeletonHorseTrapGoal, horse: Horse, a1: int32, a2: float32) {.impl: "skeletonhorsetrapgoal_construct".} =
  construct(Goal(self))
  self.horse = horse
  self.unkc = a1
  self.unk10 = a2

proc tick(self: SkeletonHorseTrapGoal) {.impl: "skeletonhorsetrapgoal_tick".} =
  let player = self.horse.getDimension().getNearestPlayer(self.horse, self.unk10)
  let difficulty = self.horse.getLevel().getDifficulty()
  let bolt = EntityFactory.createSpawnedEntity(initEntityDefinitionIdentifier(EntityType(0x5d)), self.horse,
    self.horse.getPos(), Vec2.ZERO)
  if bolt != nil:
    LightningBolt(bolt).unkcf0 = false
    discard self.horse.getRegion().getLevel2().addGlobalEntity(self.horse.getRegion(), bolt)
    for i in 0 ..< 4:

      let spawned = self.createHorse(difficulty)
      if spawned != nil:
        let gx = self.horse.random.nextGaussian()
        let gz = self.horse.random.nextGaussian()
        spawned.push(Vec3(x: gx * 0.5'f32, y: 0.0'f32, z: gz * 0.5'f32))
        discard Horse(spawned).tameWithOwner(player, false)
        if int32(difficulty) != 0:

          let rider = self.createSkeleton(difficulty, Horse(spawned))
          if rider != nil:
            discard rider.startRiding(spawned)
  self.horse.remove()

proc getClosestPlayer(self: SkeletonHorseTrapGoal): Player {.impl: "skeletonhorsetrapgoal_getClosestPlayer".} =
  self.horse.getDimension().getNearestPlayer(self.horse, self.unk10)

proc createHorse(self: SkeletonHorseTrapGoal, difficulty: Difficulty): Entity {.impl: "skeletonhorsetrapgoal_createHorse".} =
  let id = initEntityDefinitionIdentifier("minecraft",
    GlobalScope.entityTypeToString(EntityType(0x215b1a), EntityTypeNamespaceRules(0)), "minecraft:spring_trap")
  let spawned = EntityFactory.createSpawnedEntity(id, nil, self.horse.getPos(), Vec2.ZERO)
  if spawned == nil:
    return nil
  spawned.setPersistent()
  spawned.invulnerableTime = 0x3c
  let region = self.horse.getRegion()
  discard region.getLevel2().addEntity(region, spawned)
  spawned

proc createSkeleton(self: SkeletonHorseTrapGoal, difficulty: Difficulty, horse: Horse): Entity {.impl: "skeletonhorsetrapgoal_createSkeleton".} =
  let id = initEntityDefinitionIdentifier("minecraft",
    GlobalScope.entityTypeToString(EntityType(0x110b22), EntityTypeNamespaceRules(0)), "minecraft:spring_trap")
  let spawned = EntityFactory.createSpawnedEntity(id, nil, horse.getPos(), Vec2.ZERO)
  if spawned == nil:
    return nil
  spawned.setPersistent()
  spawned.invulnerableTime = 0x3c
  let region = horse.getRegion()
  discard region.getLevel2().addEntity(region, spawned)
  let mob = Mob(spawned)
  let helmet = mob.getArmor(ArmorSlot(0))
  if not helmet.valid or helmet.item == nil or helmet[].isNull():
    var item = initItemInstance(Item.mHelmet_iron)
    let base = ftoi(spawned.getLevel().getSpecialMultiplier(spawned.getDimensionId()) + 5.0'f32)
    var extra = 0'u32
    if base != 0x12:
      extra = spawned.random.genrand_int32() mod cast[uint32](0x12'i32 -% base)
    EnchantUtils.randomlyEnchant(item, cast[int32](extra) +% base, 0, false)
    mob.setArmor(ArmorSlot(0), item)
  var held = initItemInstance(mob.getCarriedItem()[])
  let base = ftoi(spawned.getLevel().getSpecialMultiplier(spawned.getDimensionId()) + 5.0'f32)
  var extra = 0'u32
  if base != 0x12:
    extra = spawned.random.genrand_int32() mod cast[uint32](0x12'i32 -% base)
  EnchantUtils.randomlyEnchant(held, cast[int32](extra) +% base, 0, false)
  mob.setCarriedItem(held)
  spawned

proc canUse(self: SkeletonHorseTrapGoal): bool {.impl: "skeletonhorsetrapgoal_canUse".} =
  let left = self.unkc
  self.unkc = left - 1
  if left < 1:
    self.horse.remove()
    return false
  self.horse.getDimension().getNearestPlayer(self.horse, self.unk10) != nil

proc start(self: SkeletonHorseTrapGoal) {.impl: "skeletonhorsetrapgoal_start".} =
  discard

proc destruct(self: SkeletonHorseTrapGoal) {.impl: "skeletonhorsetrapgoal_destruct".} =
  Goal_destruct(self)

proc appendDebugInfo(self: SkeletonHorseTrapGoal, info: var string) {.impl: "skeletonhorsetrapgoal_appendDebugInfo".} =
  info.add "SkeletonHorseTrap"
