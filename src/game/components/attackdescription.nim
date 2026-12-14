import api

proc parseData(self: AttackDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "attackdescription_parseData".} =
  parser.parse(doc, json, self.damage, "damage", "Range of the random amount of damage the melee attack deals")
  parser.parse(doc, json, self.effectName, "effect_name", "", "Name of the status ailment to apply to an entity attacked by this entity's melee attack")
  parser.parse(doc, json, self.effectDuration, "effect_duration", 0.0'f32, "Duration in seconds of the status ailment applied to the damaged entity")

proc destruct(self: AttackDescription) {.impl: "attackdescription_destruct".} = discard
