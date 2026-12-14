import api

proc parseData(self: DefaultLookAngleDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "defaultlookangledescription_parseData".} =
  parser.parse(doc, json, self.value, "value", 0.0'f32, "Angle in degrees")

proc destruct(self: DefaultLookAngleDescription) {.impl: "defaultlookangledescription_destruct".} = discard
