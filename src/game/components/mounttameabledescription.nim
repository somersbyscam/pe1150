import api
import game/components/componentstypes

proc construct(self: MountTameableDescription) {.impl: "mounttameabledescription_construct".} =
  self.minTemper = 0
  self.maxTemper = 100
  self.attemptTemperMod = 5
  self.tameEvent.filter.environment.every.unk4 = 1.0
  self.tameEvent.filter.environment.every.unk8 = 0x1000000
  self.tameEvent.filter.environment.any.unk4 = 1.0
  self.tameEvent.filter.environment.any.unk8 = 0x1000000

proc destruct(self: MountTameableDescription) {.impl: "mounttameabledescription_destruct".} = discard

proc parseData(self: MountTameableDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "mounttameabledescription_parseData".} =
  parser.parse(doc, json, self.minTemper, "minTemper", 0, "The minimum value for the entity's random starting temper")
  parser.parse(doc, json, self.maxTemper, "maxTemper", 100, "The maximum value for the entity's random starting temper")
  parser.parse(doc, json, self.feedText, "feed_text", "", "The text that shows in the feeding interact button")
  parser.parse(doc, json, self.rideText, "ride_text", "", "The text that shows in the riding interact button")
  parser.parse(doc, json, self.attemptTemperMod, "attemptTemperMod", 5, "The amount the entity's temper will increase when mounted")
  var feeds = JsonValue(kind: jvNull)
  parser.parse(doc, json, feeds, "feedItems", "The list of items that can be used to increase the entity's temper and speed up the taming process")
  if not feeds.isNull and feeds.isArray:
    for v in feeds:
      var feed = FeedItem(value: 1'f32)
      parser.parse(doc, v, feed.item, "item", "", "Name of the item this entity likes and can be used to increase this entity's temper")
      parser.parse(doc, v, feed.value, "temperMod", 0'f32, "The amount of temper this entity gains when fed this item")
      if feed.item != nil:
        self.feedItems.add feed
  var rejects = JsonValue(kind: jvNull)
  parser.parse(doc, json, rejects, "autoRejectItems", "The list of items that, if carried while interacting with the entity, will anger it")
  if not rejects.isNull and rejects.isArray:
    for v in rejects:
      var item: Item = nil
      parser.parse(doc, v, item, "item", "", "Name of the item this entity dislikes and will cause it to get angry if used while untamed")
      if item != nil:
        self.autoRejectItems.add unowned(item)
  parser.parse(doc, json, self.tameEvent, "tame_event", "Event that triggers when the entity becomes tamed")
