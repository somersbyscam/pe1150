import api

const inputModeNames: array[InputMode, string] = ["Undefined", "Mouse", "Touch", "GamePad", "MotionController"]

proc construct(self: InputModeBoolOption, id: OptionID, captionId: string, saveTag: string, value: bool) {.impl: "inputmodebooloption_construct".} =
  construct(Option(self), id, captionId, saveTag, OptionType.tInputModeBool)
  for mode in InputMode.mouse .. InputMode.motionController:
    self.values[mode] = value

proc construct(self: InputModeBoolOption, id: OptionID, captionId: string, saveTag: string, a3: bool, a4: bool, a5: bool, a6: bool) {.impl: "inputmodebooloption_constructV2".} =
  construct(Option(self), id, captionId, saveTag, OptionType.tInputModeBool)
  self.values[InputMode.mouse] = a3
  self.values[InputMode.touch] = a4
  self.values[InputMode.gamePad] = a5
  self.values[InputMode.motionController] = a6

proc getValue(self: InputModeBoolOption, mode: InputMode): bool {.impl: "inputmodebooloption_getValue".} =
  self.values[mode]

proc set(self: InputModeBoolOption, mode: InputMode, value: bool) {.impl: "inputmodebooloption_set".} =
  if self.values[mode] != value:
    self.values[mode] = value
    notifyOptionValueChanged(Option(self), mode)

proc save(self: InputModeBoolOption, props: var seq[PropertyFileProperty]) {.impl: "inputmodebooloption_save".} =
  self.saveForInputMode(props, InputMode.mouse)
  self.saveForInputMode(props, InputMode.touch)
  self.saveForInputMode(props, InputMode.gamePad)
  self.saveForInputMode(props, InputMode.motionController)

proc saveForInputMode(self: InputModeBoolOption, props: var seq[PropertyFileProperty], mode: InputMode) {.impl: "inputmodebooloption_saveForInputMode".} =
  let key = Util.toLower(self.saveTag & "_" & inputModeNames[mode])
  props.add PropertyFileProperty(key: key, value: (if self.values[mode]: "1" else: "0"))

proc load(self: InputModeBoolOption, text: string) {.impl: "inputmodebooloption_load".} =
  discard

proc load(self: InputModeBoolOption, props: var SortedMap[string, string]) {.impl: "inputmodebooloption_loadV2".} =
  for mode in InputMode.mouse .. InputMode.motionController:
    let key = Util.toLower(Util.format("%s_%s", [fmtArg(self.saveTag), fmtArg(inputModeNames[mode])]))
    if key in props:
      discard Option.read(props.getOrDefault(key), self.values[mode])
      notifyOptionValueChanged(Option(self), mode)

proc destruct(self: InputModeBoolOption) {.impl: "inputmodebooloption_destruct".} =
  Option_destruct(self)
