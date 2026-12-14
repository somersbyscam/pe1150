import api
import game/components/componentstypes

proc construct(self: IgniteSubcomponent) {.impl: "ignitesubcomponent_construct".} = discard

proc destruct(self: IgniteSubcomponent) {.impl: "ignitesubcomponent_destruct".} = discard

proc readfromJSON(self: IgniteSubcomponent, json: var JsonValue) {.impl: "ignitesubcomponent_readfromJSON".} = discard

proc doOnHitEffect(self: IgniteSubcomponent, projectile: ProjectileComponent) {.impl: "ignitesubcomponent_doOnHitEffect".} =
  var params: VariantParameterList
  projectile.entity.initParams(params)
  let d = projectile.entity.description
  discard d[].executeTrigger(projectile.entity, d.onIgnite.trigger, params)
