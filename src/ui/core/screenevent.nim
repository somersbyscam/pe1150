import api

proc construct(self: var ScreenEvent) {.impl: "screenevent_construct".} =
  self = ScreenEvent()
  self.unk1d = true

const eventNames = ["Undefined", "ButtonEvent", "HoverEvent", "PointerMoveEvent", "PointerHeldEvent", "FocusMoveEvent",
  "CaptureFocusPoint", "InputModeChangeEvent", "HoloInputModeChangeEvent", "ScreenViewRefresh", "ScrollDirectionEvent",
  "ScrollRequestEvent", "TextEditChange", "ToggleChangeEvent", "ControllerDirectionEvent", "RawInputEvent",
  "SliderChangeEvent", "AnimationEvent", "LockedStateEvent"]

proc toString(self: ScreenEvent): string {.impl: "screenevent_toString".} =
  if self.kind >= 0 and self.kind < eventNames.len:
    result.add eventNames[self.kind]
  result.add '\n'
  if self.kind == 1:
    var button: int16
    copyMem(addr button, unsafeAddr self.data[0], 2)
    result.add "Button id: "
    result.add $button
    result.add '\n'
    result.add "Button state: "
    result.add (if self.data[5] == 1: "Down" else: "Up")
    result.add '\n'
    var bag: pointer
    copyMem(addr bag, unsafeAddr self.data[8], sizeof(pointer))
    if bag != nil:
      result.add "Properties: "
      result.add cast[UIPropertyBag](bag).bag.toString()
      result.add '\n'
  else:
    result.add "Serialization for this event type not implemented."
    result.add '\n'
  result.add "Scope: "
  result.add (if not self.unk1c: "Controller" else: "View")
  result.add '\n'
