import api

proc construct(self: var LocalWorldInfo, other: LocalWorldInfo) {.impl: "localworldinfo_construct".} =
  self = other

proc destruct(self: var LocalWorldInfo) {.impl: "localworldinfo_destruct".} =
  discard

proc construct2(self: var LocalWorldInfo, other: var LocalWorldInfo) {.impl: "localworldinfo_construct2".} =
  self = other
  other.screenshotTexture = ""
  other.filesize = ""
  other.worldName = ""
  other.date = ""
  other.gameType = ""

proc construct(self: var LocalWorldInfo, summary: LevelSummary) {.impl: "localworldinfo_constructV2".} =
  self.worldType = WorldInfoType(0)
  self.screenshotTexture = ""
  self.filesize = ""
  self.worldName = ""
  self.date = ""
  self.gameType = ""
  self.localStorage = false
  self.cloudStorage = false
  self.dirty = false
  self.levelSummary = summary
  self.worldName = summary.name
  var time = summary.lastPlayed
  var tm: LibcTm
  discard libcLocaltime(time, tm)
  time = libcMktime(tm)
  self.date = AppPlatform.singleton().getFormattedDateString(time)
  self.gameType = GameTypeConv.gameTypeToString(summary.gameType)
  self.filesize = Util.getFilesizeString(summary.sizeOnDisk)
  self.localStorage = true

proc getScreenshotTexture(self: LocalWorldInfo): string {.impl: "localworldinfo_getScreenshotTexture".} =
  self.screenshotTexture

proc getFilesize(self: LocalWorldInfo): string {.impl: "localworldinfo_getFilesize".} =
  self.filesize

proc getLevelSummary(self: var LocalWorldInfo): LevelSummary {.impl: "localworldinfo_getLevelSummary".} =
  self.levelSummary

proc getLevelSummary(self: LocalWorldInfo): LevelSummary {.impl: "localworldinfo_getLevelSummaryV2".} =
  self.levelSummary

proc getWorldName(self: LocalWorldInfo): string {.impl: "localworldinfo_getWorldName".} =
  self.worldName

proc getDate(self: LocalWorldInfo): string {.impl: "localworldinfo_getDate".} =
  self.date

proc getGameType(self: LocalWorldInfo): string {.impl: "localworldinfo_getGameType".} =
  self.gameType

proc hasLocalStorage(self: LocalWorldInfo): bool {.impl: "localworldinfo_hasLocalStorage".} =
  self.localStorage

proc hasCloudStorage(self: LocalWorldInfo): bool {.impl: "localworldinfo_hasCloudStorage".} =
  self.cloudStorage

proc getWorldIconPath(self: LocalWorldInfo): string {.impl: "localworldinfo_getWorldIconPath".} =
  self.levelSummary.iconPath

proc isDirty(self: LocalWorldInfo): bool {.impl: "localworldinfo_isDirty".} =
  self.dirty

proc markAsDirty(self: var LocalWorldInfo) {.impl: "localworldinfo_markAsDirty".} =
  self.dirty = true
