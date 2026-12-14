import api

proc construct(self: var JumpInfo, speedModifier: float32, jumpPower: float32, jumpDelay: int32, jumpDuration: int32) {.impl: "jumpinfo_construct".} =
  self.speedModifier = speedModifier
  self.jumpPower = jumpPower
  self.jumpDelay = jumpDelay
  self.jumpDuration = jumpDuration
