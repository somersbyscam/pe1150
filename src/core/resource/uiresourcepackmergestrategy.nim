import std/strutils
import api
import game/components/componentstypes
import core/util/jsontext

type
  JsonStep = object

    key: string
    index: int
    byIndex: bool
  ModificationOperation = object
    target: seq[JsonStep]
    modifications: JsonValue
    name: string
    depth: int32

proc construct(self: UIResourcePackMergeStrategy, name: string, json: var JsonValue, reports: var seq[PackReport]) {.impl: "uiresourcepackmergestrategy_construct".} =
  self.name = name
  self.json = addr json
  self.reports = addr reports

proc at(root: var JsonValue, path: openArray[JsonStep]): ptr JsonValue =
  result = addr root
  for step in path:
    if step.byIndex:
      result = addr result[].mget(step.index)
    else:
      result = addr result[].mget(step.key)

proc cut(name: string, at: char): string =
  let i = name.find(at)
  if i < 0: name else: name.substr(0, i - 1)

proc collectInvalid(output: var seq[string], value: JsonValue, name: string) =
  if not value.isMember("controls"):
    return
  let controls = value["controls"]
  var seen: HashSetStd[string]
  for entry in controls:
    for childName, child in jsonMembers(entry):

      var short = cut(childName, '@')
      let fresh = short notin seen
      if fresh:
        seen.incl short
      let unnamed = short.len == 0
      if unnamed:
        short = "{no name}"
      let path = name & "/" & short
      if unnamed or not fresh:
        output.add path
      collectInvalid(output, child, path)
      break

proc invalidControlNames(root: JsonValue): seq[string] =
  for name, value in jsonMembers(root):
    if not value.isNull and value.isObject:
      collectInvalid(result, value, cut(name, '@'))

proc addOperation(ops: var seq[ModificationOperation], op: ModificationOperation) =
  var i = 0
  while i < ops.len and ops[i].depth > op.depth:
    inc i
  if i < ops.len and ops[i].depth == op.depth:
    return
  ops.insert(op, i)

proc mergeObject(root: var JsonValue, path: seq[JsonStep], source: JsonValue, name: string, depth: int32, ops: var seq[ModificationOperation], collect: bool) =
  for key, value in jsonMembers(source):
    if value.isNull:
      continue
    if key == "modifications":
      if collect:
        ops.addOperation(ModificationOperation(target: path, modifications: value, name: name, depth: depth))
      continue
    let childPath = path & JsonStep(key: key)
    let child = at(root, childPath)
    if value.isObject and child[].isObject:
      mergeObject(root, childPath, value, name, depth, ops, false)
    else:
      assign(child[], value)

proc mergeControls(root: var JsonValue, overlay: JsonValue, report: PackReport, ops: var seq[ModificationOperation], names: HashMap[string, string], fileName: string) =
  for name, value in jsonMembers(overlay):
    if value.isNull:
      continue
    var path: seq[JsonStep]
    var depth = 0'i32
    var found = true
    if name.find('/') < 0:
      if names.contains(name):
        path.add JsonStep(key: names.getOrDefault(name))
      else:
        path.add JsonStep(key: name)
      discard at(root, path)
    else:
      var parts: seq[string]
      var start = 0
      if name.len != 0:
        while true:
          var stop = name.find('/', start)
          if stop < 0:
            stop = name.len
          parts.add name.substr(start, stop - 1)
          start = stop + 1
          if stop >= name.len:
            break

      let first = if parts.len != 0: parts[0] else: ""
      depth = int32(parts.len)
      if not names.contains(first):
        found = false
      else:
        path.add JsonStep(key: names.getOrDefault(first))
        discard at(root, path)
        var part = 1
        while found and part < parts.len:
          found = false
          let current = at(root, path)
          if current[].isMember("controls"):
            let controls = current[]["controls"]
            if not controls.isNull and controls.isArray:
              var index = 0
              for control in controls:
                if not control.isNull and control.isObject:
                  for childName, _ in jsonMembers(control):

                    if cut(childName, '@') == parts[part]:
                      path.add JsonStep(key: "controls")
                      path.add JsonStep(index: index, byIndex: true)
                      path.add JsonStep(key: childName)
                      found = true
                    break
                if found:
                  break
                inc index
          inc part
      if not found:
        report.errors.add newUIPackError(UIPackErrorType(3), @[fileName, name])
        continue
      depth -= 1
    if value.isObject:
      let target = at(root, path)
      if not target[].isNull and target[].isObject:
        mergeObject(root, path, value, name, depth, ops, true)
      else:
        assign(target[], value)

proc findInvalidControls(root: JsonValue, known: var seq[string], report: PackReport, fileName: string) =
  var added: seq[string]
  for name in invalidControlNames(root):
    if name notin known:
      added.add name
  if added.len != 0:
    var text = "\n\n"
    for name in added:
      text.add name
      text.add "\n"
    text.add "\n"
    report.warnings.add newUIPackError(UIPackErrorType(1), @[fileName, text])
  for name in added:
    known.add name

proc operationCode(name: string): int32 =
  for entry in UIResourcePackMergeStrategy.operationNames:
    if entry[0] == name:
      return entry[1]
  0

proc applyOperation(self: UIResourcePackMergeStrategy, root: var JsonValue, op: ModificationOperation, report: PackReport) =
  var modified: seq[UIModification]
  if op.modifications.isArray:

    for entry in op.modifications:
      var arrayName = entry["array_name"].asString("")
      if arrayName.len == 0 and entry["control_name"].isString:
        arrayName = "controls"
      if arrayName.len != 0 and entry["operation"].asString("").len != 0:
        discard at(root, op.target & JsonStep(key: arrayName))
    for entry in op.modifications:
      let byControlName = entry["control_name"].isString
      var arrayName = entry["array_name"].asString("")
      if arrayName.len == 0 and byControlName:
        arrayName = "controls"
      let operation = entry["operation"].asString("")
      if arrayName.len == 0:
        report.errors.add newUIPackError(UIPackErrorType(5), @[self.name, op.name])
        if operation.len == 0:
          report.errors.add newUIPackError(UIPackErrorType(8), @[self.name, op.name])
        continue
      if operation.len == 0:
        report.errors.add newUIPackError(UIPackErrorType(8), @[self.name, op.name])
        continue
      let list = at(root, op.target & JsonStep(key: arrayName))
      var slot = -1
      for i in 0 ..< modified.len:
        if modified[i].value == list:
          slot = i
          break
      if slot < 0:
        modified.add initUIModification(list[], byControlName)
        slot = modified.len - 1
      var condition: UICondition
      if byControlName:
        condition.controlName = entry["control_name"].asString("")
      else:
        condition.where = unsafeAddr entry["where"]
      var info = PackReportInfo(report: report, fileName: unsafeAddr self.name, controlName: unsafeAddr op.name)
      let code = operationCode(operation)
      case code
      of 1, 2, 3, 4:
        modified[slot].insert(condition, UIOperation(code), entry["value"], info)
      of 5, 6, 7, 8, 9:
        modified[slot].move(condition, UIOperation(code), entry, info)
      of 10:
        modified[slot].remove(condition, info)
      of 11:
        modified[slot].replace(condition, entry["value"], info)
      else:
        report.errors.add newUIPackError(UIPackErrorType(9), @[self.name, op.name, operation])
  for i in 0 ..< modified.len:
    modified[i].applyModification()

proc mergeFiles(self: UIResourcePackMergeStrategy, files: seq[LoadedResourceData]) {.impl: "uiresourcepackmergestrategy_mergeFiles".} =
  if files.len == 0:
    return
  var reader = initJsonReader()
  if not reader.parse(files[0].content, self.json[], true):

    return
  if files.len < 2:
    return
  var known = invalidControlNames(self.json[])
  var names = initHashMap[string, string](10)
  for name, value in jsonMembers(self.json[]):
    if not value.isNull and value.isObject:
      names.mgetOrPut(cut(name, '@'), "") = name
  for i in 1 ..< files.len:
    if files[i].content.len == 0:
      continue
    var merged = self.json[]
    let report = self.reports[][files[i].packIndex]
    var overlay = jsonNull()
    if not reader.parse(files[i].content, overlay, true):
      report.errors.add newUIPackError(UIPackErrorType(2), @[self.name, "\n" & reader.getFormattedErrorMessages()])
      continue
    var ops: seq[ModificationOperation]
    mergeControls(merged, overlay, report, ops, names, self.name)
    for op in ops:
      self.applyOperation(merged, op, report)
    findInvalidControls(merged, known, report, self.name)
    if not report.hasErrors():
      assign(self.json[], merged)

proc destruct(self: UIResourcePackMergeStrategy) {.impl: "uiresourcepackmergestrategy_destruct".} =
  discard
