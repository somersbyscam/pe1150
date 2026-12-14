import api

proc parseData(self: AddRiderDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "addriderdescription_parseData".} =
  parser.parse(doc, json, self.entityType, "entity_type", "", "The entity type that will be riding this entity.")

proc destruct(self: AddRiderDescription) {.impl: "addriderdescription_destruct".} = discard
