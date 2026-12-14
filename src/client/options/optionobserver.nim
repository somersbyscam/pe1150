import api

proc construct(self: var OptionObserver, other: OptionObserver) {.impl: "optionobserver_construct".} =
  self.owner = other.owner
  self.callback = other.callback
  self.inputModeCallback = other.inputModeCallback
