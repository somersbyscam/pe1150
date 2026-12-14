import api
import ui/core/uicoretypes

proc construct(self: UIAnimClip, component: AnimationComponent, def: UIResolvedDef, nameRegistry: var NameRegistry) {.impl: "uianimclip_construct".} =
  construct(UIAnim(self), UiAnimationType(1), component, def, nameRegistry)
  self.fromClip = def.getAsFloat("from", 1.0'f32)
  self.toClip = def.getAsFloat("to", 1.0'f32)

proc clone(self: UIAnimClip): UIAnim {.impl: "uianimclip_clone".} =
  let copy = UIAnimClip()
  construct(UIAnim(copy), UIAnim(self))
  copy.fromClip = self.fromClip
  copy.toClip = self.toClip
  result = copy

proc tick(self: UIAnimClip, control: UIControl, dt: float32): bool {.impl: "uianimclip_tick".} =
  let sprite = control.getComponent(SpriteComponent)
  if sprite == nil:
    return false
  let progress = UIAnim(self).animAdvance(dt)
  sprite.setClipRatio(self.easing(self.fromClip, self.toClip, progress))
  result = not (progress >= 1.0'f32)

proc reset(self: UIAnimClip, control: UIControl) {.impl: "uianimclip_reset".} =
  self.state = int32(self.playEventId != -1)
  self.time = 0
  let sprite = control.getComponent(SpriteComponent)
  if sprite != nil:
    sprite.setClipRatio(self.fromClip)

proc destruct(self: UIAnimClip) {.impl: "uianimclip_destruct".} = discard
