import api

proc parseProperty(self: PropertyDescription, json: var JsonValue, name: cstring, docText: cstring, parser: ParserInterface): PropertyDescription {.impl: "propertydescription_parseProperty".} =
  let doc = parser.addProperty(name, docText)
  let d = self.parseDescription(json, name, parser, doc)
  if d == nil: nil else: PropertyDescription(d)

proc destruct(self: PropertyDescription) {.impl: "propertydescription_destruct".} = discard
