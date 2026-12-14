import api

proc construct(self: StringOption, id: OptionID, captionId: string, saveTag: string, value: string) {.impl: "stringoption_construct".} =
  construct(Option(self), id, captionId, saveTag, OptionType.tString)
  self.value = value
  self.filter = nil

proc save(self: StringOption, props: var seq[PropertyFileProperty]) {.impl: "stringoption_save".} =
  props.add PropertyFileProperty(key: self.saveTag, value: self.value)

proc load(self: StringOption, text: string) {.impl: "stringoption_load".} =
  self.value = text
  notifyOptionValueChanged(Option(self))

proc set(self: StringOption, value: string) {.impl: "stringoption_set".} =
  if self.value == value:
    return
  if self.filter == nil:
    self.value = value
  else:
    self.value = self.filter(value)
  notifyOptionValueChanged(Option(self))

proc getValue(self: StringOption): string {.impl: "stringoption_getValue".} =
  self.value

proc setValueFilter(self: StringOption, filter: StringOptionFilter) {.impl: "stringoption_setValueFilter".} =
  self.filter = filter

proc destruct(self: StringOption) {.impl: "stringoption_destruct".} =
  self.filter = nil
  Option_destruct(self)
