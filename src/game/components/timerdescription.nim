import api

proc construct(self: TimerDescription) {.impl: "timerdescription_construct".} =
  self.looping = true
  self.randomInterval = true
  self.timeDownEvent.filter.environment.every.unk4 = 1.0
  self.timeDownEvent.filter.environment.every.unk8 = 0x1000000
  self.timeDownEvent.filter.environment.any.unk4 = 1.0
  self.timeDownEvent.filter.environment.any.unk8 = 0x1000000

proc parseData(self: TimerDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "timerdescription_parseData".} =
  parser.parse(doc, json, self.looping, "looping", true, "If true, the timer will restart every time after it fires")
  parser.parse(doc, json, self.randomInterval, "randomInterval", true, "If true, the amount of time on the timer will be random between the min and max values specified in time")
  parser.parse(doc, json, self.time, "time", "Amount of time in seconds for the timer. Can be specified as a number or a pair of numbers (min and max)")
  parser.parse(doc, json, self.timeDownEvent, "time_down_event", "Event to fire when the time on the timer runs out")

proc destruct(self: TimerDescription) {.impl: "timerdescription_destruct".} = discard
