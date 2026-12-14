import api

proc construct(self: ShulkerBodyControl, mob: Mob) {.impl: "shulkerbodycontrol_construct".} =
  construct(BodyControl(self), mob)

proc clientTick(self: ShulkerBodyControl) {.impl: "shulkerbodycontrol_clientTick".} =
  discard

proc destruct(self: ShulkerBodyControl) {.impl: "shulkerbodycontrol_destruct".} =
  discard
