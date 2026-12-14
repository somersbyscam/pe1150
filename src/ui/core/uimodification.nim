import api
import game/components/componentstypes
import std/strutils
import ui/core/uicoretypes

proc construct(self: var UIModification, value: var JsonValue, controlsArray: bool) {.impl: "uimodification_construct".} =
  self.value = addr value
  self.controlsArray = controlsArray
  let count = int(value.size())
  self.indicies = @[]
  for i in 0 ..< count:
    self.indicies.add UIIndexInfo(index: int32(i), value: nil, removed: false)

proc getValue(self: var UIModification): ptr JsonValue {.impl: "uimodification_getValue".} = self.value

proc getValue(self: UIModification): ptr JsonValue {.impl: "uimodification_getValueV2".} = self.value

proc getIndicies(self: UIModification): seq[UIIndexInfo] {.impl: "uimodification_getIndicies".} = self.indicies

proc isControlsArray(self: UIModification): bool {.impl: "uimodification_isControlsArray".} = self.controlsArray

proc operationName(operation: UIOperation): string =
  case int32(operation)
  of 1: "insert_back"
  of 2: "insert_front"
  of 3: "insert_after"
  of 4: "insert_before"
  of 5: "move_back"
  of 6: "move_front"
  of 7: "move_after"
  of 8: "move_before"
  of 9: "swap"
  of 10: "remove"
  of 11: "replace"
  else: Util.EMPTY_STRING

proc addPackError(report: var PackReportInfo, kind: int32, parameters: seq[string]) =
  report.report.errors.add newUIPackError(UIPackErrorType(kind), parameters)

proc ownedValue(value: JsonValue): ref JsonValue =
  new(result)
  result[] = value

proc entryOf(self: UIModification, index: int32): int =
  for i in 0 ..< self.indicies.len:
    if self.indicies[i].index == index:
      return i
  -1

proc eraseRemoved(self: var UIModification, index: int32) =
  for i in 0 ..< self.indicies.len:
    if self.indicies[i].index == index and self.indicies[i].removed:
      self.indicies.delete(i)
      return

proc insert(self: var UIModification, condition: UICondition, operation: UIOperation, value: JsonValue, report: var PackReportInfo) {.impl: "uimodification_insert".} =
  if value.isNull():
    addPackError(report, 7, @[report.fileName[], report.controlName[], operationName(operation)])
    return
  if int32(operation) == 2:
    self.indicies.insert(UIIndexInfo(index: -1, value: ownedValue(value), removed: false), 0)
    return
  if int32(operation) == 1:
    self.indicies.add UIIndexInfo(index: -1, value: ownedValue(value), removed: false)
    return
  let found = self.findIndex(condition, operation, report)
  var at = self.entryOf(found)
  if at < 0:
    return
  if int32(operation) == 3:
    inc at
  self.indicies.insert(UIIndexInfo(index: -1, value: ownedValue(value), removed: false), at)

proc findIndex(self: var UIModification, condition: UICondition, operation: UIOperation, report: var PackReportInfo): int32 {.impl: "uimodification_findIndex".} =
  var index = 0'i32
  block search:
    if condition.controlName.len == 0:
      if condition.where == nil or condition.where[].isNull():
        addPackError(report, 6, @[report.fileName[], report.controlName[], operationName(operation)])
      else:
        let wanted = condition.where[]
        let wantedArray = wanted.isArray()
        let wantedObject = wanted.isObject()
        if wantedArray:
          for element in self.value[]:
            if not element.isNull():
              for item in wanted:
                if item == element:
                  break
            index = index +% 1
        elif wantedObject:
          for element in self.value[]:
            if not element.isNull():
              for (name, member) in jsonMembers(wanted):
                if element.isMember(name) and jsonGet(element, name)[] == member:
                  break search
            index = index +% 1
    else:
      for element in self.value[]:
        if not element.isNull() and element.isObject():
          var first = ""
          var any = false
          for (name, member) in jsonMembers(element):
            first = name
            any = true
            break
          if any:
            var length = first.find('@')
            if length == -1:
              length = first.len
            if condition.controlName.len == length and condition.controlName == first[0 ..< length]:
              break search
        index = index +% 1
  if self.value[].size() <= index and condition.controlName.len != 0:
    addPackError(report, 4, @[report.fileName[], report.controlName[], condition.controlName, operationName(operation)])
  index

proc remove(self: var UIModification, condition: UICondition, report: var PackReportInfo) {.impl: "uimodification_remove".} =
  let found = self.findIndex(condition, UIOperation(10), report)
  for i in 0 ..< self.indicies.len:
    if self.indicies[i].index == found:
      self.indicies[i].removed = true
      break

proc move(self: var UIModification, condition: UICondition, operation: UIOperation, value: JsonValue, report: var PackReportInfo) {.impl: "uimodification_move".} =
  let found = self.findIndex(condition, operation, report)
  let source = self.entryOf(found)
  if source < 0:
    return
  let kind = int32(operation)
  if kind == 5:
    self.indicies[source].removed = true
    self.indicies.add UIIndexInfo(index: found, value: nil, removed: false)
  elif kind == 6:
    self.indicies[source].removed = true
    self.indicies.insert(UIIndexInfo(index: found, value: nil, removed: false), 0)
  else:
    var target: UICondition
    var targetValue: JsonValue
    let targetControl = jsonGet(value, "target_control")
    if not targetControl[].isNull() and targetControl[].isString():
      target.controlName = targetControl[].asString("")
    else:
      targetValue = jsonGet(value, "target")[]
      target.where = addr targetValue
    let targetIndex = self.findIndex(target, operation, report)
    var destination = self.entryOf(targetIndex)
    if destination < 0:
      return
    if kind == 7:
      inc destination
    elif kind == 9:
      swap(self.indicies[source], self.indicies[destination])
      return
    self.indicies[source].removed = true
    self.indicies.insert(UIIndexInfo(index: found, value: nil, removed: false), destination)
  self.eraseRemoved(found)

proc replace(self: var UIModification, condition: UICondition, value: JsonValue, report: var PackReportInfo) {.impl: "uimodification_replace".} =
  if value.isNull():
    addPackError(report, 7, @[report.fileName[], report.controlName[], operationName(UIOperation(11))])
    return
  let found = self.findIndex(condition, UIOperation(11), report)
  let at = self.entryOf(found)
  if at >= 0:
    self.indicies[at].index = -1
    self.indicies[at].value = ownedValue(value)

proc applyModification(self: var UIModification) {.impl: "uimodification_applyModification".} =
  var merged = newJsonValue(jvNull)
  var i = 0
  while i < self.indicies.len:
    let entry = self.indicies[i]
    if not entry.removed:
      if entry.value == nil:
        merged.append(mget(self.value[], int(entry.index)))
      elif entry.value[].isArray():
        for item in entry.value[]:
          merged.append(item)
      else:
        merged.append(entry.value[])
    inc i
  assign(self.value[], merged)
