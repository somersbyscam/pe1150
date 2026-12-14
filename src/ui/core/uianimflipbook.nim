import api
import ui/core/uicoretypes

proc construct(self: UIAnimFlipbook, component: AnimationComponent, def: UIResolvedDef, nameRegistry: var NameRegistry) {.impl: "uianimflipbook_construct".} =
  construct(UIAnim(self), UiAnimationType(3), component, def, nameRegistry)
  self.elapsed = 0
  self.frame = 0
  self.frameCount = 1
  self.frameStep = 1.0'f32
  self.reversing = false
  self.reversible = false
  self.fps = def.getAsFloat("fps", 0.0'f32)
  self.frameCount = def.getAsInt("frame_count", 1)
  self.frameStep = def.getAsFloat("frame_step", 1.0'f32)
  self.reversible = def.getAsBool("reversible", false)

proc clone(self: UIAnimFlipbook): UIAnim {.impl: "uianimflipbook_clone".} =
  let copy = UIAnimFlipbook()
  construct(UIAnim(copy), UIAnim(self))
  copy.elapsed = self.elapsed
  copy.frame = self.frame
  copy.fps = self.fps
  copy.frameCount = self.frameCount
  copy.frameStep = self.frameStep
  copy.reversing = self.reversing
  copy.reversible = self.reversible
  result = copy

proc getInitialValueKey(self: UIAnimFlipbook): string {.impl: "uianimflipbook_getInitialValueKey".} = "initial_uv"

proc tick(self: UIAnimFlipbook, control: UIControl, dt: float32): bool {.impl: "uianimflipbook_tick".} =
  let sprite = control.getComponent(SpriteComponent)
  if sprite == nil:
    return false
  let rate = maxss(self.fps, 0.10000000149011612'f32)
  let period = 1.0'f32 / rate
  let elapsed = dt + self.elapsed
  self.elapsed = elapsed
  var frame = self.frame
  if period <= elapsed:
    self.elapsed = elapsed - period
    frame = self.frame + 1.0'f32
    self.frame = frame
    if float32(self.frameCount) <= frame:
      self.frame = 0
      frame = 0
      if self.reversible:
        self.reversing = not self.reversing
  if self.reversing:
    frame = (-1.0'f32 - frame) + float32(self.frameCount)
  sprite.setUV(GlmVec2(x: self.frameStep * frame, y: 0.0'f32))
  result = true

proc reset(self: UIAnimFlipbook, control: UIControl) {.impl: "uianimflipbook_reset".} =
  self.state = int32(self.playEventId != -1)
  self.time = 0
  self.elapsed = 0
  self.frame = 0
  let sprite = control.getComponent(SpriteComponent)
  if sprite != nil:
    sprite.setUV(GlmVec2(x: self.frame * self.frameStep, y: 0.0'f32))

proc destruct(self: UIAnimFlipbook) {.impl: "uianimflipbook_destruct".} = discard
