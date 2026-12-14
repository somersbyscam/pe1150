import api

proc construct(self: PeekDescription) {.impl: "peekdescription_construct".} =
  self.onClose.filter.environment.every.unk4 = 1.0
  self.onClose.filter.environment.every.unk8 = 0x1000000
  self.onClose.filter.environment.any.unk4 = 1.0
  self.onClose.filter.environment.any.unk8 = 0x1000000
  self.onOpen.filter.environment.every.unk4 = 1.0
  self.onOpen.filter.environment.every.unk8 = 0x1000000
  self.onOpen.filter.environment.any.unk4 = 1.0
  self.onOpen.filter.environment.any.unk8 = 0x1000000
  self.onTargetOpen.filter.environment.every.unk4 = 1.0
  self.onTargetOpen.filter.environment.every.unk8 = 0x1000000
  self.onTargetOpen.filter.environment.any.unk4 = 1.0
  self.onTargetOpen.filter.environment.any.unk8 = 0x1000000

proc destruct(self: PeekDescription) {.impl: "peekdescription_destruct".} = discard

proc parseData(self: PeekDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "peekdescription_parseData".} =
  parser.parse(doc, json, self.onOpen, "on_open", "Event to call when the entity starts peeking")
  parser.parse(doc, json, self.onClose, "on_close", "Event to call when the entity is done peeking")
  parser.parse(doc, json, self.onTargetOpen, "on_target_open", "Event to call when the entity's target entity starts peeking")
