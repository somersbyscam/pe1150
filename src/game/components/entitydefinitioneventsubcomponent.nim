import api
import game/components/componentstypes

proc construct(self: EntityDefinitionEventSubcomponent) {.impl: "entitydefinitioneventsubcomponent_construct".} =
  self.eventTrigger.filter.environment.every.unk4 = 1.0
  self.eventTrigger.filter.environment.every.unk8 = 0x1000000
  self.eventTrigger.filter.environment.any.unk4 = 1.0
  self.eventTrigger.filter.environment.any.unk8 = 0x1000000

proc destruct(self: EntityDefinitionEventSubcomponent) {.impl: "entitydefinitioneventsubcomponent_destruct".} = discard

proc readfromJSON(self: EntityDefinitionEventSubcomponent, json: var JsonValue) {.impl: "entitydefinitioneventsubcomponent_readfromJSON".} =
  self.affectShooter = json["affectShooter"].asBool(self.affectShooter)
  self.affectProjectile = json["affectProjectile"].asBool(self.affectProjectile)
  self.affectTarget = json["affectTarget"].asBool(self.affectTarget)
  self.affectSplashArea = json["affectSplashArea"].asBool(self.affectSplashArea)
  self.splashArea = json["splashArea"].asFloat(self.splashArea)
  discard Description.parseTrigger(json, self.eventTrigger, "eventTrigger")

proc doOnHitEffect(self: EntityDefinitionEventSubcomponent, projectile: ProjectileComponent) {.impl: "entitydefinitioneventsubcomponent_doOnHitEffect".} =
  var params: VariantParameterList
  projectile.entity.initParams(params)
  var none: VariantParameterList
  if self.eventTrigger.canTrigger(projectile.entity, none):
    projectile.entity.description[].forceExecuteTrigger(projectile.entity, self.eventTrigger, params)
