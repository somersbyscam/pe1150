import api

proc construct(self: LeashableDescription) {.impl: "leashabledescription_construct".} =
  self.softDistance = 4.0
  self.hardDistance = 6.0
  self.maxDistance = 10.0
  self.onLeash.filter.environment.every.unk4 = 1.0
  self.onLeash.filter.environment.every.unk8 = 0x1000000
  self.onLeash.filter.environment.any.unk4 = 1.0
  self.onLeash.filter.environment.any.unk8 = 0x1000000
  self.onUnleash.filter.environment.every.unk4 = 1.0
  self.onUnleash.filter.environment.every.unk8 = 0x1000000
  self.onUnleash.filter.environment.any.unk4 = 1.0
  self.onUnleash.filter.environment.any.unk8 = 0x1000000

proc destruct(self: LeashableDescription) {.impl: "leashabledescription_destruct".} = discard

proc parseData(self: LeashableDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "leashabledescription_parseData".} =
  parser.parse(doc, json, self.softDistance, "soft_distance", 4.0'f32, "Distance in blocks at which the 'spring' effect starts acting to keep this entity close to the entity that leashed it")
  parser.parse(doc, json, self.hardDistance, "hard_distance", 6.0'f32, "Distance in blocks at which the leash stiffens, restricting movement")
  parser.parse(doc, json, self.maxDistance, "max_distance", 1e+01'f32, "Distance in blocks at which the leash breaks")
  parser.parse(doc, json, self.onLeash, "on_leash", "Event to call when this entity is leashed")
  parser.parse(doc, json, self.onUnleash, "on_unleash", "Event to call when this entity is unleashed")
