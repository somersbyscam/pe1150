import gamemath
import api

proc construct(self: DragonScanningGoal, dragon: EnderDragon) {.impl: "dragonscanninggoal_construct".} =
  construct(Goal(self))
  self.dragon = dragon
  self.unkc = 0
  self.setRequiredControlFlags(1)

proc canUse(self: DragonScanningGoal): bool {.impl: "dragonscanninggoal_canUse".} =
  if not self.dragon.isSitting():
    return false
  self.dragon.getTarget().isNil

proc canContinueToUse(self: DragonScanningGoal): bool {.impl: "dragonscanninggoal_canContinueToUse".} =
  let near = self.dragon.getDimension().getNearestAttackablePlayer(self.dragon, DragonScanningGoal.SITTING_ATTACK_VIEW_RANGE)
  let ticks = self.unkc
  let idle = DragonScanningGoal.SITTING_SCANNING_IDLE_TICKS
  if near != nil:
    if ticks > float32(idle div 4):
      self.dragon.setTarget(near)
      return false
    return true
  if not (ticks >= float32(idle)):
    return true
  let far = self.dragon.getDimension().getNearestAttackablePlayer(self.dragon, DragonScanningGoal.SITTING_CHARGE_VIEW_RANGE)
  if far != nil and self.dragon.canSee(far):
    self.dragon.setTarget(far)
  let dragon = self.dragon
  if dragon.description != nil and dragon.description.onStartTakeoff != nil:
    var params: VariantParameterList
    discard dragon.description[].executeTrigger(dragon, dragon.description.onStartTakeoff.trigger, params)
  false

proc start(self: DragonScanningGoal) {.impl: "dragonscanninggoal_start".} =
  self.unkc = 0
  self.dragon.setTargetPos(Vec3(x: 0, y: 0, z: 0))
  self.dragon.setTarget(nil)
  self.dragon.setSitting(true)

proc stop(self: DragonScanningGoal) {.impl: "dragonscanninggoal_stop".} =
  self.dragon.setTargetPos(Vec3(x: 0, y: 0, z: 0))

proc tick(self: DragonScanningGoal) {.impl: "dragonscanninggoal_tick".} =
  self.unkc = self.unkc + 1.0'f32
  let player = self.dragon.getDimension().getNearestAttackablePlayer(self.dragon, DragonScanningGoal.SITTING_ATTACK_VIEW_RANGE)
  if player == nil:
    return
  let px = player.pos.x
  let dragon = self.dragon
  let dx = px - dragon.pos.x
  let dz = player.pos.z - dragon.pos.z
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
  let angle = arccos(hz * tz + hx * tx + hy * ty) * Math.RADDEG + 0.5'f32
  if angle >= 0.0'f32 and not (angle > 10.0'f32):
    return
  let headX = px - float32(dragon.getHeadPos().x)
  let headZ = player.pos.z - float32(self.dragon.getHeadPos().z)
  let toPlayer = arctan2(headX, headZ)
  var turn = (180.0'f32 - Math.RADDEG * toPlayer - self.dragon.rot.y) mod 360.0'f32
  if not (turn < 180.0'f32):
    turn = -360.0'f32 + turn
  if turn < -180.0'f32:
    turn = 360.0'f32 + turn
  let low = if turn > -100.0'f32: turn else: -100.0'f32
  let clamped = if 100.0'f32 < turn: 100.0'f32 else: low
  let first = self.dragon
  first.setYRotA(first.getYRotA() * 0.800000011920929'f32)
  let dist = sqrt(headZ * headZ + headX * headX) + 1.0'f32
  let capped = if dist < 40.0'f32: dist else: 40.0'f32
  let second = self.dragon
  let rotA = second.getYRotA()
  second.setYRotA(1.0'f32 / (capped * dist) * clamped + rotA)
  let add = self.dragon.getYRotA()
  self.dragon.rot.y = self.dragon.rot.y + add

proc appendDebugInfo(self: DragonScanningGoal, info: var string) {.impl: "dragonscanninggoal_appendDebugInfo".} =
  info.add "DragonScanningGoal"

proc destruct(self: DragonScanningGoal) {.impl: "dragonscanninggoal_destruct".} =
  Goal_destruct(self)
