import api

proc construct(self: TameableDescription) {.impl: "tameabledescription_construct".} =
  self.probability = 1.0'f32
  self.tameEvent.filter.environment.every.unk4 = 1.0
  self.tameEvent.filter.environment.every.unk8 = 0x1000000
  self.tameEvent.filter.environment.any.unk4 = 1.0
  self.tameEvent.filter.environment.any.unk8 = 0x1000000

proc parseData(self: TameableDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "tameabledescription_parseData".} =
  parser.parse(doc, json, self.probability, "probability", 1.0'f32, "The chance of taming the entity with each item use between 0.0 and 1.0, where 1.0 is 100%")
  var value = self.probability
  if value < 0.0'f32:
    value = 0.0'f32
  if not (1.0'f32 >= value):
    value = 1.0'f32
  self.probability = value
  var items: SortedSet[Unowned[Item]]
  parser.parse(doc, json, items, "tameItems", "The list of items that can be used to tame this entity")
  self.tameItems = items
  parser.parse(doc, json, self.tameEvent, "tame_event", "Event to run when this entity becomes tamed")

proc destruct(self: TameableDescription) {.impl: "tameabledescription_destruct".} = discard
