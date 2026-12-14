import gamemath
import api
import gameaiitems

proc construct(self: ControlledByPlayerGoal, mob: Mob) {.impl: "controlledbyplayergoal_construct".} =
  construct(Goal(self))
  self.mob = mob
  self.unkc = 1.0
  self.setRequiredControlFlags(7)

proc start(self: ControlledByPlayerGoal) {.impl: "controlledbyplayergoal_start".} =
  self.mob.getMutableAttribute(SharedAttributes.MOVEMENT_SPEED).resetToDefaultValue()
  let v = self.mob.getMutableAttribute(SharedAttributes.MOVEMENT_SPEED).getDefaultValue(2)
  self.mob.setSpeed(v)

proc stop(self: ControlledByPlayerGoal) {.impl: "controlledbyplayergoal_stop".} =
  self.mob.setSprinting(false)
  self.unkc = 0

proc canUse(self: ControlledByPlayerGoal): bool {.impl: "controlledbyplayergoal_canUse".} =
  for rider in self.mob.riders:
    if rider.hasCategory(EntityCategory(1)):
      if not self.mob.isAlive():
        return false
      return self.canBeControlledByRider()
  false

proc canBeControlledByRider(self: ControlledByPlayerGoal): bool {.impl: "controlledbyplayergoal_canBeControlledByRider".} =
  let control = self.mob.description.itemControllable
  if control.isNil:
    return false
  for rider in self.mob.riders:
    if rider.hasCategory(EntityCategory(1)):
      let item = Mob(rider.get).getCarriedItem()
      if itemUsable(item):

        if unowned(item[].item) in control.controlItems:
          return true
  false

proc wrapTurn(delta: float32): float32 =
  result = delta mod 360.0'f32
  if not (result < 180.0'f32):
    result = result + -360.0'f32
  if result < -180.0'f32:
    result = result + 360.0'f32

proc tick(self: ControlledByPlayerGoal) {.impl: "controlledbyplayergoal_tick".} =
  var rider: Entity = nil
  let riders = self.mob.riders.len
  for i in 0 ..< riders:
    if self.mob.riders[i].hasCategory(EntityCategory(1)):
      rider = self.mob.riders[i]
  if rider == nil:
    return
  let first = self.mob
  let yaw = first.rot.y
  var turn = wrapTurn(rider.rot.y - yaw) * 0.5'f32
  turn = minss(turn, 5.0'f32)
  turn = maxss(turn, -5.0'f32)
  first.rot.y = wrapTurn(turn + yaw)
  var friction = 0.9100000262260437'f32
  if self.mob.onGround:
    let region = self.mob.getRegion()
    let id = region.getBlockID(initBlockPos(self.mob.pos))
    if id.value != 0:
      friction = Block.mBlocks[int(id.value)].getFriction() * 0.9100000262260437'f32
    else:
      friction = 0.546000063419342'f32
  let grip = 0.16277137398719788'f32 / (friction * friction * friction)
  let mob = self.mob
  let angle = mob.rot.y * 0.0055555556900799274'f32 * Math.PI * Math.mSinScale
  let s = Math.mSin[ftoi(angle) and 0xffff]
  let c = Math.mSin[ftoi(angle + 16384.0'f32) and 0xffff]
  let speed = mob.getMutableAttribute(SharedAttributes.MOVEMENT_SPEED).getCurrentValue()
  let step = grip * speed / maxss(speed, 1.0'f32) * speed
  let sx = s * step
  let cz = step * c
  var offX, offZ: float32
  if abs(sx) > abs(cz):
    offX = (if sx > 0.0'f32: -0.5'f32 else: 0.5'f32) * self.mob.width - sx
    offZ = 0.0'f32
  else:
    offX = 0.0'f32
    offZ = (if not (cz >= 0.0'f32): -0.5'f32 else: 0.5'f32) * self.mob.width + cz
  let here = initBlockPos(self.mob.pos)
  let ahead = initBlockPos(Vec3(x: offX + self.mob.pos.x, y: self.mob.pos.y, z: offZ + self.mob.pos.z))
  let riderHeight = rider.height
  let width = self.mob.width
  let up = Vec3.UNIT_Y
  let one = Vec3.ONE
  let size = Vec3(x: up.x * riderHeight + width + one.x, y: up.y * riderHeight + self.mob.height + one.y,
                  z: riderHeight * up.z + width + one.z)
  var node = initNode(initBlockPos(size))
  if here.x != ahead.x or here.z != ahead.z:
    var finder = initPathFinder(self.mob.getRegion(), false, false, true, false, false)
    if finder.isFree(self.mob, initBlockPos(self.mob.pos), ahead, addr node) == 0 and
        finder.isFree(self.mob, initBlockPos(self.mob.pos), BlockPos(x: here.x, y: here.y + 1, z: here.z), addr node) == 1 and
        finder.isFree(self.mob, initBlockPos(self.mob.pos), BlockPos(x: ahead.x, y: ahead.y + 1, z: ahead.z), addr node) == 1 and
        self.mob.getJumpControl() != nil:
      self.mob.getJumpControl().jump()
    destruct(finder)
  let last = self.mob
  let relative = last.calcMoveRelativeSpeed(last.getTravelType())
  self.mob.moveRelative(0.0'f32, speed, relative)

proc appendDebugInfo(self: ControlledByPlayerGoal, info: var string) {.impl: "controlledbyplayergoal_appendDebugInfo".} =
  info.add "ControlledByPlayer"

proc destruct(self: ControlledByPlayerGoal) {.impl: "controlledbyplayergoal_destruct".} =
  Goal_destruct(self)
