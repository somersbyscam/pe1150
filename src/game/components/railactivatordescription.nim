import api

proc construct(self: RailActivatorDescription) {.impl: "railactivatordescription_construct".} =
  self.onActivate.filter.environment.every.unk4 = 1.0
  self.onActivate.filter.environment.every.unk8 = 0x1000000
  self.onActivate.filter.environment.any.unk4 = 1.0
  self.onActivate.filter.environment.any.unk8 = 0x1000000
  self.onDeactivate.filter.environment.every.unk4 = 1.0
  self.onDeactivate.filter.environment.every.unk8 = 0x1000000
  self.onDeactivate.filter.environment.any.unk4 = 1.0
  self.onDeactivate.filter.environment.any.unk8 = 0x1000000
  self.checkBlockTypes = false
  self.tickCommandBlockOnActivate = true
  self.tickCommandBlockOnDeactivate = false
  self.ejectOnActivate = true
  self.ejectOnDeactivate = false

proc destruct(self: RailActivatorDescription) {.impl: "railactivatordescription_destruct".} = discard

proc parseData(self: RailActivatorDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "railactivatordescription_parseData".} =
  parser.parse(doc, json, self.checkBlockTypes, "check_block_types", false, "If true, on tick this entity will trigger its on_deactivate behavior")
  parser.parse(doc, json, self.tickCommandBlockOnActivate, "tick_command_block_on_activate", true, "If true, command blocks will start ticking when passing over an activated rail")
  parser.parse(doc, json, self.tickCommandBlockOnDeactivate, "tick_command_block_on_deactivate", false, "If false, command blocks will stop ticking when passing over a deactivated rail")
  parser.parse(doc, json, self.ejectOnActivate, "eject_on_activate", true, "If true, this entity will eject all of its riders when it passes over an activated rail")
  parser.parse(doc, json, self.ejectOnDeactivate, "eject_on_deactivate", false, "If true, this entity will eject all of its riders when it passes over a deactivated rail")
  parser.parse(doc, json, self.onActivate, "on_activate", "Event to call when the rail is activated")
  parser.parse(doc, json, self.onDeactivate, "on_deactivate", "Event to call when the rail is deactivated")
