import api

proc destruct(self: var ScreenStack) {.impl: "screenstack_destruct".} =
  while self.screens.len > 0:
    self.screens.setLen(self.screens.len - 1)

proc setPrePushScreenCallback(self: var ScreenStack, callback: proc (a0: AbstractScreen) {.closure, raises: [].}) {.impl: "screenstack_setPrePushScreenCallback".} =
  self.prePushScreenCallback = callback

proc setPushScreenCallback(self: var ScreenStack, callback: proc (a0: AbstractScreen) {.closure, raises: [].}) {.impl: "screenstack_setPushScreenCallback".} =
  self.pushScreenCallback = callback

proc setPopCallback(self: var ScreenStack, callback: proc (a0: AbstractScreen, a1: bool) {.closure, raises: [].}) {.impl: "screenstack_setPopCallback".} =
  self.popCallback = callback

proc forEachVisibleScreen(self: var ScreenStack, callback: proc (a0: AbstractScreen) {.closure, raises: [].}, a1: bool, a2: bool) {.impl: "screenstack_forEachVisibleScreen".} =
  let n = self.screens.len
  if n == 0:
    return
  var lowestTop = 0
  var start = 0
  let last = n - 1
  if last != 0:
    start = last
    if self.screens[last].renderGameBehind():
      var u = last
      while true:
        start = 0
        if u == 1:
          break
        let s = self.screens[u - 1]
        dec u
        start = u
        if not s.renderGameBehind():
          break

    for i in countdown(last, 1):
      if not self.screens[i].ignoreAsTop():
        lowestTop = i
        break
  for i in start ..< n:
    let s = self.screens[i]
    let drawsLast = s.screenDrawsLast()
    let hidden = if i < lowestTop: s.renderOnlyWhenTopMost() else: false
    if a2:
      let lowFreq = s.lowFreqRendering()
      if not drawsLast and not (lowFreq and not a1) and not hidden:
        callback(s)
    elif not drawsLast and not hidden:
      callback(s)

  for i in 0 ..< n:
    let s = self.screens[i]
    let drawsLast = s.screenDrawsLast()
    let hidden = if i < lowestTop: s.renderOnlyWhenTopMost() else: false
    if a2:
      let lowFreq = s.lowFreqRendering()
      if not hidden and not (lowFreq and not a1) and drawsLast:
        callback(s)
    elif not hidden and drawsLast:
      callback(s)

proc forEachScreen(self: var ScreenStack, callback: proc (a0: AbstractScreen): bool {.closure, raises: [].}, reverse: bool) {.impl: "screenstack_forEachScreen".} =
  if not reverse:
    for s in self.screens:
      if not callback(s):
        return
  else:
    for i in countdown(self.screens.len - 1, 0):
      if not callback(self.screens[i]):
        return

proc pushScreen(self: var ScreenStack, screen: AbstractScreen, a1: bool) {.impl: "screenstack_pushScreen".} =
  self.prePushScreenCallback(screen)
  var count = 0'i32
  if a1 and self.screens.len > 0:
    if not self.screens[^1].screenIsNotFlushable():
      var n = self.screens.len
      var c = 1'i32
      while true:
        count = c
        if n < 2:
          break
        let s = self.screens[n - 2]
        dec n
        c = count + 1
        if s.screenIsNotFlushable():
          break
  if not self.screenTicking and self.scheduledPopCount == 0:
    if count > 0 and a1:
      for i in 0 ..< count:
        self.popScreen(false)
    if self.screens.len > 0:
      self.screens[^1].onFocusLost()
    if self.bufferTextCharEvents and self.bufferedTextCharEvents.len > 0:
      screen.processBufferedTextCharEvents(self.bufferedTextCharEvents)
      self.bufferedTextCharEvents.setLen(0)
    self.bufferTextCharEvents = false
    self.screens.add screen
    self.changedThisFrame = true
    self.pushScreenCallback(screen)
  else:
    if a1:
      self.scheduledPopCount = count
      self.scheduledScreens.setLen(0)
    self.scheduledScreens.add screen

proc popScreen(self: var ScreenStack, a0: bool) {.impl: "screenstack_popScreen".} =
  let top = self.screens[^1]
  top.onFocusLost()
  top.terminate()
  if self.screens.len > 0:
    self.screens.setLen(self.screens.len - 1)

  if top of ScreenView:
    let controller = ScreenView(top).controller
    if controller != nil:
      controller.destruct()
  elif top of InventoryScreen:
    InventoryScreen(top).destruct()
  if self.screens.len > 0 and self.scheduledPopCount < 2:
    self.popCallback(self.screens[^1], a0)

proc getScreen(self: var ScreenStack): AbstractScreen {.impl: "screenstack_getScreen".} =
  self.screens[^1]

proc isBufferingTextCharEvents(self: ScreenStack): bool {.impl: "screenstack_isBufferingTextCharEvents".} =
  self.bufferTextCharEvents

proc setBufferTextCharEvents(self: var ScreenStack, buffer: bool) {.impl: "screenstack_setBufferTextCharEvents".} =
  self.bufferTextCharEvents = buffer

proc schedulePopScreen(self: var ScreenStack, count: int32) {.impl: "screenstack_schedulePopScreen".} =
  self.scheduledPopCount += count

proc updateScheduledScreen(self: var ScreenStack): bool {.impl: "screenstack_updateScheduledScreen".} =
  if self.scheduledPopCount != 0:
    let pending = self.scheduledScreens.len
    var n = self.scheduledPopCount
    while true:
      self.popScreen(n == 1 and pending < 2)
      dec self.scheduledPopCount
      n = self.scheduledPopCount
      result = true
      if n == 0:
        break
  let count = self.scheduledScreens.len
  if count != 0:
    for i in 0 ..< count:
      let s = self.scheduledScreens[i]
      self.pushScreen(s, false)
    result = true
  self.scheduledScreens.setLen(0)

proc resetScreenChangeDirtyFlag(self: var ScreenStack) {.impl: "screenstack_resetScreenChangeDirtyFlag".} =
  self.changedThisFrame = false

proc hasChangedThisFrame(self: var ScreenStack): bool {.impl: "screenstack_hasChangedThisFrame".} =
  self.changedThisFrame

proc isEmpty(self: var ScreenStack): bool {.impl: "screenstack_isEmpty".} =
  self.screens.len == 0

proc getSize(self: var ScreenStack): int32 {.impl: "screenstack_getSize".} =
  int32(self.screens.len)

proc setScreenTickingFlag(self: var ScreenStack, ticking: bool) {.impl: "screenstack_setScreenTickingFlag".} =
  self.screenTicking = ticking

proc getScreenNames(self: ScreenStack): seq[string] {.impl: "screenstack_getScreenNames".} =
  for s in self.screens:
    result.add s.getScreenName()

proc getScreenName(self: ScreenStack): string {.impl: "screenstack_getScreenName".} =
  if self.screens.len == 0:
    return ""
  self.screens[^1].getScreenName()

proc getScreen(self: ScreenStack): AbstractScreen {.impl: "screenstack_getScreenV2".} =
  self.screens[^1]

proc handleLicenseChanged(self: var ScreenStack) {.impl: "screenstack_handleLicenseChanged".} =
  let copy = self.screens
  for s in copy:
    s.handleLicenseChanged()

proc onGameEventNotification(self: var ScreenStack, notification: UiGameEventNotification) {.impl: "screenstack_onGameEventNotification".} =
  for s in self.screens:
    s.onGameEventNotification(notification)

proc getScheduledPopCount(self: ScreenStack): int32 {.impl: "screenstack_getScheduledPopCount".} =
  self.scheduledPopCount

proc isScreenReplaceable(self: ScreenStack): bool {.impl: "screenstack_isScreenReplaceable".} =
  if self.screens[^1].isShowingMenu():
    return false
  for s in self.scheduledScreens:
    if s.isShowingMenu():
      return false
  true

proc hasPendingScreenPop(self: ScreenStack): bool {.impl: "screenstack_hasPendingScreenPop".} =
  self.scheduledPopCount > 0

proc handleTextChar(self: var ScreenStack, text: string, a1: bool) {.impl: "screenstack_handleTextChar".} =
  if not self.bufferTextCharEvents:
    return

  var event: TextCharEventData
  let count = if text.len < 5: text.len else: 4
  for i in 0 ..< count:
    event.text[i] = text[i]
  event.text[count] = '\0'
  event.keyboardClosed = a1
  self.bufferedTextCharEvents.add event

proc isOnScreenStack(self: var ScreenStack, name: string): bool {.impl: "screenstack_isOnScreenStack".} =
  for s in self.screens:
    if s.getScreenName() == name:
      return true
  false
