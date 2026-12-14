import api

proc parseData(self: FamilyTypeDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "familytypedescription_parseData".} =
  parser.parse(doc, json, self.family, "family", "List of family names")

proc destruct(self: FamilyTypeDescription) {.impl: "familytypedescription_destruct".} = discard
