import api

proc construct(self: var GuiMessage, other: GuiMessage) {.impl: "guimessage_construct".} =
  self.message = other.message
  self.user = other.user
  self.fullString = other.fullString
  self.forceVisible = other.forceVisible

proc construct(self: var GuiMessage, user: string, message: string, ttl: int32, forceVisible: bool) {.impl: "guimessage_constructV2".} =
  self.message = message
  self.user = user
  self.forceVisible = forceVisible
  if user.len == 0:
    self.fullString = message
  else:
    self.fullString = "<" & user & "> " & message

proc construct(self: var GuiMessage) {.impl: "guimessage_constructV3".} =
  self.message = ""
  self.user = ""
  self.fullString = ""
  self.forceVisible = false

proc isCommand(self: GuiMessage): bool {.impl: "guimessage_isCommand".} =
  self.message.len > 0 and self.message[0] == '/'

proc getString(self: GuiMessage): string {.impl: "guimessage_getString".} =
  self.fullString

proc getUser(self: GuiMessage): string {.impl: "guimessage_getUser".} =
  self.user

proc getMessage(self: GuiMessage): string {.impl: "guimessage_getMessage".} =
  self.message

proc isForceVisible(self: GuiMessage): bool {.impl: "guimessage_isForceVisible".} =
  self.forceVisible
