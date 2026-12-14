import api

proc parseData(self: ExplodableDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "explodabledescription_parseData".} =
  parser.parse(doc, json, self.fuseLength, "fuseLength", "The range for the random amount of time the fuse will be lit before exploding. A negative value means the explosion will be immediate")
  parser.parse(doc, json, self.power, "power", 3.0'f32, "The radius of the explosion in blocks and the amount of damage the explosion deals")
  parser.parse(doc, json, self.maxResistance, "maxResistance", 3.4028235e+38'f32, "Blocks with less resistance than this value will be broken by the explosion")
  parser.parse(doc, json, self.fuseLit, "fuseLit", false, "If true, the fuse is already lit when this component is added to the entity")
  parser.parse(doc, json, self.causesFire, "causesFire", false, "If true, blocks in the explosion radius will be set on fire")
  parser.parse(doc, json, self.breaksBlocks, "breaks_blocks", true, "If true, the explosion will destroy blocks in the explosion radius")
  parser.parse(doc, json, self.fireAffectedByGriefing, "fireAffectedByGriefing", false, "If true, whether the explosion causes fire is affected by the mob griefing game rule")
  parser.parse(doc, json, self.destroyAffectedByGriefing, "destroyAffectedByGriefing", false, "If true, whether the explosion breaks blocks is affected by the mob griefing game rule")

proc destruct(self: ExplodableDescription) {.impl: "explodabledescription_destruct".} = discard
