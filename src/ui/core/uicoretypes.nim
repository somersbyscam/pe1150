import api
import game/components/componentstypes

{.push raises: [].}

func hudTextPixels*(guiScale: float32): int =
  max(1, (int(guiScale) * 2 + 2) div 3)

var jsonNullStore: JsonValue

proc jsonNullPtr*(): ptr JsonValue = addr jsonNullStore

proc jsonGet*(v: JsonValue, key: string): ptr JsonValue = unsafeAddr v[key]

proc jsonAt*(v: JsonValue, index: int): ptr JsonValue = unsafeAddr v[index]

proc jsonMut*(v: var JsonValue, key: string): ptr JsonValue = addr v[key]

proc jsonMutAt*(v: var JsonValue, index: int): ptr JsonValue = addr v[index]

proc bagGetString*(json: JsonValue, name: string, default: string): string =
  if not json.isNull() and json.isObject():
    let item = jsonGet(json, name)
    if item[].isString():
      return item[].asString("")
  default

proc bagGetInt*(json: JsonValue, name: string, default: int32): int32 =
  if not json.isNull() and json.isObject():
    let item = jsonGet(json, name)
    if item[].isInt() or item[].isUInt():
      return item[].asInt(0)
  default

proc bagGetBool*(json: JsonValue, name: string, default: bool): bool =
  if not json.isNull() and json.isObject():
    let item = jsonGet(json, name)
    if item[].isBool():
      return item[].asBool(false)
  default

proc bagSet*(bag: UIPropertyBag, name: string, value: JsonValue) =
  bag.bag.changeVersion = bag.bag.changeVersion +% 1
  let slot = jsonMut(bag.bag.json, name)
  assign(slot[], value)
  bag.handlePropertyChangedNotifications(name, slot[], UIPropertyBagContextObject(0))

proc bagSet*(bag: UIPropertyBag, name: string, value: int32) = bagSet(bag, name, toJson(value))

proc bagSet*(bag: UIPropertyBag, name: string, value: float32) = bagSet(bag, name, toJson(float64(value)))

const animMinimumDuration = 0.009999999776482582'f32

proc animAdvance*(self: UIAnim, dt: float32): float32 =
  let elapsed = self.time + dt
  self.time = elapsed
  let duration = maxss(self.duration, animMinimumDuration)
  let progress = elapsed / duration

  result = if 1.0'f32 < progress: 1.0'f32 else: maxss(0.0'f32, progress)

var uiComponentCount: uint16

proc componentId*[T](): uint16 =
  var id {.global.}: uint16
  var ready {.global.}: bool
  if not ready:
    ready = true
    id = uiComponentCount
    inc uiComponentCount
  id

proc setComponent*[T: UIComponent](control: UIControl, component: T) =
  let id = componentId[T]()
  let index = int(control.getComponentIndex(id))
  if not control.hasComponent(id):
    control.components.insert(component, index)
    control.componentMask = control.componentMask or (1'u32 shl (id and 0x1f))
  else:
    control.eraseComponentFromLookup(control.components[index])
    control.components[index] = component
  control.storeComponentInLookup(component)

proc getComponent*[T: UIComponent](control: UIControl, t: typedesc[T]): T =
  let id = componentId[T]()
  if control.hasComponent(id):
    result = cast[T](control.components[int(control.getComponentIndex(id))])

{.pop.}
