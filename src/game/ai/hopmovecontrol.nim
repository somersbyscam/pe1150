import gamemath
import api
import aitypes

proc construct(self: HopMoveControl, mob: Mob) {.impl: "hopmovecontrol_construct".} =
  construct(MoveControl(self), mob)
  self.unk20 = 0

proc setWantedPosition(self: HopMoveControl, pos: Vec3, speed: float32) {.impl: "hopmovecontrol_setWantedPosition".} =
  MoveControl_setWantedPosition(self, pos, speed)
  if self.mob.distanceToSqr(pos) > 1.0'f32:
    if not self.mob.getJumpControl().isNil:
      self.mob.getJumpControl().setJumpType(JumpType(1))

proc yawTowards(mob: Mob, x, z: float32): float32 {.raises: [].} =
  let ang = float32(arctan2(float64(z - mob.pos.z), float64(x - mob.pos.x)))
  ang * 180.0'f32 / aiPi + -90.0'f32

proc tick(self: HopMoveControl) {.impl: "hopmovecontrol_tick".} =
  if self.mob.getJumpControl().isNil:
    return
  let speed = self.getSpeedModifier()
  self.mob.getJumpControl().setJumpType(JumpType(if speed > 0.8'f32: 3 else: 1))
  if self.unk20 > 0:
    dec self.unk20
  var mob = self.mob
  if mob.onGround:
    if not mob.unkd7:
      mob.setJumping(false)
      self.unk20 = self.mob.getJumpControl().getJumpDelay()
      self.mob.getJumpControl().setJumpType(JumpType(0))
      mob = self.mob
    if not mob.getNavigation().isNil:
      if not self.mob.getNavigation().isDone() and self.unk20 == 0:
        let path = self.mob.getNavigation().getPath()
        let wanted = self.getWantedPosition()
        var x = wanted.x
        var z = wanted.z
        if not path.isNil:
          if path.getIndex() < path.getSize():
            let cur = path.currentPos(Entity(self.mob))
            x = cur.x
            z = cur.z
        let m = self.mob
        m.rot.y = yawTowards(m, x, z)
        self.mob.unkd34 = 0
        self.mob.setJumping(true)
        self.mob.getJumpControl().resetSpeedModifier()
  if self.mob.onGround:
    if not self.mob.isJumping():
      self.mob.setSpeedModifier(0.0'f32)
  MoveControl_tick(self)

proc facePoint(self: HopMoveControl, x: float32, z: float32) {.impl: "hopmovecontrol_facePoint".} =
  let mob = self.mob
  mob.rot.y = yawTowards(mob, x, z)

proc destruct(self: HopMoveControl) {.impl: "hopmovecontrol_destruct".} =
  discard
