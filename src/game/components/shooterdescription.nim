import api
import game/components/componentstypes

proc parseData(self: ShooterDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "shooterdescription_parseData".} =
  parser.parse(doc, json, self.def, "def", "", "Entity definition to use as projectile for the ranged attack. The entity definition must have the projectile component to be able to be shot as a projectile")
  self.def = GlobalScope.entityTypeResolveAlias(self.def, EntityTypeNamespaceRules(1))
  parser.parse(doc, json, self.auxVal, "auxVal", -1, "ID of the Potion effect to be applied on hit")

proc destruct(self: ShooterDescription) {.impl: "shooterdescription_destruct".} = discard
