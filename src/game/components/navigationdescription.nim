import api

proc parseData(self: NavigationDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "navigationdescription_parseData".} =
  parser.parse(doc, json, self.canFloat, "can_float", false, "Tells the pathfinder whether or not it can float in water")
  parser.parse(doc, json, self.avoidSun, "avoid_sun", false, "Whether or not the pathfinder should avoid tiles that are exposed to the when creating paths")
  parser.parse(doc, json, self.canPassDoors, "can_pass_doors", true, "Whether a path can be created through a door")
  parser.parse(doc, json, self.canOpenDoors, "can_open_doors", false, "Tells the pathfinder that it can path through a closed door assuming the AI will open the door")
  parser.parse(doc, json, self.avoidWater, "avoid_water", false, "Tells the pathfinder to avoid water when creating a path")
  parser.parse(doc, json, self.avoidPortals, "avoid_portals", false, "Tells the pathfinder to avoid portals (like nether portals) when finding a path")

proc destruct(self: NavigationDescription) {.impl: "navigationdescription_destruct".} = discard
