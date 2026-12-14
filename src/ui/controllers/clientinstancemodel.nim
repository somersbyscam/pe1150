import api

proc construct(self: ClientInstanceModel, client: ClientInstance) {.impl: "clientinstancemodel_construct".} =
  self.client = client

proc destruct(self: ClientInstanceModel) {.impl: "clientinstancemodel_destruct".} =
  discard

proc hasCommandsEnabled(self: ClientInstanceModel): bool {.impl: "clientinstancemodel_hasCommandsEnabled".} =
  self.client.getLevel().hasCommandsEnabled()

proc getFormattedHoverText(self: ClientInstanceModel, item: ItemInstance): string {.impl: "clientinstancemodel_getFormattedHoverText".} =
  item.getFormattedHovertext(self.client.getLevel(), true)

proc achievementsWillBeDisabledOnLoad(self: ClientInstanceModel): bool {.impl: "clientinstancemodel_achievementsWillBeDisabledOnLoad".} =
  self.client.getLevel().getLevelData().achievementsWillBeDisabledOnLoad()

proc hasAchievementsDisabled(self: ClientInstanceModel): bool {.impl: "clientinstancemodel_hasAchievementsDisabled".} =
  self.client.getLevel().getLevelData().hasAchievementsDisabled()

proc getLevelName(self: ClientInstanceModel): string {.impl: "clientinstancemodel_getLevelName".} =
  self.client.getLevel().getLevelData().getLevelName()

proc getGameDifficulty(self: ClientInstanceModel): Difficulty {.impl: "clientinstancemodel_getGameDifficulty".} =
  self.client.getLevel().getLevelData().getGameDifficulty()

proc getGameType(self: ClientInstanceModel): GameType {.impl: "clientinstancemodel_getGameType".} =
  self.client.getLevel().getLevelData().getGameType()

proc getGenerator(self: ClientInstanceModel): GeneratorType {.impl: "clientinstancemodel_getGenerator".} =
  self.client.getLevel().getLevelData().getGenerator()

proc isAlwaysDay(self: ClientInstanceModel): bool {.impl: "clientinstancemodel_isAlwaysDay".} =
  self.client.getLevel().getLevelData().isAlwaysDay()

proc makePlayerCommandOrigin(self: ClientInstanceModel): CommandOrigin {.impl: "clientinstancemodel_makePlayerCommandOrigin".} =
  newPlayerCommandOrigin(self.client.getLocalPlayer())

proc makeInternalCommandOrigin(self: ClientInstanceModel): CommandOrigin {.impl: "clientinstancemodel_makeInternalCommandOrigin".} =
  let origin = InternalCommandOrigin()
  origin.sourceId = unassignedNetworkId(3)
  origin

proc setCommandsEnabled(self: ClientInstanceModel, enabled: bool) {.impl: "clientinstancemodel_setCommandsEnabled".} =
  let packet = SimpleEventPacket(unk4: 2, unk8: 1, eventType: uint32(not enabled) + 1)
  self.client.getServerData().getPacketSender().send(packet)

proc disableAchievements(self: ClientInstanceModel) {.impl: "clientinstancemodel_disableAchievements".} =
  self.client.getLevel().getLevelData().disableAchievements()
  let player = self.client.getLocalPlayer()
  if player != nil:
    MinecraftEventing.fireEventSetValidForAchievements(player, false)
