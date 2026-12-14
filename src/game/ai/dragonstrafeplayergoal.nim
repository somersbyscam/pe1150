import gamemath
import api
import aitypes

proc construct(self: DragonStrafePlayerGoal, dragon: EnderDragon) {.impl: "dragonstrafeplayergoal_construct".} =
  construct(Goal(self))
  self.dragon = dragon
  self.path = nil
  self.setRequiredControlFlags(1)

proc canUse(self: DragonStrafePlayerGoal): bool {.impl: "dragonstrafeplayergoal_canUse".} =
  if self.dragon.isSitting():
    return false
  not self.dragon.getTarget().isNil

proc canContinueToUse(self: DragonStrafePlayerGoal): bool {.impl: "dragonstrafeplayergoal_canContinueToUse".} =
  if not self.unk15: self.target != nil
  else: false

proc start(self: DragonStrafePlayerGoal) {.impl: "dragonstrafeplayergoal_start".} =
  self.path = nil
  self.target = nil
  self.unk15 = false
  self.setTarget(self.dragon.getTarget())
  self.dragon.setSitting(false)
  self.dragon.setFlightSpeed(0.6'f32)
  self.dragon.setTurnSpeed(0.7'f32)
  self.unk10 = 0

proc setTarget(self: DragonStrafePlayerGoal, target: Entity) {.impl: "dragonstrafeplayergoal_setTarget".} =
  if target == nil:
    return
  self.target = target
  self.dragon.setTarget(target)
  let startNode = self.dragon.findClosestNode()
  let endNode = self.dragon.findClosestNode(self.target.pos)
  let dragon = self.dragon
  let aim = self.target
  let fx = float32(ifloor(aim.pos.x))
  let fz = float32(ifloor(aim.pos.z))
  let dx = fx - dragon.pos.x
  let dz = fz - dragon.pos.z
  var lift = sqrt(dz * dz + dx * dx) * 0.012500000186264515'f32 + -0.6000000238418579'f32
  lift = minss(lift, 10.0'f32)
  let fy = float32(ifloor(lift + aim.pos.y))
  var extra = initNode(initBlockPos(Vec3(x: fx, y: fy, z: fz)))
  self.path = self.dragon.findPath(startNode, endNode, addr extra)
  if self.path != nil:
    self.path.next()
    self.navigateToNextPathNode()

proc stop(self: DragonStrafePlayerGoal) {.impl: "dragonstrafeplayergoal_stop".} =
  self.dragon.setTargetPos(Vec3(x: 0, y: 0, z: 0))
  self.dragon.setFlightSpeed(0.6'f32)
  self.dragon.setTurnSpeed(0.7'f32)
  self.dragon.setTarget(nil)

proc tick(self: DragonStrafePlayerGoal) {.impl: "dragonstrafeplayergoal_tick".} =
  if self.target == nil:
    return
  if self.path != nil and self.path.isDone():
    let dragon = self.dragon
    let aim = self.target
    let tz = aim.pos.z
    let tx = aim.pos.x
    let dx = tx - dragon.pos.x
    let dz = tz - dragon.pos.z
    var lift = sqrt(dz * dz + dx * dx) * 0.012500000186264515'f32 + -0.6000000238418579'f32
    lift = minss(lift, 10.0'f32)
    dragon.setTargetPos(Vec3(x: tx, y: lift + aim.pos.y, z: tz))
  let goal = self.dragon.getTargetPos()
  var find = true

  if (goal.x < 0.0'f32 or goal.x > 0.0'f32) or (goal.y < 0.0'f32 or goal.y > 0.0'f32) or
      (goal.z < 0.0'f32 or goal.z > 0.0'f32):
    let q = self.dragon.getTargetPos()
    let dx = self.dragon.pos.x - q.x
    let dy = self.dragon.pos.y - q.y
    let dz = self.dragon.pos.z - q.z
    let d = dz * dz + dx * dx + dy * dy
    if d >= 100.0'f32 and not (d > 22500.0'f32):
      find = false
  if find:
    self.findNewTarget()
  if self.target.distanceToSqr(self.dragon) >= 4096.0'f32:
    if self.unk10 > 0:
      self.unk10 = self.unk10 - 1
    return
  let seen = self.dragon.canSee(self.target)
  var charge = self.unk10
  if not seen:
    if charge > 0:
      self.unk10 = charge - 1
    return
  charge = charge + 1
  self.unk10 = charge
  let aim = self.target
  let dragon = self.dragon
  let dx = aim.pos.x - dragon.pos.x
  let dz = aim.pos.z - dragon.pos.z
  let length = sqrt(dz * dz + dx * dx)
  var tx, ty, tz: float32
  if length >= 9.999999747378752e-05'f32:
    let inv = 1.0'f32 / length
    tx = dx * inv
    tz = dz * inv
    ty = 0.0'f32
  else:
    tx = Vec3.ZERO.x
    ty = Vec3.ZERO.y
    tz = Vec3.ZERO.z
  let yaw = Math.DEGRAD * dragon.rot.y
  let s = sin(yaw)
  let c = cos(yaw)
  let facing = sqrt(c * c + s * s)
  var hx, hy, hz: float32
  if facing >= 9.999999747378752e-05'f32:
    let inv = 1.0'f32 / facing
    hx = s * inv
    hz = inv * -c
    hy = 0.0'f32
  else:
    hx = Vec3.ZERO.x
    hy = Vec3.ZERO.y
    hz = Vec3.ZERO.z
  let angle = Math.RADDEG * arccos(hz * tz + hx * tx + hy * ty) + 0.5'f32
  if angle >= 10.0'f32 or charge < DragonStrafePlayerGoal.FIREBALL_CHARGE_AMOUNT or not (angle >= 0.0'f32) or self.unk15:
    return
  if dragon.getShooterComponent() != nil:
    self.dragon.getShooterComponent().onShoot()
  self.dragon.performRangedAttack(self.target, 3.0'f32)
  self.unk10 = 0
  if self.path != nil:
    while not self.path.isDone():
      self.path.next()
  self.unk15 = true

proc findNewTarget(self: DragonStrafePlayerGoal) {.impl: "dragonstrafeplayergoal_findNewTarget".} =
  if self.path == nil or self.path.isDone():
    let node = self.dragon.findClosestNode()
    let roll = self.dragon.getLevel().getRandom().genrand_int32()
    var base = node
    if (roll and 7) == 0:
      self.unk14 = not self.unk14
      base = node + 6
    var next = base + (if self.unk14: 1'i32 else: -1'i32)
    if self.dragon.getDragonFight() != nil and self.dragon.getDragonFight()[].getCrystalsAlive() > 0:
      next = next mod 12
      if next < 0:
        next = next + 12
    else:
      next = ((next + 4) and 7) + 12
    self.path = self.dragon.findPath(node, next, nil)
    if self.path != nil:
      self.path.next()
  self.navigateToNextPathNode()

proc navigateToNextPathNode(self: DragonStrafePlayerGoal) {.impl: "dragonstrafeplayergoal_navigateToNextPathNode".} =
  if self.path != nil and not self.path.isDone():
    let v = initVec3(self.path.currentPos()[].pos)
    self.path.next()
    var y = 0.0'f32
    while true:
      y = nextFloat01(self.dragon.getLevel().getRandom()) * 20.0'f32 + v.y
      if y >= v.y:
        break
    self.dragon.setTargetPos(Vec3(x: v.x, y: y, z: v.z))

proc appendDebugInfo(self: DragonStrafePlayerGoal, info: var string) {.impl: "dragonstrafeplayergoal_appendDebugInfo".} =
  info.add "DragonStrafePlayerGoal"

proc destruct(self: DragonStrafePlayerGoal) {.impl: "dragonstrafeplayergoal_destruct".} =
  self.path = nil
  Goal_destruct(self)
