import api
import ui/core/uicoretypes

proc construct(self: UIAnimColor, component: AnimationComponent, def: UIResolvedDef, nameRegistry: var NameRegistry) {.impl: "uianimcolor_construct".} =
  construct(UIAnim(self), UiAnimationType(2), component, def, nameRegistry)
  let white = cast[Color](Color.WHITE)
  self.fromColor = white
  self.toColor = white
  self.fromColor = def.getAsColor("from", white)
  self.toColor = def.getAsColor("to", white)

proc clone(self: UIAnimColor): UIAnim {.impl: "uianimcolor_clone".} =
  let copy = UIAnimColor()
  construct(UIAnim(copy), UIAnim(self))
  copy.fromColor = self.fromColor
  copy.toColor = self.toColor
  result = copy

proc tick(self: UIAnimColor, control: UIControl, dt: float32): bool {.impl: "uianimcolor_tick".} =
  let sprite = control.getComponent(SpriteComponent)
  if sprite == nil:
    return false
  let progress = UIAnim(self).animAdvance(dt)
  let r = self.easing(self.fromColor.r, self.toColor.r, progress)
  let g = self.easing(self.fromColor.g, self.toColor.g, progress)
  let b = self.easing(self.fromColor.b, self.toColor.b, progress)
  let a = self.easing(self.fromColor.a, self.toColor.a, progress)
  sprite.setColor(Color(r: r, g: g, b: b, a: a))
  result = not (progress >= 1.0'f32)

proc reset(self: UIAnimColor, control: UIControl) {.impl: "uianimcolor_reset".} =
  self.state = int32(self.playEventId != -1)
  self.time = 0
  let sprite = control.getComponent(SpriteComponent)
  if sprite != nil:
    sprite.setColor(self.fromColor)

proc destruct(self: UIAnimColor) {.impl: "uianimcolor_destruct".} = discard
