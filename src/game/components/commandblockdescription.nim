import api

proc parseData(self: CommandBlockDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "commandblockdescription_parseData".} =
  parser.parse(doc, json, self.ticksPerCommand, "ticks_per_command", 1, "Number of ticks to wait between command executions")
  parser.parse(doc, json, self.currentTickCount, "current_tick_count", 0, "Number of ticks elapsed since the last command. Use this to make the first command execution run sooner")
  parser.parse(doc, json, self.ticking, "ticking", false, "If true, the command block will tick itself")

proc destruct(self: CommandBlockDescription) {.impl: "commandblockdescription_destruct".} = discard
