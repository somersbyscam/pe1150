import api

proc onAppTerminated(self: AppPlatformListener) {.impl: "appplatformlistener_onAppTerminated".} =
  discard

proc onLowMemory(self: AppPlatformListener) {.impl: "appplatformlistener_onLowMemory".} =
  discard

proc onAppPaused(self: AppPlatformListener) {.impl: "appplatformlistener_onAppPaused".} =
  discard

proc onAppResumed(self: AppPlatformListener) {.impl: "appplatformlistener_onAppResumed".} =
  discard

proc onAppFocusLost(self: AppPlatformListener) {.impl: "appplatformlistener_onAppFocusLost".} =
  discard

proc onAppFocusGained(self: AppPlatformListener) {.impl: "appplatformlistener_onAppFocusGained".} =
  discard

proc onPushNotificationReceived(self: AppPlatformListener, pushNotificationMessage: PushNotificationMessage) {.impl: "appplatformlistener_onPushNotificationReceived".} =
  discard

proc onAppSuspended(self: AppPlatformListener) {.impl: "appplatformlistener_onAppSuspended".} =
  discard

proc construct(self: AppPlatformListener) {.impl: "appplatformlistener_construct".} =
  self.platform = AppPlatform.singleton()
  self.platform.addListener(self, 1'f32)
  self.link.owner = cast[pointer](self)

proc initListener(self: AppPlatformListener, priority: float32) {.impl: "appplatformlistener_initListener".} =
  self.platform = AppPlatform.singleton()
  self.platform.addListener(self, priority)
  self.link.owner = cast[pointer](self)

proc construct(self: AppPlatformListener, a0: bool) {.impl: "appplatformlistener_constructV2".} =
  self.platform = nil

proc destruct(self: AppPlatformListener) {.impl: "appplatformlistener_destruct".} =
  if self.platform != nil:
    self.platform.removeListener(self)
    self.link.owner = nil

proc terminate(self: AppPlatformListener) {.impl: "appplatformlistener_terminate".} =
  self.onAppTerminated()
  self.platform = nil
