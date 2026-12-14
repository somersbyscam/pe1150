import api

proc destruct(self: InputDeviceMapper) {.impl: "inputdevicemapper_destruct".} =
  discard

proc clearInputDeviceQueue(self: InputDeviceMapper) {.impl: "inputdevicemapper_clearInputDeviceQueue".} =
  discard

proc getCursorPos(self: InputDeviceMapper, x: var float32, y: var float32) {.impl: "inputdevicemapper_getCursorPos".} =
  x = 0
  y = 0

proc render(self: InputDeviceMapper, context: InputRenderContext) {.impl: "inputdevicemapper_render".} =
  discard

proc setWindowSize(self: InputDeviceMapper, width: int32, height: int32) {.impl: "inputdevicemapper_setWindowSize".} =
  self.windowWidth = width
  self.windowHeight = height

proc setBindingMode(self: InputDeviceMapper, mode: InputBindingMode) {.impl: "inputdevicemapper_setBindingMode".} =
  self.bindingMode = mode

proc construct(self: InputDeviceMapper) {.impl: "inputdevicemapper_construct".} =
  self.windowWidth = -1
  self.windowHeight = -1
