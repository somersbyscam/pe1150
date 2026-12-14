import api

proc parseData(self: PushThroughDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "pushthroughdescription_parseData".} =
  parser.parse(doc, json, self.value, "value", 0.0'f32, "The value of the entity's push-through, in blocks")

proc destruct(self: PushThroughDescription) {.impl: "pushthroughdescription_destruct".} = discard
