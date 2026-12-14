import api

proc parseData(self: AngryDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "angrydescription_parseData".} =
  parser.parse(doc, json, self.duration, "duration", 25, "The amount of time in seconds that the entity will be angry")
  self.duration = self.duration *% 20
  parser.parse(doc, json, self.broadcastAnger, "broadcastAnger", false, "If true, other entities of the same entity definition within the broadcastRange will also become angry")
  parser.parse(doc, json, self.broadcastRange, "broadcastRange", 20, "Distance in blocks within which other entities of the same entity definition will become angry")
  self.broadcastRange = if -1 < self.broadcastRange: self.broadcastRange else: 0
  parser.parse(doc, json, self.calmEvent, "calm_event", "Event to run after the number of seconds specified in duration expires (when the entity stops being 'angry'")

proc destruct(self: AngryDescription) {.impl: "angrydescription_destruct".} = discard

proc construct(self: AngryDescription) {.impl: "angrydescription_construct".} =
  self.duration = 25
  self.broadcastAnger = false
  self.broadcastRange = 20
  self.calmEvent.filter.environment.every.unk4 = 1.0
  self.calmEvent.filter.environment.every.unk8 = 0x1000000
  self.calmEvent.filter.environment.any.unk4 = 1.0
  self.calmEvent.filter.environment.any.unk8 = 0x1000000
