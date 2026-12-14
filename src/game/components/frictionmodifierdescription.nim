import api

proc parseData(self: FrictionModifierDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "frictionmodifierdescription_parseData".} =
  parser.parse(doc, json, self.value, "value", 1.0'f32, "The higher the number, the more the friction affects this entity. A value of 1.0 means regular friction, while 2.0 means twice as much")

proc destruct(self: FrictionModifierDescription) {.impl: "frictionmodifierdescription_destruct".} = discard
