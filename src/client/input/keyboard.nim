import api

proc feedText(T: typedesc[Keyboard], a0: string, a1: bool, a2: uint8) {.impl: "keyboard_feedText".} =
  Keyboard.inputText.add TextInput(text: a0, flag: a1)
  Keyboard.lastTextId = a2
