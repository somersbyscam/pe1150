import api

proc parseAttribute(self: AttributeDescription, json: var JsonValue, name: cstring, docText: cstring, parser: ParserInterface): AttributeDescription {.impl: "attributedescription_parseAttribute".} =
  let doc = parser.addAttribute(name, docText)
  let d = self.parseDescription(json, name, parser, doc)
  if d == nil: nil else: AttributeDescription(d)

proc destruct(self: AttributeDescription) {.impl: "attributedescription_destruct".} = discard
