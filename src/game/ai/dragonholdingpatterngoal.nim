import api

proc construct(self: DragonHoldingPatternGoal, dragon: EnderDragon) {.impl: "dragonholdingpatterngoal_construct".} =
  construct(Goal(self))
  self.path = nil
  self.unkc = false
  self.dragon = dragon
  self.setRequiredControlFlags(1)

proc canUse(self: DragonHoldingPatternGoal): bool {.impl: "dragonholdingpatterngoal_canUse".} =
  if self.dragon.isSitting():
    return false
  self.dragon.getTarget().isNil

proc canContinueToUse(self: DragonHoldingPatternGoal): bool {.impl: "dragonholdingpatterngoal_canContinueToUse".} =
  self.dragon.getTarget().isNil

proc start(self: DragonHoldingPatternGoal) {.impl: "dragonholdingpatterngoal_start".} =
  self.dragon.setTargetPos(Vec3(x: 0, y: 0, z: 0))
  self.dragon.setTarget(nil)
  self.path = nil
  self.dragon.setSitting(false)

proc stop(self: DragonHoldingPatternGoal) {.impl: "dragonholdingpatterngoal_stop".} =
  self.dragon.setTargetPos(Vec3(x: 0, y: 0, z: 0))
  self.path = nil

proc tick(self: DragonHoldingPatternGoal) {.impl: "dragonholdingpatterngoal_tick".} =
  let p = self.dragon.getTargetPos()
  if zfNe(p.x, 0.0'f32) or zfNe(p.y, 0.0'f32) or zfNe(p.z, 0.0'f32):
    let q = self.dragon.getTargetPos()
    let dx = self.dragon.pos.x - q.x
    let dy = self.dragon.pos.y - q.y
    let dz = self.dragon.pos.z - q.z
    let d = dz * dz + dx * dx + dy * dy
    if 100.0'f32 <= d and not (d > 22500.0'f32) and not self.dragon.unkd8 and not self.dragon.unkd9:
      return
  self.findNewTarget()

proc nextFloat(r: var Random): float32 {.inline, raises: [].} =
  float32(float64(r.genrand_int32()) * 2.3283064365386963e-10)

proc findNewTarget(self: DragonHoldingPatternGoal) {.impl: "dragonholdingpatterngoal_findNewTarget".} =
  if self.path != nil and self.path.isDone():
    let podium = EndPodiumFeature.END_PODIUM_LOCATION
    let top = int32(self.dragon.region.getAboveTopSolidBlock(podium, false, false))
    let center = BlockPos(x: podium.x, y: top, z: podium.z)
    var crystals = 0'i32
    if self.dragon.getDragonFight() != nil:
      crystals = self.dragon.getDragonFight()[].getCrystalsAlive()
    let landRange = cast[uint32](crystals +% 3)
    var land = true
    if landRange != 0:
      land = self.dragon.getLevel().getRandom().genrand_int32() mod landRange == 0
    if land:
      let dragon = self.dragon
      if dragon.description != nil and dragon.description.onStartLanding != nil:
        var params: VariantParameterList
        discard dragon.description[].executeTrigger(dragon, dragon.description.onStartLanding.trigger, params)
      return
    let player = self.dragon.getDimension().getNearestAttackablePlayer(center, 64.0'f32, nil)
    var dist = 0x40'i32
    if player != nil:
      dist = ftoi(player.distanceSqrToBlockPosCenter(center) * 0.001953125'f32)
    let chaseRange = cast[uint32]((if dist > 0: dist else: 0'i32 -% dist) +% 2)
    var roll = 0'u32
    if chaseRange != 0:
      roll = self.dragon.getLevel().getRandom().genrand_int32() mod chaseRange
    if player != nil:
      var chase = roll == 0
      if not chase:
        let crystalRange = cast[uint32](crystals +% 2)
        chase = crystalRange == 0 or self.dragon.getLevel().getRandom().genrand_int32() mod crystalRange == 0
      if chase and self.dragon.canSee(player):
        self.dragon.setTarget(player)
        return
  if self.path == nil or self.path.isDone():
    let node = self.dragon.findClosestNode()
    let roll = self.dragon.getLevel().getRandom().genrand_int32()
    var base = node
    if (roll and 7) == 0:
      self.unkc = not self.unkc
      base = node + 6
    var next = base + (if self.unkc: 1'i32 else: -1'i32)
    if self.dragon.getDragonFight() != nil and self.dragon.getDragonFight()[].getCrystalsAlive() > 0:
      next = next mod 12
      if next < 0:
        next = next + 12
    else:
      next = ((next + 4) and 7) + 12
    self.path = self.dragon.findPath(node, next, nil)
    if self.path == nil:
      return
    self.path.next()
  if self.path == nil or self.path.isDone():
    return
  let v = initVec3(self.path.currentPos()[].pos)
  self.path.next()
  var y: float32
  while true:
    y = self.dragon.getLevel().getRandom().nextFloat() * 20.0'f32 + v.y
    if y >= v.y:
      break
  self.dragon.setTargetPos(Vec3(x: v.x, y: y, z: v.z))

proc appendDebugInfo(self: DragonHoldingPatternGoal, info: var string) {.impl: "dragonholdingpatterngoal_appendDebugInfo".} =
  info.add "DragonHoldingPattern"

proc destruct(self: DragonHoldingPatternGoal) {.impl: "dragonholdingpatterngoal_destruct".} =
  self.path = nil
  Goal_destruct(self)
