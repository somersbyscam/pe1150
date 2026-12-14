import api

proc construct(self: EnumOption, id: OptionID, captionId: string, saveTag: string, value: int32, values: seq[int32], names: HashMap[int32, string]) {.impl: "enumoption_construct".} =
  construct(IntOption(self), id, captionId, saveTag, value, values, true)
  self.names = names
  setOptionType(Option(self), OptionType.tEnum)

proc destruct(self: EnumOption) {.impl: "enumoption_destruct".} =
  self.names.clear()
  IntOption_destruct(self)
