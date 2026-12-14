import api
import game/components/componentstypes

proc parseData(self: HealableDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "healabledescription_parseData".} =
  var list = JsonValue(kind: jvNull)
  parser.parse(doc, json, list, "items", "The list of items that can be used to heal this entity")
  if not list.isNull and list.isArray:
    for v in list:
      var entry = v
      var feed = FeedItem(value: 1'f32)
      if not entry.isObject:
        feed.item = Item.lookupByName(entry.asString(""), true)
      else:
        parser.parse(doc, entry, feed.item, "item", "", "Name of the item this entity likes and can be used to heal this entity")
        parser.parse(doc, entry, feed.value, "heal_amount", 1'f32, "The amount of health this entity gains when fed this item")
      if feed.item != nil:
        self.items.add feed

proc destruct(self: HealableDescription) {.impl: "healabledescription_destruct".} = discard
