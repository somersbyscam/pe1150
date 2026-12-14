import api

proc setSpeedModifier(self: JumpControl, speed: float32) {.impl: "jumpcontrol_setSpeedModifier".} =
  discard

proc construct(self: JumpControl, mob: Mob) {.impl: "jumpcontrol_construct".} =
  self.mob = mob
  self.jumping = false

proc jump(self: JumpControl) {.impl: "jumpcontrol_jump".} =
  self.jumping = true

proc tick(self: JumpControl) {.impl: "jumpcontrol_tick".} =
  self.mob.setJumping(self.jumping)
  self.jumping = false

proc getJumpPower(self: JumpControl): float32 {.impl: "jumpcontrol_getJumpPower".} =
  0.42

proc getJumpDelay(self: JumpControl): int32 {.impl: "jumpcontrol_getJumpDelay".} =
  0

proc destruct(self: JumpControl) {.impl: "jumpcontrol_destruct".} =
  discard

proc getJumpType(self: JumpControl): JumpType {.impl: "jumpcontrol_getJumpType".} =
  JumpType(0)

proc setJumpType(self: JumpControl, jumpType: JumpType) {.impl: "jumpcontrol_setJumpType".} =
  discard

proc resetSpeedModifier(self: JumpControl) {.impl: "jumpcontrol_resetSpeedModifier".} =
  discard
