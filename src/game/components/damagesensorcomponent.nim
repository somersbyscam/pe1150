import api
import game/components/componentstypes

proc construct(self: var DamageSensorComponent, entity: Entity) {.impl: "damagesensorcomponent_construct".} =
  self.entity = entity
  self.fatal = false

proc initFromDefinition(T: typedesc[DamageSensorComponent]) {.impl: "damagesensorcomponent_initFromDefinition".} = discard

proc addAdditionalSaveData(self: var DamageSensorComponent, tag: CompoundTag) {.impl: "damagesensorcomponent_addAdditionalSaveData".} = discard

proc readAdditionalSaveData(self: var DamageSensorComponent, tag: CompoundTag) {.impl: "damagesensorcomponent_readAdditionalSaveData".} = discard

proc getCause(self: DamageSensorComponent): EntityDamageCause {.impl: "damagesensorcomponent_getCause".} = self.cause

proc isFatal(self: DamageSensorComponent): bool {.impl: "damagesensorcomponent_isFatal".} = self.fatal

proc recordDamage(self: var DamageSensorComponent, attacker: Entity, cause: EntityDamageCause, damage: int32, fatal: bool): bool {.impl: "damagesensorcomponent_recordDamage".} =
  self.unk4 = damage
  self.fatal = fatal
  self.cause = cause
  var params: VariantParameterList
  if attacker != nil:
    params.setParameter("self", self.entity)
    params.setParameter("other", attacker)
    if self.entity.getTarget() != nil:
      params.setParameter("target", self.entity.getTarget())
    if attacker.hasCategory(EntityCategory(1)):
      params.setPlayerParameter("player", attacker)
  var fired = false
  var deals = true
  for t in self.entity.description.damageSensor.triggers:
    let c = int32(t.cause)
    if (c == int32(cause) or c == 0x1f or c == -1) and t.onDamage.canTrigger(self.entity, params):
      self.entity.description[].forceExecuteTrigger(self.entity, t.onDamage, params)
      fired = true
      deals = t.dealsDamage
      break
  if fired: deals else: true

proc tick(T: typedesc[DamageSensorComponent]) {.impl: "damagesensorcomponent_tick".} = discard
