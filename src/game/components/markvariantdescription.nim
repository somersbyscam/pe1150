import api

proc parseData(self: MarkVariantDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "markvariantdescription_parseData".} =
  parser.parse(doc, json, self.value, "value", 1, "The ID of the variant. By convention, 0 is the ID of the base entity")

proc destruct(self: MarkVariantDescription) {.impl: "markvariantdescription_destruct".} = discard
