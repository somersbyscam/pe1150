import api

proc construct(self: var CommandParameter, name: string, kind: CommandParameterType, optional: bool, targetData: TargetParamData, unkc: string) {.impl: "commandparameter_construct".} =
  self.kind = kind
  self.name = name
  self.optional = optional
  self.targetData = targetData
  self.unkc = unkc
