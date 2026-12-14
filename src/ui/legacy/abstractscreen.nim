import api

proc destruct(self: AbstractScreen) {.impl: "abstractscreen_destruct".} =
  discard

proc onGameEventNotification(self: AbstractScreen, notification: UiGameEventNotification) {.impl: "abstractscreen_onGameEventNotification".} =
  discard

proc leaveScreen(self: AbstractScreen) {.impl: "abstractscreen_leaveScreen".} =
  discard

proc preRenderUpdate(self: AbstractScreen, context: var RenderGraphContext) {.impl: "abstractscreen_preRenderUpdate".} =
  discard

proc postRenderUpdate(self: AbstractScreen, context: var RenderGraphContext) {.impl: "abstractscreen_postRenderUpdate".} =
  discard

proc absorbsInput(self: AbstractScreen): bool {.impl: "abstractscreen_absorbsInput".} =
  true

proc isModal(self: AbstractScreen): bool {.impl: "abstractscreen_isModal".} =
  false

proc isShowingMenu(self: AbstractScreen): bool {.impl: "abstractscreen_isShowingMenu".} =
  true

proc shouldStealMouse(self: AbstractScreen): bool {.impl: "abstractscreen_shouldStealMouse".} =
  false

proc screenIsNotFlushable(self: AbstractScreen): bool {.impl: "abstractscreen_screenIsNotFlushable".} =
  false

proc screenDrawsLast(self: AbstractScreen): bool {.impl: "abstractscreen_screenDrawsLast".} =
  false

proc getFocusedControl(self: AbstractScreen): UIControl {.impl: "abstractscreen_getFocusedControl".} =
  nil

proc isWorldViewer(self: AbstractScreen): bool {.impl: "abstractscreen_isWorldViewer".} =
  false

proc isPauseScreen(self: AbstractScreen): bool {.impl: "abstractscreen_isPauseScreen".} =
  false

proc isPlayScreen(self: AbstractScreen): bool {.impl: "abstractscreen_isPlayScreen".} =
  false

proc renderOnlyWhenTopMost(self: AbstractScreen): bool {.impl: "abstractscreen_renderOnlyWhenTopMost".} =
  true

proc lowFreqRendering(self: AbstractScreen): bool {.impl: "abstractscreen_lowFreqRendering".} =
  false

proc ignoreAsTop(self: AbstractScreen): bool {.impl: "abstractscreen_ignoreAsTop".} =
  false

proc getRenderingAABB(self: AbstractScreen): RectangleArea {.impl: "abstractscreen_getRenderingAABB".} =
  AbstractScreen.mEmptyRect

proc getNumberOfRenderPasses(self: AbstractScreen): int32 {.impl: "abstractscreen_getNumberOfRenderPasses".} =
  1

proc getEyeRenderingMode(self: AbstractScreen): int32 {.impl: "abstractscreen_getEyeRenderingMode".} =
  1

proc getSendEvents(self: AbstractScreen): bool {.impl: "abstractscreen_getSendEvents".} =
  true

proc getEventProperties(self: AbstractScreen): HashMap[string, string] {.impl: "abstractscreen_getEventProperties".} =
  initHashMap[string, string]()

proc processBufferedTextCharEvents(self: AbstractScreen, events: seq[TextCharEventData]) {.impl: "abstractscreen_processBufferedTextCharEvents".} =
  discard

proc drawRectangleArea(T: typedesc[AbstractScreen], tessellator: Tessellator, area: RectangleArea, a2: int32, a3: int32, a4: float32, a5: float32) {.impl: "abstractscreen_drawRectangleArea".} =
  const texel = 0.00390625'f32
  let u0 = float32(a2) * texel
  let v0 = float32(a3) * texel
  let x0 = area.x0 * GuiData.getInvGuiScale()
  let x1 = area.x1 * GuiData.getInvGuiScale()
  let y0 = area.y0 * GuiData.getInvGuiScale()
  let y1 = area.y1 * GuiData.getInvGuiScale()
  let extent = if a5 != 0.0'f32: a5 else: a4
  let v1 = (extent + float32(a3)) * texel
  tessellator.vertexUV(x0, y1, 0.0'f32, u0, v1)
  let u1 = (float32(a2) + a4) * texel
  tessellator.vertexUV(x1, y1, 0.0'f32, u1, v1)
  tessellator.vertexUV(x1, y0, 0.0'f32, u1, v0)
  tessellator.vertexUV(x0, y0, 0.0'f32, u0, v0)

proc handleDirtyVisualTree(self: AbstractScreen, force: bool) {.impl: "abstractscreen_handleDirtyVisualTree".} =
  discard

proc tick(self: AbstractScreen) {.impl: "abstractscreen_tick".} =
  discard

proc applyInput(self: AbstractScreen, alpha: float32) {.impl: "abstractscreen_applyInput".} =
  discard

proc setupAndRender(self: AbstractScreen, context: var UIScreenContext) {.impl: "abstractscreen_setupAndRender".} =
  discard

proc handleDictationEvent(self: AbstractScreen, text: string) {.impl: "abstractscreen_handleDictationEvent".} =
  discard
