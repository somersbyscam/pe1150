import gamemath
import api

proc construct(self: GuiData, client: ClientInstance) {.impl: "guidata_construct".} =
  let listener = GuiDataPlatformListener(owner: self)
  construct(AppPlatformListener(listener))
  self.appPlatformListener = listener
  self.tickContainerId = ContainerID(0)
  self.preexistingMessagesTaken = false
  self.toolbarWasRendered = false
  self.pointerX = 0
  self.pointerY = 0
  self.numSlots = 4
  self.client = client
  self.mobEffectsOverlay = newMobEffectsOverlay(client)
  self.unk58 = initRectangleArea()
  self.toolbarArea = initRectangleArea()
  self.lastPopupText = ""
  self.lastPopupSubtitleText = ""
  self.tickCount = 0
  self.itemNameOverlayTime = 2.0
  self.newPopupNotice = false
  self.messages = @[]
  self.devConsoleMessages = @[]
  self.devConsoleMaxMessages = 100
  self.titleMessage = initTitleMessage()
  self.unkc0 = ""
  self.unkc4 = 0
  self.unkc8 = false
  self.muteChat = false
  self.forcedMuteChat = false
  self.isChatting = false
  self.currentDropSlot = GuiDataSlot(containerId: ContainerID(0xff), slot: -1)
  self.lastSelectedSlot = GuiDataSlot(containerId: ContainerID(0xff), slot: -1)
  self.unke0 = 0
  self.showProgress = false
  self.tipMessage = ""
  self.guiWidth = 0xf0
  self.rcFeedbackOuter = initMceMesh()
  self.rcFeedbackInner = initMceMesh()
  self.vignette = initMceMesh()
  self.unk220 = initMceMesh()
  self.invFillMat = newMceMaterialPtr(MceRenderMaterialGroup.common, "ui_invert_overlay")
  self.crosshairMat = newMceMaterialPtr(MceRenderMaterialGroup.common, "ui_crosshair")
  self.cursorMat = newMceMaterialPtr(MceRenderMaterialGroup.common, "ui_textured")
  self.iconTex = newMceTexturePtr(client.getTextures(), ResourceLocation(path: "textures/gui/icons"), false)
  self.atlasTex = newMceTexturePtr()
  self.guiTex = newMceTexturePtr(client.getTextures(), ResourceLocation(path: "textures/gui/gui"), false)
  self.unk2e4 = newMceTexturePtr()
  new(self.ttsManager)
  construct(self.ttsManager[])
  self.devConsoleLogger = client.getDevConsoleLogger()

proc destruct(self: GuiData) {.impl: "guidata_destruct".} =
  self.ttsManager = nil
  self.unk2e4.destruct()
  self.guiTex.destruct()
  self.atlasTex.destruct()
  self.iconTex.destruct()
  self.cursorMat.destruct()
  self.crosshairMat.destruct()
  self.invFillMat.destruct()
  self.unk220.destruct()
  self.vignette.destruct()
  self.rcFeedbackInner.destruct()
  self.rcFeedbackOuter.destruct()
  self.devConsoleMessages = @[]
  self.messages = @[]
  MobEffectsOverlay_destruct(self.mobEffectsOverlay)
  if self.appPlatformListener != nil:
    AppPlatformListener_destruct(self.appPlatformListener)
    self.appPlatformListener = nil

proc tick(self: GuiData) {.impl: "guidata_tick".} =
  if 0 < self.unkc4:
    dec self.unkc4
  self.tickCount = self.tickCount +% 1
  if self.itemNameOverlayTime < 2.0'f32:
    self.itemNameOverlayTime = self.itemNameOverlayTime + 0.05'f32
  let player = self.client.getLocalPlayer()
  if player != nil:
    self.tickItemDrop()
    let selected = player.getSupplies().getSelectedSlot()
    if self.tickSlot != selected.slot or int32(self.tickContainerId) != int32(selected.containerId):
      let item = player.getSupplies().getSelectedItem()[]
      if self.tickSlot != -1 and item.valid and item.item != nil and not item.isNull():
        self.showPopupNotice(item.getHoverName(), item.getEffectName())
      self.tickSlot = selected.slot
      self.tickContainerId = selected.containerId
  self.ttsManager[].tick()

proc tickItemDrop(self: GuiData) {.impl: "guidata_tickItemDrop".} =
  GuiData.isDroppingItem = false
  var slot = -1'i32
  var containerId = 0xff'i32
  if MenuPointer.isPressed():
    containerId = int32(self.lastSelectedSlot.containerId)
    slot = self.lastSelectedSlot.slot
  let player = self.client.getLocalPlayer()
  if player != nil:
    let supplies = player.getSupplies()
    let id = containerId and 0xff
    var size = self.numSlots
    if id != 0:
      size = supplies.getContainerSize(ContainerID(id))
    if -1 < slot and slot < size:
      if (slot != self.currentDropSlot.slot and id != (int32(self.currentDropSlot.containerId) and 0xff)) or
          self.client.isShowingMenu():
        self.currentDropTicks = 0.0'f32
        self.currentDropSlot.slot = slot
        self.currentDropSlot.containerId = ContainerID(containerId)
      let item = addr player.getSupplies().getItem(self.currentDropSlot.slot, self.currentDropSlot.containerId)
      if item[].valid and item[].item != nil and not item[].isNull():
        GuiData.isDroppingItem = true
        self.currentDropTicks = self.currentDropTicks + 1.0'f32
        if 40.0'f32 <= self.currentDropTicks:
          discard player.getSupplies().dropSlot(slot, false, true, ContainerID(id), false)
          let level = player.getLevel()
          level.playSound(LevelSoundEvent(0x47), player.getAttachPos(EntityLocation(3)), -1, EntityType(1), false, false)
          GuiData.isDroppingItem = false
          self.currentDropSlot.slot = -1
          self.currentDropSlot.containerId = ContainerID(0xff)
          self.currentDropTicks = -1.0'f32
          return
  if GuiData.isDroppingItem:
    return
  self.currentDropSlot.slot = -1
  self.currentDropSlot.containerId = ContainerID(0xff)
  self.currentDropTicks = -1.0'f32

proc showPopupNotice(self: GuiData, text: string, subtitle: string) {.impl: "guidata_showPopupNotice".} =
  self.lastPopupText = I18n.get(text)
  self.lastPopupSubtitleText = subtitle
  self.itemNameOverlayTime = 0.0'f32
  self.newPopupNotice = true

proc getLastSelectedSlot(self: GuiData): GuiDataSlot {.impl: "guidata_getLastSelectedSlot".} =
  self.lastSelectedSlot

proc getNumSlots(self: GuiData): int32 {.impl: "guidata_getNumSlots".} =
  self.numSlots

proc addMessage(self: GuiData, user: string, message: string, ttl: int32, isSystem: bool, isChat: bool) {.impl: "guidata_addMessage".} =
  if self.client.getFont() == nil:
    return
  let entry = initGuiMessage(user, message, ttl, isSystem)

  self.messages.add entry
  while self.messages.len > 100:
    self.messages.delete(0)
  if isChat:
    self.ttsManager[].enqueueTTSEvent(entry.getUser() & " " & entry.getMessage())
  self.client.onGameEventNotification(UiGameEventNotification(4))

proc insertGuiMessage(self: GuiData, message: var GuiMessage) {.impl: "guidata_insertGuiMessage".} =
  self.messages.add message

proc addTTSMessage(self: GuiData, message: string) {.impl: "guidata_addTTSMessage".} =
  self.ttsManager[].enqueueTTSEvent(message)

proc clearAllTTSMessages(self: GuiData) {.impl: "guidata_clearAllTTSMessages".} =
  self.ttsManager[].clearAllTTSEvents()

proc clearMessages(self: GuiData) {.impl: "guidata_clearMessages".} =
  self.messages.setLen(0)
  self.preexistingMessagesTaken = false

proc getDevConsoleScreenMessages(self: GuiData): var seq[string] {.impl: "guidata_getDevConsoleScreenMessages".} =
  self.devConsoleMessages

proc getLastDevConsoleMessage(self: GuiData): string {.impl: "guidata_getLastDevConsoleMessage".} =
  self.devConsoleMessages[self.devConsoleMessages.high]

proc displayDevConsoleMessage(self: GuiData, message: string) {.impl: "guidata_displayDevConsoleMessage".} =
  DevConsoleLogger.logMessage(message)
  self.addDevConsoleMessage(message)

proc addDevConsoleMessage(self: GuiData, message: string) {.impl: "guidata_addDevConsoleMessage".} =
  self.devConsoleMessages.add message
  if cast[uint32](self.devConsoleMaxMessages) < uint32(self.devConsoleMessages.len):
    self.devConsoleMessages.delete(0)
  self.client.onGameEventNotification(UiGameEventNotification(5))

proc getDevConsoleMaxMessages(self: GuiData): int32 {.impl: "guidata_getDevConsoleMaxMessages".} =
  self.devConsoleMaxMessages

proc setDevConsoleMaxMessages(self: GuiData, count: int32) {.impl: "guidata_setDevConsoleMaxMessages".} =
  self.devConsoleMaxMessages = count

proc setNowPlaying(self: GuiData, name: string) {.impl: "guidata_setNowPlaying".} =
  self.unkc0 = I18n.get("record.nowPlaying", @[name])
  self.unkc4 = 60
  self.unkc8 = true

proc displayClientMessage(self: GuiData, message: string) {.impl: "guidata_displayClientMessage".} =
  self.addMessage("", message, 200, false, false)
  if self.muteChat:
    self.unke0 = 1.0'f32

proc displayChatMessage(self: GuiData, user: string, message: string) {.impl: "guidata_displayChatMessage".} =
  self.addMessage(user, message, 200, false, true)
  if self.muteChat:
    self.unke0 = 1.0

proc displayLocalizableMessage(self: GuiData, message: string, params: seq[string], isSystem: bool) {.impl: "guidata_displayLocalizableMessage".} =
  self.addMessage("", I18n.get(message, params), 200, false, isSystem)
  if self.muteChat:
    self.unke0 = 1.0'f32

proc displaySystemMessage(self: GuiData, message: string) {.impl: "guidata_displaySystemMessage".} =
  self.addMessage("", message, 200, true, false)

proc displayWhisperMessage(self: GuiData, user: string, message: string) {.impl: "guidata_displayWhisperMessage".} =
  let text = "\xc2\xa77" & "\xc2\xa7o" & I18n.get("commands.message.display.incoming", @[user, message])
  self.addMessage(user, text, 200, false, true)
  if self.muteChat:
    self.unke0 = 1.0'f32

proc displayAnnouncementMessage(self: GuiData, user: string, message: string) {.impl: "guidata_displayAnnouncementMessage".} =
  self.addMessage("", message, 200, false, true)

proc cubeSmoothStep(T: typedesc[GuiData], x: float32, a: float32, b: float32): float32 {.impl: "guidata_cubeSmoothStep".} =
  (-2.0'f32 * x + 3.0'f32) * x * x

proc handleClick(self: GuiData): bool {.impl: "guidata_handleClick".} =
  if (self.client.getHoloInput().holographicMode() and 0xff) == 0:
    if self.client.getMouseGrabbed() and not self.client.useTouchscreen():
      return false
  else:
    if not self.client.getGameRenderer().unk274:
      return false
  if not self.toolbarWasRendered:
    return false
  let x = float32(self.pointerX)
  if not self.toolbarArea.isInside(x, float32(self.pointerY)):
    return false
  let width = self.client.getUIWidth()
  let v = ftoi(x * GuiData.InvGuiScale) + self.numSlots * 10 - ftoi(float32(width) * GuiData.InvGuiScale) div 2
  if v < 0:
    return false
  let slot = v div 20
  if slot > self.numSlots or cast[uint32](v +% 0x27) < 0x14'u32:
    return false
  let screen = self.client.getScreen()
  if slot == self.numSlots:
    if not screen.isShowingMenu():
      return false
    if not self.toolbarWasRendered:
      return false
    self.client.getScreenChooser().schedulePopScreen(1)
  else:
    self.client.getLocalPlayer().getSupplies().selectSlot(slot, ContainerID(0))
  true

proc getSlotIdAt(self: GuiData, x: int32, y: int32): int32 {.impl: "guidata_getSlotIdAt".} =
  result = -1
  if self.toolbarArea.isInside(float32(x), float32(y)):
    let width = self.client.getUIWidth()
    var v = ftoi(float32(x) * GuiData.InvGuiScale) + self.numSlots * 10 - ftoi(float32(width) * GuiData.InvGuiScale) div 2
    if -1 < v:
      v = v div 20
      if v <= self.numSlots:
        result = v

proc getSlotPos(self: GuiData, slot: int32, x: var int32, y: var int32) {.impl: "guidata_getSlotPos".} =
  let width = float32(self.client.getUIWidth()) * GuiData.InvGuiScale
  let height = float32(self.client.getUIHeight()) * GuiData.InvGuiScale
  let slots = self.numSlots
  var offset = -10'i32
  if int32(self.client.getInput().getCurrentInputMode()) != 2:
    offset = 0
  x = offset - 1 + ftoi(width) div 2 + slot * 20 + slots * -10
  y = ftoi(height) - 25

proc getScreenWidth(self: GuiData): int32 {.impl: "guidata_getScreenWidth".} =
  ftoi(float32(self.client.getUIWidth()) * GuiData.InvGuiScale)

proc getScreenHeight(self: GuiData): int32 {.impl: "guidata_getScreenHeight".} =
  ftoi(float32(self.client.getUIHeight()) * GuiData.InvGuiScale)

proc backgroundSize*(client: ClientInstance, size: GlmVec2): GlmVec2 =
  if AppPlatform.singleton().getUIScalingRules() == UIScalingRules.Desktop:
    let width = float32(client.getUIWidth()) * GuiData.InvGuiScale
    let height = float32(client.getUIHeight()) * GuiData.InvGuiScale
    if size.x == float32(ftoi(width)) and size.y == float32(ftoi(height)):
      return GlmVec2(x: width, y: height)
  size

proc touchEnabledOrHolographic(self: GuiData): bool {.impl: "guidata_touchEnabledOrHolographic".} =
  int32(self.client.getInput().getCurrentInputMode()) == 2

proc showTipMessage(self: GuiData, message: string) {.impl: "guidata_showTipMessage".} =
  self.tipMessage = message
  self.tipMessageLength = float32(self.client.getFont().getLineLength(self.tipMessage, 1.0'f32, false))

proc getTipMessage(self: GuiData, message: var string): bool {.impl: "guidata_getTipMessage".} =
  result = self.tipMessage.len != 0
  if result:
    message = self.tipMessage
    self.tipMessage.setLen(0)

proc calcNewAlpha(T: typedesc[GuiData], current: float32, target: float32): float32 {.impl: "guidata_calcNewAlpha".} =
  var goal = target
  if not (goal > current):
    if current <= goal:
      return current
    let next = current + -0.04'f32
    goal = maxss(goal, next)
    if 1.0'f32 < next: 1.0'f32 else: goal
  else:
    let next = current + 0.02'f32

    let clamped = maxss(0.0'f32, next)
    if goal < next: goal else: clamped

proc isMuteChat(self: GuiData): bool {.impl: "guidata_isMuteChat".} =
  self.muteChat

proc getNewPopupNotice(self: GuiData, text: var string, subtitle: var string): bool {.impl: "guidata_getNewPopupNotice".} =
  if not self.newPopupNotice or not (2.0'f32 > self.itemNameOverlayTime):
    return false
  text = self.lastPopupText
  subtitle = self.lastPopupSubtitleText
  self.newPopupNotice = false
  true

proc setShowProgress(self: GuiData, show: bool) {.impl: "guidata_setShowProgress".} =
  self.showProgress = show

proc itemCountItoa(T: typedesc[GuiData], buffer: ptr char, count: int32): int32 {.impl: "guidata_itemCountItoa".} =
  if count < 0:
    return 0
  let chars = cast[ptr UncheckedArray[char]](buffer)
  if count < 10:
    chars[0] = char(count + ord('0'))
    chars[1] = '\0'
    return 1
  if count < 100:
    chars[0] = char(count div 10 + ord('0'))
    chars[1] = char(count mod 10 + ord('0'))
    chars[2] = '\0'
    return 2
  chars[0] = '9'
  chars[1] = '9'
  chars[2] = '+'
  chars[3] = '\0'
  3

proc renderSlotText(self: GuiData, item: ptr ItemInstance, x: float32, y: float32, a3: bool, a4: bool, a5: bool, a6: bool) {.impl: "guidata_renderSlotText".} =
  if not a5 and item.count < 2:
    return
  var text = "\x9d"
  var digits = 0.0'f32
  if a3:
    let count = int32(item.count)
    if count <= 9:
      text = $char(count + ord('0'))
    elif count <= 99:
      text = $char(count div 10 + ord('0')) & $char(count mod 10 + ord('0'))
      digits = 1.0'f32
    else:
      text = "99+"
      digits = 2.0'f32
  var matrix = MatrixStack.World.push()
  let factor = if a6: 0.9'f32 else: 0.5'f32
  let shift = if a6: 0.3'f32 else: 0.4'f32
  var px = x
  var py = y
  if not a6:
    let scale = 0.45454543'f32 / GuiData.InvGuiScale
    let m = matrix.deref()
    for i in 0 .. 11:
      m.m[i] = m.m[i] * scale
    let inverse = 1.0'f32 / scale
    px = x * inverse
    py = y * inverse
  let width1 = self.client.getUIWidth()
  let invScale1 = GuiData.InvGuiScale
  discard self.client.getUIHeight()
  let slots1 = self.numSlots
  let mode1 = int32(self.client.getInput().getCurrentInputMode())
  let width2 = self.client.getUIWidth()
  let invScale2 = GuiData.InvGuiScale
  discard self.client.getUIHeight()
  let slots2 = self.numSlots
  let mode2 = int32(self.client.getInput().getCurrentInputMode())
  let offset2 = if mode2 == 2: -10'i32 else: 0'i32
  let offset1 = if mode1 == 2: 10'i32 else: 0'i32
  let m = matrix.deref()
  let sum = offset2 + (offset1 - ftoi(invScale1 * float32(width1)) div 2 + ftoi(invScale2 * float32(width2)) div 2 + (slots1 - slots2) * 10) + 20
  let ty = float32(sum) * factor
  let tx = ty - digits * shift * ty
  for i in 0 .. 3:
    m.m[12 + i] = tx * m.m[i] + m.m[12 + i] + ty * m.m[4 + i]
  var color = Color.WHITE
  if item.count == 0:
    let grey = cast[float32](0x3f4cccce'u32)
    color = Color(r: grey, g: grey, b: grey, a: cast[float32](0x3ec0c0c2'u32))
  if a4:
    self.client.getFont().drawShadow(text, px, py, color, false, nil)
  else:
    self.client.getFont().draw(text, px, py, color, false, nil, -1)
  matrix.destruct()

proc getInvGuiScale(T: typedesc[GuiData]): float32 {.impl: "guidata_getInvGuiScale".} =
  GuiData.InvGuiScale

proc floorAlignToScreenPixel(T: typedesc[GuiData], value: float32): float32 {.impl: "guidata_floorAlignToScreenPixel".} =
  float32(ftoi(GuiData.GuiScale * value)) * GuiData.InvGuiScale

proc getGuiScale(T: typedesc[GuiData]): float32 {.impl: "guidata_getGuiScale".} =
  GuiData.GuiScale

proc ceilAlignToScreenPixel(T: typedesc[GuiData], value: float32): float32 {.impl: "guidata_ceilAlignToScreenPixel".} =
  let scaled = GuiData.GuiScale * value
  let truncated = ftoi(scaled)
  float32(int32(zfNe(float32(truncated), scaled)) + truncated) * GuiData.InvGuiScale

proc ceilToGuiScale(T: typedesc[GuiData], value: int32): int32 {.impl: "guidata_ceilToGuiScale".} =
  let scale = ftoi(GuiData.GuiScale)
  let rest = value mod scale
  if rest == 0:
    return value
  scale + value - rest

proc setTouchToolbarArea(self: GuiData, area: RectangleArea): RectangleArea {.impl: "guidata_setTouchToolbarArea".} =
  let width1 = ftoi(float32(self.client.getUIWidth()) * GuiData.InvGuiScale)
  discard self.client.getUIHeight()
  let slots1 = self.numSlots
  let mode1 = int32(self.client.getInput().getCurrentInputMode())
  let width2 = ftoi(float32(self.client.getUIWidth()) * GuiData.InvGuiScale)
  discard self.client.getUIHeight()
  let slotDiff = slots1 - self.numSlots
  let mode2 = int32(self.client.getInput().getCurrentInputMode())
  let offset2 = if mode2 == 2: -10'i32 else: 0'i32
  let offset1 = if mode1 == 2: 10'i32 else: 0'i32
  let size = float32(offset2 + (offset1 - width1 div 2 + width2 div 2 + slotDiff * 10) + 20) * GuiData.GuiScale
  let mode3 = int32(self.client.getInput().getCurrentInputMode())
  self.numSlots = 9
  if mode3 == 2:
    self.numSlots = ftoi(floor((-0.5'f32 * size + area.x1 - area.x0) / size))
    var slots = 9'i32
    if int32(AppPlatform.singleton().getUIScalingRules()) != 0:
      if self.numSlots < 10:
        slots = max(self.numSlots, 5'i32)
    self.numSlots = slots
    let player = self.client.getLocalPlayer()
    if player != nil:
      let selected = player.getSupplies().getSelectedSlot()
      let last = self.numSlots - int32(int32(self.client.getInput().getCurrentInputMode()) == 2)
      var slot = 0'i32
      if -1 < selected.slot:
        slot = selected.slot
      if last < selected.slot:
        slot = last
      player.getSupplies().selectSlot(slot, ContainerID(0))
  let count = float32(self.numSlots)
  let left = area.centerX()
  let half = 0.5'f32 * size * count
  var toolbar: RectangleArea
  construct(toolbar, left - half, area.y1 - size, half + area.centerX(), area.y1, true)
  self.unk58 = toolbar
  if mode3 == 2:
    self.toolbarArea = self.unk58.grow(Vec2(x: size, y: 0.0'f32))
  else:
    self.toolbarArea = self.unk58
  self.toolbarArea

proc getMessageList(self: GuiData): var seq[GuiMessage] {.impl: "guidata_getMessageList".} =
  self.messages

proc getPreexistingMessages(self: GuiData): seq[GuiMessage] {.impl: "guidata_getPreexistingMessages".} =
  if not self.preexistingMessagesTaken:
    self.preexistingMessagesTaken = true
    return self.messages

proc getLastChatMessage(self: GuiData): string {.impl: "guidata_getLastChatMessage".} =
  if self.messages.len == 0:
    return ""
  let last = self.messages[^1]
  if self.muteChat and not last.isForceVisible():
    return ""
  last.getString()

proc getTitleMessage(self: GuiData): var TitleMessage {.impl: "guidata_getTitleMessage".} =
  self.titleMessage

proc clearTitleMessages(self: GuiData) {.impl: "guidata_clearTitleMessages".} =
  self.titleMessage.clearTitleMessages()

proc setIsChatting(self: GuiData, chatting: bool) {.impl: "guidata_setIsChatting".} =
  self.isChatting = chatting

proc postError(self: GuiData, code: int32) {.impl: "guidata_postError".} =
  if code in GuiData.postedErrors:
    return
  GuiData.postedErrors.incl code
  self.addMessage("error", "Something went wrong! (errcode " & $code & ")\n", 200, false, false)

proc onAppSuspended(self: GuiData) {.impl: "guidata_onAppSuspended".} =
  self.rcFeedbackInner.reset()
  self.rcFeedbackOuter.reset()
  self.vignette.reset()

method onAppSuspended*(self: GuiDataPlatformListener) =
  self.owner.onAppSuspended()

proc updatePointerLocation(self: GuiData, x: int16, y: int16) {.impl: "guidata_updatePointerLocation".} =
  self.pointerX = x
  self.pointerY = y

proc setGuiScale(T: typedesc[GuiData], scale: float32) {.impl: "guidata_setGuiScale".} =
  GuiData.GuiScale = scale
  GuiData.InvGuiScale = 1.0'f32 / scale

proc toggleMuteChat(self: GuiData) {.impl: "guidata_toggleMuteChat".} =
  if not self.forcedMuteChat:
    self.muteChat = not self.muteChat

proc forceMuteChat(self: GuiData) {.impl: "guidata_forceMuteChat".} =
  self.muteChat = true
  self.forcedMuteChat = true

proc onConfigChanged(self: GuiData, config: Config) {.impl: "guidata_onConfigChanged".} =
  discard self.setTouchToolbarArea(self.unk58)
  self.guiWidth = config.getGuiWidth()

proc onLevelGenerated(self: GuiData) {.impl: "guidata_onLevelGenerated".} =
  discard

proc getRcFeedbackOuter(self: GuiData): var MceMesh {.impl: "guidata_getRcFeedbackOuter".} =
  self.rcFeedbackOuter

proc getRcFeedbackInner(self: GuiData): var MceMesh {.impl: "guidata_getRcFeedbackInner".} =
  self.rcFeedbackInner

proc getVignette(self: GuiData): var MceMesh {.impl: "guidata_getVignette".} =
  self.vignette

proc getInvFillMat(self: GuiData): var MceMaterialPtr {.impl: "guidata_getInvFillMat".} =
  self.invFillMat

proc getCrosshairMat(self: GuiData): var MceMaterialPtr {.impl: "guidata_getCrosshairMat".} =
  self.crosshairMat

proc getCursorMat(self: GuiData): var MceMaterialPtr {.impl: "guidata_getCursorMat".} =
  self.cursorMat

proc getIconTex(self: GuiData): var MceTexturePtr {.impl: "guidata_getIconTex".} =
  self.iconTex

proc getAtlasTex(self: GuiData): var MceTexturePtr {.impl: "guidata_getAtlasTex".} =
  if not self.atlasTex.toBool():
    let texture = self.client.getTextures().getTexture(ResourceLocation(path: "atlas.terrain"), false)
    self.atlasTex.assign(texture)
    texture.destruct()
  self.atlasTex

proc getGuiTex(self: GuiData): var MceTexturePtr {.impl: "guidata_getGuiTex".} =
  self.guiTex

proc getPointerX(self: GuiData): int32 {.impl: "guidata_getPointerX".} =
  self.pointerX

proc getPointerY(self: GuiData): int32 {.impl: "guidata_getPointerY".} =
  self.pointerY

proc getShowProgress(self: GuiData): bool {.impl: "guidata_getShowProgress".} =
  self.showProgress

proc getItemNameOverlayTime(self: GuiData): float32 {.impl: "guidata_getItemNameOverlayTime".} =
  self.itemNameOverlayTime

proc getLastPopupText(self: GuiData): string {.impl: "guidata_getLastPopupText".} =
  self.lastPopupText

proc getLastPopupSubtitleText(self: GuiData): string {.impl: "guidata_getLastPopupSubtitleText".} =
  self.lastPopupSubtitleText

proc getToolbarWasRendered(self: GuiData): bool {.impl: "guidata_getToolbarWasRendered".} =
  self.toolbarWasRendered

proc setToolbarWasRendered(self: GuiData, rendered: bool) {.impl: "guidata_setToolbarWasRendered".} =
  self.toolbarWasRendered = rendered

proc isTouchEnabledOrHolographic(self: GuiData): bool {.impl: "guidata_isTouchEnabledOrHolographic".} =
  int32(self.client.getInput().getCurrentInputMode()) == 2

proc wasToolbarClicked(self: GuiData): bool {.impl: "guidata_wasToolbarClicked".} =
  if self.client.getMouseGrabbed() and not self.client.useTouchscreen():
    return false
  let x = float32(self.pointerX)
  if not self.toolbarArea.isInside(x, float32(self.pointerY)):
    return false
  let width = self.client.getUIWidth()
  let v = ftoi(x * GuiData.InvGuiScale) + self.numSlots * 10 - ftoi(float32(width) * GuiData.InvGuiScale) div 2
  if v < 0:
    return false
  if v div 20 <= self.numSlots and 0x13'u32 < cast[uint32](v +% 0x27):
    return self.toolbarWasRendered
  false

proc getFlashSlotId(self: GuiData): int32 {.impl: "guidata_getFlashSlotId".} =
  self.flashSlotId

proc getFlashSlotStartTime(self: GuiData): float64 {.impl: "guidata_getFlashSlotStartTime".} =
  self.flashSlotStartTime

proc getCurrentDropTicks(self: GuiData): float32 {.impl: "guidata_getCurrentDropTicks".} =
  self.currentDropTicks

proc getCurrentDropSlot(self: GuiData): GuiDataSlot {.impl: "guidata_getCurrentDropSlot".} =
  self.currentDropSlot

proc setLastSelectedSlot(self: GuiData, slot: int32, containerId: ContainerID) {.impl: "guidata_setLastSelectedSlot".} =
  self.lastSelectedSlot.slot = slot
  self.lastSelectedSlot.containerId = containerId

proc flashSlot(self: GuiData, slot: int32) {.impl: "guidata_flashSlot".} =
  self.flashSlotId = slot
  self.flashSlotStartTime = float64(getTimeS())

proc setTextToSpeechEnabled(self: GuiData, enabled: bool) {.impl: "guidata_setTextToSpeechEnabled".} =
  let key = if enabled: "accessibility.enableTTS" else: "accessibility.disableTTS"
  self.displaySystemMessage(I18n.get(key))

proc setTitle(self: GuiData, title: string) {.impl: "guidata_setTitle".} =
  self.titleMessage.setTitle(title)
  self.client.onGameEventNotification(UiGameEventNotification(9))

proc setSubtitle(self: GuiData, subtitle: string) {.impl: "guidata_setSubtitle".} =
  self.titleMessage.setSubtitle(subtitle)

proc setTitleAnimationTimes(self: GuiData, fadeIn: int32, stay: int32, fadeOut: int32) {.impl: "guidata_setTitleAnimationTimes".} =
  self.titleMessage.setTitleAnimationTimes(fadeIn, stay, fadeOut)

proc setActionBarMessage(self: GuiData, message: string) {.impl: "guidata_setActionBarMessage".} =
  self.titleMessage.setActionBarMessage(message)
  self.client.onGameEventNotification(UiGameEventNotification(10))

proc resetTitle(self: GuiData) {.impl: "guidata_resetTitle".} =
  self.titleMessage.resetTitle()

proc clearTitle(self: GuiData) {.impl: "guidata_clearTitle".} =
  self.titleMessage.clearTitleMessages()
  self.client.onGameEventNotification(UiGameEventNotification(9))
