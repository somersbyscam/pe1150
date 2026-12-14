import api
import clientinputactions

proc keyName(key: int32): string =
  case key
  of 8: "BACK"
  of 9: "TAB"
  of 13: "RETURN"
  of 16: "SHIFT"
  of 17: "CONTROL"
  of 19: "PAUSE"
  of 20: "CAPITAL"
  of 27: "ESCAPE"
  of 32: "SPACE"
  of 33: "PRIOR"
  of 34: "NEXT"
  of 35: "END"
  of 36: "HOME"
  of 37: "LEFT"
  of 38: "UP"
  of 39: "RIGHT"
  of 40: "DOWN"
  of 45: "INSERT"
  of 46: "DELETE"
  of 48 .. 57, 65 .. 90: $char(key)
  of 96 .. 105: "NUMPAD" & $(key - 96)
  of 106: "MULTIPLY"
  of 107: "ADD"
  of 109: "SUBTRACT"
  of 110: "DECIMAL"
  of 111: "DIVIDE"
  of 112 .. 124: "F" & $(key - 111)
  of 144: "NUMLOCK"
  of 145: "SCROLL"
  of 186: "SEMICOLON"
  of 187: "EQUALS"
  of 188: "COMMA"
  of 189: "MINUS"
  of 190: "PERIOD"
  of 191: "SLASH"
  of 192: "GRAVE"
  of 219: "LBRACKET"
  of 220: "BACKSLASH"
  of 221: "RBRACKET"
  of 222: "APOSTRAPHE"
  else: ""

proc construct(self: KeyboardRemappingLayout, a0: bool, eduMode: bool) {.impl: "keyboardremappinglayout_construct".} =
  construct(RemappingLayout(self))
  self.populateDefaultBindings(false, eduMode)
  self.resetToDefaultMapping()

proc populateDefaultBindings(self: KeyboardRemappingLayout, a0: bool, eduMode: bool) {.impl: "keyboardremappinglayout_populateDefaultBindings".} =
  template bindAction(id: int32, codes: varargs[int32]) =
    self.defaultKeymappings.add Keymapping(action: remappingActionName(id), keys: @codes)
  bindAction(0, -99'i32)
  bindAction(1, -97'i32)
  bindAction(2, -98'i32)
  bindAction(3, 0x51'i32)
  for slot in 0'i32 .. 8'i32:
    bindAction(4 + slot, 0x31'i32 + slot)
  if eduMode:
    bindAction(13, 0x30'i32)
  bindAction(14, 0x45'i32)
  bindAction(15, 0x74'i32)
  bindAction(16, 0x20'i32)
  bindAction(17, 0x10'i32)
  bindAction(18, 0x11'i32)
  bindAction(19, 0x41'i32)
  bindAction(20, 0x44'i32)
  bindAction(21, 0x53'i32)
  bindAction(22, 0x57'i32)
  bindAction(30, 0x5a'i32)
  bindAction(23, 0x54'i32, 0x0d'i32)
  bindAction(33, 0xbf'i32)

proc destruct(self: KeyboardRemappingLayout) {.impl: "keyboardremappinglayout_destruct".} =
  self.keymappings = @[]
  self.defaultKeymappings = @[]

proc setMappingWithRawInput(self: KeyboardRemappingLayout, action: string, key: int32, rawType: RawInputType) {.impl: "keyboardremappinglayout_setMappingWithRawInput".} =
  let code = if int32(rawType) == 1: key - 100 else: key
  for m in self.keymappings.mitems:
    if m.getAction() == action:
      m.setKeys(@[code])
      return

proc getMappedKeyName(self: KeyboardRemappingLayout, key: int32): string {.impl: "keyboardremappinglayout_getMappedKeyName".} =
  if key == 0:
    return I18n.get("gui.none")
  if key < 0:
    return I18n.get("controllerLayoutScreen.button") & $(key + 100)
  let name = keyName(key)
  if name.len != 0:
    return name
  I18n.get("controllerLayoutScreen.button") & $key

proc getAdjustedKey(self: KeyboardRemappingLayout, key: int32): int32 {.impl: "keyboardremappinglayout_getAdjustedKey".} =
  if key < 0: key + 100 else: key

proc getSaveString(self: KeyboardRemappingLayout, action: string): string {.impl: "keyboardremappinglayout_getSaveString".} =
  "key_" & action
