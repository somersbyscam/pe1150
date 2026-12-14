import api

proc construct(self: AttackDamageMobEffect, id: int32, resourceName: string, descriptionId: string, harmful: bool, color: int32, icon: int32) {.impl: "attackdamagemobeffect_construct".} =
  construct(MobEffect(self), id, resourceName, descriptionId, harmful, color, icon)

proc getAttributeModifierValue(self: AttackDamageMobEffect, amplifier: int32, modifier: AttributeModifier): float32 {.impl: "attackdamagemobeffect_getAttributeModifierValue".} =
  let f = if self.id == MobEffect.WEAKNESS.getId(): -0.5'f32 else: 1.3'f32
  (float32(amplifier) + 1.0'f32) * f

proc destruct(self: AttackDamageMobEffect) {.impl: "attackdamagemobeffect_destruct".} =
  discard
