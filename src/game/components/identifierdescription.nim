import api
import game/components/componentstypes

proc parseProperty(self: IdentifierDescription, json: var JsonValue, name: cstring, docText: cstring, parser: ParserInterface): IdentifierDescription {.impl: "identifierdescription_parseProperty".} =
  var v = JsonValue(kind: jvNull)
  if self.startParsing(v, json, name):
    let doc = parser.addProperty(name, docText)
    parser.parse(doc, v, self.id, "id", "", "The identifier by which this entity definition can be recognized. Should be unique")
    self.id = GlobalScope.entityTypeResolveAlias(self.id, EntityTypeNamespaceRules(1))
    parser.setCurrentId(self.id)
  self

proc destruct(self: IdentifierDescription) {.impl: "identifierdescription_destruct".} = discard
