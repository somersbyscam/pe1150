import api
import game/components/componentstypes

proc construct(self: LookAtDescription) {.impl: "lookatdescription_construct".} =
  self.setTarget = true
  self.searchRadius = 10.0
  self.allowInvulnerable = false
  self.filter.environment.every.unk4 = 1.0
  self.filter.environment.every.unk8 = 0x1000000
  self.filter.environment.any.unk4 = 1.0
  self.filter.environment.any.unk8 = 0x1000000
  self.lookEvent.filter.environment.every.unk4 = 1.0
  self.lookEvent.filter.environment.every.unk8 = 0x1000000
  self.lookEvent.filter.environment.any.unk4 = 1.0
  self.lookEvent.filter.environment.any.unk8 = 0x1000000

proc parseData(self: LookAtDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "lookatdescription_parseData".} =
  parser.parse(doc, json, self.setTarget, "setTarget", true, "If true, this entity will set the attack target as the entity that looked at it")
  parser.parse(doc, json, self.searchRadius, "searchRadius", 1e+01'f32, "Maximum distance this entity will look for another entity looking at it")
  parser.parse(doc, json, self.allowInvulnerable, "mAllowInvulnerable", false, "If true, invulnerable entities (e.g. Players in creative mode) are considered valid targets")
  parser.parse(doc, json, self.lookCooldown, "look_cooldown", "The range for the random amount of time during which the entity is 'cooling down' and won't get angered or look for a target")
  self.filter.kind = dfkAllOf
  parser.parse(doc, json, self.filter.children, "filters", "player", "Defines the entities that can trigger this component")
  parser.parse(doc, json, self.lookEvent, "look_event", "Event to run when the entities specified in filters look at this entity")

proc destruct(self: LookAtDescription) {.impl: "lookatdescription_destruct".} = discard
