import api

proc next(T: typedesc[DeviceButtons]): bool {.impl: "devicebuttons_next".} =
  DeviceButtons.sEventQueue.len != 0

proc getNextEvent(T: typedesc[DeviceButtons]): DeviceButtonEvent {.impl: "devicebuttons_getNextEvent".} =
  if DeviceButtons.sEventQueue.len == 0:
    return
  result = DeviceButtons.sEventQueue[0]
  DeviceButtons.sEventQueue.delete(0)

proc feedButton(T: typedesc[DeviceButtons], button: int32, state: DeviceButtonState) {.impl: "devicebuttons_feedButton".} =
  DeviceButtons.sEventQueue.add DeviceButtonEvent(button: button, state: state)
