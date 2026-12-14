import api
import std/parseutils

proc construct(self: Option, id: OptionID, captionId: string, saveTag: string, optionType: OptionType) {.impl: "option_construct".} =
  self.lock = nil
  self.observers = @[]
  self.saveTag = saveTag
  self.telemetryProperty = ""
  self.id = id
  self.optionType = optionType
  self.captionId = captionId

proc destruct(self: Option) {.impl: "option_destruct".} =
  self.lock = nil
  self.observers = @[]

proc registerTelemetryProperty(self: Option, name: string): Option {.impl: "option_registerTelemetryProperty".} =
  self.telemetryProperty = name
  self

proc getTelemetryProperty(self: Option): string {.impl: "option_getTelemetryProperty".} =
  self.telemetryProperty

proc getCaptionId(self: Option): string {.impl: "option_getCaptionId".} =
  self.captionId

proc getSaveTag(self: Option): string {.impl: "option_getSaveTag".} =
  self.saveTag

proc getType(self: Option): OptionType {.impl: "option_getType".} =
  self.optionType

proc getID(self: Option): OptionID {.impl: "option_getID".} =
  self.id

proc registerObserver(self: Option, owner: pointer, callback: OptionCallback) {.impl: "option_registerObserver".} =
  self.observers.add OptionObserver(owner: owner, callback: callback, inputModeCallback: nil)

proc registerObserver(self: Option, owner: pointer, callback: OptionInputModeCallback) {.impl: "option_registerObserverV2".} =
  self.observers.add OptionObserver(owner: owner, callback: nil, inputModeCallback: callback)

proc unregisterObserver(self: Option, owner: pointer): bool {.impl: "option_unregisterObserver".} =
  var kept: seq[OptionObserver] = @[]
  for o in self.observers:
    if o.owner == owner:
      result = true
    else:
      kept.add o
  self.observers = kept

proc getFloat(self: Option): float32 {.impl: "option_getFloat".} =
  FloatOption(self).getValue()

proc getFloat(self: Option, mode: InputMode): float32 {.impl: "option_getFloatV2".} =
  InputModeFloatOption(self).getValue(mode)

proc getBool(self: Option): bool {.impl: "option_getBool".} =
  BoolOption(self).getValue()

proc getBool(self: Option, mode: InputMode): bool {.impl: "option_getBoolV2".} =
  InputModeBoolOption(self).getValue(mode)

proc getInt(self: Option): int32 {.impl: "option_getInt".} =
  IntOption(self).getValue()

proc getVec3(self: Option): Vec3 {.impl: "option_getVec3".} =
  Vec3Option(self).getValue()

proc getString(self: Option): string {.impl: "option_getString".} =
  StringOption(self).getValue()

proc getValues(self: Option): seq[int32] {.impl: "option_getValues".} =
  IntOption(self).getValues()

proc getFloatMax(self: Option): float32 {.impl: "option_getFloatMax".} =
  if self of InputModeFloatOption: InputModeFloatOption(self).max else: FloatOption(self).max

proc getFloatMin(self: Option): float32 {.impl: "option_getFloatMin".} =
  if self of InputModeFloatOption: InputModeFloatOption(self).min else: FloatOption(self).min

proc getIntMax(self: Option): int32 {.impl: "option_getIntMax".} =
  IntOption(self).max

proc getIntMin(self: Option): int32 {.impl: "option_getIntMin".} =
  IntOption(self).min

proc set(self: Option, value: int32) {.impl: "option_set".} =
  IntOption(self).set(value)

proc set(self: Option, mode: InputMode, value: float32) {.impl: "option_setV2".} =
  InputModeFloatOption(self).set(mode, value)

proc set(self: Option, mode: InputMode, value: bool) {.impl: "option_setV3".} =
  InputModeBoolOption(self).set(mode, value)

proc setValueFilter(self: Option, filter: StringOptionFilter) {.impl: "option_setValueFilter".} =
  StringOption(self).setValueFilter(filter)

proc setValueFilter(self: Option, filter: BoolOptionFilter) {.impl: "option_setValueFilterV2".} =
  BoolOption(self).setValueFilter(filter)

proc setSaveCallBack(self: Option, callback: IntOptionSaveCallback) {.impl: "option_setSaveCallBack".} =
  IntOption(self).setSaveCallBack(callback)

proc toggle(self: Option) {.impl: "option_toggle".} =
  BoolOption(self).toggle()

proc notifyOptionValueChanged(self: Option) {.impl: "option_notifyOptionValueChanged".} =
  for o in self.observers:
    if o.callback != nil:
      o.callback()
  Options.save()

proc notifyOptionValueChanged(self: Option, mode: InputMode) {.impl: "option_notifyOptionValueChangedV2".} =
  for o in self.observers:
    if o.inputModeCallback != nil:
      o.inputModeCallback(mode)
  Options.save()

proc load(self: Option, props: var SortedMap[string, string]) {.impl: "option_load".} =
  if self.saveTag.len == 0:
    return
  if self.saveTag in props:
    self.load(props.getOrDefault(self.saveTag))

proc isType(self: Option, optionType: OptionType): bool {.impl: "option_isType".} =
  self.optionType == optionType

proc canModify(self: Option): bool {.impl: "option_canModify".} =
  if self.lock == nil:
    return true
  self.lock.condition()

proc registerLock(self: Option, owner: pointer, condition: OptionLockCondition) {.impl: "option_registerLock".} =
  self.lock = OptionLock(condition: condition, owner: owner)

proc unregisterLock(self: Option, owner: pointer): bool {.impl: "option_unregisterLock".} =
  if self.lock == nil:
    return false
  if self.lock.owner != owner:
    return false
  self.lock = nil
  true

func skipSpace(text: string, i: var int) =
  while i < text.len and text[i] in {' ', '\t', '\n', '\v', '\f', '\r'}:
    inc i

func scanFloat(text: string, i: var int, value: var float32): int32 =
  skipSpace(text, i)
  if i >= text.len:
    return -1
  var d: float
  let n = parseFloat(text, d, i)
  if n == 0:
    return 0
  i += n
  value = float32(d)
  1

func scanInt(text: string, value: var int32): int32 =
  var i = 0
  skipSpace(text, i)
  if i >= text.len:
    return -1
  var neg = false
  if text[i] in {'+', '-'}:
    neg = text[i] == '-'
    inc i
  if i >= text.len or text[i] notin {'0'..'9'}:
    return 0
  var acc: int64 = 0
  while i < text.len and text[i] in {'0'..'9'}:
    if acc <= int64(int32.high) + 1:
      acc = acc * 10 + int64(ord(text[i]) - ord('0'))
    inc i
  if neg:
    acc = -acc
  value = int32(clamp(acc, int64(int32.low), int64(int32.high)))
  1

proc read(T: typedesc[Option], text: string, value: var float32): bool {.impl: "option_read".} =
  if text == "true" or text == "YES":
    value = 1.0'f32
    return true
  if text == "false" or text == "NO":
    value = 0.0'f32
    return true
  var i = 0
  scanFloat(text, i, value) != 0

proc read(T: typedesc[Option], text: string, value: var bool): bool {.impl: "option_readV2".} =
  let t = Util.stringTrim(text)
  if t == "true" or t == "1" or t == "YES":
    value = true
    return true
  if t == "false" or t == "0" or t == "NO":
    value = false
    return true
  false

proc read(T: typedesc[Option], text: string, value: var int32): bool {.impl: "option_readV3".} =
  if text == "true" or text == "YES":
    value = 1
    return true
  if text == "false" or text == "NO":
    value = 0
    return true
  scanInt(text, value) != 0

proc read(T: typedesc[Option], text: string, value: var Vec3): bool {.impl: "option_readV4".} =
  var i = 0
  var n = scanFloat(text, i, value.x)
  if n == 1:
    if scanFloat(text, i, value.y) == 1:
      discard scanFloat(text, i, value.z)
  n != 0

proc setOptionType(self: Option, optionType: OptionType) {.impl: "option_setOptionType".} =
  self.optionType = optionType
