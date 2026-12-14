import api

proc padLeft(value: int32, width: int, fill: char): string =
  result = $value
  while result.len < width:
    result = $fill & result

proc ctimeText(time: int32): string =
  var tm: LibcTm
  if not libcLocaltime(time, tm):
    return "(null)"
  const days = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
  const months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
  let day = if tm.wday >= 0 and tm.wday < 7: days[tm.wday] else: "???"
  let month = if tm.mon >= 0 and tm.mon < 12: months[tm.mon] else: "???"
  day & " " & month & padLeft(tm.mday, 3, ' ') & " " & padLeft(tm.hour, 2, '0') & ":" & padLeft(tm.min, 2, '0') &
    ":" & padLeft(tm.sec, 2, '0') & " " & $(tm.year + 1900) & "\n"

proc cutAtNul(text: string): string =
  for i in 0 ..< text.len:
    if text[i] == '\0':
      return text[0 ..< i]
  text

proc rakDebugLogEntry(format: string, args: openArray[FormatArg]): int32 {.nimcall, raises: [].} =
  DebugLog.rakDebugLog(format, args)

proc rakDebugLog(T: typedesc[DebugLog], format: string, args: openArray[FormatArg]): int32 {.impl: "debuglog_rakDebugLog".} =
  result = -1
  if DebugLog.filterLog(0x1000000, 1):
    DebugLog.log_va(0x1000000, 1, "rakDebugLog", 0x1a, format, args)
    result = 1

proc initializeLogExtensions(T: typedesc[DebugLog]) {.impl: "debuglog_initializeLogExtensions".} =
  RakNet.rakDebugLogCallback = rakDebugLogEntry

proc setFlushImmediate(T: typedesc[DebugLog], v: bool) {.impl: "debuglog_setFlushImmediate".} =
  DebugLog.flushImmediate = v

proc setTimestamp(T: typedesc[DebugLog], v: bool) {.impl: "debuglog_setTimestamp".} =
  DebugLog.timestamp = v

proc setTrace(T: typedesc[DebugLog], v: bool) {.impl: "debuglog_setTrace".} =
  DebugLog.trace = v

proc setAppend(T: typedesc[DebugLog], v: bool) {.impl: "debuglog_setAppend".} =
  DebugLog.append = v

proc togglePriorityFilter(T: typedesc[DebugLog], mask: uint32) {.impl: "debuglog_togglePriorityFilter".} =
  DebugLog.priorityFilter = if (DebugLog.priorityFilter and mask) == 0: DebugLog.priorityFilter or mask else: (not mask) and DebugLog.priorityFilter

proc toggleAreaFilter(T: typedesc[DebugLog], mask: uint32) {.impl: "debuglog_toggleAreaFilter".} =
  DebugLog.areaFilter = if (DebugLog.areaFilter and mask) == 0: DebugLog.areaFilter or mask else: (not mask) and DebugLog.areaFilter

proc priorityFilterString(T: typedesc[DebugLog], priority: uint32): cstring {.impl: "debuglog_priorityFilterString".} =
  case priority
  of 0xffffffff'u32: "ALL"
  of 1: "VERBOSE"
  of 2: "INFO"
  of 4: "WARN"
  of 8: "ERROR"
  else: "UNKNOWN"

proc areaFilterString(T: typedesc[DebugLog], area: uint32): cstring {.impl: "debuglog_areaFilterString".} =
  case area
  of 1: "PLATFORM"
  of 2: "ENTITY"
  of 4: "DATABASE"
  of 8: "GUI"
  of 0x10: "SYSTEM"
  of 0x20: "NETWORK"
  of 0x40: "RENDER"
  of 0x80: "MEMORY"
  of 0x100: "ANIMATION"
  of 0x200: "INPUT"
  of 0x400: "LEVEL"
  of 0x800: "SERVER"
  of 0x1000: "DLC"
  of 0x2000: "PHYSICS"
  of 0x4000: "FILE"
  of 0x8000: "STORAGE"
  of 0x10000: "REALMS"
  of 0x20000: "REALMSAPI"
  of 0x40000: "XBOXLIVE"
  of 0x80000: "USERMANAGER"
  of 0x100000: "XSAPI"
  of 0x200000: "PERF"
  of 0x400000: "TELEMETRY"
  of 0x800000: "BLOCKS"
  of 0x1000000: "RAKNET"
  of 0xffffffff'u32: "ALL"
  else: "UNKNOWN"

proc initPriorityFilterMap(T: typedesc[DebugLog]) {.impl: "debuglog_initPriorityFilterMap".} =
  DebugLog.priorityFilterMap["VERBOSE"] = 1
  DebugLog.priorityFilterMap["INFO"] = 2
  DebugLog.priorityFilterMap["WARN"] = 4
  DebugLog.priorityFilterMap["ERROR"] = 8
  DebugLog.priorityFilterMap["ALL"] = 0xffffffff'u32
  DebugLog.priorityFilterMap["UNKNOWN"] = 0x40000000'u32

proc initAreaFilterMap(T: typedesc[DebugLog]) {.impl: "debuglog_initAreaFilterMap".} =
  const areas = [("PLATFORM", 1'u32), ("ENTITY", 2), ("DATABASE", 4), ("GUI", 8), ("SYSTEM", 0x10),
    ("NETWORK", 0x20), ("RENDER", 0x40), ("MEMORY", 0x80), ("ANIMATION", 0x100), ("INPUT", 0x200),
    ("LEVEL", 0x400), ("SERVER", 0x800), ("DLC", 0x1000), ("PHYSICS", 0x2000), ("FILE", 0x4000),
    ("STORAGE", 0x8000), ("REALMS", 0x10000), ("REALMSAPI", 0x20000), ("XBOXLIVE", 0x40000),
    ("USERMANAGER", 0x80000), ("XSAPI", 0x100000), ("PERF", 0x200000), ("BLOCKS", 0x800000),
    ("TELEMETRY", 0x400000), ("RAKNET", 0x1000000), ("ALL", 0xffffffff'u32), ("UNKNOWN", 0x40000000'u32)]
  for (name, value) in areas:
    DebugLog.areaFilterMap[name] = value

proc logToFile(T: typedesc[DebugLog], text: string) {.impl: "debuglog_logToFile".} =
  discard

proc priority(T: typedesc[DebugLog], name: string): uint32 {.impl: "debuglog_priority".} =
  DebugLog.priorityFilterMap.getOrDefault(name, 0x40000000'u32)

proc area(T: typedesc[DebugLog], name: string): uint32 {.impl: "debuglog_area".} =
  DebugLog.areaFilterMap.getOrDefault(name, 0x40000000'u32)

proc createLog(T: typedesc[DebugLog], path: string, flushImmediate: bool, timestamp: bool, trace: bool, append: bool, areaFilter: uint32, priorityFilter: uint32) {.impl: "debuglog_createLog".} =
  DebugLog.initAreaFilterMap()
  DebugLog.initPriorityFilterMap()

proc flushLog(T: typedesc[DebugLog]) {.impl: "debuglog_flushLog".} =
  discard

proc closeLog(T: typedesc[DebugLog]) {.impl: "debuglog_closeLog".} =
  discard

proc filterLog(T: typedesc[DebugLog], area: uint32, priority: uint32): bool {.impl: "debuglog_filterLog".} =
  if (priority and DebugLog.priorityFilter) == 0:
    return false
  (DebugLog.areaFilter and area) != 0

proc log(T: typedesc[DebugLog], area: uint32, priority: uint32, function: cstring, line: int32, format: string, args: openArray[FormatArg]) {.impl: "debuglog_log".} =
  if (DebugLog.priorityFilter and priority) != 0 and (DebugLog.areaFilter and area) != 0:
    DebugLog.log_va(area, priority, function, line, format, args)

proc log_va(T: typedesc[DebugLog], area: uint32, priority: uint32, function: cstring, line: int32, format: string, args: openArray[FormatArg]) {.impl: "debuglog_logva".} =
  var prefix = $DebugLog.priorityFilterString(priority) & " " & $DebugLog.areaFilterString(area) & " "
  if DebugLog.timestamp:
    prefix.add " [" & ctimeText(libcTime()) & "]"
  if DebugLog.trace:
    prefix.add " " & $function & " #" & $line & " "
  var message = prefix
  let full = Util.format(format, args)
  if uint32(full.len) < 0x3ff'u32:
    message.add cutAtNul(full)
  else:
    message.add full
    message.add '\0'
  message.add "\r\n"
  let androidPriority = if priority == 1: 2'i32 elif priority == 2: 4'i32 else: 5'i32
  discard androidLogPrint(androidPriority, "MinecraftPE", "%s", cstring(message))

proc updateLogSetting(T: typedesc[DebugLog], name: string, value: bool) {.impl: "debuglog_updateLogSetting".} =
  if name == "append":
    DebugLog.append = value
  elif name == "flush":
    DebugLog.flushImmediate = value
  elif name == "timestamp":
    DebugLog.timestamp = value
  elif name == "trace":
    DebugLog.trace = value

proc updateLogSetting(T: typedesc[DebugLog], updater: LogSettingsUpdater, name: string): bool {.impl: "debuglog_updateLogSettingV2".} =
  if name == "append":
    updater.setAppend(not updater.getAppend())
    result = updater.getAppend()
    DebugLog.append = result
  elif name == "flush":
    updater.setFlushImmediate(not updater.getFlushImmediate())
    result = updater.getFlushImmediate()
    DebugLog.flushImmediate = result
  elif name == "timestamp":
    updater.setTimestamp(not updater.getTimestamp())
    result = updater.getTimestamp()
    DebugLog.timestamp = result
  elif name == "trace":
    updater.setTrace(not updater.getTrace())
    result = updater.getTrace()
    DebugLog.trace = result
  else:
    return false
  updater.onSettingsUpdated()

proc updateLogFilter(T: typedesc[DebugLog], updater: LogSettingsUpdater, filterType: string, filters: seq[string], message: var string) {.impl: "debuglog_updateLogFilter".} =
  if filterType == "area":
    for filter in filters:
      var name = filter
      for c in name.mitems:
        if c in {'a' .. 'z'}:
          c = chr(ord(c) - 32)
      if name in DebugLog.areaFilterMap:
        let mask = DebugLog.areaFilterMap.getOrDefault(name)
        if mask != 0x40000000'u32:
          let current = DebugLog.areaFilter
          DebugLog.areaFilter = if (current and mask) == 0: current or mask else: (not mask) and current
          if updater != nil:
            updater.toggleAreaFilter(mask)
            updater.onSettingsUpdated()
          let enabled = "log area " & name & " enabled\n"
          let disabled = "log area " & name & " disabled\n"
          message.add(if (DebugLog.areaFilter and mask) != 0: enabled else: disabled)
  elif filterType == "priority":
    for filter in filters:
      var name = filter
      for c in name.mitems:
        if c in {'a' .. 'z'}:
          c = chr(ord(c) - 32)
      if name in DebugLog.priorityFilterMap:
        let mask = DebugLog.priorityFilterMap.getOrDefault(name)
        if mask != 0x40000000'u32:
          let current = DebugLog.priorityFilter
          DebugLog.priorityFilter = if (current and mask) == 0: current or mask else: (not mask) and current
          if updater != nil:
            updater.togglePriorityFilter(mask)
            updater.onSettingsUpdated()
          let enabled = "log pri " & name & " enabled\n"
          let disabled = "log pri " & name & " disabled\n"
          message.add(if (DebugLog.priorityFilter and mask) != 0: enabled else: disabled)
