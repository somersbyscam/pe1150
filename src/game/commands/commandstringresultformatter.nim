import api

proc construct(self: CommandStringResultFormatter, overload: CommandOverload, formatStrings: seq[CommandFormatString]) {.impl: "commandstringresultformatter_construct".} =
  self.overload = overload
  self.formatStrings = formatStrings

proc format(self: CommandStringResultFormatter, bag: CommandPropertyBag, a1: bool): string {.impl: "commandstringresultformatter_format".} =
  let outputs = self.overload.getOutputParameters()
  var values = initHashMap[string, string]()
  var locParams = initHashMap[string, seq[string]]()
  for param in outputs:
    locParams[param.name] = self.getLocStringParameters(bag, param)
    values[param.name] = self.getBagValueString(bag, param)
  for formatString in self.formatStrings:
    if formatString.shouldShow(bag):
      if result.len != 0:
        result.add("\n")
      result.add(formatString.getFormattedString(outputs, values, locParams, a1))

proc destruct(self: CommandStringResultFormatter) {.impl: "commandstringresultformatter_destruct".} =
  discard
