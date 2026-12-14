import api

proc construct(self: CommandOverload, name: string, inputParameters: seq[CommandParameter], requiredParameterCount: uint8, outputParameters: seq[CommandParameter]) {.impl: "commandoverload_construct".} =
  self.name = name
  self.inputParameters = inputParameters
  self.outputParameters = outputParameters
  self.callbacks = @[]
  self.formatter = nil
  self.requiredParameterCount = requiredParameterCount
  self.usage = ""
  for i in 0 ..< self.inputParameters.len:
    let param = self.inputParameters[i]
    let optional = param.optional and int(self.requiredParameterCount) <= i
    let left = if optional: "[" else: "<"
    let right = if optional: "]" else: ">"

    let color = case param.kind
      of cptFloat: ColorFormat.AQUA
      of cptInt: ColorFormat.GOLD
      of cptString: ColorFormat.YELLOW
      of cptTarget: ColorFormat.DARK_RED
      of cptBlockPos: ColorFormat.AQUA
      of cptRotation: ColorFormat.AQUA
      of cptVec3: ColorFormat.AQUA
      of cptComponents: ColorFormat.YELLOW
      else: ""
    if self.usage.len != 0:
      self.usage.add(" ")
    self.usage = self.usage & (left & color & param.name & ColorFormat.RESET & right)

proc getName(self: CommandOverload): string {.impl: "commandoverload_getName".} =
  self.name

proc getInputParameters(self: CommandOverload): seq[CommandParameter] {.impl: "commandoverload_getInputParameters".} =
  self.inputParameters

proc getOutputParameters(self: CommandOverload): seq[CommandParameter] {.impl: "commandoverload_getOutputParameters".} =
  self.outputParameters

proc getOutputParameterIdx(self: CommandOverload, name: string): uint32 {.impl: "commandoverload_getOutputParameterIdx".} =
  for i in 0 ..< self.outputParameters.len:
    if self.outputParameters[i].name == name:
      return uint32(i)
  0xffffffff'u32

proc getRequiredParameterCount(self: CommandOverload): uint8 {.impl: "commandoverload_getRequiredParameterCount".} =
  self.requiredParameterCount

proc getMainTargetParameterIdx(self: CommandOverload): uint32 {.impl: "commandoverload_getMainTargetParameterIdx".} =
  for i in 0 ..< self.inputParameters.len:
    if self.inputParameters[i].targetData.unk0 != 0:
      return uint32(i)
  0xffffffff'u32

proc getCallback(self: CommandOverload, version: uint8): CommandCallback {.impl: "commandoverload_getCallback".} =
  if int(version) < self.callbacks.len:
    result = self.callbacks[int(version)]

proc setCallback(self: CommandOverload, version: uint8, callback: CommandCallback) {.impl: "commandoverload_setCallback".} =
  if self.callbacks.len <= int(version):
    self.callbacks.setLen(int(version) + 1)
  self.callbacks[int(version)] = callback

proc getTokenString(self: CommandOverload): string {.impl: "commandoverload_getTokenString".} =
  if self.unk4.len != 0:
    return self.unk4
  if self.tokenString.len == 0:
    for i in 0 ..< self.inputParameters.len:
      if self.tokenString.len != 0:
        self.tokenString.add(" ")
      self.tokenString.add("{" & $i & "}")
  self.tokenString

proc setFormatStrings(self: CommandOverload, formatStrings: seq[CommandFormatString]) {.impl: "commandoverload_setFormatStrings".} =
  self.formatter = newCommandStringResultFormatter(self, formatStrings)

proc getUsage(self: CommandOverload): string {.impl: "commandoverload_getUsage".} =
  self.usage

proc destruct(self: CommandOverload) {.impl: "commandoverload_destruct".} =
  self.formatter = nil
