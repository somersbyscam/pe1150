import api

proc construct(self: var LootTableContext, luck: float32, level: Level, thisEntity: Entity, killerPlayer: Player, deathSource: EntityDamageSource) {.impl: "loottablecontext_construct".} =
  self.luck = luck
  self.level = level
  self.thisEntity = thisEntity
  self.killerPlayer = killerPlayer
  self.deathSource = deathSource
  self.visitedTables.clear()

proc getThisEntity(self: LootTableContext): Entity {.impl: "loottablecontext_getThisEntity".} =
  self.thisEntity

proc getKillerPlayer(self: LootTableContext): Player {.impl: "loottablecontext_getKillerPlayer".} =
  self.killerPlayer

proc getKillerEntity(self: LootTableContext): Entity {.impl: "loottablecontext_getKillerEntity".} =
  if self.deathSource == nil:
    return nil
  self.deathSource.getEntity()

proc getDeathSource(self: LootTableContext): EntityDamageSource {.impl: "loottablecontext_getDeathSource".} =
  self.deathSource

proc addVisitedTable(self: var LootTableContext, table: LootTable): bool {.impl: "loottablecontext_addVisitedTable".} =
  self.visitedTables.incl(cast[pointer](table))

proc removeVisitedTable(self: var LootTableContext, table: LootTable) {.impl: "loottablecontext_removeVisitedTable".} =
  self.visitedTables.excl(cast[pointer](table))

proc getLevel(self: LootTableContext): Level {.impl: "loottablecontext_getLevel".} =
  self.level

proc getLuck(self: LootTableContext): float32 {.impl: "loottablecontext_getLuck".} =
  self.luck

proc getEntity(self: LootTableContext, target: EntityTarget): Entity {.impl: "loottablecontext_getEntity".} =
  case target
  of etKillerPlayer: self.killerPlayer
  of etKiller: self.getKillerEntity()
  of etThis: self.thisEntity

proc construct(self: var LootTableContextBuilder, level: Level) {.impl: "loottablecontext_constructV2".} =
  self.level = level
  self.thisEntity = nil
  self.luck = 0
  self.deathSource = nil
  self.killerPlayer = nil

proc withLuck(self: var LootTableContextBuilder, luck: float32) {.impl: "loottablecontext_withLuck".} =
  self.luck = luck

proc withThisEntity(self: var LootTableContextBuilder, entity: Entity) {.impl: "loottablecontext_withThisEntity".} =
  self.thisEntity = entity

proc withKillerPlayer(self: var LootTableContextBuilder, player: Player) {.impl: "loottablecontext_withKillerPlayer".} =
  self.killerPlayer = player

proc withDeathSource(self: var LootTableContextBuilder, source: EntityDamageSource) {.impl: "loottablecontext_withDeathSource".} =
  self.deathSource = source

proc create(self: LootTableContextBuilder): LootTableContext {.impl: "loottablecontext_create".} =
  construct(result, self.luck, self.level, self.thisEntity, self.killerPlayer, self.deathSource)
