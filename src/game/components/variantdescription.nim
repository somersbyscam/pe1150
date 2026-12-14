import api

proc parseData(self: VariantDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "variantdescription_parseData".} =
  parser.parse(doc, json, self.value, "value", 1, "The ID of the variant. By convention, 0 is the ID of the base entity")

proc destruct(self: VariantDescription) {.impl: "variantdescription_destruct".} = discard
