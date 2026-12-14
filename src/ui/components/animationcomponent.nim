import api
import ui/components/controlhelpers

proc construct(self: AnimationComponent, owner: UIControl, controlFactory: UIControlFactory) {.impl: "animationcomponent_construct".} =
  construct(UIComponent(self), owner)
  self.controlFactory = controlFactory
  self.tickAttached = false
  self.unk2c = systemClockNowNs()
  self.unk34 = true
  self.fastForwardDisabled = false

proc clone(self: AnimationComponent, owner: UIControl): UIComponent {.impl: "animationcomponent_clone".} =
  let copy = newAnimationComponent(owner, self.controlFactory)
  copy.tickAttached = self.tickAttached
  for anim in self.animations:
    copy.animations.add anim.clone()
  copy

proc receive(self: AnimationComponent, tree: VisualTree, inputContext: var ScreenInputContext, animationController: var AnimationController, event: ScreenEvent): ComponentReceiveActionType {.impl: "animationcomponent_receive".} =
  let self {.cursor.} = self
  if event.kind == 9 and not self.tickAttached:
    for anim in self.animations:
      if anim != nil and anim.state == 0:
        addComponentAnimationCallback(animationController, self.getOwner(),
          proc (step: MceTimeStep): int32 {.closure, raises: [].} = int32(self.animationTick(step)), 0)
        self.tickAttached = true
        return ComponentReceiveActionType(0)
  ComponentReceiveActionType(0)

proc attachTick(self: AnimationComponent, animationController: var AnimationController) {.impl: "animationcomponent_attachTick".} =
  let self {.cursor.} = self
  if not self.tickAttached:
    for anim in self.animations:
      if anim != nil and anim.state == 0:
        addComponentAnimationCallback(animationController, self.getOwner(),
          proc (step: MceTimeStep): int32 {.closure, raises: [].} = int32(self.animationTick(step)), 0)
        self.tickAttached = true
        return

proc disableFastForward(self: AnimationComponent, disable: bool) {.impl: "animationcomponent_disableFastForward".} = self.fastForwardDisabled = disable

proc collectScreenEvents(self: AnimationComponent, animEvent: AnimEvent, events: var seq[ScreenEvent]) {.impl: "animationcomponent_collectScreenEvents".} =
  for event in self.pendingEvents:
    events.add event
  self.pendingEvents.setLen(0)

proc handleScreenEvent(self: AnimationComponent, animationController: var AnimationController, event: ScreenEvent) {.impl: "animationcomponent_handleScreenEvent".} =
  let self {.cursor.} = self
  for anim in self.animations:
    let owner = self.getOwner()
    if event.kind == 1:
      if event.getI16(0) == anim.playEventId:
        anim.play()
      elif event.getI16(0) == anim.resetEventId:
        anim.reset(owner)
  if not self.tickAttached:
    for anim in self.animations:
      if anim != nil and anim.state == 0:
        addComponentAnimationCallback(animationController, self.getOwner(),
          proc (step: MceTimeStep): int32 {.closure, raises: [].} = int32(self.animationTick(step)), 0)
        self.tickAttached = true
        return

proc isEventListener(self: AnimationComponent): bool {.impl: "animationcomponent_isEventListener".} =
  for anim in self.animations:
    if anim.playEventId != -1 or anim.resetEventId != -1:
      return true
  false

proc updateProperties(self: AnimationComponent) {.impl: "animationcomponent_updateProperties".} =
  for anim in self.animations:
    anim.updateProperties(self)

proc addAnimation(self: AnimationComponent, animationType: UiAnimationType, def: UIResolvedDef, nameRegistry: var NameRegistry): UIAnim {.impl: "animationcomponent_addAnimation".} =
  case ord(animationType)
  of 0: self.animations.add UIAnim(newUIAnimAlpha(self, def, nameRegistry))
  of 1: self.animations.add UIAnim(newUIAnimClip(self, def, nameRegistry))
  of 2: self.animations.add UIAnim(newUIAnimColor(self, def, nameRegistry))
  of 3: self.animations.add UIAnim(newUIAnimFlipbook(self, def, nameRegistry))
  of 4: self.animations.add UIAnim(newUIAnimLayout(self, def, nameRegistry, UIAnimLayoutApplyTo(0)))
  of 5: self.animations.add UIAnim(newUIAnimLayout(self, def, nameRegistry, UIAnimLayoutApplyTo(1)))
  of 6: self.animations.add UIAnim(newUIAnimUV(self, def, nameRegistry))
  of 7: self.animations.add newUIAnim(animationType, self, def, nameRegistry)
  else: discard
  self.animations[^1]

proc animationTick(self: AnimationComponent, timeStep: MceTimeStep): uint8 {.impl: "animationcomponent_animationTick".} =
  var dt = 0.0'f32
  if not (timeStep.alpha < 0.0'f32 or timeStep.alpha > 0.0'f32):
    dt = timeStep.dt
  if timeStep.resumed and self.unk34 and not self.fastForwardDisabled:
    dt = dt + float32(self.unk2c -% timeStep.startTime) * cast[float32](0xb089705f'u32)
  self.unk34 = false
  var newAnimations: seq[AnimationComponentNewAnimation]
  var active = false
  var i = 0
  while i < self.animations.len:
    if self.animations[i].state != 0:
      inc i
      continue
    case self.tickUIAnim(self.animations[i], newAnimations, dt)
    of 0:
      inc i
      active = true
    of 1:
      active = true
      self.animations.delete(i)
    of 2:
      self.animations.delete(i)
    of 3:
      return 2
    else:
      discard
  while true:
    if newAnimations.len == 0:
      self.tickAttached = active
      return uint8(not active)
    let batch = newAnimations
    newAnimations.setLen(0)
    for entry in batch:
      let anim = self.controlFactory.addAnimRefToControl(self.getOwner(), entry.name)
      if anim.state != 0:
        continue
      if not (entry.time >= entry.duration):
        continue
      let status = self.tickUIAnim(anim, newAnimations, entry.time - entry.duration)
      case status
      of 0:
        active = true
      of 1, 2:
        if status == 1:
          active = true
        for k in 0 ..< self.animations.len:
          if self.animations[k] == anim:
            self.animations.delete(k)
            break
      of 3:
        return 2
      else:
        discard

proc tickUIAnim(self: AnimationComponent, anim: UIAnim, newAnimations: var seq[AnimationComponentNewAnimation], dt: float32): int32 {.impl: "animationcomponent_tickUIAnim".} =
  if anim.tick(self.getOwner(), dt):
    return 0
  let time = anim.time
  let duration = anim.duration
  if anim.endEventId != -1:
    var event = newEvent(0x11)
    event.putI16(0, anim.endEventId)
    self.pendingEvents.add event
  if anim.controlNameToDestroy.len != 0:
    if self.getOwner().removeParentByName(anim.controlNameToDestroy):
      return 3
  result = 2
  if anim.nextAnimName.len != 0:
    newAnimations.add AnimationComponentNewAnimation(name: anim.nextAnimName, duration: duration, time: time)
    result = 1

proc destruct(self: AnimationComponent) {.impl: "animationcomponent_destruct".} = discard
