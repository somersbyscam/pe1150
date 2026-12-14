import api

proc applies(self: LootItemKilledByPlayerCondition, random: var Random, context: var LootTableContext): bool {.impl: "lootitemkilledbyplayercondition_applies".} =
  context.getKillerPlayer() != nil

proc deserialize(T: typedesc[LootItemKilledByPlayerCondition], json: JsonValue): LootItemCondition {.impl: "lootitemkilledbyplayercondition_deserialize".} =
  LootItemKilledByPlayerCondition()

proc destruct(self: LootItemKilledByPlayerCondition) {.impl: "lootitemkilledbyplayercondition_destruct".} =
  discard
