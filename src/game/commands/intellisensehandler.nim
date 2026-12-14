import api

proc destruct(self: var IntellisenseHandler) {.impl: "intellisensehandler_destruct".} =
  discard

proc construct(self: var IntellisenseHandler) {.impl: "intellisensehandler_construct".} =
  self.intellisenseMessages = @[]
  self.unkc = ""
  self.lastTabCompleteIndex = 0
  self.unk14 = true
  self.needsLayoutUpdate = true
  self.autoCompleteGridSize = 0
  self.autoCompleteMessages = @[]

proc part(text: string, pos: uint32, count = high(uint32)): string =
  if int(pos) > text.len:
    raiseAssert "basic_string::substr"
  let last = min(uint64(text.len), uint64(pos) + uint64(count))
  text[int(pos) ..< int(last)]

proc updateIntellisense(self: var IntellisenseHandler, model: MinecraftScreenModel, text: string) {.impl: "intellisensehandler_updateIntellisense".} =
  self.clearMessages()
  if model == nil:
    return
  if not model.getClientModel().hasCommandsEnabled():
    return
  let origin = model.getPlayerCommandOrigin()
  let commands = model.getCommands()
  if not commands[].getParser().isSlashCommand(text):
    return
  var cursor = uint32(self.unkc.len)
  if cursor == 0:
    cursor = uint32(text.len)
  let info = commands[].getParser().getIntellisenseInformation(origin, text, cursor)
  if info.valid:
    for item in info.items:
      let head = part(item.text, 0, item.start)
      let current = part(item.text, item.start, item.length)
      let rest = part(item.text, item.start + item.length)
      self.intellisenseMessages.add head & current & ColorFormat.GRAY & rest & ColorFormat.WHITE
  let completion = commands[].getParser().getAutoCompleteOptions(origin, text, cursor)
  if completion.valid and completion.options.len != 0 and not completion.unk1:
    for option in completion.options:
      let head = part(option.unk0, 0, option.unkc)
      let match = part(option.unk0, option.unkc, option.unk10)
      let rest = part(option.unk0, option.unkc + option.unk10)
      var line = ColorFormat.GRAY & head & ColorFormat.WHITE & match & ColorFormat.GRAY & rest & ColorFormat.WHITE
      if option.unk8.len != 0:
        line.add ColorFormat.GRAY & " - " & ColorFormat.ITALIC & option.unk8
      line.add ColorFormat.RESET
      var message = IntellisenseHandlerAutoCompleteMessage(text: line, item: initItemInstance())
      let parameter = completion.parameter
      if parameter != nil and parameter.kind == cptStringEnum and
          (parameter.unkc == "itemType" or parameter.unkc == "blockType"):
        let item = Item.lookupByName(option.unk0, true)
        let tile = Block.lookupByName(option.unk0, true)
        var known = true
        if item != nil:
          message.item = initItemInstance(item)
        elif tile != nil:
          message.item = initItemInstance(tile)
        else:
          known = false
        if known:
          message.text = "   " & message.text
      self.autoCompleteMessages.add message
      self.needsLayoutUpdate = true

proc clearMessages(self: var IntellisenseHandler) {.impl: "intellisensehandler_clearMessages".} =
  self.autoCompleteMessages.setLen(0)
  self.intellisenseMessages.setLen(0)

proc setNeedsLayoutUpdate(self: var IntellisenseHandler, value: bool) {.impl: "intellisensehandler_setNeedsLayoutUpdate".} =
  self.needsLayoutUpdate = value

proc handleTabComplete(self: var IntellisenseHandler, model: MinecraftScreenModel, text: var string, index: int32) {.impl: "intellisensehandler_handleTabComplete".} =
  var wanted = index
  if self.unk14:
    self.unk14 = false
    wanted = 0
  if model == nil:
    return
  if not model.getClientModel().hasCommandsEnabled():
    return
  let commands = model.getCommands()
  if not model.getClientModel().hasCommandsEnabled():
    return
  if not commands[].getParser().isSlashCommand(text):
    return
  if self.unkc.len == 0:
    self.unkc = text
  let origin = model.getPlayerCommandOrigin()

  let completion = commands[].getParser().getAutoCompleteOptions(origin, self.unkc, uint32(text.len))
  if completion.valid and completion.options.len != 0:
    self.lastTabCompleteIndex = wanted
    let option = completion.options[int(cast[uint32](wanted) mod uint32(completion.options.len))]
    text = part(self.unkc, 0, option.unk14) & option.unk4
    model.updateTextBoxText(text)

proc resetTabCompleteProgress(self: var IntellisenseHandler) {.impl: "intellisensehandler_resetTabCompleteProgress".} =
  self.lastTabCompleteIndex = 0
  self.unk14 = true
  self.unkc = ""

proc getAutoCompleteItemId(self: var IntellisenseHandler, index: int32): int32 {.impl: "intellisensehandler_getAutoCompleteItemId".} =
  let position = self.adjustAutoCompleteIndex(index)
  if position < 0:
    return 0
  let space = self.calculateSpaceForAutoComplete()
  if position >= space:
    return 0
  if int32(self.autoCompleteMessages.len) != space and position == space - 1:
    return 0
  if self.autoCompleteMessages[position].item.item == nil:
    return 0
  self.autoCompleteMessages[position].item.getIdAux()

proc adjustAutoCompleteIndex(self: var IntellisenseHandler, index: int32): int32 {.impl: "intellisensehandler_adjustAutoCompleteIndex".} =
  let m = int32(self.autoCompleteMessages.len)
  let total = int32(ord(m != 0)) + m + int32(self.intellisenseMessages.len)
  var d = total - self.autoCompleteGridSize
  if self.autoCompleteGridSize <= total:
    d = 0
  d + index

proc getAutoCompleteMessages(self: IntellisenseHandler): seq[IntellisenseHandlerAutoCompleteMessage] {.impl: "intellisensehandler_getAutoCompleteMessages".} =
  self.autoCompleteMessages

proc calculateSpaceForAutoComplete(self: var IntellisenseHandler): int32 {.impl: "intellisensehandler_calculateSpaceForAutoComplete".} =
  let n = int32(self.intellisenseMessages.len)
  result = int32(self.autoCompleteMessages.len)
  if self.autoCompleteGridSize < result + 1 + n:
    let t = self.autoCompleteGridSize - (n + 1)
    let fits = result <= t
    result = if t > -1: t else: 0
    if fits:
      result = 0

proc getAutoCompleteText(self: var IntellisenseHandler, index: int32): string {.impl: "intellisensehandler_getAutoCompleteText".} =
  let position = self.adjustAutoCompleteIndex(index)
  if position < 0:
    return Util.EMPTY_STRING
  let space = self.calculateSpaceForAutoComplete()
  var line = position - space
  if line < 0:
    if int32(self.autoCompleteMessages.len) != space and position == space - 1:
      return "..."
    return self.autoCompleteMessages[position].text
  line -= int32(ord(space > 0))
  if line >= int32(self.intellisenseMessages.len) or line < 0:
    return Util.EMPTY_STRING
  if space == 0 and line == self.autoCompleteGridSize - 1:
    return "..."
  self.intellisenseMessages[line]

proc getAutoCompleteMessage(self: IntellisenseHandler, index: int32): IntellisenseHandlerAutoCompleteMessage {.impl: "intellisensehandler_getAutoCompleteMessage".} =
  self.autoCompleteMessages[index]

proc setAutoCompleteMessages(self: var IntellisenseHandler, messages: seq[IntellisenseHandlerAutoCompleteMessage]) {.impl: "intellisensehandler_setAutoCompleteMessages".} =
  self.autoCompleteMessages = messages

proc getAutoCompleteGridSize(self: IntellisenseHandler): int32 {.impl: "intellisensehandler_getAutoCompleteGridSize".} =
  self.autoCompleteGridSize

proc setAutoCompleteGridSize(self: var IntellisenseHandler, size: int32) {.impl: "intellisensehandler_setAutoCompleteGridSize".} =
  self.autoCompleteGridSize = size

proc getLastTabCompleteIndex(self: IntellisenseHandler): int32 {.impl: "intellisensehandler_getLastTabCompleteIndex".} =
  self.lastTabCompleteIndex

proc getNeedsLayoutUpdate(self: IntellisenseHandler): bool {.impl: "intellisensehandler_getNeedsLayoutUpdate".} =
  self.needsLayoutUpdate

proc getIntellisenseMessages(self: IntellisenseHandler): seq[string] {.impl: "intellisensehandler_getIntellisenseMessages".} =
  self.intellisenseMessages
