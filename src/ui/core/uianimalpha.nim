import api
import ui/core/uicoretypes

proc construct(self: UIAnimAlpha, component: AnimationComponent, def: UIResolvedDef, nameRegistry: var NameRegistry) {.impl: "uianimalpha_construct".} =
  construct(UIAnim(self), UiAnimationType(0), component, def, nameRegistry)
  self.fromAlpha = def.getAsFloat("from", 1.0'f32)
  self.toAlpha = def.getAsFloat("to", 1.0'f32)

proc clone(self: UIAnimAlpha): UIAnim {.impl: "uianimalpha_clone".} =
  let copy = UIAnimAlpha()
  construct(UIAnim(copy), UIAnim(self))
  copy.fromAlpha = self.fromAlpha
  copy.toAlpha = self.toAlpha
  result = copy

proc tick(self: UIAnimAlpha, control: UIControl, dt: float32): bool {.impl: "uianimalpha_tick".} =
  let progress = UIAnim(self).animAdvance(dt)
  control.setAlpha(self.easing(self.fromAlpha, self.toAlpha, progress))
  result = not (progress >= 1.0'f32)

proc reset(self: UIAnimAlpha, control: UIControl) {.impl: "uianimalpha_reset".} =
  self.state = int32(self.playEventId != -1)
  self.time = 0
  control.setAlpha(self.fromAlpha)

proc destruct(self: UIAnimAlpha) {.impl: "uianimalpha_destruct".} = discard
