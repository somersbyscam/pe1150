import api
import ui/core/uicoretypes

proc construct(self: SliderRenderer) {.impl: "sliderrenderer_construct".} = discard

proc destruct(self: SliderRenderer) {.impl: "sliderrenderer_destruct".} = discard

proc clone(self: SliderRenderer): UICustomRenderer {.impl: "sliderrenderer_clone".} =
  SliderRenderer(backgroundColor: self.backgroundColor, progressColor: self.progressColor, outlineColor: self.outlineColor,
    backgroundHoverColor: self.backgroundHoverColor, progressHoverColor: self.progressHoverColor,
    outlineHoverColor: self.outlineHoverColor, backgroundLockedColor: self.backgroundLockedColor,
    progressLockedColor: self.progressLockedColor, outlineLockedColor: self.outlineLockedColor)

proc render(self: SliderRenderer, client: ClientInstance, owner: UIControl, pass: int32, renderAabb: var RectangleArea) {.impl: "sliderrenderer_render".} =
  let visible = owner.getVisible()
  let slider = owner.getComponent(SliderComponent)

  if slider != nil or visible:
    let hover = owner.getHover()
    let locked = slider.isLocked()
    var outline = self.outlineColor
    var progressColor = self.progressColor
    var background = self.backgroundColor
    if hover:
      outline = self.outlineHoverColor
      progressColor = self.progressHoverColor
      background = self.backgroundHoverColor
    if locked:
      outline = self.outlineLockedColor
      progressColor = self.progressLockedColor
      background = self.backgroundLockedColor
    let steps = slider.getNumberSteps()
    let vertical = int32(slider.getSliderDirection()) != 0
    let progress = slider.getSliderProgress()
    let pos = owner.getPosition()
    let size = owner.getSize()
    let left = pos.x
    let top = pos.y
    let right = size.x + left
    let bottom = size.y + top
    ScreenRenderer.singleton()[].fill(pos.x, pos.y, right, bottom, background)
    var fillX, fillY: float32
    if not vertical:
      fillX = (right - pos.x) * progress + pos.x
      fillY = bottom
    else:
      fillY = (bottom - pos.y) * progress + pos.y
      fillX = right
    ScreenRenderer.singleton()[].fill(pos.x, pos.y, fillX, fillY, progressColor)
    if steps == 2:
      let centerX = (left + right) * 0.5'f32
      let centerY = (top + bottom) * 0.5'f32
      var halfX, halfY: float32
      if not vertical:
        halfY = 0.5'f32 * size.y + -2.0'f32
        halfX = 1.0'f32
      else:
        halfX = 0.5'f32 * size.x + -2.0'f32
        halfY = 1.0'f32
      var knob = progressColor
      if feq(progress, 1.0'f32):
        knob = background
      ScreenRenderer.singleton()[].fill(centerX - halfX, centerY - halfY, halfX + centerX, halfY + centerY, knob)
    elif steps > 2:
      var originX = pos.x
      var originY = pos.y
      var halfX, halfY, stepX, stepY: float32
      if not vertical:
        let half = (bottom - originY) * 0.5'f32
        halfY = -2.0'f32 + half
        stepX = (right - originX) / float32(steps - 1)
        originY = originY + half
        stepY = 0.0'f32
        halfX = 1.0'f32
      else:
        let half = (right - originX) * 0.5'f32
        stepY = (bottom - originY) / float32(steps - 1)
        originX = originX + half
        stepX = 0.0'f32
        halfX = -2.0'f32 + half
        halfY = 1.0'f32
      var i = 2'i32
      while true:
        let k = float32(i - 1)
        let x = k * stepX + originX
        let y = k * stepY + originY
        var stepColor = background
        if not (progress * float32(steps) > k):
          stepColor = progressColor
        ScreenRenderer.singleton()[].fill(x - halfX, y - halfY, x + halfX, y + halfY, stepColor)
        inc i
        if steps == i:
          break
    let edgeX = right + 1.0'f32
    ScreenRenderer.singleton()[].fill(pos.x + -1.0'f32, pos.y + -1.0'f32, edgeX, pos.y, outline)
    ScreenRenderer.singleton()[].fill(pos.x + -1.0'f32, bottom, edgeX, 1.0'f32 + bottom, outline)
    ScreenRenderer.singleton()[].fill(-1.0'f32 + pos.x, pos.y, pos.x, bottom, outline)
    ScreenRenderer.singleton()[].fill(right, pos.y, edgeX, bottom, outline)
    renderAabb = owner.getAABB()

proc renderBackground(self: SliderRenderer, position: GlmVec2, size: GlmVec2, color: Color) {.impl: "sliderrenderer_renderBackground".} =
  ScreenRenderer.singleton()[].fill(position.x, position.y, size.x, size.y, color)

proc renderProgress(self: SliderRenderer, position: GlmVec2, size: GlmVec2, progress: float32, a3: bool, color: Color) {.impl: "sliderrenderer_renderProgress".} =
  var x, y: float32
  if a3:
    y = size.y
    x = (size.x - position.x) * progress + position.x
  else:
    x = size.x
    y = (size.y - position.y) * progress + position.y
  ScreenRenderer.singleton()[].fill(position.x, position.y, x, y, color)

proc renderStep(self: SliderRenderer, position: GlmVec2, size: GlmVec2, color: Color) {.impl: "sliderrenderer_renderStep".} =
  ScreenRenderer.singleton()[].fill(position.x, position.y, size.x, size.y, color)

proc renderSteps(self: SliderRenderer, position: GlmVec2, size: GlmVec2, progress: float32, a3: bool, steps: int32, color1: Color, color2: Color) {.impl: "sliderrenderer_renderSteps".} =
  var x = position.x
  var y = position.y
  let spans = float32(steps - 1)
  var halfWidth, halfHeight, stepX, stepY: float32
  if a3:
    halfHeight = (size.y - y) * 0.5'f32
    stepX = (size.x - x) / spans
    y = y + halfHeight
    stepY = 0.0'f32
    halfWidth = 1.0'f32
    halfHeight = halfHeight + -2.0'f32
  else:
    halfWidth = (size.x - x) * 0.5'f32
    stepY = (size.y - y) / spans
    x = x + halfWidth
    halfWidth = halfWidth + -2.0'f32
    stepX = 0.0'f32
    halfHeight = 1.0'f32
  if steps - 1 != 1:
    var i = 2'i32
    while true:
      let k = float32(i - 1)
      let centerX = k * stepX + x
      let centerY = k * stepY + y
      let color = if not (float32(steps) * progress > k): color2 else: color1
      ScreenRenderer.singleton()[].fill(centerX - halfWidth, centerY - halfHeight, centerX + halfWidth, centerY + halfHeight, color)
      i = i +% 1
      if steps == i:
        break

proc renderOutline(self: SliderRenderer, position: GlmVec2, size: GlmVec2, color: Color) {.impl: "sliderrenderer_renderOutline".} =
  ScreenRenderer.singleton()[].fill(position.x + -1.0'f32, position.y + -1.0'f32, size.x + 1.0'f32, position.y, color)
  ScreenRenderer.singleton()[].fill(position.x + -1.0'f32, size.y, size.x + 1.0'f32, size.y + 1.0'f32, color)
  ScreenRenderer.singleton()[].fill(-1.0'f32 + position.x, position.y, position.x, size.y, color)
  ScreenRenderer.singleton()[].fill(size.x, position.y, 1.0'f32 + size.x, size.y, color)

proc setProgressBarBackgroundColor(self: SliderRenderer, color: Color) {.impl: "sliderrenderer_setProgressBarBackgroundColor".} = self.backgroundColor = color

proc setProgressBarProgressColor(self: SliderRenderer, color: Color) {.impl: "sliderrenderer_setProgressBarProgressColor".} = self.progressColor = color

proc setProgressBarOutlineColor(self: SliderRenderer, color: Color) {.impl: "sliderrenderer_setProgressBarOutlineColor".} = self.outlineColor = color

proc setProgressBarBackgroundHoverColor(self: SliderRenderer, color: Color) {.impl: "sliderrenderer_setProgressBarBackgroundHoverColor".} = self.backgroundHoverColor = color

proc setProgressBarProgressHoverColor(self: SliderRenderer, color: Color) {.impl: "sliderrenderer_setProgressBarProgressHoverColor".} = self.progressHoverColor = color

proc setProgressBarOutlineHoverColor(self: SliderRenderer, color: Color) {.impl: "sliderrenderer_setProgressBarOutlineHoverColor".} = self.outlineHoverColor = color

proc setProgressBarBackgroundLockedColor(self: SliderRenderer, color: Color) {.impl: "sliderrenderer_setProgressBarBackgroundLockedColor".} = self.backgroundLockedColor = color

proc setProgressBarProgressLockedColor(self: SliderRenderer, color: Color) {.impl: "sliderrenderer_setProgressBarProgressLockedColor".} = self.progressLockedColor = color

proc setProgressBarOutlineLockedColor(self: SliderRenderer, color: Color) {.impl: "sliderrenderer_setProgressBarOutlineLockedColor".} = self.outlineLockedColor = color
