import api

proc parseData(self: ScaleByAgeDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "scalebyagedescription_parseData".} =
  parser.parse(doc, json, self.startScale, "start_scale", 1.0'f32, "Initial scale of the newborn entity")
  parser.parse(doc, json, self.endScale, "end_scale", 1.0'f32, "Ending scale of the entity when it's fully grown")

proc destruct(self: ScaleByAgeDescription) {.impl: "scalebyagedescription_destruct".} = discard
