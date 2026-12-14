import api

proc construct(self: var GGDevice) {.impl: "ggdevice_construct".} =
  self.events = @[]

proc destruct(self: var GGDevice) {.impl: "ggdevice_destruct".} =
  self.events = @[]

proc getNextGGEvent(self: var GGDevice): GGEvent {.impl: "ggdevice_getNextGGEvent".} =
  if self.events.len == 0:
    return
  result = self.events[0]
  self.events.delete(0)

proc addGGEvent(self: var GGDevice, event: GGInputEvent, id: uint32, x: float32, y: float32, z: float32) {.impl: "ggdevice_addGGEvent".} =
  self.events.add GGEvent(event: event, id: id, x: x, y: y, z: z)

proc clearEvents(self: var GGDevice) {.impl: "ggdevice_clearEvents".} =
  self.events.setLen(0)
