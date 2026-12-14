import std/strutils
import api

proc construct(self: GameArguments, game: MinecraftGame) {.impl: "gamearguments_construct".} =
  self.game = game

proc substrStd(s: string, pos: int, count: uint32): string =
  let available = uint32(s.len - pos)
  let n = int(min(count, available))
  if n <= 0:
    return ""
  s[pos ..< pos + n]

proc runWithStoragePermission(action: proc () {.closure, raises: [].}) =
  let platform = AppPlatform.singleton()
  if not platform.hasExternalStoragePermission():
    platform.openStoragePermissionRequest(PermissionRequestReason(1), action)
  else:
    action()

proc onUri(self: GameArguments, activationUri: ActivationUri) {.impl: "gamearguments_onUri".} =
  var node = activationUri.arguments.findNode("oculus_launched")
  if node != 0:
    var value = false
    if Util.toBool(activationUri.arguments.nodeVal(node), value) != 0:
      self.game.setLaunchedFromOculusApp(value)
  node = activationUri.arguments.findNode("edu")
  if node != 0:
    var value = false
    if Util.toBool(activationUri.arguments.nodeVal(node), value) != 0:
      self.game.setEduMode(value)
  node = activationUri.arguments.findNode("addExternalServer")
  if node != 0:
    let text = activationUri.arguments.nodeVal(node)
    let bar = text.rfind('|')
    let colon = text.rfind(':')
    if bar != -1 and colon != -1:
      let name = substrStd(text, 0, uint32(bar))
      let address = substrStd(text, bar + 1, uint32(colon) - uint32(bar + 1))
      let portText = substrStd(text, colon + 1, 0xffffffff'u32)
      var port = 0'i32
      if Util.toInt(portText, port) == 0:
        discard self.game.getExternalServer()[].addServer(name, address, port)
        self.game.navigateToPlayScreenFriendsTab()

  let repository = self.game.getResourcePackRepository()
  let eventing = self.game.getEventing()
  let toastManager = self.game.getToastManager()
  let fromTempFile = activationUri.arguments.findNode("fromtempfile") != 0
  node = activationUri.arguments.findNode("originalpath")
  let originalPath = if node == 0: Util.EMPTY_STRING else: McFile.cleanPath(activationUri.arguments.nodeVal(node))
  node = activationUri.arguments.findNode("import")
  if node != 0:
    self.tryImport_RequestPermission(newDefaultImportContext(repository, eventing, toastManager[], originalPath),
      activationUri.arguments.nodeVal(node), fromTempFile, false)
  node = activationUri.arguments.findNode("importload")
  if node != 0:
    self.tryImport_RequestPermission(newDefaultImportContext(repository, eventing, toastManager[], originalPath),
      activationUri.arguments.nodeVal(node), fromTempFile, true)
  node = activationUri.arguments.findNode("importpack")
  if node != 0:
    self.tryImport_RequestPermission(newDefaultImportContext(repository, eventing, toastManager[], originalPath),
      activationUri.arguments.nodeVal(node), fromTempFile, false)
  node = activationUri.arguments.findNode("importtemplate")
  if node != 0:
    self.tryImport_RequestPermission(newDefaultImportContext(repository, eventing, toastManager[], originalPath),
      activationUri.arguments.nodeVal(node), fromTempFile, false)
  node = activationUri.arguments.findNode("importaddon")
  if node != 0:
    self.tryImport_RequestPermission(newDefaultImportContext(repository, eventing, toastManager[], originalPath),
      activationUri.arguments.nodeVal(node), fromTempFile, false)
  node = activationUri.arguments.findNode("load")
  if node != 0:
    let levelId = activationUri.arguments.nodeVal(node)
    let game {.cursor.} = self.game
    runWithStoragePermission(proc () {.closure, raises: [].} =
      var levels: seq[LevelSummary]
      game.getPrimaryClientInstance().getServerData().getLevelSource().getLevelList(levels)
      for level in levels:
        if level.id == levelId:
          game.getLevelLoader()[].setLevelForLoad(level)
          break)
  node = activationUri.arguments.findNode("slashcommand")
  if node != 0:
    let origin = newGameArgumentCommandOrigin()
    var error = ""
    let commands = self.game.getPrimaryClientInstance().getServerData().getCommands()
    let command = "/" & activationUri.arguments.nodeVal(node)
    discard commands[].requestCommandExecution(origin, command, error).isSuccess()

proc tryImport_RequestPermission(self: GameArguments, defaultImportContext: DefaultImportContext, a1: string, a2: bool, a3: bool) {.impl: "gamearguments_tryImportRequestPermission".} =
  let game {.cursor.} = self.game
  runWithStoragePermission(proc () {.closure, raises: [].} =
    var path = a1
    var ready = a2
    if not a2:
      path = AppPlatform.singleton().copyImportFileToTempFolder(a1)
      if path.len == 0:
        return
      ready = true
    game.getContentManager()[].importContent(defaultImportContext, path, ready, a3))

proc destruct(self: GameArguments) {.impl: "gamearguments_destruct".} =
  discard
