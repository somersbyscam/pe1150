import api

proc construct(self: BoolOption, id: OptionID, captionId: string, saveTag: string, value: bool) {.impl: "booloption_construct".} =
  construct(Option(self), id, captionId, saveTag, OptionType.tBool)
  self.value = value
  self.filter = nil

proc save(self: BoolOption, props: var seq[PropertyFileProperty]) {.impl: "booloption_save".} =
  props.add PropertyFileProperty(key: self.saveTag, value: (if self.value: "1" else: "0"))

proc load(self: BoolOption, text: string) {.impl: "booloption_load".} =
  discard Option.read(text, self.value)
  notifyOptionValueChanged(Option(self))

proc set(self: BoolOption, value: bool) {.impl: "booloption_set".} =
  if canModify(Option(self)):
    if self.value != value:
      var v = value
      if self.filter != nil:
        v = self.filter(v)
      self.value = v
      notifyOptionValueChanged(Option(self))

proc getValue(self: BoolOption): bool {.impl: "booloption_getValue".} =
  self.value

proc setValueFilter(self: BoolOption, filter: BoolOptionFilter) {.impl: "booloption_setValueFilter".} =
  self.filter = filter

proc toggle(self: BoolOption) {.impl: "booloption_toggle".} =
  let old = self.value
  if canModify(Option(self)):
    var v = not old
    if self.value != v:
      if self.filter != nil:
        v = self.filter(not old)
      self.value = v
      notifyOptionValueChanged(Option(self))

proc destruct(self: BoolOption) {.impl: "booloption_destruct".} =
  self.filter = nil
  Option_destruct(self)
