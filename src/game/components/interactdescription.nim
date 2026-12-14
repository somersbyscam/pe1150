import api
import game/components/componentstypes

proc parseData(self: InteractDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "interactdescription_parseData".} =
  if not json.isObject:
    if json.isArray:
      for v in json:
        var entry = v
        self.parseInteraction(entry, parser, doc)
  else:
    self.parseInteraction(json, parser, doc)

proc parseInteraction(self: InteractDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "interactdescription_parseInteraction".} =
  var i: Interaction
  construct(i)
  var cooldown = 0'f32
  parser.parse(doc, json, cooldown, "cooldown", 0'f32, "Time in seconds before this entity can be interacted with again")
  i.cooldown = ftoi(cooldown * 20'f32)
  parser.parse(doc, json, i.swing, "swing", false, "If true, the player will do the 'swing' animation when interacting with this entity")
  parser.parse(doc, json, i.useItem, "use_item", false, "If true, the interaction will use an item")
  parser.parse(doc, json, i.hurtItem, "hurt_item", 0, "The amount of damage the item will take when used to interact with this entity. A value of 0 means the item won't lose durability")
  parser.parse(doc, json, i.interactText, "interact_text", "", "Text to show when the player is able to interact in this way with this entity")
  var addItems = JsonValue(kind: jvNull)
  parser.parse(doc, json, addItems, "add_items", "Loot table with items to add to the player's inventory upon successful interaction")
  if addItems.isObject:
    parser.parse(doc, addItems, i.addItemsTable, "table", "", "File path, relative to the Behavior Pack's path, to the loot table file")
  var spawnItems = JsonValue(kind: jvNull)
  parser.parse(doc, json, spawnItems, "spawn_items", "Loot table with items to drop on the ground upon successful interaction")
  if spawnItems.isObject:
    parser.parse(doc, spawnItems, i.spawnItemsTable, "table", "", "File path, relative to the Behavior Pack's path, to the loot table file")
  parser.parse(doc, json, i.transformToItem, "transform_to_item", "", "The item used will transform to this item upon successful interaction. Format: itemName:auxValue")
  parser.parse(doc, json, i.playSounds, "play_sounds", "", "List of sounds to play when the interaction occurs")
  parser.parse(doc, json, i.spawnEntities, "spawn_entities", "", "List of entities to spawn when the interaction occurs")
  parser.parse(doc, json, i.onInteract, "on_interact", "Event to fire when the interaction occurs")
  self.interactions.add i

proc destruct(self: InteractDescription) {.impl: "interactdescription_destruct".} = discard
