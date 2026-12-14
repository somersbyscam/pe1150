import api
import game/components/componentstypes

proc parseData(self: BoostableDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "boostabledescription_parseData".} =
  parser.parse(doc, json, self.duration, "duration", 3.0'f32, "Time in seconds for the boost")
  parser.parse(doc, json, self.speedMultiplier, "speed_multiplier", 1.0'f32, "Factor by which the entity's normal speed increases. E.g. 2.0 means go twice as fast")
  var boosts = JsonValue(kind: jvNull)
  parser.parse(doc, json, boosts, "boost_items", "List of items that can be used to boost while riding this entity")
  if not boosts.isNull and boosts.isArray:
    for v in boosts:
      var entry = v
      if entry.isObject:
        var b = BoostItem(damage: 1)
        parser.parse(doc, entry, b.item, "item", "", "Item that can be used to boost")
        parser.parse(doc, entry, b.replaceItem, "replaceItem", "", "The item used to boost will become this item once it is used up")
        parser.parse(doc, entry, b.damage, "damage", 1, "This is the damage that the item will take each time it is used")
        if b.item != nil:
          self.boostItems.add b

proc destruct(self: BoostableDescription) {.impl: "boostabledescription_destruct".} = discard
