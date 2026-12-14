import api

proc construct(self: var AppLifecycleContext) {.impl: "applifecyclecontext_construct".} =
  self.transition = 0
  self.hasGraphicsContext = false
  self.focus = false
  self.hasWindowFocus = false

proc canRender(self: AppLifecycleContext): bool {.impl: "applifecyclecontext_canRender".} =
  self.hasGraphicsContext and self.focus

proc setHasGraphicsContext(self: var AppLifecycleContext, value: bool) {.impl: "applifecyclecontext_setHasGraphicsContext".} =
  if self.hasGraphicsContext != value:
    let wasRendering = self.hasGraphicsContext and self.focus
    self.hasGraphicsContext = value
    if value:
      if wasRendering != self.focus:
        if not self.focus:
          self.transition = 2
        else:
          self.transition = 1
    elif wasRendering:
      self.transition = 2

proc setFocus(self: var AppLifecycleContext, value: bool) {.impl: "applifecyclecontext_setFocus".} =
  let old = self.focus
  if old != value:
    self.focus = value
    if self.hasGraphicsContext and ((self.hasGraphicsContext and old) != value):
      if not value:
        self.transition = 2
      else:
        self.transition = 1

proc setHasWindowFocus(self: var AppLifecycleContext, value: bool) {.impl: "applifecyclecontext_setHasWindowFocus".} =
  self.hasWindowFocus = value

proc getHasGraphicsContext(self: AppLifecycleContext): bool {.impl: "applifecyclecontext_getHasGraphicsContext".} =
  self.hasGraphicsContext

proc getFocus(self: AppLifecycleContext): bool {.impl: "applifecyclecontext_getFocus".} =
  self.focus

proc getHasWindowFocus(self: AppLifecycleContext): bool {.impl: "applifecyclecontext_getHasWindowFocus".} =
  self.hasWindowFocus

proc transitionBeginRenderingThisFrame(self: AppLifecycleContext): bool {.impl: "applifecyclecontext_transitionBeginRenderingThisFrame".} =
  self.transition == 1

proc transitionEndRenderingThisFrame(self: AppLifecycleContext): bool {.impl: "applifecyclecontext_transitionEndRenderingThisFrame".} =
  self.transition == 2

proc advanceFrame(self: var AppLifecycleContext) {.impl: "applifecyclecontext_advanceFrame".} =
  self.transition = 0
