import api

proc construct(self: TargetNearbyDescription) {.impl: "targetnearbydescription_construct".} =
  self.onInsideRange.filter.environment.every.unk4 = 1.0
  self.onInsideRange.filter.environment.every.unk8 = 0x1000000
  self.onInsideRange.filter.environment.any.unk4 = 1.0
  self.onInsideRange.filter.environment.any.unk8 = 0x1000000
  self.onOutsideRange.filter.environment.every.unk4 = 1.0
  self.onOutsideRange.filter.environment.every.unk8 = 0x1000000
  self.onOutsideRange.filter.environment.any.unk4 = 1.0
  self.onOutsideRange.filter.environment.any.unk8 = 0x1000000

proc destruct(self: TargetNearbyDescription) {.impl: "targetnearbydescription_destruct".} = discard

proc parseData(self: TargetNearbyDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "targetnearbydescription_parseData".} =
  parser.parse(doc, json, self.insideRange, "inside_range", 1.0'f32, "Maximum distance in blocks that another entity will be considered in the 'inside' range")
  parser.parse(doc, json, self.outsideRange, "outside_range", 5.0'f32, "Maximum distance in blocks that another entity will be considered in the 'outside' range")
  parser.parse(doc, json, self.onInsideRange, "on_inside_range", "Event to call when an entity gets in the inside range. Can specify 'event' for the name of the event and 'target' for the target of the event")
  parser.parse(doc, json, self.onOutsideRange, "on_outside_range", "Event to call when an entity gets in the outside range. Can specify 'event' for the name of the event and 'target' for the target of the event")
