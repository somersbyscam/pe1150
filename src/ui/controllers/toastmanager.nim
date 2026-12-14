import api
import game/achievements/screen
import game/components/componentstypes
import core/util/jsontext

proc destruct(self: var ToastManager) {.impl: "toastmanager_destruct".} =
  self.unk24 = nil
  self.unk14 = nil
  self.currentToast = nil
  self.toasts.setLen(0)

proc construct(self: var ToastManager, game: MinecraftGame) {.impl: "toastmanager_construct".} =
  self.game = game
  self.unk34 = false
  self.refreshPendingInvites = false
  self.unk14 = self.game.getInput().getBindingFactory().getAreaBinding("binding.area.toast")
  self.unk24 = self.game.getInput().getBindingFactory().getBooleanBinding("binding.bool.toast")

proc getNextToast(self: var ToastManager): ToastMessage {.impl: "toastmanager_getNextToast".} =
  let chooser = self.game.getScreenChooser()
  if chooser != nil and self.toasts.len != 0 and not chooser.isProgressScreen(self.game.getScreen()):
    self.currentToast = self.toasts[0]
    self.toasts.delete(0)
    self.game.getSoundEngine().playUI("random.toast", 1.0'f32, 1.0'f32)
  else:
    self.currentToast = nil
  self.toastChanged()
  self.unk34 = false
  self.currentToast

proc toastChanged(self: var ToastManager) {.impl: "toastmanager_toastChanged".} =
  let input = self.game.getInput()
  var area: RectangleArea
  if self.currentToast == nil:
    area = initRectangleArea()
  else:
    discard self.game.getGuiData()
    let scale = GuiData.getGuiScale()
    let width = self.game.getUIWidth()
    area = initRectangleArea(0.0'f32, 0.0'f32, float32(width), float32(ToastMessage.ToastHeight) * scale, true)
  input.onToastChanged(area)

proc getCurrentToast(self: ToastManager): ToastMessage {.impl: "toastmanager_getCurrentToast".} =
  self.currentToast

proc pushToast(self: var ToastManager, kind: ToastMessageType, title: string, subtitle: string, data: string) {.impl: "toastmanager_pushToast".} =
  self.toasts.add newToastMessage(kind, title, subtitle, data)

proc handleToastButton(self: var ToastManager) {.impl: "toastmanager_handleToastButton".} =
  let chooser = self.game.getScreenChooser()
  if chooser == nil or self.currentToast == nil:
    return
  if chooser.isProgressScreen(self.game.getScreen()):
    return
  case int32(self.currentToast.kind)
  of 0:
    if not chooser.isAchievementsScreen(self.game.getScreen()):
      chooser.pushAchievementScreen()
  of 1:
    let pending = chooser.isPendingInvitesScreen(self.game.getScreen())
    let modal = chooser.isModalScreen(self.game.getScreen())
    if not pending and not modal:
      discard
    elif pending:
      self.refreshPendingInvites = true
  of 3:
    var root = jsonNull()
    discard jsonParse(self.currentToast.data, root, true)
    if root["error_pack_path"].isString():
      let location = ResourceLocation(path: root["error_pack_path"].asString(""), fileSystem: ResourceFileSystem(2), unk8: "")
      var original: string
      if root["error_pack_original_path"].isString():
        original = root["error_pack_original_path"].asString("")
      else:
        original = location.path
      chooser.pushManifestValidationScreen(self.game.getPackManifestFactory()[], location, original, false, nil)
  of 4:
    chooser.pushOptionsScreen(SettingsTabIndex(0xd), true)
  else:
    discard

proc handleToastClicked(self: var ToastManager, point: Vec2): bool {.impl: "toastmanager_handleToastClicked".} =
  if self.unk34:
    return false
  if not self.unk24():
    return false
  if not achievementsToastHit(self.game, self.unk14(), point):
    return false
  self.unk34 = true
  self.handleToastButton()
  true

proc pushNotificationReceived(self: var ToastManager, a0: PushNotificationMessage) {.impl: "toastmanager_pushNotificationReceived".} =
  discard

proc setRefreshPendingInvites(self: var ToastManager, refresh: bool) {.impl: "toastmanager_setRefreshPendingInvites".} =
  self.refreshPendingInvites = refresh

proc getRefreshPendingInvites(self: ToastManager): bool {.impl: "toastmanager_getRefreshPendingInvites".} =
  self.refreshPendingInvites
