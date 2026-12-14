import api

proc construct(self: DefaultCommandStringResultFormatter, overload: CommandOverload) {.impl: "defaultcommandstringresultformatter_construct".} =
  self.overload = overload

proc format(self: DefaultCommandStringResultFormatter, bag: CommandPropertyBag, a1: bool): string {.impl: "defaultcommandstringresultformatter_format".} =
  for param in self.overload.getOutputParameters():
    if result.len != 0:
      result.add(", ")
    result.add(param.name & ": " & self.getBagValueString(bag, param))

proc destruct(self: DefaultCommandStringResultFormatter) {.impl: "defaultcommandstringresultformatter_destruct".} =
  discard
