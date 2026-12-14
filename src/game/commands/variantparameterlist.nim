import api
import game/components/componentstypes

proc hasParameter(self: VariantParameterList, name: string): bool {.impl: "variantparameterlist_hasParameter".} =
  name in self.parameters

proc getParameterType(self: VariantParameterList, name: string): int64 {.impl: "variantparameterlist_getParameterType".} =
  self.parameters.getOrDefault(name).classId

proc getParameterCount(self: VariantParameterList): int32 {.impl: "variantparameterlist_getParameterCount".} =
  int32(self.parameters.len)
