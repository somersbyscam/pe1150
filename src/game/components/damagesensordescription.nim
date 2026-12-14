import api
import game/components/componentstypes

proc parseData(self: DamageSensorDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "damagesensordescription_parseData".} =
  if not json.isObject:
    if json.isArray:
      for v in json:
        var entry = v
        self.parseTrigger(entry, parser, doc)
  else:
    self.parseTrigger(json, parser, doc)

proc parseTrigger(self: DamageSensorDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "damagesensordescription_parseTrigger".} =
  var t: DamageSensorTrigger
  t.onDamage.filter.environment.every.unk4 = 1.0
  t.onDamage.filter.environment.every.unk8 = 0x1000000
  t.onDamage.filter.environment.any.unk4 = 1.0
  t.onDamage.filter.environment.any.unk8 = 0x1000000
  self.triggers.add t
  let last = self.triggers.len - 1
  parser.parse(doc, json, self.triggers[last].onDamage, "on_damage", "List of triggers with the events to call when taking this specific kind of damage. Allows specifying filters for entity definitions and events")
  parser.parse(doc, json, self.triggers[last].dealsDamage, "deals_damage", true, "If true, the damage dealt to the entity will take off health from it. Set to false to make the entity ignore that damage")
  parser.parse(doc, json, self.triggers[last].cause, "cause", "", "Type of damage that triggers this set of events")

proc destruct(self: DamageSensorDescription) {.impl: "damagesensordescription_destruct".} = discard
