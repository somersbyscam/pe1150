import api

proc construct(self: var GameRule) {.impl: "gamerule_construct".} =
  self.syncToClients = false
  self.save = true
  self.kind = GameRuleType.Invalid
  self.value.intVal = 0

proc construct(self: var GameRule, value: bool, syncToClients: bool, save: bool) {.impl: "gamerule_constructV2".} =
  self.syncToClients = syncToClients
  self.save = save
  self.kind = GameRuleType.Bool
  self.value.boolVal = value

proc construct(self: var GameRule, value: int32, syncToClients: bool, save: bool) {.impl: "gamerule_constructV3".} =
  self.syncToClients = syncToClients
  self.save = save
  self.kind = GameRuleType.Int
  self.value.intVal = value

proc construct(self: var GameRule, value: float32, syncToClients: bool, save: bool) {.impl: "gamerule_constructV4".} =
  self.syncToClients = syncToClients
  self.save = save
  self.kind = GameRuleType.Float
  self.value.floatVal = value

proc getType(self: GameRule): GameRuleType {.impl: "gamerule_getType".} =
  self.kind

proc resetType(self: var GameRule, kind: GameRuleType) {.impl: "gamerule_resetType".} =
  self.kind = kind
  self.value.intVal = 0

proc getBool(self: GameRule): bool {.impl: "gamerule_getBool".} =
  self.value.boolVal

proc setBool(self: var GameRule, value: bool) {.impl: "gamerule_setBool".} =
  self.value.boolVal = value

proc getInt(self: GameRule): int32 {.impl: "gamerule_getInt".} =
  self.value.intVal

proc setInt(self: var GameRule, value: int32) {.impl: "gamerule_setInt".} =
  self.value.intVal = value

proc getFloat(self: GameRule): float32 {.impl: "gamerule_getFloat".} =
  self.value.floatVal

proc setFloat(self: var GameRule, value: float32) {.impl: "gamerule_setFloat".} =
  self.value.floatVal = value

proc shouldSyncToClients(self: GameRule): bool {.impl: "gamerule_shouldSyncToClients".} =
  self.syncToClients

proc shouldSave(self: GameRule): bool {.impl: "gamerule_shouldSave".} =
  self.save
