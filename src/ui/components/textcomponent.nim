import api
import game/components/componentstypes
import ui/components/controlhelpers
import ui/core/uicoretypes

proc construct(self: TextComponent, owner: UIControl) {.impl: "textcomponent_construct".} =
  construct(RenderableComponent(self), owner)
  self.unkc = 0
  self.lockedAlpha = 1.0'f32
  self.fontSize = UiFontSize(1)
  self.fontScaleFactor = 1.0'f32
  self.alignment = UiTextAlignment(0)
  self.localize = true
  self.caretPosition = -1
  self.unk60 = true
  self.unk70 = -1
  self.color = Color(r: 1.0'f32, g: 1.0'f32, b: 1.0'f32, a: 1.0'f32)
  self.lockedColor = Color(r: 1.0'f32, g: 1.0'f32, b: 1.0'f32, a: 1.0'f32)

proc destruct(self: TextComponent) {.impl: "textcomponent_destruct".} = discard

proc clone(self: TextComponent, owner: UIControl): UIComponent {.impl: "textcomponent_clone".} =
  let copy = newTextComponent(owner)
  copy.font = self.font
  copy.unkc = self.unkc
  copy.lockedAlpha = self.lockedAlpha
  copy.color = self.color
  copy.lockedColor = self.lockedColor
  copy.fontSize = self.fontSize
  copy.alignment = self.alignment
  copy.shadow = self.shadow
  copy.shouldRenderCaret = self.shouldRenderCaret
  copy.localize = self.localize
  copy.caretVisible = self.caretVisible
  copy.literalText = self.literalText
  copy.caretBlinkTime = self.caretBlinkTime
  copy.caretPosition = self.caretPosition
  copy.fontScaleFactor = self.fontScaleFactor
  copy

proc fontSizeScale(self: TextComponent): float32 =
  if self.fontSize == UiFontSize.Hud:
    let guiScale = max(1'f32, GuiData.getGuiScale())
    return min(guiScale, float32(hudTextPixels(guiScale) + 1)) / guiScale
  const scales = [0.5'f32, 1.0'f32, 2.0'f32, 4.0'f32]
  let size = cast[uint32](int32(self.fontSize))
  if size < 4:
    result = scales[size]

proc render(self: TextComponent, ctx: UIRenderContext) {.impl: "textcomponent_render".} =
  if not self.getOwner().getVisible():
    return
  let measured = self.getMeasuredText(ctx)
  let position = self.caretPosition
  var caret = 0'i32
  if position != 0:
    if position < 1 or int32(self.caretOffsets.len) < position:
      caret = int32(measured.len)
    else:
      caret = position +% self.caretOffsets[position - 1]
  var color = self.color
  var alpha: float32
  if self.isLocked():
    alpha = self.lockedAlpha
    color = self.lockedColor
  else:
    alpha = ctx.getTextAlpha()
  let area = self.getParentArea(ctx)
  let scale = self.fontSizeScale() * self.fontScaleFactor
  ctx.drawText(area, measured, color, alpha, self.shadow, self.shouldRenderCaret,
    if self.caretVisible: caret else: -1'i32, self.alignment, scale, self.font)

proc getMeasuredText(self: TextComponent, ctx: UIRenderContext): string {.impl: "textcomponent_getMeasuredText".} =
  const epsilon = cast[float32](0x34000000'u32)
  result = Util.EMPTY_STRING
  if not self.getOwner().getVisible():
    return
  let size = self.getOwner().getSize()
  if not (abs(size.y * size.x) >= epsilon):
    return Util.EMPTY_STRING
  if MceMathUtility.floatEqualsEpsilon(size.x, self.layoutSizeOverride.x, epsilon) and
      MceMathUtility.floatEqualsEpsilon(size.y, self.layoutSizeOverride.y, epsilon):
    return self.unk54
  let text = self.text
  let sizeScale = self.fontSizeScale()
  let factor = self.fontScaleFactor
  let strategy = ctx.getMeasureStrategy()
  let caretFlag = self.shouldRenderCaret
  let measured = strategy.measureText(self.font, text, truncInt32(size.x), truncInt32(size.y), caretFlag, self.shadow,
    factor * sizeScale, caretFlag, self.caretPosition)
  result = measured.text
  self.unk50 = 0

proc getParentArea(self: TextComponent, ctx: UIRenderContext): RectangleArea {.impl: "textcomponent_getParentArea".} =
  let parent = self.getOwner().getParent()
  if parent == nil:
    return
  let position = self.getOwner().getPosition()
  let size = self.getOwner().getSize()
  let left = position.x
  let right = size.x + left
  if self.shouldRenderCaret:
    let scale = self.fontSizeScale()
    let measured = self.getMeasuredText(ctx)
    let length = ctx.getLineLength(self.font, measured, scale, false)
    let parentWidth = parent.getSize().x
    if not (float32(length) >= parentWidth):
      self.unkc = 0
    else:
      let caretPosition = self.caretPosition
      let textLen = int32(measured.len)
      var stop = caretPosition
      if caretPosition > textLen:
        stop = textLen
      if caretPosition < 0:
        stop = textLen
      let head = Util.utf8substring(measured, 0, stop)
      let headLength = ctx.getLineLength(self.font, head, scale, false)
      let caretX = (float32(headLength) + left) + self.unkc
      let parentX = parent.getPosition().x
      let caretLeft = -1.0'f32 + caretX
      var offset: float32
      if not (caretLeft >= parentX):
        offset = (parentX - caretLeft) + self.unkc
        self.unkc = offset
      else:
        let parentRight = parentWidth + parentX
        if caretX > parentRight:
          offset = (parentRight - caretX) + self.unkc
          self.unkc = offset
        else:
          offset = self.unkc
      if offset + left > parentX:
        self.unkc = parentX - left
  let offset = self.unkc
  result.x0 = left + offset
  result.x1 = right + offset
  result.y0 = position.y
  result.y1 = position.y + size.y

proc getFontScale(self: TextComponent): float32 {.impl: "textcomponent_getFontScale".} =
  self.fontSizeScale() * self.fontScaleFactor

proc getFontScaleFactor(self: TextComponent): float32 {.impl: "textcomponent_getFontScaleFactor".} = self.fontScaleFactor

proc update(self: TextComponent, measure: UIMeasureStrategy): bool {.impl: "textcomponent_update".} =
  const epsilon = cast[float32](0x34000000'u32)
  if not self.getOwner().getVisible():
    return false
  let size = self.getOwner().getSize()
  self.updateCachedText()
  let text = self.text
  if cast[int32](self.getTextHash(text, size, self.shouldRenderCaret)) == self.unk50:
    return false
  let scale = self.fontSizeScale() * self.fontScaleFactor
  let caretFlag = self.shouldRenderCaret
  var newSize = size
  let maxSize = self.generateTextMaxSize()
  if epsilon > maxSize.x and not (maxSize.y >= epsilon):
    return false
  let measured = measure.measureText(self.font, text, truncInt32(maxSize.x), truncInt32(maxSize.y), caretFlag,
    self.shadow, scale, caretFlag, self.caretPosition)
  if self.hasDefaultWidthSizing() and self.hasDefaultHeightSizing():
    newSize.x = measured.size.x
    newSize.y = measured.size.y
  else:
    let defaultWidth = self.hasDefaultWidthSizing()

    if not (epsilon >= size.y) and defaultWidth:
      newSize.x = measured.size.x
    elif self.hasDefaultHeightSizing() and not (epsilon >= size.x):
      newSize.y = measured.size.y
  if self.hasMinSize():
    let minSize = self.getOwner().getMinSize()
    newSize.x = if newSize.x > minSize.x: newSize.x else: minSize.x
    newSize.y = if newSize.y > minSize.y: newSize.y else: minSize.y
  self.unk54 = measured.text
  self.layoutSizeOverride = newSize
  self.caretOffsets = measured.lineWidths
  self.caretHeightOffset = measured.unk18
  self.unk50 = cast[int32](self.getTextHash(text, newSize, self.shouldRenderCaret))
  result = self.updateLayoutSize(newSize)

proc updateCachedText(self: TextComponent) {.impl: "textcomponent_updateCachedText".} =
  let version = self.getOwner().getPropertyBag().bag.getChangeVersion()
  if version != self.unk70:
    self.unk70 = version
    self.unk60 = true
  let language = I18n.getCurrentLanguage()
  if language != nil:
    let code = language.getFullLanguageCode()
    if code != self.unk6c:
      self.unk6c = code
      self.unk60 = true
  if not self.unk60:
    return
  if self.literalText.len != 0 and self.literalText[0] == '#':
    let bag = self.getOwner().getPropertyBag()
    var value = ""
    if not isNull(bag.bag.json) and isObject(bag.bag.json):
      let item = jsonGet(bag.bag.json, self.literalText)
      if isString(item[]):
        value = asString(item[], "")
    self.unk64 = value
  else:
    self.unk64 = self.literalText
  if self.localize:
    self.text = I18n.get(self.unk64)
  else:
    self.text = self.unk64
  self.unk60 = false

proc getText(self: TextComponent): string {.impl: "textcomponent_getText".} = self.text

proc getTextHash(self: TextComponent, text: string, size: GlmVec2, a2: bool): uint32 {.impl: "textcomponent_getTextHash".} =
  result = stdHashBytes(text.toOpenArrayByte(0, text.high))
  var flag = false
  var done = false

  if size.x < 0.0'f32 or size.x > 0.0'f32:

    let hashX = stdHashBytes(cast[array[4, byte]](size.x))
    flag = true
    if (hashX and 0xffff'u32) != 0:
      done = true
  if not done:
    var hashY = 0'u32
    if size.y < 0.0'f32 or size.y > 0.0'f32:
      hashY = stdHashBytes(cast[array[4, byte]](size.y))
    flag = hashY != 0
  result = result xor uint32(a2) xor uint32(flag)
  if self.fontSize == UiFontSize.Hud:
    result = result xor cast[uint32](self.fontSizeScale())

proc generateTextMaxSize(self: TextComponent): GlmVec2 {.impl: "textcomponent_generateTextMaxSize".} =
  const epsilon = cast[float32](0x34000000'u32)
  const unbounded = 32767.0'f32
  let size = self.getOwnerConst().getSize()
  result = size
  var width = size.x
  var height = size.y
  if self.hasDefaultWidthSizing() and self.hasDefaultHeightSizing():
    result.x = unbounded
    result.y = unbounded
    width = unbounded
    height = unbounded
  elif not self.hasDefaultWidthSizing() or not (height > epsilon):
    if self.hasDefaultHeightSizing() and epsilon < width:
      result.y = unbounded
      height = unbounded
  else:
    result.x = unbounded
    width = unbounded
  if self.hasMaxSize():
    let maxSize = self.getOwnerConst().getMaxSize()
    if not (epsilon >= maxSize.x):
      width = minss(width, maxSize.x)
      result.x = width
    if epsilon < maxSize.y:
      height = minss(height, maxSize.y)
      result.y = height
  if self.hasMinSize():
    let minSize = self.getOwnerConst().getMinSize()
    if not (epsilon >= minSize.x):
      width = maxss(width, minSize.x)
      result.x = width
    if epsilon < minSize.y:
      height = maxss(height, minSize.y)
      result.y = height

proc hasDefaultWidthSizing(self: TextComponent): bool {.impl: "textcomponent_hasDefaultWidthSizing".} =
  let layout = self.getOwnerConst().getComponent(LayoutComponent)
  layout != nil and layout.hasSizeAxisType(LayoutVariableType(2), UiLayoutAxisOffsetContainerType(0))

proc hasDefaultHeightSizing(self: TextComponent): bool {.impl: "textcomponent_hasDefaultHeightSizing".} =
  let layout = self.getOwnerConst().getComponent(LayoutComponent)
  layout != nil and layout.hasSizeAxisType(LayoutVariableType(3), UiLayoutAxisOffsetContainerType(0))

proc hasMinSize(self: TextComponent): bool {.impl: "textcomponent_hasMinSize".} =
  let layout = self.getOwnerConst().getComponent(LayoutComponent)
  layout != nil and layout.hasMinSize()

proc updateLayoutSize(self: TextComponent, size: GlmVec2): bool {.impl: "textcomponent_updateLayoutSize".} =
  let owner = self.getOwner()
  let layout = owner.getComponent(LayoutComponent)
  let ownerSize = owner.getSize()
  if layout == nil:
    return false
  if not MceMathUtility.floatEqualsEpsilon(ownerSize.x, self.layoutSizeOverride.x, cast[float32](0x34000000'u32)):
    let variable = layout.getVariable(LayoutVariableType(2))
    if variable != nil:
      variable[].overrideRenderableLayoutRule(self.getOwner(), LayoutVariableType(2))
    layout.layout(@[LayoutVariableType(2)], false)
    result = true
  if not MceMathUtility.floatEqualsEpsilon(ownerSize.y, self.layoutSizeOverride.y, cast[float32](0x34000000'u32)):
    let variable = layout.getVariable(LayoutVariableType(3))
    if variable != nil:
      variable[].overrideRenderableLayoutRule(self.getOwner(), LayoutVariableType(3))
    layout.layout(@[LayoutVariableType(3)], false)
    result = true

proc overridesLayoutAxisOffset(self: TextComponent, variableType: LayoutVariableType): bool {.impl: "textcomponent_overridesLayoutAxisOffset".} =
  if int32(variableType) == 3:
    self.hasDefaultHeightSizing()
  elif int32(variableType) == 2:
    self.hasDefaultWidthSizing()
  else:
    false

proc getLayoutAxisOffsetOverride(self: TextComponent, variableType: LayoutVariableType): float32 {.impl: "textcomponent_getLayoutAxisOffsetOverride".} =
  if int32(variableType) == 3:
    self.layoutSizeOverride.y
  elif int32(variableType) == 2:
    self.layoutSizeOverride.x
  else:
    0.0'f32

proc calculateUpdatedText(self: TextComponent): string {.impl: "textcomponent_calculateUpdatedText".} =
  var text = self.literalText
  if text.len != 0 and text[0] == '#':
    let bag = self.getOwner().getPropertyBag()
    var value = ""
    if not isNull(bag.bag.json) and isObject(bag.bag.json):
      let item = jsonGet(bag.bag.json, self.literalText)
      if isString(item[]):
        value = asString(item[], "")
    text = value
  if self.localize:
    return I18n.get(text)
  text

proc getLiteralText(self: TextComponent): string {.impl: "textcomponent_getLiteralText".} = self.literalText

proc setText(self: TextComponent, text: string) {.impl: "textcomponent_setText".} =
  if self.literalText.len > 0 and self.literalText[0] == '#':
    setBagString(self.getOwner().getPropertyBag(), self.literalText, text)
  else:
    self.literalText = text
  self.unk60 = true

proc getColor(self: TextComponent): Color {.impl: "textcomponent_getColor".} = self.color

proc setColor(self: TextComponent, color: Color) {.impl: "textcomponent_setColor".} = self.color = color

proc getLockedColor(self: TextComponent): Color {.impl: "textcomponent_getLockedColor".} = self.lockedColor

proc setLockedColor(self: TextComponent, color: Color) {.impl: "textcomponent_setLockedColor".} = self.lockedColor = color

proc getLockedAlpha(self: TextComponent): float32 {.impl: "textcomponent_getLockedAlpha".} = self.lockedAlpha

proc setLockedAlpha(self: TextComponent, alpha: float32) {.impl: "textcomponent_setLockedAlpha".} = self.lockedAlpha = alpha

proc getShadow(self: TextComponent): bool {.impl: "textcomponent_getShadow".} = self.shadow

proc setShadow(self: TextComponent, shadow: bool) {.impl: "textcomponent_setShadow".} = self.shadow = shadow

proc getLocalize(self: TextComponent): bool {.impl: "textcomponent_getLocalize".} = self.localize

proc setLocalize(self: TextComponent, localize: bool) {.impl: "textcomponent_setLocalize".} =
  if self.localize != localize:
    self.localize = localize
    self.unk60 = true

proc getFont(self: TextComponent): Font {.impl: "textcomponent_getFont".} = self.font

proc setFont(self: TextComponent, font: Font) {.impl: "textcomponent_setFont".} = self.font = font

proc getFontSize(self: TextComponent): UiFontSize {.impl: "textcomponent_getFontSize".} = self.fontSize

proc setFontSize(self: TextComponent, size: UiFontSize) {.impl: "textcomponent_setFontSize".} = self.fontSize = size

proc setFontScaleFactor(self: TextComponent, factor: float32) {.impl: "textcomponent_setFontScaleFactor".} = self.fontScaleFactor = factor

proc getAlignment(self: TextComponent): UiTextAlignment {.impl: "textcomponent_getAlignment".} = self.alignment

proc setAlignment(self: TextComponent, alignment: UiTextAlignment) {.impl: "textcomponent_setAlignment".} = self.alignment = alignment

proc setShouldRenderCaret(self: TextComponent, shouldRender: bool) {.impl: "textcomponent_setShouldRenderCaret".} =
  self.caretBlinkTime = 0
  self.unkc = 0
  self.shouldRenderCaret = shouldRender
  self.caretVisible = true

proc getCaretHeightOffset(self: TextComponent): float32 {.impl: "textcomponent_getCaretHeightOffset".} = self.caretHeightOffset

proc setCaretPosition(self: TextComponent, position: int32) {.impl: "textcomponent_setCaretPosition".} = self.caretPosition = position

proc updateCaretBlink(self: TextComponent, dt: float32) {.impl: "textcomponent_updateCaretBlink".} =
  self.caretBlinkTime += dt
  if self.caretBlinkTime > 0.3'f32:
    self.caretVisible = not self.caretVisible
    self.caretBlinkTime = 0

proc hasMaxSize(self: TextComponent): bool {.impl: "textcomponent_hasMaxSize".} =
  let layout = self.getOwnerConst().getComponent(LayoutComponent)
  layout != nil and layout.hasMaxSize()
