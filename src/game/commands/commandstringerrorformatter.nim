import api
import game/commands/commandstypes
import game/components/componentstypes

proc construct(self: CommandStringErrorFormatter, overload: CommandOverload) {.impl: "commandstringerrorformatter_construct".} =
  self.overload = overload

proc format(self: CommandStringErrorFormatter, bag: CommandPropertyBag, a1: bool): string {.impl: "commandstringerrorformatter_format".} =
  var message = I18n.get("commands.generic.exception")
  let json = bag.bag.json
  var params: seq[string] = @[]
  if not json.isNull() and json.isObject():
    let status = json["statusMessage"]
    if status.isString():
      message = status.asString("")
    let list = json["errorMsgParams"]
    if list.isArray():
      for item in list:
        params.add(item.asString(""))
  for i in 0 ..< params.len:
    Util.stringReplace(message, "{" & $i & "}", params[i], -1)
  I18n.get(message, params)

proc destruct(self: CommandStringErrorFormatter) {.impl: "commandstringerrorformatter_destruct".} =
  discard
