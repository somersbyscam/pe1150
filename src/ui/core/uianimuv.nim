import api
import ui/core/uicoretypes

proc construct(self: UIAnimUV, component: AnimationComponent, def: UIResolvedDef, nameRegistry: var NameRegistry) {.impl: "uianimuv_construct".} =
  construct(UIAnim(self), UiAnimationType(6), component, def, nameRegistry)
  self.fromUV = def.getAsUV("from", GlmVec2())
  self.toUV = def.getAsUV("to", GlmVec2())

proc clone(self: UIAnimUV): UIAnim {.impl: "uianimuv_clone".} =
  let copy = UIAnimUV()
  construct(UIAnim(copy), UIAnim(self))
  copy.fromUV = self.fromUV
  copy.toUV = self.toUV
  result = copy

proc tick(self: UIAnimUV, control: UIControl, dt: float32): bool {.impl: "uianimuv_tick".} =
  let sprite = control.getComponent(SpriteComponent)
  if sprite == nil:
    return false
  let progress = UIAnim(self).animAdvance(dt)
  let x = self.easing(self.fromUV.x, self.toUV.x, progress)
  let y = self.easing(self.fromUV.y, self.toUV.y, progress)
  sprite.setUV(GlmVec2(x: x, y: y))
  result = not (progress >= 1.0'f32)

proc reset(self: UIAnimUV, control: UIControl) {.impl: "uianimuv_reset".} =
  self.state = int32(self.playEventId != -1)
  self.time = 0
  let sprite = control.getComponent(SpriteComponent)
  if sprite != nil:
    sprite.setUV(self.fromUV)

proc destruct(self: UIAnimUV) {.impl: "uianimuv_destruct".} = discard
