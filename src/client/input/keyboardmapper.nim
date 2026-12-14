import api

proc construct(self: KeyboardMapper) {.impl: "keyboardmapper_construct".} =
  construct(InputDeviceMapper(self))

proc setMapping(self: KeyboardMapper, queue: var InputEventQueue, bindingFactory: BindingFactory, nameRegistry: var NameRegistry, mapping: InputMapping) {.impl: "keyboardmapper_setMapping".} =
  self.keyBindings.clear()
  for b in mapping.keyboardMapping.keyBindings:
    let id = nameRegistry.getNameId(b.name)
    self.keyBindings.mgetOrPut(b.key, @[]).add KeyboardKeyButtonDetails(nameId: id, focusImpact: int8(int32(b.focusImpact)))

proc clearInputDeviceQueue(self: KeyboardMapper) {.impl: "keyboardmapper_clearInputDeviceQueue".} =
  Keyboard.inputs.setLen(0)
  Keyboard.inputText.setLen(0)
  Keyboard.inputCaretLocation.setLen(0)
  Keyboard.index = -1
  Keyboard.textIndex = -1
  Keyboard.caretLocationIndex = -1

proc tick(self: KeyboardMapper, queue: var InputEventQueue): bool {.impl: "keyboardmapper_tick".} =
  result = false
  while true:
    var textDone = true
    if Keyboard.textIndex + 1 < Keyboard.inputText.len:
      inc Keyboard.textIndex
      let t = Keyboard.inputText[Keyboard.textIndex]
      queue.enqueueTextChar(t.text, t.flag, FocusImpact(0))
      textDone = false
    if Keyboard.index + 1 < Keyboard.inputs.len:
      inc Keyboard.index
      let input = Keyboard.inputs[Keyboard.index]
      let key = int32(input.key)
      result = true
      if int32(self.bindingMode) == 1:
        queue.enqueueRawInput(key, RawInputType(4), ButtonState(int32(input.state == 1)), 0, true)
      else:
        let details = self.keyBindings.getOrDefault(key)
        for i in countdown(details.high, 0):
          queue.enqueueButton(details[i].nameId, ButtonState(int32(input.state == 1)), false, FocusImpact(int32(details[i].focusImpact)), -1)
    elif textDone:
      var idx = Keyboard.caretLocationIndex
      while idx + 1 < Keyboard.inputCaretLocation.len:
        Keyboard.caretLocationIndex = idx + 1
        var value = idx + 1
        if -2 < idx:
          value = Keyboard.inputCaretLocation[idx + 1]
        queue.enqueueCaretLocation(value, FocusImpact(0))
        idx = Keyboard.caretLocationIndex
      return

proc getInputMode(self: KeyboardMapper): int32 {.impl: "keyboardmapper_getInputMode".} =
  0

proc destruct(self: KeyboardMapper) {.impl: "keyboardmapper_destruct".} =
  self.keyBindings.clear()
