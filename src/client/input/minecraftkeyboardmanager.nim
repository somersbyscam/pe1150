import api

proc construct(self: MinecraftKeyboardManager) {.impl: "minecraftkeyboardmanager_construct".} =
  self.keyboardActive = false
  self.keyboardEnabled = false
  self.forcedHeight = 0

proc destruct(self: MinecraftKeyboardManager) {.impl: "minecraftkeyboardmanager_destruct".} =
  discard

proc enableKeyboard(self: MinecraftKeyboardManager, text: string, maxLength: int32, a2: bool, a3: bool, a4: bool, position: Vec2) {.impl: "minecraftkeyboardmanager_enableKeyboard".} =
  if self.isKeyboardActive():
    self.disableKeyboard()
  if self.canActivateKeyboard():
    AppPlatform.singleton().showKeyboard(text, maxLength, a2, a3, a4, position)
    self.keyboardActive = true
  self.keyboardEnabled = true

proc isFullScreenKeyboard(self: MinecraftKeyboardManager): bool {.impl: "minecraftkeyboardmanager_isFullScreenKeyboard".} =
  AppPlatform.singleton().isFullScreenKeyboard()

proc disableKeyboard(self: MinecraftKeyboardManager) {.impl: "minecraftkeyboardmanager_disableKeyboard".} =
  if self.keyboardActive:
    AppPlatform.singleton().hideKeyboard()
    self.keyboardActive = false
  self.keyboardEnabled = false

proc canActivateKeyboard(self: MinecraftKeyboardManager): bool {.impl: "minecraftkeyboardmanager_canActivateKeyboard".} =
  not self.keyboardActive

proc isKeyboardActive(self: MinecraftKeyboardManager): bool {.impl: "minecraftkeyboardmanager_isKeyboardActive".} =
  self.keyboardActive

proc isKeyboardEnabled(self: MinecraftKeyboardManager): bool {.impl: "minecraftkeyboardmanager_isKeyboardEnabled".} =
  self.keyboardEnabled

proc setForcedHeight(self: MinecraftKeyboardManager, height: float32) {.impl: "minecraftkeyboardmanager_setForcedHeight".} =
  self.forcedHeight = height

proc getKeyboardHeight(self: MinecraftKeyboardManager): float32 {.impl: "minecraftkeyboardmanager_getKeyboardHeight".} =
  var height = self.forcedHeight
  if zfEq(height, 0'f32):
    let scale = GuiData.getInvGuiScale()
    height = AppPlatform.singleton().getKeyboardHeight() * scale
  height
