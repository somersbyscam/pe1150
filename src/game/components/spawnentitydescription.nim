import api

proc destruct(self: SpawnEntityDescription) {.impl: "spawnentitydescription_destruct".} = discard

proc parseData(self: SpawnEntityDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "spawnentitydescription_parseData".} =
  parser.parse(doc, json, self.minWaitTime, "min_wait_time", 300, "Minimum amount of time to randomly wait in seconds before another entity is spawned")
  parser.parse(doc, json, self.maxWaitTime, "max_wait_time", 600, "Maximum amount of time to randomly wait in seconds before another entity is spawned")
  let minWait = self.minWaitTime
  if self.maxWaitTime < minWait:
    self.minWaitTime = self.maxWaitTime
    self.maxWaitTime = minWait
  parser.parse(doc, json, self.spawnSound, "spawn_sound", "plop", "Name of the sound effect to play when the entity is spawned")
  var itemName = ""
  parser.parse(doc, json, itemName, "spawn_item", "egg", "Name of the item to spawn")
  self.spawnItem = Item.lookupByName(itemName, true)
  parser.parse(doc, json, self.spawnEntity, "spawn_entity", "", "Identifier of the entity to spawn. Leave empty to spawn the item defined above instead")
  self.shouldSpawnEntity = self.spawnEntity == ""
  parser.parse(doc, json, self.spawnMethod, "spawn_method", "born", "Method to use to spawn the entity")
  parser.parse(doc, json, self.spawnEvent, "spawn_event", "minecraft:entity_born", "Event to call when the entity is spawned")
