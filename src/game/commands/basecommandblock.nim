import api
import game/commands/commandstypes
import game/components/componentstypes
import core/util/jsontext

proc construct(self: var BaseCommandBlock) {.impl: "basecommandblock_construct".} =
  self.successCount = 0
  self.trackOutput = true
  self.lastOutput = ""
  self.command = ""
  self.customName = ""
  self.commandJson = jsonNull()

proc save(self: BaseCommandBlock, tag: CompoundTag): bool {.impl: "basecommandblock_save".} =
  tag.putString("CommandJSON", self.commandJson.toStyledString())
  tag.putString("Command", self.command)
  tag.putInt("SuccessCount", self.successCount)
  tag.putString("CustomName", self.customName)
  tag.putString("LastOutput", self.lastOutput)
  tag.putBoolean("TrackOutput", self.trackOutput)
  true

proc load(self: var BaseCommandBlock, tag: CompoundTag) {.impl: "basecommandblock_load".} =
  self.command = tag.getString("Command")
  self.successCount = tag.getInt("SuccessCount")
  if tag.contains("CustomName", tagString):
    self.customName = tag.getString("CustomName")
  if tag.contains("TrackOutput", tagByte):
    self.trackOutput = tag.getBoolean("TrackOutput")
  if tag.contains("LastOutput", tagString) and self.trackOutput:
    self.lastOutput = tag.getString("LastOutput")
  else:
    self.lastOutput = ""
  let text = tag.getString("CommandJSON")
  var reader = initJsonReader(jsonFeaturesStrictMode())
  if not reader.parse(text, self.commandJson, false):
    assign(self.commandJson, jsonNull())

proc getSuccessCount(self: BaseCommandBlock): int32 {.impl: "basecommandblock_getSuccessCount".} =
  self.successCount

proc setSuccessCount(self: var BaseCommandBlock, count: int32) {.impl: "basecommandblock_setSuccessCount".} =
  self.successCount = count

proc getLastOutput(self: BaseCommandBlock): string {.impl: "basecommandblock_getLastOutput".} =
  self.lastOutput

proc setCommand(self: var BaseCommandBlock, region: BlockSource, pos: BlockPos, command: string) {.impl: "basecommandblock_setCommand".} =
  let origin = newBlockCommandOrigin(region, pos)
  self.setCommand(region, CommandOrigin(origin), command)

proc setCommand(self: var BaseCommandBlock, region: BlockSource, origin: CommandOrigin, command: string) {.impl: "basecommandblock_setCommandV2".} =
  let trimmed = Util.stringTrim(command)
  self.successCount = 0
  if self.command != trimmed:
    self.command = trimmed
    self.commandJson = jsonNull()
    let level = region.getLevel2()
    if self.command.len != 0 and not level.isClientSide():
      let parser = ServerLevel(level).getCommands()[].getParser()
      let text = if self.command[0] == '/': self.command else: "/" & self.command
      parser.getCommandJsonFromSlashCommand(origin, text, self.commandJson)

proc setCommand(self: var BaseCommandBlock, region: BlockSource, minecartId: EntityUniqueID, command: string) {.impl: "basecommandblock_setCommandV3".} =
  let origin = newMinecartBlockCommandOrigin(region, minecartId)
  self.setCommand(region, CommandOrigin(origin), command)

proc getCommand(self: BaseCommandBlock): string {.impl: "basecommandblock_getCommand".} =
  self.command

proc performCommand(self: var BaseCommandBlock, region: BlockSource, pos: BlockPos) {.impl: "basecommandblock_performCommand".} =
  let origin = newBlockCommandOrigin(region, pos)
  self.performCommand(region, CommandOrigin(origin))

proc performCommand(self: var BaseCommandBlock, region: BlockSource, origin: CommandOrigin) {.impl: "basecommandblock_performCommandV2".} =
  let level = region.getLevel2()
  if level.isClientSide() or self.command.len == 0:
    self.successCount = 0
    return
  if Util.toUpper("searge") == Util.toUpper(self.command):
    if self.trackOutput:
      self.lastOutput = I18n.get("#itzlipofutzli")
    self.successCount = 1
    return
  if Util.toUpper(self.command) == Util.toUpper("help"):
    if self.trackOutput:
      self.lastOutput = I18n.get("seargeSays.searge", @[I18n.get("seargeSays.searge" & $(lrand48() mod 12 + 1), @[])])
    self.successCount = 1
    return
  let commands = ServerLevel(level).getCommands()
  if self.commandJson.isNull():
    let line = if self.command[0] == '/': self.command else: "/" & self.command
    commands[].getParser().getCommandJsonFromSlashCommand(origin, line, self.commandJson)
  if self.commandJson.isNull():
    if self.trackOutput:
      self.lastOutput = I18n.get("commands.generic.syntax")
    return
  var error = ""
  let res = commands[].requestCommandExecution(origin, self.commandJson, false, error)
  if not res.isSuccess():
    if self.trackOutput:
      self.lastOutput = error
    self.successCount = 0

proc performCommand(self: var BaseCommandBlock, region: BlockSource, minecartId: EntityUniqueID) {.impl: "basecommandblock_performCommandV3".} =
  let origin = newMinecartBlockCommandOrigin(region, minecartId)
  self.performCommand(region, CommandOrigin(origin))

proc getRawName(self: BaseCommandBlock): string {.impl: "basecommandblock_getRawName".} =
  self.customName

proc getName(self: BaseCommandBlock): string {.impl: "basecommandblock_getName".} =
  if self.customName.len == 0:
    return BaseCommandBlock.DefaultCommandBlockName
  self.customName

proc setName(self: var BaseCommandBlock, name: string) {.impl: "basecommandblock_setName".} =
  self.customName = name

proc setFormattedOutput(self: var BaseCommandBlock, output: string) {.impl: "basecommandblock_setFormattedOutput".} =
  if self.trackOutput:
    if output.len == 0:
      self.lastOutput = output
    else:
      self.lastOutput = self.getTimeStamp() & " " & output

proc getTrackOutput(self: BaseCommandBlock): bool {.impl: "basecommandblock_getTrackOutput".} =
  self.trackOutput

proc setLastOutput(self: var BaseCommandBlock, output: string) {.impl: "basecommandblock_setLastOutput".} =
  self.lastOutput = output

proc getTimeStamp(self: BaseCommandBlock): string {.impl: "basecommandblock_getTimeStamp".} =
  var now: LibcTm
  discard libcLocaltime(libcTime(), now)
  result = "[" & $now.hour & ":"
  if now.min <= 9:
    result.add '0'
  result.add $now.min
  result.add ':'
  if now.sec <= 9:
    result.add '0'
  result.add $now.sec
  result.add "]"

proc setTrackOutput(self: var BaseCommandBlock, track: bool) {.impl: "basecommandblock_setTrackOutput".} =
  self.trackOutput = track
  if not track:
    self.lastOutput = ""
    self.successCount = 0
