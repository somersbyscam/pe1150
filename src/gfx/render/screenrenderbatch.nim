import api
import gamemath
import gfxrendertypes
import ui/core/uicoretypes

type
  ProfilerScopeTimer = object
    parent: ptr ProfilerScopeTimer
    time: float64
    frameTime: float64
    scope: int32

proc beginScope(timer: var ProfilerScopeTimer, scope: int32) =
  timer.scope = scope
  timer.parent = cast[ptr ProfilerScopeTimer](MinecraftGame.profilerScopeTop)
  MinecraftGame.profilerScopeTop = addr timer
  let now = getTimeS()
  timer.time = -now
  if timer.parent != nil:
    timer.parent.time = now + timer.parent.time
  timer.frameTime = timer.time

proc endScope(timer: var ProfilerScopeTimer) =
  let now = getTimeS()
  timer.time = now + timer.time
  timer.frameTime = now + timer.frameTime
  if timer.parent != nil:
    timer.parent.time = timer.parent.time - now
  MinecraftGame.profilerScopeTop = timer.parent
  ProfilerLite.gProfilerLiteInstance.endScope(ProfilerLiteScope(timer.scope), timer.time, timer.frameTime)

proc construct(self: var ScreenRenderBatch) {.impl: "screenrenderbatch_construct".} =
  self.renderControls = @[]
  self.batches = @[]
  self.textureStates = initHashMap[uint32, tuple[texture: MceTexturePtr, used: bool]](10)

proc clearTextureStates(self: var ScreenRenderBatch) =
  for state in self.textureStates.mvalues:
    destruct(state.texture)
  self.textureStates.clear()

proc destruct(self: var ScreenRenderBatch) {.impl: "screenrenderbatch_destruct".} =
  self.clearTextureStates()
  self.batches = @[]
  self.renderControls = @[]

proc update(self: var ScreenRenderBatch, control: UIControl, context: var UIRenderContext) {.impl: "screenrenderbatch_update".} =
  var timer: ProfilerScopeTimer
  beginScope(timer, 0x12)
  self.renderControls.setLen(0)
  self.batches.setLen(0)
  self.clearTextureStates()
  let clip = BatchClippingState()
  let noClip = BatchClippingState()
  let visual = BatchVisualState(alpha: 1.0'f32, propagatedAlpha: 1.0'f32)
  self.populateRenderControlsCollection(control, clip, noClip, visual)
  self.populateRenderBatch(context)
  self.unloadUnusedTextures()
  endScope(timer)

proc populateRenderControlsCollection(self: var ScreenRenderBatch, control: UIControl, a1: BatchClippingState, a2: BatchClippingState, visualState: BatchVisualState) {.impl: "screenrenderbatch_populateRenderControlsCollection".} =
  if not control.getVisible():
    return
  var clip = a1
  var visual = visualState
  let inherited = visualState.propagatedAlpha
  visual.alpha = control.getAlpha() * inherited
  if control.propagateAlpha():
    visual.propagatedAlpha = inherited * control.getAlpha()
  if control.getClipsChildren():
    let pos = control.getPosition()
    let x0 = pos.x
    let y0 = pos.y
    let pos2 = control.getPosition()
    let size = control.getSize()
    let x1 = size.x + pos2.x
    let y1 = size.y + pos2.y
    var area: RectangleArea
    construct(area, a1.unk0, a1.unk4, a1.unk8, a1.unkc, true)
    if not area.isEmpty() and not area.isInside(x0, y0) and not area.isInside(x1, y0) and
        not area.isInside(x1, y1) and not area.isInside(x0, y1):
      self.storeTextureState(control, false)
      return
    clip.enabled = true
    let offset = control.getClipOffset()
    var left = x0 + offset.x
    var top = y0 + offset.y
    var right = x1 - offset.x
    var bottom = y1 - offset.y
    if a1.enabled:

      left = if left > a1.unk0: left else: a1.unk0
      top = if top > a1.unk4: top else: a1.unk4
      right = if right < a1.unk8: right else: a1.unk8
      bottom = if bottom < a1.unkc: bottom else: a1.unkc
    clip.unk0 = left
    clip.unk4 = top
    clip.unk8 = right
    clip.unkc = bottom
  if control.getAllowClipping():
    clip.unk11 = control.getEnableScissorTestForClipping()
    self.addRenderControl(control, clip, visual)
  else:
    self.addRenderControl(control, a2, visual)
  let children = control.getChildren()
  for child in children:
    self.populateRenderControlsCollection(child, clip, a2, visual)

proc populateRenderBatch(self: var ScreenRenderBatch, context: var UIRenderContext) {.impl: "screenrenderbatch_populateRenderBatch".} =
  self.sortRenderControlsCollection()
  var i = 0
  while i < self.renderControls.len:
    let text = getComponent(self.renderControls[i].control, TextComponent)
    if text != nil:
      let z = self.renderControls[i].control.getZOrder()
      let clip = self.renderControls[i].clippingState
      let visual = self.renderControls[i].visualState
      self.addToRenderBatch(z, text, clip, visual)
    let sprite = getComponent(self.renderControls[i].control, SpriteComponent)
    if sprite != nil:
      let z = self.renderControls[i].control.getZOrder()
      let clip = self.renderControls[i].clippingState
      let visual = self.renderControls[i].visualState
      self.addToRenderBatch(z, sprite, clip, visual)
    let custom = getComponent(self.renderControls[i].control, CustomRenderComponent)
    if custom != nil:
      let z = self.renderControls[i].control.getZOrder()
      let clip = self.renderControls[i].clippingState
      self.addToRenderBatch(context, z, custom, clip)
    inc i

proc unloadUnusedTextures(self: var ScreenRenderBatch) {.impl: "screenrenderbatch_unloadUnusedTextures".} =
  for state in self.textureStates.values:
    if not state.used:
      deleteTexture(state.texture.deref2()[])
  self.clearTextureStates()

proc storeTextureState(self: var ScreenRenderBatch, control: UIControl, a1: bool) {.impl: "screenrenderbatch_storeTextureState".} =
  if not a1:
    let children = control.getChildren()
    for child in children:
      self.storeTextureState(child, false)
  let sprite = getComponent(control, SpriteComponent)
  if sprite == nil:
    return
  if not sprite.getTexture().toBool():
    return
  if not sprite.getTexture().deref2()[].isCreated():
    return
  let hash = sprite.getTexture().hashCode()
  let node = self.textureStates.findNode(hash)
  if node != 0:
    if not self.textureStates.nodeVal(node).used:
      self.textureStates.nodeVal(node).used = a1
    return
  let key = sprite.getTexture().hashCode()
  self.textureStates.emplace(key, (texture: sprite.getTexture().clone(), used: a1))

proc addRenderControl(self: var ScreenRenderBatch, control: UIControl, clippingState: BatchClippingState, visualState: BatchVisualState) {.impl: "screenrenderbatch_addRenderControl".} =
  if not control.hasRenderableComponent():
    return
  let pos = control.getPosition()
  let size = control.getSize()
  let x = cvttss2si32(round(pos.x))
  let y = cvttss2si32(round(pos.y))
  let clipWidth = clippingState.unk8 - clippingState.unk0
  let clipHeight = clippingState.unkc - clippingState.unk4
  let clipX = cvttss2si32(round(clippingState.unk0))
  let clipY = cvttss2si32(round(clippingState.unk4))
  let w = cvttss2si32(round(clipWidth))
  let h = cvttss2si32(round(clipHeight))
  if h *% w != 0:
    let height = cvttss2si32(round(size.y))
    let width = round(size.x)
    if height +% y < clipY or x > w +% clipX or y > h +% clipY or cvttss2si32(width) +% x < clipX:
      self.storeTextureState(control, false)
      return
  self.renderControls.add RenderControlMetadata(control: control, clippingState: clippingState, visualState: visualState)
  self.storeTextureState(control, true)

proc sortRenderControlsCollection(self: var ScreenRenderBatch) {.impl: "screenrenderbatch_sortRenderControlsCollection".} =
  stdSort(self.renderControls, proc (a, b: RenderControlMetadata): bool =
    a.control.getZOrder() < b.control.getZOrder())

proc findOrAddBatch(self: var ScreenRenderBatch, key: BatchKey): int =
  for i in 0 ..< self.batches.len:
    if key == BatchKey(self.batches[i]):
      return i
  var batch: ComponentRenderBatch
  construct(batch, key)
  self.batches.add batch
  self.batches.len - 1

proc addToRenderBatch(self: var ScreenRenderBatch, a0: int32, component: TextComponent, clippingState: BatchClippingState, visualState: BatchVisualState) {.impl: "screenrenderbatch_addToRenderBatch".} =
  var key: BatchKey
  construct(key, a0, visualState.alpha, clippingState)
  let i = self.findOrAddBatch(key)
  self.batches[i].textInstances.add unowned(component)

proc addToRenderBatch(self: var ScreenRenderBatch, a0: int32, component: SpriteComponent, clippingState: BatchClippingState, visualState: BatchVisualState) {.impl: "screenrenderbatch_addToRenderBatchV2".} =
  let alpha = visualState.alpha
  let color = component.getColor()
  let location = component.getResourceLocation()
  var key: BatchKey
  construct(key, a0, alpha, color, location, clippingState, component.getMaterialName())
  let i = self.findOrAddBatch(key)
  self.batches[i].spriteInstances.add unowned(component)

proc addToRenderBatch(self: var ScreenRenderBatch, context: var UIRenderContext, a1: int32, component: CustomRenderComponent, clippingState: BatchClippingState) {.impl: "screenrenderbatch_addToRenderBatchV3".} =
  let updated = component.update(context)
  let customId = component.getCustomId()
  if customId == CustomRenderComponent.getInvalidCustomId():
    return
  let batchType = component.getBatchType()
  let passes = component.getNumRenderPasses()
  var pass = 0'i32
  while pass < passes:
    let texture0 = component.getResourceLocation(0, pass)
    let texture1 = component.getResourceLocation(1, pass)
    let material = component.getMaterialName(pass)
    var key: BatchKey
    construct(key, UIBatchType(batchType), customId, a1, texture0, texture1, material, clippingState)
    let i = self.findOrAddBatch(key)
    if updated:
      self.batches[i].unk50 = true
    self.batches[i].unk51 = component.getRequiresPreRenderSetup(pass)
    self.batches[i].unk54 = uint32(pass)
    self.batches[i].customRenderInstances.add unowned(component)
    inc pass
