import api

proc construct(self: var LevelLoader, game: MinecraftGame) {.impl: "levelloader_construct".} =
  self.game = game
  self.pendingImports = @[]
  self.pendingLevel = nil
  self.unk14 = false

proc importLevel(self: var LevelLoader, data: ImportLevelData) {.impl: "levelloader_importLevel".} =
  if data.unkc:
    if self.game.getPrimaryClientInstance().getServerData().getLevel() != nil:
      self.game.leaveGame(true)
    self.game.getScreenChooser().pushImportExportProgressScreen("progressScreen.message.importing", "import_file_association")
  let archiver = self.game.getLevelArchiver()
  let this = addr self
  let context = data.context
  let path = data.path
  let showProgress = data.unkc
  let removeFile = data.unkd

  discard archiver[].importLevel(data.path, proc (res: var LevelArchiverResult) {.closure, raises: [].} =
    let game = this.game
    if showProgress:
      game.getScreenChooser().schedulePopScreen(1)
      discard game.updateScheduledScreen()
    if res.code == 4:
      context.notifyImportFailed(ImportFailure(3), nil, nil, res.path)
    elif res.code == 0:
      if showProgress:
        var summaries: seq[LevelSummary]
        ExternalFileLevelStorageSource.addLevelSummaryIfExists(summaries, res.path)
        if summaries.len != 0 and this[].checkLevelCompatibility(summaries[0]):
          MinecraftEventing.fireEventWorldImported(int64(summaries[0].seed), summaries[0].sizeOnDisk)
          if not game.isInGame() and not game.isStartingGame():

            game.startLocalServer(summaries[0].id, summaries[0].name, summaries[0].unk34, "", initLevelSettings())
    if showProgress:
      discard threadAtomicXchg8(addr this.unk14, 0)
    if removeFile:
      discard McFile.deleteFile(path))

proc queueLevelForImport(self: var LevelLoader, context: ImportContext, path: string, a2: bool, a3: bool) {.impl: "levelloader_queueLevelForImport".} =
  if not self.unk14:
    discard threadAtomicXchg8(addr self.unk14, uint8(a2))
    self.pendingImports.add(ImportLevelData(context: context, path: path, unkc: a2, unkd: a3))
  else:
    self.pendingImports.add(ImportLevelData(context: context, path: path, unkc: false, unkd: a3))

proc setLevelForLoad(self: var LevelLoader, summary: LevelSummary) {.impl: "levelloader_setLevelForLoad".} =
  var copy: ref LevelSummary
  new(copy)
  construct(copy[], summary)
  self.pendingLevel = copy

proc checkForPendingLevelImport(self: var LevelLoader) {.impl: "levelloader_checkForPendingLevelImport".} =
  let count = self.pendingImports.len
  for i in 0 ..< count:
    self.importLevel(self.pendingImports[i])
  self.pendingImports.setLen(0)

proc checkForPendingLevelLoad(self: var LevelLoader) {.impl: "levelloader_checkForPendingLevelLoad".} =
  if self.pendingLevel != nil:
    if self.game.getPrimaryClientInstance().getServerData().getLevel() != nil:
      self.game.leaveGame(true)
    if self.checkLevelCompatibility(self.pendingLevel[]):

      let contentKey = ""
      var settings = initLevelSettings()
      self.game.startLocalServer(self.pendingLevel.id, self.pendingLevel.name, self.pendingLevel.unk34, contentKey, settings)
    self.pendingLevel = nil

proc checkLevelCompatibility(self: var LevelLoader, summary: var LevelSummary): bool {.impl: "levelloader_checkLevelCompatibility".} =
  if not summary.isEditionCompatible():
    self.navigateToDisconnectScreen("disconnectionScreen.cantConnect", "disconnectionScreen.editionMismatch")
    return false
  if summary.isNetworkCompatible():
    return true
  self.navigateToDisconnectScreen("disconnectionScreen.cantConnect", "disconnectionScreen.futureVersion")
  false

proc navigateToDisconnectScreen(self: var LevelLoader, title: string, message: string) {.impl: "levelloader_navigateToDisconnectScreen".} =
  self.game.getScreenChooser().setDisconnectScreen(title, message, "")
