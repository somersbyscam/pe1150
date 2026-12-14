import api

proc parseData(self: FootSizeDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "footsizedescription_parseData".} =
  parser.parse(doc, json, self.value, "value", 0.5'f32, "The value of the size of the entity's step")

proc destruct(self: FootSizeDescription) {.impl: "footsizedescription_destruct".} = discard
