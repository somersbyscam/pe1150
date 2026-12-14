import api

proc construct(self: WorldTemplatePackManifest) {.impl: "worldtemplatepackmanifest_construct".} =
  construct(PackManifest(self), ManifestType(1))
  self.gameType = GameType(-1)

proc construct(self: WorldTemplatePackManifest, other: PackManifest) {.impl: "worldtemplatepackmanifest_constructV2".} =
  construct(PackManifest(self), other)
  self.gameType = GameType(-1)

proc setGameType(self: WorldTemplatePackManifest, gameType: GameType) {.impl: "worldtemplatepackmanifest_setGameType".} =
  self.gameType = gameType

proc getGameType(self: WorldTemplatePackManifest): GameType {.impl: "worldtemplatepackmanifest_getGameType".} =
  self.gameType
