import api

proc construct(self: OpenDoorGoal, mob: Mob, closeDoor: bool) {.impl: "opendoorgoal_construct".} =
  construct(DoorInteractGoal(self), mob)
  self.forgetTime = 0
  self.opener = mob
  self.closeDoor = closeDoor

proc canUse(self: OpenDoorGoal): bool {.impl: "opendoorgoal_canUse".} =
  DoorInteractGoal_canUse(self)

proc canContinueToUse(self: OpenDoorGoal): bool {.impl: "opendoorgoal_canContinueToUse".} =
  if not self.closeDoor: false
  elif self.forgetTime < 1: false
  else: not self.exited

proc start(self: OpenDoorGoal) {.impl: "opendoorgoal_start".} =
  DoorInteractGoal_start(self)
  self.forgetTime = 0x14
  self.doorBlock.setToggled(self.opener.getRegion(), self.doorPos, not self.unk18, self.opener)

proc stop(self: OpenDoorGoal) {.impl: "opendoorgoal_stop".} =
  if self.closeDoor and self.exitComplete():
    self.doorBlock.setToggled(self.opener.getRegion(), self.doorPos, self.unk18, self.opener)

proc tick(self: OpenDoorGoal) {.impl: "opendoorgoal_tick".} =
  dec self.forgetTime
  DoorInteractGoal_tick(self)

proc appendDebugInfo(self: OpenDoorGoal, info: var string) {.impl: "opendoorgoal_appendDebugInfo".} =
  info.add "OpenDoor"

proc destruct(self: OpenDoorGoal) {.impl: "opendoorgoal_destruct".} =
  Goal_destruct(self)
