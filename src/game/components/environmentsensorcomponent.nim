import api
import game/components/componentstypes

proc construct(self: var EnvironmentSensorComponent, entity: Entity) {.impl: "environmentsensorcomponent_construct".} = self.entity = entity

proc initFromDefinition(T: typedesc[EnvironmentSensorComponent]) {.impl: "environmentsensorcomponent_initFromDefinition".} = discard

proc tick(self: var EnvironmentSensorComponent) {.impl: "environmentsensorcomponent_tick".} =
  let sensor = self.entity.description.environmentSensor
  var params: VariantParameterList
  self.entity.initParams(params)
  for t in sensor.triggers:
    if t.canTrigger(self.entity, params):
      self.entity.description[].forceExecuteTrigger(self.entity, t, params)
