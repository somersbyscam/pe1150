import api
import game/achievements/screen
import game/components/componentstypes
import core/util/jsontext

proc construct(self: ToastScreenController, model: MinecraftScreenModel) {.impl: "toastscreencontroller_construct".} =
  construct(MinecraftScreenController(self), model)
  self.unk1a5 = false
  self.registerBindings()
  self.registerEvents()

proc always(): bool {.raises: [].} = true

proc toastDataString(self: ToastScreenController, key: string): string {.raises: [].} =
  let toast = self.model.getCurrentToast()
  if toast != nil:
    var root = jsonNull()
    discard jsonParse(toast.data, root, true)
    if root.mget(key).isString():
      return root.mget(key).asString("")
  ""

proc registerBindings(self: ToastScreenController) {.impl: "toastscreencontroller_registerBindings".} =
  let self {.cursor.} = self
  achievementsBindToast(self)
  self.bindString(initStringHash("#toast_title"), proc (): string {.closure, raises: [].} =
    let toast = self.model.getCurrentToast()
    if toast != nil: toast.title else: "", always)
  self.bindString(initStringHash("#toast_subtitle"), proc (): string {.closure, raises: [].} =
    let toast = self.model.getCurrentToast()
    if toast != nil: toast.subtitle else: "", always)
  self.bindBool(initStringHash("#is_achievement"), proc (): bool {.closure, raises: [].} =
    let toast = self.model.getCurrentToast()
    toast != nil and int32(toast.kind) == 0, always)
  self.bindBool(initStringHash("#is_invite"), proc (): bool {.closure, raises: [].} =
    let toast = self.model.getCurrentToast()
    toast != nil and int32(toast.kind) == 1, always)
  self.bindBool(initStringHash("#has_icon"), proc (): bool {.closure, raises: [].} =
    let toast = self.model.getCurrentToast()
    if toast != nil:
      var root = jsonNull()
      discard jsonParse(toast.data, root, true)
      return root.mget("icon_path").isString()
    false, always)
  self.bindString(initStringHash("#icon_path"), proc (): string {.closure, raises: [].} =
    self.toastDataString("icon_path"), always)
  self.bindString(initStringHash("#icon_zip"), proc (): string {.closure, raises: [].} =
    self.toastDataString("icon_zip"), always)
  self.bindString(initStringHash("#icon_file_system"), proc (): string {.closure, raises: [].} =
    self.toastDataString("icon_filesystem"), always)

proc registerEvents(self: ToastScreenController) {.impl: "toastscreencontroller_registerEvents".} =
  let self {.cursor.} = self
  self.registerAnimationEventHandler(int16(self.getNameId("toast_end")), proc (): UiViewRequest {.closure, raises: [].} =
    self.unk1a5 = false
    UiViewRequest(0))

proc destruct(self: ToastScreenController) {.impl: "toastscreencontroller_destruct".} =
  discard

proc tick(self: ToastScreenController): uint32 {.impl: "toastscreencontroller_tick".} =
  if not self.unk1a5:
    let toast = self.model.getNextToast()
    if toast != nil:
      self.spawnToast(toast)
  if self.unk1a5 and self.model.isLevelLoadingProgressScreen():
    self.destroyToast()
  0

proc spawnToast(self: ToastScreenController, toast: ToastMessage) {.impl: "toastscreencontroller_spawnToast".} =
  let bag = newUIPropertyBag()
  self.controlFactoryCreateCallback("toast_factory", bag)
  self.unk1a5 = true

proc destroyToast(self: ToastScreenController) {.impl: "toastscreencontroller_destroyToast".} =
  self.controlFactoryDestroyAllCallback("toast_factory")
  self.unk1a5 = false

proc addStaticScreenVars(self: ToastScreenController, vars: var JsonValue) {.impl: "toastscreencontroller_addStaticScreenVars".} =
  vars["$display_time"] = toJson(ToastMessage.DisplaySeconds)
  vars["$transition_in_time"] = toJson(ToastMessage.TransitionInSeconds)
  vars["$transition_out_time"] = toJson(ToastMessage.TransitionOutSeconds)
  var size = jsonNull()
  size.append(toJson("100%"))
  size.append(toJson(ToastMessage.ToastHeight))
  vars["$popup_size"] = size
  var distance = jsonNull()
  distance.append(toJson(0'i32))
  distance.append(toJson(ToastMessage.ToastHeight))
  vars["$popup_distance"] = distance
  ScreenController_addStaticScreenVars(self, vars)
