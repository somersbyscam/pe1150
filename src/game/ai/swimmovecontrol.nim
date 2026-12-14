import gamemath
import api

proc construct(self: SwimMoveControl, mob: Mob) {.impl: "swimmovecontrol_construct".} =
  construct(MoveControl(self), mob)
  self.unk20 = mob
  self.setSpeedModifier(0.5)

proc uidMod100(mob: Mob): int32 {.raises: [].} =
  let id = cast[int32](mob.getUniqueID().id and 0xffffffff'i64)
  let a = if id > 0: id else: 0'i32 -% id
  a mod 100'i32

proc tick(self: SwimMoveControl) {.impl: "swimmovecontrol_tick".} =
  let mob = self.unk20
  if not self.wanted:
    mob.setSpeed(0.0'f32)
    mob.setMoving(false)
    return
  self.wanted = false
  let dx = self.wantedPos.x - mob.pos.x
  let dy = self.wantedPos.y - mob.pos.y
  let dz = self.wantedPos.z - mob.pos.z
  let len = sqrt(dy * dy + dx * dx + dz * dz)
  if not (len >= MoveControl.MIN_SPEED_SQR):
    return
  let dyn = dy / len
  let ang = float32(float64(Math.RADDEG) * arctan2(float64(dz), float64(dx)))
  mob.rot.y = self.rotlerp(mob.rot.y, ang + -90.0'f32, self.maxTurn)
  mob.yBodyRot = mob.rot.y
  let attr = mob.getAttribute(SharedAttributes.MOVEMENT_SPEED).getCurrentValue()
  let target = self.getSpeedModifier() * attr
  let a = mob.getSpeed()
  let b = mob.getSpeed()
  mob.setSpeed((target - b) * 0.125'f32 + a)
  let scale = Math.mSinScale
  let phase = float32(self.unk20.tickCount) + float32(uidMod100(mob))
  let w = Math.mSin[int(ftoi(0.5'f32 * scale * phase)) and 0xffff] * 0.05'f32
  var yawArg = mob.rot.y * scale * Math.DEGRAD
  let i0 = ftoi(yawArg)
  yawArg = yawArg + 16384.0'f32
  let s1 = Math.mSin[int(ftoi(yawArg)) and 0xffff]
  let s0 = Math.mSin[int(i0) and 0xffff]
  mob.velocity.x = s1 * w + mob.velocity.x
  mob.velocity.z = w * s0 + mob.velocity.z
  let phase2 = float32(uidMod100(mob)) + float32(mob.tickCount)
  mob.velocity.y = (s0 + s1) * 0.0125'f32 * Math.mSin[int(ftoi(scale * 0.75'f32 * phase2)) and 0xffff] +
    mob.velocity.y
  mob.velocity.y = 0.1'f32 * dyn * mob.getSpeed() + mob.velocity.y

  mob.setMoving(true)

proc destruct(self: SwimMoveControl) {.impl: "swimmovecontrol_destruct".} =
  discard
