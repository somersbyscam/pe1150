import api
import game/components/componentstypes
import ui/core/uicoretypes

const easingNames = ["linear", "spring", "in_quad", "out_quad", "in_out_quad", "in_cubic", "out_cubic", "in_out_cubic",
  "in_quart", "out_quart", "in_out_quart", "in_quint", "out_quint", "in_out_quint", "in_sine", "out_sine", "in_out_sine",
  "in_expo", "out_expo", "in_out_expo", "in_circ", "out_circ", "in_out_circ", "in_bounce", "out_bounce", "in_out_bounce",
  "in_back", "out_back", "in_out_back", "in_elastic", "out_elastic", "in_out_elastic"]

proc registerAnimEvent(nameRegistry: var NameRegistry, def: UIResolvedDef, key: string, id: var int16) =
  let name = def.getAsString(key, "")
  if name.len != 0:
    nameRegistry.registerName(name)
    id = nameRegistry.getNameId(name)

proc construct(self: UIAnim, animationType: UiAnimationType, component: AnimationComponent, def: UIResolvedDef, nameRegistry: var NameRegistry) {.impl: "uianim_construct".} =
  self.animationType = animationType
  self.time = 0
  self.state = 0
  self.endEventId = -1
  self.playEventId = -1
  self.resetEventId = -1
  self.duration = def.getAsFloat("duration", 1.0'f32)
  self.nextAnimName = def.getAsString("next", "")
  self.controlNameToDestroy = def.getAsString("destroy_at_end", "")
  registerAnimEvent(nameRegistry, def, "end_event", self.endEventId)
  registerAnimEvent(nameRegistry, def, "play_event", self.playEventId)
  registerAnimEvent(nameRegistry, def, "reset_event", self.resetEventId)
  self.state = int32(self.playEventId != -1)
  let easingName = def.getAsString("easing", "")
  let easingType = max(easingNames.find(easingName), 0)
  self.easing = Easing.getEasingFunc(EasingType(int32(easingType)))

proc clone(self: UIAnim): UIAnim {.impl: "uianim_clone".} =
  let copy = UIAnim()
  construct(copy, self)
  result = copy

proc getInitialValueKey(self: UIAnim): string {.impl: "uianim_getInitialValueKey".} = "from"

proc getNextAnimName(self: UIAnim): string {.impl: "uianim_getNextAnimName".} = self.nextAnimName

proc getControlNameToDestroy(self: UIAnim): string {.impl: "uianim_getControlNameToDestroy".} = self.controlNameToDestroy

proc getAnimEventFor(self: UIAnim, animEvent: AnimEvent): ScreenEvent {.impl: "uianim_getAnimEventFor".} =
  construct(result)
  if int32(animEvent) == 0 and self.endEventId != -1:
    result.kind = 0x11
    cast[ptr int16](addr result.data[0])[] = self.endEventId

proc handleScreenEvent(self: UIAnim, control: UIControl, event: ScreenEvent) {.impl: "uianim_handleScreenEvent".} =
  if event.kind == 1:
    let id = cast[ptr int16](unsafeAddr event.data[0])[]
    if id == self.playEventId:
      self.play()
    elif id == self.resetEventId:
      self.reset(control)

proc isEventListener(self: UIAnim): bool {.impl: "uianim_isEventListener".} = self.playEventId != -1 or self.resetEventId != -1

proc shouldTick(self: UIAnim): bool {.impl: "uianim_shouldTick".} = self.state == 0

proc shouldDestroyAtEnd(self: UIAnim): bool {.impl: "uianim_shouldDestroyAtEnd".} = self.controlNameToDestroy.len != 0

proc getDuration(self: UIAnim): float32 {.impl: "uianim_getDuration".} = self.duration

proc getTime(self: UIAnim): float32 {.impl: "uianim_getTime".} = self.time

proc tick(self: UIAnim, control: UIControl, dt: float32): bool {.impl: "uianim_tick".} =
  result = not (self.animAdvance(dt) >= 1.0'f32)

proc updateProperties(self: UIAnim, component: AnimationComponent) {.impl: "uianim_updateProperties".} =
  let control = UIComponent(component).getOwner()
  let bag = control.getPropertyBag()
  if int32(ord(self.animationType)) == 7:
    var scaler = 1.0'f32
    if not isNull(bag.bag.json) and isObject(bag.bag.json):
      let value = jsonGet(bag.bag.json, "wait_duration_scaler")
      if isNumeric(value[]):
        scaler = asFloat(value[], 0.0'f32)
    self.duration = scaler * self.duration

proc play(self: UIAnim) {.impl: "uianim_play".} = self.state = 0

proc reset(self: UIAnim, control: UIControl) {.impl: "uianim_reset".} =
  self.state = int32(self.playEventId != -1)
  self.time = 0

proc destruct(self: UIAnim) {.impl: "uianim_destruct".} = discard

proc construct(self: UIAnim, other: UIAnim) {.impl: "uianim_constructV2".} =
  self.animationType = other.animationType
  self.time = other.time
  self.easing = other.easing
  self.state = other.state
  self.endEventId = other.endEventId
  self.playEventId = other.playEventId
  self.resetEventId = other.resetEventId
  self.duration = other.duration
  self.nextAnimName = other.nextAnimName
  self.controlNameToDestroy = other.controlNameToDestroy
