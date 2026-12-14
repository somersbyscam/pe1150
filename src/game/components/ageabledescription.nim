import api
import game/components/componentstypes

proc construct(self: AgeableDescription) {.impl: "ageabledescription_construct".} =
  self.duration = 1200.0
  self.growUp.filter.environment.every.unk4 = 1.0
  self.growUp.filter.environment.every.unk8 = 0x1000000
  self.growUp.filter.environment.any.unk4 = 1.0
  self.growUp.filter.environment.any.unk8 = 0x1000000

proc parseData(self: AgeableDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "ageabledescription_parseData".} =
  parser.parse(doc, json, self.duration, "duration", 1.2e+03'f32, "Amount of time before the entity grows")
  var feed = JsonValue(kind: jvNull)
  parser.parse(doc, json, feed, "feedItems", "List of items that can be fed to the entity. Includes 'item' for the item name and 'growth' to define how much time it grows up by")
  if not feed.isNull:
    if not feed.isString:
      if feed.isArray:
        var item: Item = nil
        for v in feed:
          var growth = 0.1'f32
          if not v.isString:
            if v.isObject:
              item = Item.lookupByName(v["item"].asString(""), true)
              growth = v["growth"].asFloat(growth)
          else:
            item = Item.lookupByName(v.asString(""), true)
          if item != nil:
            self.feedItems.add EntityDefinitionFeedItem(item: item, growth: growth)
    else:
      let item = Item.lookupByName(feed.asString(""), true)
      if item != nil:
        self.feedItems.add EntityDefinitionFeedItem(item: item, growth: 0.1'f32)
  parser.parse(doc, json, self.growUp, "grow_up", "Event to run when this entity grows up")

proc destruct(self: AgeableDescription) {.impl: "ageabledescription_destruct".} = discard
