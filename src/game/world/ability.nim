import api

proc construct(self: var Ability) {.impl: "ability_construct".} =
  self.kind = AbilityType.Invalid

proc construct(self: var Ability, value: bool, options: AbilityOptions) {.impl: "ability_constructV2".} =
  self.kind = AbilityType.Bool
  self.value.boolVal = value
  self.options = options

proc construct(self: var Ability, value: float32, options: AbilityOptions) {.impl: "ability_constructV3".} =
  self.kind = AbilityType.Float
  self.value.floatVal = value
  self.options = options

proc getType(self: Ability): AbilityType {.impl: "ability_getType".} =
  self.kind

proc getBool(self: Ability): bool {.impl: "ability_getBool".} =
  self.value.boolVal

proc setBool(self: var Ability, value: bool) {.impl: "ability_setBool".} =
  self.value.boolVal = value

proc getFloat(self: Ability): float32 {.impl: "ability_getFloat".} =
  self.value.floatVal

proc setFloat(self: var Ability, value: float32) {.impl: "ability_setFloat".} =
  self.value.floatVal = value

proc hasOption(self: Ability, option: AbilityOptions): bool {.impl: "ability_hasOption".} =
  (uint8(option) and uint8(self.options)) != 0
