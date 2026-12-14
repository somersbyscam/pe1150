import api

proc construct(self: SittableDescription) {.impl: "sittabledescription_construct".} =
  self.sitEvent.filter.environment.every.unk4 = 1.0
  self.sitEvent.filter.environment.every.unk8 = 0x1000000
  self.sitEvent.filter.environment.any.unk4 = 1.0
  self.sitEvent.filter.environment.any.unk8 = 0x1000000
  self.standEvent.filter.environment.every.unk4 = 1.0
  self.standEvent.filter.environment.every.unk8 = 0x1000000
  self.standEvent.filter.environment.any.unk4 = 1.0
  self.standEvent.filter.environment.any.unk8 = 0x1000000

proc destruct(self: SittableDescription) {.impl: "sittabledescription_destruct".} = discard

proc parseData(self: SittableDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "sittabledescription_parseData".} =
  parser.parse(doc, json, self.sitEvent, "sit_event", "Event to run when the entity enters the 'sit' state")
  parser.parse(doc, json, self.standEvent, "stand_event", "Event to run when the entity exits the 'sit' state")
