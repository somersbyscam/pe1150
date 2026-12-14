import api

proc parseData(self: ScaleDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "scaledescription_parseData".} =
  parser.parse(doc, json, self.value, "value", 1.0'f32, "The value of the scale. 1.0 means the entity will appear at the scale they are defined in their model. Higher numbers make the entity bigger")

proc destruct(self: ScaleDescription) {.impl: "scaledescription_destruct".} = discard
