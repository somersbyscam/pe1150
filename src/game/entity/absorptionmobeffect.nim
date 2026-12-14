import api

proc construct(self: AbsorptionMobEffect, id: int32, resourceName: string, descriptionId: string, harmful: bool, color: int32, icon: int32) {.impl: "absorptionmobeffect_construct".} =
  construct(MobEffect(self), id, resourceName, descriptionId, harmful, color, icon)

proc removeEffects(self: AbsorptionMobEffect, mob: Mob) {.impl: "absorptionmobeffect_removeEffects".} =
  MobEffect_removeEffects(self, mob)
  mob.getMutableAttribute(SharedAttributes.ABSORPTION).resetToDefaultValue()

proc applyEffects(self: AbsorptionMobEffect, mob: Mob, duration: int32, amplifier: int32) {.impl: "absorptionmobeffect_applyEffects".} =
  mob.getMutableAttribute(SharedAttributes.ABSORPTION).resetToDefaultValue()
  MobEffect_applyEffects(self, mob, duration, amplifier)

proc destruct(self: AbsorptionMobEffect) {.impl: "absorptionmobeffect_destruct".} =
  discard
