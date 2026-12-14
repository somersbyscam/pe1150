import api

proc construct(self: var TitleMessage) {.impl: "titlemessage_construct".} =
  self.title = ""
  self.subtitle = ""
  self.actionBarMessage = ""
  self.fadeInTime = 10
  self.stayTime = 70
  self.fadeOutTime = 20

proc resetTitle(self: var TitleMessage) {.impl: "titlemessage_resetTitle".} =
  self.title = ""
  self.subtitle = ""
  self.actionBarMessage = ""
  self.fadeInTime = 10
  self.stayTime = 70
  self.fadeOutTime = 20

proc setTitle(self: var TitleMessage, title: string) {.impl: "titlemessage_setTitle".} =
  self.title = title

proc setSubtitle(self: var TitleMessage, subtitle: string) {.impl: "titlemessage_setSubtitle".} =
  self.subtitle = subtitle

proc setTitleAnimationTimes(self: var TitleMessage, fadeIn: int32, stay: int32, fadeOut: int32) {.impl: "titlemessage_setTitleAnimationTimes".} =
  if fadeIn >= 0:
    self.fadeInTime = fadeIn
  if stay >= 0:
    self.stayTime = stay
  if fadeOut >= 0:
    self.fadeOutTime = fadeOut

proc setActionBarMessage(self: var TitleMessage, message: string) {.impl: "titlemessage_setActionBarMessage".} =
  self.actionBarMessage = message

proc clearTitleMessages(self: var TitleMessage) {.impl: "titlemessage_clearTitleMessages".} =
  self.title = ""
  self.subtitle = ""

proc getTitle(self: TitleMessage): string {.impl: "titlemessage_getTitle".} =
  self.title

proc getSubtitle(self: TitleMessage): string {.impl: "titlemessage_getSubtitle".} =
  self.subtitle

proc getFadeInTime(self: TitleMessage): int32 {.impl: "titlemessage_getFadeInTime".} =
  self.fadeInTime

proc getStayTime(self: TitleMessage): int32 {.impl: "titlemessage_getStayTime".} =
  self.stayTime

proc getFadeOutTime(self: TitleMessage): int32 {.impl: "titlemessage_getFadeOutTime".} =
  self.fadeOutTime

proc getActionBarMessage(self: TitleMessage): string {.impl: "titlemessage_getActionBarMessage".} =
  self.actionBarMessage
