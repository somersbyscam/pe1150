import api

proc construct(self: var InitOnce, action: proc () {.closure, raises: [].}) {.impl: "initonce_construct".} =
  self.done = false
  self.action = action

proc setInitAction(self: var InitOnce, action: proc () {.closure, raises: [].}) {.impl: "initonce_setInitAction".} =
  self.action = action

proc initOnce(self: var InitOnce) {.impl: "initonce_initOnce".} =
  if not self.done and self.action != nil:
    {.cast(raises: []).}:
      self.action()
    self.done = true
