import gamemath
import api
import game/ai/aitypes
import game/entity/entitydatautil

proc construct(self: SummonEntityGoal, mob: Mob, spells: seq[SummonSpellData]) {.impl: "summonentitygoal_construct".} =
  construct(Goal(self))
  self.mob = mob
  self.spells = spells
  self.delayTicks = 0
  self.castTicks = 0
  self.currentSpell = 0
  self.currentStage = 0
  self.summoned = 0
  self.cooldownStop = 0
  self.targetPos = Vec3(x: 0, y: 0, z: 0)
  self.casterPos = Vec3(x: 0, y: 0, z: 0)
  self.setRequiredControlFlags(11)

proc canUse(self: SummonEntityGoal): bool {.impl: "summonentitygoal_canUse".} =
  if self.mob.getTarget() == nil:
    return false
  let spell = self.selectBestSpell(self.mob.getTarget())
  self.currentSpell = spell
  if spell < 0:
    return false
  if spell < int32(self.spells.len):
    return self.mob.getLevel().getCurrentTick().t >= self.cooldownStop
  false

proc selectBestSpell(self: SummonEntityGoal, target: Entity): int32 {.impl: "summonentitygoal_selectBestSpell".} =
  var params: VariantParameterList
  self.mob.initParams(params)
  var candidates: seq[int32] = @[]
  var total = 0'i32
  for index in 0 ..< self.spells.len:
    let distSqr = self.mob.distanceToSqr(target.pos)
    let far = self.spells[index].maxActivationRange
    if (far < 0.0'f32 or not (distSqr > far * far)) and
        self.spells[index].minActivationRange * self.spells[index].minActivationRange <= distSqr:
      var room = true
      for stage in 0 ..< self.spells[index].stages.len:
        let cap = self.spells[index].stages[stage].summonCap
        let kind = self.spells[index].stages[stage].entityType
        if cap > 0 and kind != 1:
          let radius = self.spells[index].stages[stage].summonCapRadius
          let found = self.mob.getRegion().getEntities2(EntityType(kind),
            self.mob.aabb.grow(Vec3(x: radius, y: radius, z: radius)), false)
          let count = int32(found[].len)
          room = count < cap
          if cap <= count:
            break
      if room:
        if self.spells[index].filter.evaluate(self.mob, params):
          candidates.add int32(index)
          total = ftrunc(float32(total) + self.spells[index].weight)
  result = -1
  if candidates.len > 0 and total > 0:
    var roll = cast[int32](self.mob.random.genrand_int32() mod cast[uint32](total))
    for i in 0 ..< candidates.len:
      let index = candidates[i]
      let weight = self.spells[index].weight
      if not (float32(roll) >= weight):
        return index
      roll = ftrunc(float32(roll) - weight)

proc canContinueToUse(self: SummonEntityGoal): bool {.impl: "summonentitygoal_canContinueToUse".} =
  let spell = self.getCurrentSpell()
  if self.mob.getTarget() == nil:
    return false
  if self.castTicks < 1:
    if spell == nil:
      return false
    return self.currentStage < int32(spell.stages.len)
  true

proc getCurrentSpell(self: SummonEntityGoal): ptr SummonSpellData {.impl: "summonentitygoal_getCurrentSpell".} =
  if self.currentSpell >= 0 and self.currentSpell < self.spells.len.int32:
    addr self.spells[self.currentSpell]
  else:
    nil

proc start(self: SummonEntityGoal) {.impl: "summonentitygoal_start".} =
  self.currentStage = 0
  self.delayTicks = -1
  self.targetPos = self.mob.getTarget().getPos()
  self.casterPos = self.mob.getPos()
  self.mob.getLevel().broadcastSoundEvent(self.mob.getRegion(), LevelSoundEvent(100), self.mob.getPos(), -1,
    EntityType(self.mob.getEntityTypeId()), false, false)
  let spell = self.getCurrentSpell()
  self.castTicks = ftrunc(spell.castDuration)
  self.mob.entityData.setInt(0x4d, spell.particleColor)
  self.mob.setStatusFlag(EntityFlags(0x28), self.castTicks > 0)
  if self.castTicks < 1:
    self.setRequiredControlFlags(8)
  else:
    self.setRequiredControlFlags(0xb)
    self.mob.getNavigation().stop()

proc stop(self: SummonEntityGoal) {.impl: "summonentitygoal_stop".} =
  self.setRequiredControlFlags(0xb)
  self.mob.setStatusFlag(EntityFlags(0x28), false)
  let now = self.mob.getLevel().getCurrentTick().t
  self.cooldownStop = now + cast[uint64](int64(self.spells[self.currentSpell].cooldownTime))

proc tick(self: SummonEntityGoal) {.impl: "summonentitygoal_tick".} =
  let spell = self.getCurrentSpell()
  if spell == nil:
    return
  let target = self.mob.getTarget()
  self.mob.getLookControl().setLookAt(target, 30.0'f32, 30.0'f32)
  dec self.castTicks
  if self.castTicks == 0:
    self.setRequiredControlFlags(8)
    self.mob.setStatusFlag(EntityFlags(0x28), false)
  if self.currentStage >= int32(spell.stages.len):
    return
  inc self.delayTicks
  let stage = addr spell.stages[self.currentStage]
  var count = self.summoned
  if self.delayTicks >= stage.baseDelay:
    let pi = Math.PI
    let sinScale = Math.mSinScale
    while count < stage.numEntitiesSpawned:
      let total = stage.numEntitiesSpawned
      let targetY = target.pos.y
      let ownY = self.mob.pos.y
      let heading = float32(arctan2(float64(target.pos.z - self.mob.pos.z), float64(target.pos.x - self.mob.pos.x)))
      var base = self.casterPos
      var other = self.targetPos
      if stage.target == 1:
        base = self.targetPos
        other = self.casterPos
      let kind = stage.entityType
      if kind != 1:
        let low = if targetY < ownY: targetY else: ownY
        let high = (if targetY > ownY: targetY else: ownY) + 1.0'f32
        if stage.shape == 1:
          var ox = other.x - base.x
          var oz = other.z - base.z
          let length = sqrt(oz * oz + ox * ox)
          if length >= 9.999999747378752e-05'f32:
            let inv = 1.0'f32 / length
            ox = ox * inv
            oz = oz * inv
          else:
            ox = Vec3.ZERO.x
            oz = Vec3.ZERO.z
          let step = stage.size / float32(total)
          let k = float32(count + 1)

          self.createSpellEntity((ox * k) * step + base.x, (oz * k) * step + base.z, low, high, 0.0'f32,
            stage.entityLifespan, initEntityDefinitionIdentifier(EntityType(kind)))
        elif stage.shape == 0:
          let angle = ((float32(count +% count) * pi) / float32(total) + heading) * sinScale
          let sinIndex = ftoi(angle)
          let cosIndex = ftoi(angle + 16384.0'f32)
          let radius = stage.size

          self.createSpellEntity(Math.mSin[cosIndex and 0xffff] * radius + base.x,
            radius * Math.mSin[sinIndex and 0xffff] + base.z, low, high, 0.0'f32,
            stage.entityLifespan, initEntityDefinitionIdentifier(EntityType(kind)))
      self.delayTicks = self.delayTicks -% stage.delayPerSummon
      count = self.summoned +% 1
      self.summoned = count
      if not (self.delayTicks >= stage.baseDelay):
        break
  if count >= stage.numEntitiesSpawned:
    self.summoned = 0
    self.delayTicks = 0
    inc self.currentStage

proc createSpellEntity(self: SummonEntityGoal, a0: float32, a1: float32, a2: float32, a3: float32, a4: float32, a5: int32, id: EntityDefinitionIdentifier) {.impl: "summonentitygoal_createSpellEntity".} =
  var pos = initBlockPos(a0, a3, a1)
  let region = self.mob.getRegion()
  let lowest = ifloor(a2)
  while true:
    if not region.isSolidBlockingBlock(pos):
      if region.isSolidBlockingBlock(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)):
        break
    let y = pos.y
    pos.y = y - 1
    if not (y >= lowest):
      return
  var lift = 0.0'f32
  if not region.isEmptyBlock(pos):
    let full = region.getBlockAndData(pos)
    let blk = Block.mBlocks[int(full.id.value)]
    if blk != nil:
      var buffer = initAABB()
      let shape = blk.getAABB(region, pos, buffer, int32(full.data), false, 0)
      lift = shape.max.y - float32(pos.y)
  let offset = initBlockPos(Vec3(x: 0.0'f32, y: lift, z: 0.0'f32))
  let at = initVec3(BlockPos(x: offset.x + pos.x, y: offset.y + pos.y, z: offset.z + pos.z))
  let spawned = EntityFactory.createSpawnedEntity(id, nil, at, Vec2.ZERO)
  if spawned == nil:
    return
  spawned.setOwner(self.mob.getUniqueID())
  if a5 > 0:
    spawned.setLimitedLife(a5)
  discard self.mob.getLevel().addEntity(self.mob.getRegion(), spawned)

proc destruct(self: SummonEntityGoal) {.impl: "summonentitygoal_destruct".} =
  self.spells = @[]
  Goal_destruct(self)

proc appendDebugInfo(self: SummonEntityGoal, info: var string) {.impl: "summonentitygoal_appendDebugInfo".} =
  info.add "SummonEntity"
