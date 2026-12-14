import api
import game/components/componentstypes
import ui/core/uicoretypes

proc notifyChanged(self: UIPropertyBag, name: string) =
  self.handlePropertyChangedNotifications(name, jsonMut(self.bag.json, name)[], UIPropertyBagContextObject(0))

proc construct(self: UIPropertyBag) {.impl: "uipropertybag_construct".} =
  construct(self.bag)
  self.propertyChangedNotifications.clear()

proc construct(self: UIPropertyBag, json: JsonValue) {.impl: "uipropertybag_constructV2".} =
  construct(self.bag, json)
  self.propertyChangedNotifications.clear()

proc clone(self: UIPropertyBag): UIPropertyBag {.impl: "uipropertybag_clone".} =
  newUIPropertyBag(self.bag.json)

proc set(self: UIPropertyBag, name: string, value: JsonValue, context: UIPropertyBagContextObject) {.impl: "uipropertybag_set".} =
  self.bag.changeVersion = self.bag.changeVersion +% 1
  let slot = jsonMut(self.bag.json, name)
  assign(slot[], value)
  let next = int32(context) +% 1
  if next < 0x14:
    self.handlePropertyChangedNotifications(name, slot[], UIPropertyBagContextObject(next))

proc handlePropertyChangedNotifications(self: UIPropertyBag, name: string, value: JsonValue, context: UIPropertyBagContextObject) {.impl: "uipropertybag_handlePropertyChangedNotifications".} =
  let first = self.propertyChangedNotifications.getPtr(name)
  if first == nil:
    return
  let count = first[].len
  var i = 0
  while i < count:
    var info: UIPropertyBagPropertyChangedNotificationInfo
    let list = self.propertyChangedNotifications.getPtr(name)
    if list == nil or i >= list[].len:
      break
    info = list[][i]
    info.callback(info.control, info.targetPropertyName, value, context)
    inc i

proc set(self: UIPropertyBag, name: string, value: seq[bool]) {.impl: "uipropertybag_setV2".} =
  self.bag.changeVersion = self.bag.changeVersion +% 1
  self.bag.set(name, value)
  self.notifyChanged(name)

proc set(self: UIPropertyBag, name: string, value: seq[int32]) {.impl: "uipropertybag_setV3".} =
  self.bag.changeVersion = self.bag.changeVersion +% 1
  self.bag.set(name, value)
  self.notifyChanged(name)

proc set(self: UIPropertyBag, name: string, value: seq[string]) {.impl: "uipropertybag_setV4".} =
  self.bag.changeVersion = self.bag.changeVersion +% 1
  self.bag.set(name, value)
  self.notifyChanged(name)

proc set(self: UIPropertyBag, name: string, value: Color) {.impl: "uipropertybag_setV5".} =
  self.bag.changeVersion = self.bag.changeVersion +% 1
  let slot = jsonMut(self.bag.json, name)
  jsonMutAt(slot[], 0)[] = toJson(float64(value.r))
  jsonMutAt(slot[], 1)[] = toJson(float64(value.g))
  jsonMutAt(slot[], 2)[] = toJson(float64(value.b))
  jsonMutAt(slot[], 3)[] = toJson(float64(value.a))
  self.notifyChanged(name)

proc set(self: UIPropertyBag, name: string, value: GlmIVec2) {.impl: "uipropertybag_setV6".} =
  self.bag.changeVersion = self.bag.changeVersion +% 1
  let slot = jsonMut(self.bag.json, name)
  jsonMutAt(slot[], 0)[] = toJson(value.x)
  jsonMutAt(slot[], 1)[] = toJson(value.y)
  self.notifyChanged(name)

proc set(self: UIPropertyBag, name: string, value: UiLayoutOffset) {.impl: "uipropertybag_setV7".} =
  self.bag.changeVersion = self.bag.changeVersion +% 1
  let slot = jsonMut(self.bag.json, name)
  let x = value.x[^1]
  let y = value.y[^1]
  jsonMutAt(slot[], 0)[] = toJson(int32(x.axisType))
  jsonMutAt(slot[], 1)[] = toJson(float64(x.value))
  jsonMutAt(slot[], 2)[] = toJson(int32(x.operation))
  jsonMutAt(slot[], 3)[] = toJson(int32(y.axisType))
  jsonMutAt(slot[], 4)[] = toJson(float64(y.value))
  jsonMutAt(slot[], 5)[] = toJson(int32(y.operation))
  self.notifyChanged(name)

proc set2(self: UIPropertyBag, name: string, value: GlmVec2) {.impl: "uipropertybag_set2".} =
  self.bag.changeVersion = self.bag.changeVersion +% 1
  let slot = jsonMut(self.bag.json, name)
  jsonMutAt(slot[], 0)[] = toJson(float64(value.x))
  jsonMutAt(slot[], 1)[] = toJson(float64(value.y))
  self.notifyChanged(name)

proc set(self: UIPropertyBag, name: string, value: UiClipDirection) {.impl: "uipropertybag_setV8".} =
  self.bag.changeVersion = self.bag.changeVersion +% 1
  var text = "left"
  case int32(value)
  of 1: text = "left"
  of 2: text = "right"
  of 3: text = "up"
  of 4: text = "down"
  of 5: text = "center"
  else: discard
  jsonMut(self.bag.json, name)[] = toJson(text)
  self.notifyChanged(name)

proc registerForPropertyChangedNotification(self: UIPropertyBag, sourceName: string, targetName: string, control: WeakRef[UIControl], callback: UIPropertyBagCallback) {.impl: "uipropertybag_registerForPropertyChangedNotification".} =
  let info = UIPropertyBagPropertyChangedNotificationInfo(targetPropertyName: targetName, control: control, callback: callback)
  self.propertyChangedNotifications.mgetOrPut(sourceName, @[]).add info
  if self.bag.has(sourceName):
    let value = jsonMut(self.bag.json, sourceName)[]
    info.callback(info.control, info.targetPropertyName, value, UIPropertyBagContextObject(0))

proc registerForPropertyChangedNotification(self: UIPropertyBag, expression: UiExpression, targetName: string, control: WeakRef[UIControl], callback: UIPropertyBagCallback) {.impl: "uipropertybag_registerForPropertyChangedNotificationV2".} =
  for property in expression.getProperties():
    let expr = expression
    let bag {.cursor.} = self
    let inner = callback
    self.registerForPropertyChangedNotification(property, targetName, control,
      proc (c: WeakRef[UIControl], target: string, value: JsonValue, context: UIPropertyBagContextObject) {.closure, raises: [].} =
        inner(c, target, expr.evaluate(bag), context))

proc clearPropertyChangedNotificationRegistrations(self: UIPropertyBag) {.impl: "uipropertybag_clearPropertyChangedNotificationRegistrations".} = self.propertyChangedNotifications.clear()

proc destruct(self: UIPropertyBag) {.impl: "uipropertybag_destruct".} = discard

proc construct(self: var UIPropertyBagPropertyChangedNotificationInfo, other: UIPropertyBagPropertyChangedNotificationInfo) {.impl: "uipropertybag_constructV3".} =
  self.targetPropertyName = other.targetPropertyName
  self.control = other.control
  self.callback = other.callback
