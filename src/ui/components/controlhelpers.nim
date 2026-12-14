import api
import game/components/componentstypes
import ui/core/uicoretypes

{.push raises: [].}

proc putU8*(ev: var ScreenEvent, offset: int, value: uint8) =
  ev.data[offset] = value

proc putBool*(ev: var ScreenEvent, offset: int, value: bool) =
  ev.data[offset] = uint8(value)

proc putI16*(ev: var ScreenEvent, offset: int, value: int16) =
  copyMem(addr ev.data[offset], unsafeAddr value, 2)

proc putI32*(ev: var ScreenEvent, offset: int, value: int32) =
  copyMem(addr ev.data[offset], unsafeAddr value, 4)

proc putF32*(ev: var ScreenEvent, offset: int, value: float32) =
  copyMem(addr ev.data[offset], unsafeAddr value, 4)

proc putPtr*(ev: var ScreenEvent, offset: int, value: pointer) =
  copyMem(addr ev.data[offset], unsafeAddr value, sizeof(pointer))

proc getI16*(ev: ScreenEvent, offset: int): int16 =
  copyMem(addr result, unsafeAddr ev.data[offset], 2)

proc getI32*(ev: ScreenEvent, offset: int): int32 =
  copyMem(addr result, unsafeAddr ev.data[offset], 4)

proc getF32*(ev: ScreenEvent, offset: int): float32 =
  copyMem(addr result, unsafeAddr ev.data[offset], 4)

proc getPtr*(ev: ScreenEvent, offset: int): pointer =
  copyMem(addr result, unsafeAddr ev.data[offset], sizeof(pointer))

proc newEvent*(kind: int32): ScreenEvent =
  construct(result)
  result.kind = kind

proc setBagValue*(bag: UIPropertyBag, name: string, value: JsonValue) =
  bag.bag.changeVersion = bag.bag.changeVersion +% 1
  bag.bag.json[name] = value
  bag.handlePropertyChangedNotifications(name, bag.bag.json[name], UIPropertyBagContextObject(0))

proc setBagBool*(bag: UIPropertyBag, name: string, value: bool) = setBagValue(bag, name, toJson(value))

proc setBagInt*(bag: UIPropertyBag, name: string, value: int32) = setBagValue(bag, name, toJson(value))

proc setBagFloat*(bag: UIPropertyBag, name: string, value: float32) = setBagValue(bag, name, toJson(float64(value)))

proc setBagString*(bag: UIPropertyBag, name: string, value: string) = setBagValue(bag, name, toJson(value))

proc getBagBool*(bag: UIPropertyBag, name: string): bool =
  if isNull(bag.bag.json):
    return false
  if not isObject(bag.bag.json):
    return false

  let item = jsonGet(bag.bag.json, name)
  if not isBool(item[]):
    return false
  asBool(item[], false)

proc eventPayload*[T](ev: ScreenEvent): T =
  copyMem(addr result, unsafeAddr ev.data[0], sizeof(T))

proc setEventPayload*[T](ev: var ScreenEvent, value: T) =
  copyMem(addr ev.data[0], unsafeAddr value, sizeof(T))
proc setScope*(ev: var ScreenEvent, scope: uint8) =
  copyMem(addr ev.unk1c, unsafeAddr scope, 1)

proc addComponentAnimationCallback*(controller: var AnimationController, owner: UIControl,
    callback: proc (step: MceTimeStep): int32 {.closure, raises: [].}, tickType: int32) =

  let entry = AnimationControllerAnimationUIControlFunctionCallback(control: weak(owner.weakRef()), callback: callback)
  if tickType == 0:
    for i in 0 ..< controller.fixedCallbacks.len:
      if controller.fixedCallbacks[i].control.lock() == owner:
        controller.fixedCallbacks[i] = entry
        return
    controller.fixedCallbacks.add entry
  else:
    for i in 0 ..< controller.renderCallbacks.len:
      if controller.renderCallbacks[i].control.lock() == owner:
        controller.renderCallbacks[i] = entry
        return
    controller.renderCallbacks.add entry

proc removeComponentAnimationCallback*(controller: var AnimationController, owner: UIControl) =
  for i in 0 ..< controller.fixedCallbacks.len:
    if controller.fixedCallbacks[i].control.lock() == owner:
      controller.fixedCallbacks.delete(i)
      break
  for i in 0 ..< controller.renderCallbacks.len:
    if controller.renderCallbacks[i].control.lock() == owner:
      controller.renderCallbacks.delete(i)
      break

{.pop.}
