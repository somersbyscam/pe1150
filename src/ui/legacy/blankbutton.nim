import api

proc construct(self: BlankButton, id: int32) {.impl: "blankbutton_construct".} =
  construct(Button(self), id, "", false)
  self.visible = false

proc construct(self: BlankButton, id: int32, x: int32, y: int32, width: int32, height: int32) {.impl: "blankbutton_constructV2".} =
  construct(Button(self), id, x, y, width, height, "", false)
  self.visible = false

proc destruct(self: BlankButton) {.impl: "blankbutton_destruct".} =
  Button_destruct(self)
