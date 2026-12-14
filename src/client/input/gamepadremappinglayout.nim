import api
import clientinputactions

proc addDefaults(self: GamePadRemappingLayout, rows: openArray[(int32, int32)]) =
  for row in rows:
    self.defaultKeymappings.add Keymapping(action: remappingActionName(row[0]), keys: @[row[1]])

proc construct(self: GamePadRemappingLayout, controllerType: ControllerType, a1: bool, a2: bool, a3: bool) {.impl: "gamepadremappinglayout_construct".} =
  self.controllerType = controllerType
  construct(RemappingLayout(self))
  if a3:
    self.populateMotionControllerBindings()
  elif int32(controllerType) == 2:
    self.populateGearVRBindings(a1, false)
  elif int32(controllerType) == 1:
    self.populateSingleTriggerGearVRBindings(a1, false)
  else:
    self.populateStandardBindings(a1, false)
  self.resetToDefaultMapping()

proc init(self: GamePadRemappingLayout, a0: bool, a1: bool, a2: bool) {.impl: "gamepadremappinglayout_init".} =
  if a2:
    self.populateMotionControllerBindings()
  elif int32(self.controllerType) == 2:
    self.populateGearVRBindings(a0, false)
  elif int32(self.controllerType) == 1:
    self.populateSingleTriggerGearVRBindings(a0, false)
  else:
    self.populateStandardBindings(a0, false)
  self.resetToDefaultMapping()

proc destruct(self: GamePadRemappingLayout) {.impl: "gamepadremappinglayout_destruct".} =
  self.keymappings = @[]
  self.defaultKeymappings = @[]

proc setMappingWithRawInput(self: GamePadRemappingLayout, action: string, key: int32, rawType: RawInputType) {.impl: "gamepadremappinglayout_setMappingWithRawInput".} =
  var code = key
  if int32(rawType) == 5:
    code = key + 1
  elif int32(rawType) == 6:
    code = key - 100
  for m in self.keymappings.mitems:
    if m.getAction() == action:
      m.setKeys(@[code])
      return

proc getMappedKeyName(self: GamePadRemappingLayout, key: int32): string {.impl: "gamepadremappinglayout_getMappedKeyName".} =
  if key == 0:
    return I18n.get("gui.none")
  if key < 0:
    return I18n.get("controllerLayoutScreen.trigger") & $(key + 101)
  I18n.get("controllerLayoutScreen.button") & $key

proc getSaveString(self: GamePadRemappingLayout, action: string): string {.impl: "gamepadremappinglayout_getSaveString".} =
  "ctrl_type_" & $int32(self.controllerType) & "_" & action

proc getAdjustedKey(self: GamePadRemappingLayout, key: int32): int32 {.impl: "gamepadremappinglayout_getAdjustedKey".} =
  if key < 0: key + 100
  elif key > 0: key - 1
  else: key

proc isTrigger(self: GamePadRemappingLayout, action: string): bool {.impl: "gamepadremappinglayout_isTrigger".} =
  for m in self.keymappings:
    if m.getAction() == action:
      for k in m.getKeys():
        if k < 0:
          return true
      return false
  false

proc populateStandardBindings(self: GamePadRemappingLayout, a0: bool, a1: bool) {.impl: "gamepadremappinglayout_populateStandardBindings".} =
  self.addDefaults([
    (16'i32, 1'i32), (3'i32, 6'i32), (0'i32, -99'i32), (2'i32, -100'i32), (24'i32, 3'i32), (14'i32, 4'i32),
    (25'i32, 11'i32), (26'i32, 12'i32), (15'i32, 9'i32), (17'i32, 2'i32), (27'i32, 14'i32), (28'i32, 0'i32),
    (29'i32, 10'i32), (30'i32, 7'i32), (23'i32, 8'i32), (19'i32, 0'i32), (20'i32, 0'i32), (21'i32, 0'i32), (22'i32, 0'i32)])
  if a0:
    self.addDefaults([(31'i32, 5'i32)])
  self.addDefaults([(32'i32, 13'i32)])

proc populateMotionControllerBindings(self: GamePadRemappingLayout) {.impl: "gamepadremappinglayout_populateMotionControllerBindings".} =
  self.addDefaults([
    (16'i32, 1'i32), (0'i32, -99'i32), (2'i32, 12'i32), (14'i32, 2'i32), (25'i32, 11'i32), (26'i32, -100'i32),
    (15'i32, 4'i32), (17'i32, 3'i32), (27'i32, 14'i32), (32'i32, 13'i32), (31'i32, 9'i32), (3'i32, 10'i32)])

proc populateSingleTriggerGearVRBindings(self: GamePadRemappingLayout, a0: bool, a1: bool) {.impl: "gamepadremappinglayout_populateSingleTriggerGearVRBindings".} =
  self.addDefaults([
    (16'i32, 1'i32), (3'i32, 6'i32), (0'i32, 12'i32), (2'i32, 11'i32), (24'i32, 3'i32), (14'i32, 4'i32),
    (25'i32, 7'i32), (26'i32, 8'i32), (15'i32, 9'i32), (17'i32, 2'i32), (27'i32, 14'i32), (28'i32, 0'i32),
    (29'i32, 10'i32), (30'i32, 0'i32), (23'i32, 5'i32), (19'i32, 0'i32), (20'i32, 0'i32), (21'i32, 0'i32), (22'i32, 0'i32)])
  if a0:
    self.addDefaults([(31'i32, 15'i32)])
  self.addDefaults([(32'i32, 13'i32)])

proc populateGearVRBindings(self: GamePadRemappingLayout, a0: bool, a1: bool) {.impl: "gamepadremappinglayout_populateGearVRBindings".} =
  self.addDefaults([
    (16'i32, 1'i32), (3'i32, 6'i32), (0'i32, -99'i32), (2'i32, -100'i32), (24'i32, 3'i32), (14'i32, 4'i32),
    (25'i32, 11'i32), (26'i32, 12'i32), (15'i32, 9'i32), (17'i32, 2'i32), (27'i32, 14'i32), (28'i32, 0'i32),
    (29'i32, 10'i32), (30'i32, 7'i32), (23'i32, 8'i32), (19'i32, 0'i32), (20'i32, 0'i32), (21'i32, 0'i32), (22'i32, 0'i32)])
  if a0:
    self.addDefaults([(31'i32, 15'i32)])
  self.addDefaults([(32'i32, 13'i32)])
