import api
import gfxmodelstypes

proc destruct(self: var AnimationController) {.impl: "animationcontroller_destruct".} =
  self.renderCallbacks = @[]
  self.fixedCallbacks = @[]

proc construct(self: var AnimationController) {.impl: "animationcontroller_construct".} =
  self.fixedCallbacks = @[]
  self.renderCallbacks = @[]

proc tickFixedTimestep(self: var AnimationController, step: MceTimeStep, events: var seq[ScreenEvent]): bool {.impl: "animationcontroller_tickFixedTimestep".} =
  self.tick(self.fixedCallbacks, step, events)

proc collectEvents(control: UIControl, events: var seq[ScreenEvent]) =
  for component in control.components:
    if component of AnimationComponent:
      AnimationComponent(component).collectScreenEvents(AnimEvent(0), events)
      break

proc tick(self: var AnimationController, callbacks: var seq[AnimationControllerAnimationUIControlFunctionCallback], step: MceTimeStep, events: var seq[ScreenEvent]): bool {.impl: "animationcontroller_tick".} =
  var i = 0
  while i < callbacks.len:
    if callbacks[i].control.expired:
      callbacks.delete(i)
      continue
    let fn = callbacks[i].callback
    let status = cast[int16](uint16(fn(step) and 0xffff))
    if status == 0:
      inc i
      continue
    if status != 1 and status != 2:
      continue
    let control = callbacks[i].control.lock()
    if control != nil:
      collectEvents(control, events)
    callbacks.delete(i)
    if status == 2:
      result = true

proc tickRenderTimestep(self: var AnimationController, step: MceTimeStep, events: var seq[ScreenEvent]): bool {.impl: "animationcontroller_tickRenderTimestep".} =
  self.tick(self.renderCallbacks, step, events)
