import api
import game/components/componentstypes

proc destruct(self: var CommandFormatString) {.impl: "commandformatstring_destruct".} =
  discard

proc construct(self: var CommandFormatString, other: CommandFormatString) {.impl: "commandformatstring_construct".} =
  self.format = other.format
  self.color = other.color
  self.paramsToUse = other.paramsToUse
  self.conditions = other.conditions

proc construct(self: var CommandFormatString, format: string) {.impl: "commandformatstring_constructV2".} =
  self.format = format
  self.color = "\xC2\xA7f"
  self.paramsToUse = @[]
  self.conditions = @[]

proc setColor(self: var CommandFormatString, name: string) {.impl: "commandformatstring_setColor".} =
  let code = ColorFormat.FromString(name)
  if code != nil:
    self.color = code[]

proc addParamToUse(self: var CommandFormatString, name: string) {.impl: "commandformatstring_addParamToUse".} =
  self.paramsToUse.add(name)

proc addNotEmptyCondition(self: var CommandFormatString, name: string, kind: CommandParameterType) {.impl: "commandformatstring_addNotEmptyCondition".} =
  if kind == cptResultList:
    self.conditions.add(proc (bag: CommandPropertyBag): bool {.closure, raises: [].} =
      let json = bag.bag.json
      if not json.isNull() and json.isObject():
        let value = json[name]
        if value.isArray():
          var items: seq[string] = @[]
          for item in value:
            items.add(item.asString(""))
          return items.len != 0
      false)
  elif kind == cptString:
    self.conditions.add(proc (bag: CommandPropertyBag): bool {.closure, raises: [].} =
      let json = bag.bag.json
      var text = ""
      if not json.isNull() and json.isObject():
        let value = json[name]
        if value.isString():
          text = value.asString("")
      text.len != 0)

proc addIsTrueCondition(self: var CommandFormatString, name: string) {.impl: "commandformatstring_addIsTrueCondition".} =
  self.conditions.add(proc (bag: CommandPropertyBag): bool {.closure, raises: [].} =
    let json = bag.bag.json
    if json.isNull() or not json.isObject():
      return false
    let value = json[name]
    value.isBool() and value.asBool(false))

proc shouldShow(self: CommandFormatString, bag: CommandPropertyBag): bool {.impl: "commandformatstring_shouldShow".} =
  for condition in self.conditions:
    if condition == nil:
      raiseAssert "bad function call"
    if not condition(bag):
      return false
  true

proc getFormattedString(self: CommandFormatString, params: seq[CommandParameter], values: HashMap[string, string], locParams: HashMap[string, seq[string]], a3: bool): string {.impl: "commandformatstring_getFormattedString".} =
  var text = self.format
  var args: seq[string] = @[]

  if self.paramsToUse.len == 0:
    for i in 0 ..< params.len:
      var key = $i
      key = "{" & key & "}"
      Util.stringReplace(text, key, values.getOrDefault(params[i].name), -1)
      for s in locParams.getOrDefault(params[i].name): args.add(s)
  else:
    for i in 0 ..< self.paramsToUse.len:
      var key = $i
      key = "{" & key & "}"
      Util.stringReplace(text, key, values.getOrDefault(self.paramsToUse[i]), -1)
      for s in locParams.getOrDefault(self.paramsToUse[i]): args.add(s)
  let prefix = if a3: self.color else: ""
  prefix & I18n.get(text, args)
