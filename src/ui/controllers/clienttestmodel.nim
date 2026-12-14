import api

proc construct(self: ClientTestModel) {.impl: "clienttestmodel_construct".} =
  discard

proc destruct(self: ClientTestModel) {.impl: "clienttestmodel_destruct".} =
  discard

proc hasCommandsEnabled(self: ClientTestModel): bool {.impl: "clienttestmodel_hasCommandsEnabled".} =
  true

proc getFormattedHoverText(self: ClientTestModel, item: ItemInstance): string {.impl: "clienttestmodel_getFormattedHoverText".} =
  "Test"

proc achievementsWillBeDisabledOnLoad(self: ClientTestModel): bool {.impl: "clienttestmodel_achievementsWillBeDisabledOnLoad".} =
  false

proc hasAchievementsDisabled(self: ClientTestModel): bool {.impl: "clienttestmodel_hasAchievementsDisabled".} =
  false

proc getLevelName(self: ClientTestModel): string {.impl: "clienttestmodel_getLevelName".} =
  "TestLevel"

proc getGameDifficulty(self: ClientTestModel): Difficulty {.impl: "clienttestmodel_getGameDifficulty".} =
  default(Difficulty)

proc getGameType(self: ClientTestModel): GameType {.impl: "clienttestmodel_getGameType".} =
  default(GameType)

proc getGenerator(self: ClientTestModel): GeneratorType {.impl: "clienttestmodel_getGenerator".} =
  default(GeneratorType)

proc isAlwaysDay(self: ClientTestModel): bool {.impl: "clienttestmodel_isAlwaysDay".} =
  false

proc makePlayerCommandOrigin(self: ClientTestModel): CommandOrigin {.impl: "clienttestmodel_makePlayerCommandOrigin".} =
  nil

proc makeInternalCommandOrigin(self: ClientTestModel): CommandOrigin {.impl: "clienttestmodel_makeInternalCommandOrigin".} =
  nil

proc setCommandsEnabled(self: ClientTestModel, enabled: bool) {.impl: "clienttestmodel_setCommandsEnabled".} =
  discard

proc disableAchievements(self: ClientTestModel) {.impl: "clienttestmodel_disableAchievements".} =
  discard
