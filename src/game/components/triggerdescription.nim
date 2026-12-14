import api

proc construct(self: TriggerDescription) {.impl: "triggerdescription_construct".} =
  self.trigger.filter.environment.every.unk4 = 1.0
  self.trigger.filter.environment.every.unk8 = 0x1000000
  self.trigger.filter.environment.any.unk4 = 1.0
  self.trigger.filter.environment.any.unk8 = 0x1000000

proc destruct(self: TriggerDescription) {.impl: "triggerdescription_destruct".} = discard

proc parseTrigger(self: TriggerDescription, json: var JsonValue, name: cstring, docText: cstring, parser: ParserInterface): TriggerDescription {.impl: "triggerdescription_parseTrigger".} =
  discard parser.addTrigger(name, docText)
  if Description.parseTrigger(json, self.trigger, name): self else: nil
