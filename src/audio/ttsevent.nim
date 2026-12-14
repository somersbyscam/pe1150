import api

proc construct(self: TTSEvent) {.impl: "ttsevent_construct".} =
  self.text = ""
  self.priority = TTSEventPriority(0)
  self.timestamp = libcTime()

proc construct(self: TTSEvent, text: string) {.impl: "ttsevent_constructV2".} =
  self.text = text
  self.priority = TTSEventPriority(0)
  self.timestamp = libcTime()

proc construct(self: TTSEvent, text: string, priority: TTSEventPriority) {.impl: "ttsevent_constructV3".} =
  self.text = text
  self.priority = priority
  self.timestamp = libcTime()

proc construct(self: TTSEvent, other: TTSEvent) {.impl: "ttsevent_constructV4".} =
  self.text = other.text
  self.priority = other.priority
  self.timestamp = libcTime()

proc destruct(self: TTSEvent) {.impl: "ttsevent_destruct".} =
  discard

proc getText(self: TTSEvent): string {.impl: "ttsevent_getText".} =
  self.text

proc getPriority(self: TTSEvent): TTSEventPriority {.impl: "ttsevent_getPriority".} =
  self.priority

proc assign(self: TTSEvent, other: TTSEvent): TTSEvent {.impl: "ttsevent_assign".} =
  if self != other:
    self.text = other.text
    self.priority = other.priority
    self.timestamp = other.timestamp
  self
