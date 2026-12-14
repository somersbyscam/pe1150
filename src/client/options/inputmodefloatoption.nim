import api
import core/util/coreutiltext

const inputModeNames: array[InputMode, string] = ["Undefined", "Mouse", "Touch", "GamePad", "MotionController"]

proc construct(self: InputModeFloatOption, id: OptionID, captionId: string, saveTag: string, value: float32, min: float32, max: float32) {.impl: "inputmodefloatoption_construct".} =
  construct(Option(self), id, captionId, saveTag, OptionType.tInputModeFloat)
  self.min = min
  self.max = max
  self.epsilon = 0.001'f32
  for mode in InputMode.mouse .. InputMode.motionController:
    self.values[mode] = value

proc getValue(self: InputModeFloatOption, mode: InputMode): float32 {.impl: "inputmodefloatoption_getValue".} =
  self.values[mode]

proc set(self: InputModeFloatOption, mode: InputMode, value: float32) {.impl: "inputmodefloatoption_set".} =
  if abs(self.values[mode] - value) > self.epsilon:
    var v = maxss(value, self.min)
    if self.max < value:
      v = self.max
    self.values[mode] = v
    notifyOptionValueChanged(Option(self), mode)

proc save(self: InputModeFloatOption, props: var seq[PropertyFileProperty]) {.impl: "inputmodefloatoption_save".} =
  self.saveForInputMode(props, InputMode.mouse)
  self.saveForInputMode(props, InputMode.touch)
  self.saveForInputMode(props, InputMode.gamePad)
  self.saveForInputMode(props, InputMode.motionController)

proc saveForInputMode(self: InputModeFloatOption, props: var seq[PropertyFileProperty], mode: InputMode) {.impl: "inputmodefloatoption_saveForInputMode".} =
  let key = Util.toLower(self.saveTag & "_" & inputModeNames[mode])
  props.add PropertyFileProperty(key: key, value: streamFloat(self.values[mode]))

proc load(self: InputModeFloatOption, text: string) {.impl: "inputmodefloatoption_load".} =
  discard

proc load(self: InputModeFloatOption, props: var SortedMap[string, string]) {.impl: "inputmodefloatoption_loadV2".} =
  for mode in InputMode.mouse .. InputMode.motionController:
    let key = Util.toLower(Util.format("%s_%s", [fmtArg(self.saveTag), fmtArg(inputModeNames[mode])]))
    if key in props:
      var read: float32
      if Option.read(props.getOrDefault(key), read):
        var v = maxss(read, self.min)
        if self.max < read:
          v = self.max
        self.values[mode] = v
        notifyOptionValueChanged(Option(self), mode)

proc destruct(self: InputModeFloatOption) {.impl: "inputmodefloatoption_destruct".} =
  Option_destruct(self)
