import api

proc parseData(self: TeleportDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "teleportdescription_parseData".} =
  parser.parse(doc, json, self.randomTeleports, "randomTeleports", true, "If true, the entity will teleport randomly")
  parser.parse(doc, json, self.minRandomTeleportTime, "minRandomTeleportTime", 0.0'f32, "Minimum amount of time in seconds between random teleports")
  parser.parse(doc, json, self.maxRandomTeleportTime, "maxRandomTeleportTime", 2e+01'f32, "Maximum amount of time in seconds between random teleports")
  var defaultCube = Vec3(x: 32'f32, y: 16'f32, z: 32'f32)
  parser.parse(doc, json, self.randomTeleportCube, "randomTeleportCube", defaultCube, "Entity will teleport to a random position within the area defined by this cube")
  parser.parse(doc, json, self.targetDistance, "targetDistance", 16.0'f32, "Maximum distance the entity will teleport when chasing a target")
  parser.parse(doc, json, self.targetTeleportChance, "target_teleport_chance", 1.0'f32, "The chance that the entity will teleport between 0.0 and 1.0. 1.0 means 100%")
  parser.parse(doc, json, self.lightTeleportChance, "lightTeleportChance", 0.01'f32, "Modifies the chance that the entity will teleport if the entity is in daylight")
  parser.parse(doc, json, self.darkTeleportChance, "darkTeleportChance", 0.01'f32, "Modifies the chance that the entity will teleport if the entity is in darkness")

proc destruct(self: TeleportDescription) {.impl: "teleportdescription_destruct".} = discard
