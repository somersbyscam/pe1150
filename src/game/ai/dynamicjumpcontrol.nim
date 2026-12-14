import api

proc construct(self: DynamicJumpControl, mob: Mob) {.impl: "dynamicjumpcontrol_construct".} =
  construct(JumpControl(self), mob)
  self.jumpType = JumpType(0)
  self.jumpInfos[0] = JumpInfo(speedModifier: 0.0, jumpPower: 0.0, jumpDelay: 30, jumpDuration: 1)
  self.jumpInfos[1] = JumpInfo(speedModifier: 0.8, jumpPower: 0.1, jumpDelay: 20, jumpDuration: 3)
  self.jumpInfos[2] = JumpInfo(speedModifier: 1.0, jumpPower: 0.4, jumpDelay: 14, jumpDuration: 5)
  self.jumpInfos[3] = JumpInfo(speedModifier: 1.75, jumpPower: 0.15, jumpDelay: 1, jumpDuration: 1)

proc tick(self: DynamicJumpControl) {.impl: "dynamicjumpcontrol_tick".} =
  if self.jumping:
    self.setJumpType(JumpType(2))
    self.resetSpeedModifier()
    self.mob.setJumping(true)
  self.jumping = false

proc resetSpeedModifier(self: DynamicJumpControl) {.impl: "dynamicjumpcontrol_resetSpeedModifier".} =
  let jt = int32(self.jumpType)
  self.mob.setSpeedModifier(self.jumpInfos[jt].speedModifier * 1.5'f32)
  self.mob.setJumpDuration(self.jumpInfos[int32(self.jumpType)].jumpDuration)

proc getJumpType(self: DynamicJumpControl): JumpType {.impl: "dynamicjumpcontrol_getJumpType".} =
  self.jumpType

proc setJumpType(self: DynamicJumpControl, jumpType: JumpType) {.impl: "dynamicjumpcontrol_setJumpType".} =
  self.jumpType = jumpType

proc getJumpDelay(self: DynamicJumpControl): int32 {.impl: "dynamicjumpcontrol_getJumpDelay".} =
  self.jumpInfos[self.jumpType.int32].jumpDelay

proc getJumpPower(self: DynamicJumpControl): float32 {.impl: "dynamicjumpcontrol_getJumpPower".} =
  self.jumpInfos[self.jumpType.int32].jumpPower

proc destruct(self: DynamicJumpControl) {.impl: "dynamicjumpcontrol_destruct".} =
  discard
