import api
import game/components/componentstypes

proc parseComponent(self: ComponentDescription, json: var JsonValue, name: cstring, docText: cstring, parser: ParserInterface): ComponentDescription {.impl: "componentdescription_parseComponent".} =
  let doc = parser.addComponent(name, docText)
  let d = self.parseDescription(json, name, parser, doc)
  if d == nil: nil else: ComponentDescription(d)

proc destruct(self: ComponentDescription) {.impl: "componentdescription_destruct".} = discard
