import api

proc parseData(self: BreatheableDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "breatheabledescription_parseData".} =
  parser.parse(doc, json, self.totalSupply, "totalSupply", 15, "Time in seconds the entity can hold its breath")
  parser.parse(doc, json, self.suffocateTime, "suffocateTime", -20, "Time in seconds between suffocation damage")
  parser.parse(doc, json, self.breathesAir, "breathesAir", true, "If true, this entity can breathe in air")
  parser.parse(doc, json, self.breathesWater, "breathesWater", false, "If true, this entity can breathe in water")
  parser.parse(doc, json, self.breathesLava, "breathesLava", false, "If true, this entity can breathe in lava")
  parser.parse(doc, json, self.breathesSolids, "breathesSolids", false, "If true, this entity can breathe in solid blocks")
  parser.parse(doc, json, self.generatesBubbles, "generatesBubbles", true, "If true, this entity will have visible bubbles while in water")
  parser.parse(doc, json, self.breatheBlocks, "breatheBlocks", "List of blocks this entity can breathe in, in addition to the above")
  parser.parse(doc, json, self.nonBreatheBlocks, "nonBreatheBlocks", "List of blocks this entity can't breathe in, in addition to the above")

proc destruct(self: BreatheableDescription) {.impl: "breatheabledescription_destruct".} = discard
