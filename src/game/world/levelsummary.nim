import std/strutils
import api

proc construct(self: var LevelSummary, other: LevelSummary) {.impl: "levelsummary_construct".} =
  self = other

proc destruct(self: var LevelSummary) {.impl: "levelsummary_destruct".} =
  discard

proc construct(self: var LevelSummary) {.impl: "levelsummary_constructV2".} =
  self.id = "invalid id"
  self.name = "invalid name"
  self.lastPlayed = -1
  self.gameType = GameType(-1)
  self.difficulty = Difficulty(4)
  self.seed = -1
  self.sizeOnDisk = 0xffffffffffffffff'u64
  self.unk24 = false
  self.unk25 = false
  self.unk26 = false
  self.unk27 = false
  self.eduLevel = false
  self.iconPath = ""
  self.unk34 = ""

proc construct(self: var LevelSummary, id: string, name: string, lastPlayed: int32, gameType: GameType, difficulty: Difficulty, seed: int32, networkVersion: int32, sizeOnDisk: uint64, a8: bool, a9: bool, a10: bool, a11: bool, eduLevel: bool, storageVersion: StorageVersion, a14: string, a15: string) {.impl: "levelsummary_constructV3".} =
  self.id = id
  self.name = name
  self.lastPlayed = lastPlayed
  self.gameType = gameType
  self.difficulty = difficulty
  self.seed = seed
  self.networkVersion = networkVersion
  self.sizeOnDisk = sizeOnDisk
  self.unk24 = a8
  self.unk25 = a9
  self.unk26 = a10
  self.unk27 = a11
  self.eduLevel = eduLevel
  self.storageVersion = storageVersion
  self.iconPath = ""
  self.unk34 = a15
  if McFile.exists(a14 & "/custom_icon.jpeg"):
    self.iconPath = a14 & "/custom_icon.jpeg"
  elif McFile.exists(a14 & "/world_icon.jpeg"):
    self.iconPath = a14 & "/world_icon.jpeg"

proc construct(self: var LevelSummary, levelData: LevelData, id: string) {.impl: "levelsummary_constructV4".} =
  let slash = id.rfind('/')
  self.id = id.substr(slash + 1)
  self.name = levelData.getLevelName()
  self.lastPlayed = levelData.getLastPlayed()
  self.gameType = levelData.getGameType()
  self.difficulty = levelData.getGameDifficulty()
  self.seed = cast[int32](levelData.getSeed())
  self.networkVersion = levelData.getNetworkVersion()
  self.sizeOnDisk = cast[uint64](McFile.getSize(id))
  self.unk24 = levelData.isMultiplayerGame()
  self.unk25 = levelData.hasLANBroadcast()
  self.unk26 = levelData.hasXBLBroadcast()
  self.unk27 = levelData.hasCommandsEnabled()
  self.eduLevel = levelData.isEduLevel()
  self.storageVersion = levelData.getStorageVersion()
  self.iconPath = ""
  self.unk34 = levelData.getPremiumTemplatePackId()
  if McFile.exists(id & "/custom_icon.jpeg"):
    self.iconPath = id & "/custom_icon.jpeg"
  elif McFile.exists(id & "/world_icon.jpeg"):
    self.iconPath = id & "/world_icon.jpeg"

proc `<`(self: LevelSummary, other: LevelSummary): bool {.impl: "levelsummary_operator".} =
  other.lastPlayed < self.lastPlayed

proc isNetworkCompatible(self: LevelSummary): bool {.impl: "levelsummary_isNetworkCompatible".} =
  self.networkVersion <= SharedConstants.NetworkProtocolVersion

proc isEditionCompatible(self: LevelSummary): bool {.impl: "levelsummary_isEditionCompatible".} =
  not self.eduLevel

proc `==`(self: LevelSummary, other: LevelSummary): bool {.impl: "levelsummary_operatorV2".} =
  self.id == other.id and self.lastPlayed == other.lastPlayed and int32(self.gameType) == int32(other.gameType) and
    int32(self.difficulty) == int32(other.difficulty) and self.seed == other.seed and
    self.networkVersion == other.networkVersion and self.name == other.name and
    self.unk24 == other.unk24 and self.unk25 == other.unk25 and self.unk26 == other.unk26 and
    self.unk27 == other.unk27 and self.eduLevel == other.eduLevel and
    int32(self.storageVersion) == int32(other.storageVersion) and self.unk34 == other.unk34

proc `!=`(self: LevelSummary, other: LevelSummary): bool {.impl: "levelsummary_operatorV3".} =
  not (self == other)
