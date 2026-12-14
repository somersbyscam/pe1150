import api
import std/strutils
import game/commands/commandstypes
import game/commands/gamecommandsregex
import game/components/componentstypes
import game/entity/entitytypes

proc deadCell(self: var CommandTarget): ref bool =
  if self.deadPlayers == nil:
    self.deadPlayers = new bool
    self.deadPlayers[] = self.includeDeadPlayers
  self.deadPlayers

proc construct(self: var CommandTarget, origin: CommandOrigin, selectType: TargetSelectType, json: JsonValue) {.impl: "commandtarget_construct".} =
  self.origin = origin
  self.selectType = selectType
  self.filters = @[]
  self.expanded = false
  self.addRequiredEvaluations(json)

proc aliveOrDeadPlayer(candidate: Entity, dead: ref bool): bool =
  if not candidate.isAlive():
    if not dead[]:
      return false
    if not candidate.hasCategory(EntityCategory(1)):
      return false
  true

proc radiusDistances(candidate: Entity, center: BlockPos, radius: uint32): (float32, float32) =
  let pos = initBlockPos(candidate.getPos())
  let dx = float32(center.x -% pos.x)
  let dy = float32(center.y -% pos.y)
  let dz = float32(center.z -% pos.z)
  let dist = (dz * dz + dx * dx) + dy * dy
  (dist, float32(float64(radius * radius)))

proc radiusFilter(dead: ref bool, c: BlockPos, radius: uint32, least: bool): proc (a0: Entity): bool {.closure, raises: [].} =
  result = proc (candidate: Entity): bool {.closure, raises: [].} =
    if candidate == nil or not aliveOrDeadPlayer(candidate, dead):
      return false
    let (dist, limit) = radiusDistances(candidate, c, radius)
    if least: dist >= limit else: not (dist > limit)

proc nameFilter(dead: ref bool, wanted: string): proc (a0: Entity): bool {.closure, raises: [].} =
  result = proc (candidate: Entity): bool {.closure, raises: [].} =
    if candidate == nil:
      return false
    if not candidate.isAlive() and not dead[]:
      return false
    if not candidate.hasCategory(EntityCategory(1)):
      return false
    candidate.getNameTag() == wanted

proc gameModeFilter(dead: ref bool, mode: int32, inverted: bool): proc (a0: Entity): bool {.closure, raises: [].} =
  result = proc (candidate: Entity): bool {.closure, raises: [].} =
    if candidate == nil:
      return false
    if not candidate.isAlive() and not dead[]:
      return false
    if not candidate.hasCategory(EntityCategory(1)):
      return false
    let gameType = int32(Player(candidate).gameType)
    if gameType == -1:
      return true
    if inverted: gameType != mode else: gameType == mode

proc addRequiredEvaluations(self: var CommandTarget, json: JsonValue) {.impl: "commandtarget_addRequiredEvaluations".} =
  var center = self.origin.getBlockPosition()
  let dead = self.deadCell()
  for item in json:
    let name = item[CommandTarget.argName].asString("")
    let value = item[CommandTarget.argValue]
    let inverted = item[CommandTarget.argInverted].asBool(false)
    if name == CommandTarget.argX:
      center.x = value.asInt(0)
    elif name == CommandTarget.argY:
      center.y = value.asInt(0)
    elif name == CommandTarget.argZ:
      center.z = value.asInt(0)
    elif name == CommandTarget.argR:
      let radius = value.asUInt(0)
      if center != BlockPos.ZERO:
        self.filters.add radiusFilter(dead, center, radius, false)
    elif name == CommandTarget.argRM:
      let radius = value.asUInt(0)
      if center != BlockPos.ZERO:
        self.filters.add radiusFilter(dead, center, radius, true)
    elif name == CommandTarget.argNameFilter:
      self.filters.add nameFilter(dead, value.asString(""))
    elif name == CommandTarget.argTypeFilter:
      let text = value.asString("")
      var kind = 0x13f'i32
      if Util.toLower(text) != "player":
        kind = int32(GlobalScope.entityTypeFromString(text))
      if kind == 1:

        self.filters.add(proc (candidate: Entity): bool {.closure, raises: [].} = false)
      else:
        self.addEntityTypeFilter(EntityType(kind), inverted)
    elif name == CommandTarget.argM:
      self.filters.add gameModeFilter(dead, value.asInt(0), inverted)

  self.filters.add(proc (candidate: Entity): bool {.closure, raises: [].} =
    candidate != nil and candidate.isTargetable())

proc construct(self: var CommandTarget, origin: CommandOrigin, entity: Entity) {.impl: "commandtarget_constructV2".} =
  self.origin = origin
  self.selectType = TargetSelectType(3)
  self.filters = @[]
  self.expanded = false
  var id = EntityUniqueID(id: -1)
  if entity != nil:
    id = entity.getUniqueID()
  let dead = self.deadCell()
  self.filters.add(proc (candidate: Entity): bool {.closure, raises: [].} =
    if candidate == nil:
      return false
    if not candidate.isAlive():
      if not dead[]:
        return false
      if not candidate.hasCategory(EntityCategory(1)):
        return false
    candidate.getUniqueID().id == id.id)

proc get(self: var CommandTarget, index: int32): Entity {.impl: "commandtarget_get".} =
  if not self.expanded:
    self.expand()
  if index >= 0 and index < self.matches.len:
    result = self.matches[index]

proc expand(self: var CommandTarget) {.impl: "commandtarget_expand".} =
  let level = self.origin.getLevel()
  if level == nil:
    self.expanded = true
    return
  let dead = self.deadCell()
  var candidates: seq[Entity]
  let candidatesPtr = addr candidates
  if uint8(self.selectType) < 3:
    level.forEachPlayer(proc (player: Player): bool {.closure, raises: [].} =
      if player.isAlive() or dead[]:
        candidatesPtr[].add(player)
      true)
  elif uint8(self.selectType) == 3:
    let region = self.origin.getRegion()
    if region == nil:
      self.expanded = true
      return
    let dimension = region.getDimension2()
    for entity in dimension.getEntityIdMap()[].values:
      if entity != nil and entity.isAlive():
        candidates.add(entity)
    level.forEachPlayer(proc (player: Player): bool {.closure, raises: [].} =
      if player.getDimensionId() == dimension.getId():
        if player.isAlive() or dead[]:
          candidatesPtr[].add(player)
      true)
  for entity in candidates:
    var keep = true
    for filter in self.filters:
      if filter == nil:
        raiseAssert "bad function call"
      if not filter(entity):
        keep = false
        break
    if keep:
      self.matches.add(entity)
  if uint8(self.selectType) == 0:
    let pos = self.origin.getWorldPosition()
    if zfNe(pos.x, 0'f32) or zfNe(pos.y, 0'f32) or zfNe(pos.z, 0'f32):

      proc closer(a: Entity, b: Entity): bool {.closure, raises: [].} =
        let pa = a.getPos()
        let pb = b.getPos()
        let ax = pa.x - pos.x
        let ay = pa.y - pos.y
        let az = pa.z - pos.z
        let bx = pb.x - pos.x
        let by = pb.y - pos.y
        let bz = pb.z - pos.z
        not (az * az + ax * ax + ay * ay >= bz * bz + bx * bx + by * by)
      stdSort(self.matches, closer)
    if self.matches.len > 1:
      self.matches = @[self.matches[0]]
  if uint8(self.selectType) == 1 and self.matches.len > 1:
    let count = uint32(self.matches.len)
    let index = level.getRandom().genrand_int32() mod count
    self.matches = @[self.matches[int(index)]]
  self.expanded = true

proc addPlayerFilter(self: var CommandTarget, includeDead: bool, invert: bool) {.impl: "commandtarget_addPlayerFilter".} =
  if not invert:
    self.includeDeadPlayers = includeDead
    self.deadCell()[] = includeDead
  self.addEntityTypeFilter(EntityType(0x13f), invert)

proc addEntityTypeFilter(self: var CommandTarget, kind: EntityType, invert: bool) {.impl: "commandtarget_addEntityTypeFilter".} =
  if int32(kind) != 1:
    let dead = self.deadCell()
    self.filters.add(proc (candidate: Entity): bool {.closure, raises: [].} =
      if candidate == nil:
        return false
      var wanted = kind
      if not candidate.isAlive():
        if not dead[] or int32(kind) != 0x13f:
          return false
        wanted = EntityType(0x13f)
      EntityClassTree.isInstanceOf(candidate, wanted) != invert)

proc setIncludeDeadPlayers(self: var CommandTarget, value: bool) {.impl: "commandtarget_setIncludeDeadPlayers".} =
  self.includeDeadPlayers = value
  self.deadCell()[] = value

proc addEntityExclusionFilter(self: var CommandTarget, entity: Entity) {.impl: "commandtarget_addEntityExclusionFilter".} =
  if entity != nil:
    let id = entity.getUniqueID()
    self.filters.add(proc (candidate: Entity): bool {.closure, raises: [].} =
      candidate != nil and candidate.getUniqueID().id != id.id)

proc getMatchCount(self: var CommandTarget): int32 {.impl: "commandtarget_getMatchCount".} =
  if not self.expanded:
    self.expand()
  int32(self.matches.len)

proc resetMatches(self: var CommandTarget) {.impl: "commandtarget_resetMatches".} =
  self.expanded = false
  self.matches.setLen(0)

proc begin(self: var CommandTarget): CommandTargetIterator {.impl: "commandtarget_begin".} =
  if not self.expanded:
    self.expand()
  CommandTargetIterator(target: addr self, index: 0)

proc `end`(self: var CommandTarget): CommandTargetIterator {.impl: "commandtarget_end".} =
  CommandTargetIterator(target: addr self, index: -1)

const selectorLetters = "AaRrEPep"

proc getTargetRegex(T: typedesc[CommandTarget], digits: int32): string {.impl: "commandtarget_getTargetRegex".} =
  var letters = ""
  for c in selectorLetters:
    letters.add c
    letters.add(if c in {'a' .. 'z'}: char(ord(c) - 32) else: c)
  let number = "\\d{1," & $digits & "}"
  "((@([" & letters & "])\\[([+-]?" & number & "(?:\\s*,\\s*[+-]?" & number & "\\s*){0,3})\\])|(@([" &
    letters & "]))(?:\\[((?:\\s*\\w+\\s*=\\s*[!\\w+-][^,]*?\\s*)(?:,\\s*\\w+\\s*=\\s*[!\\w+-][^,]*?\\s*)*)?\\])?" &
    "|(\\\"((?:\\\\\\\"|.)*?)\\\"|([a-zA-Z_](?:[^ ,])*)))"

proc getCommandTarget(T: typedesc[CommandTarget], origin: CommandOrigin, bag: CommandPropertyBag, name: string): CommandTarget {.impl: "commandtarget_getCommandTarget".} =
  var value = jsonNull()
  let json = bag.bag.json
  if not json.isNull() and json.isObject():
    value = json[name]
  let selector = value["selector"].asString("")
  var rules = jsonNull()
  if value.isMember("rules"):
    rules = value["rules"]
  result.origin = origin
  result.selectType = TargetSelectType(GlobalScope.stringToTargetSelectType(selector))
  result.filters = @[]
  result.matches = @[]
  result.expanded = false

  result.addRequiredEvaluations(rules)

proc getCommandTarget(T: typedesc[CommandTarget], origin: CommandOrigin, entity: Entity): CommandTarget {.impl: "commandtarget_getCommandTargetV2".} =
  initCommandTarget(origin, entity)

proc selectorName(letter: char, name: var string): bool =
  case letter
  of 'A', 'a': name = "allPlayers"
  of 'R', 'r': name = "randomPlayer"
  of 'E', 'e': name = "allEntities"
  of 'P', 'p': name = "nearestPlayer"
  else: return false
  true

proc gameModeId(name: string, id: var int32): bool =
  case name
  of "-1": id = -1
  of "survival", "s", "0": id = 0
  of "creative", "c", "1": id = 1
  of "adventure", "a", "2": id = 2
  else: return false
  true

const positionalRules = ["x", "y", "z", "r"]

proc serializeToken(T: typedesc[CommandTarget], json: var JsonValue, extraction: CommandParserCommandExtraction) {.impl: "commandtarget_serializeToken".} =
  let tokens = extraction.tokens
  var name = ""
  if tokens.len > 9 and tokens[9].len != 0:
    name = tokens[9]
  if name.len == 0 and tokens.len > 8 and tokens[8].len != 0:
    name = tokens[8]
  var selector = "p"
  if tokens.len > 3:
    if tokens[3].len == 0:
      if tokens.len > 6 and tokens[6].len != 0:
        selector = tokens[6]
    else:
      selector = tokens[3]
  if not selectorName(selector[0], selector):
    raiseAssert "selector letter"
  var rules = ""
  if tokens.len > 4 and tokens[4].len != 0:
    rules = tokens[4]
  if rules.len == 0:
    if tokens.len > 7 and tokens[7].len != 0:
      rules = tokens[7]
    if name.len != 0 and rules.len == 0:
      rules = "name=" & name
  else:
    let parts = Util.split(rules, ',')
    rules = ""
    for i in 0 ..< parts.len:
      if rules.len != 0:
        rules.add ","
      var rule = if i < positionalRules.len: positionalRules[i] else: ""
      rule.add "="
      rule.add parts[i]
      rules.add rule
  var list = jsonNull()
  if rules.len != 0:
    for part in Util.split(rules, ','):
      let eq = part.find('=')
      if eq > 0 and eq != part.len - 1:
        let key = part[0 ..< eq]
        var text = part[eq + 1 .. ^1]
        let inverted = text.find('!') == 0
        if inverted:
          text = text[1 .. ^1]
        var rule = jsonNull()
        rule.mget(CommandTarget.argName) = toJson(key)
        var value = jsonNull()
        if key == CommandTarget.argX or key == CommandTarget.argY or key == CommandTarget.argZ or
            key == CommandTarget.argR or key == CommandTarget.argRM:
          var number = 0'i32
          if Util.toInt(text, number) == 0:
            value = toJson(number)
        elif key == CommandTarget.argTypeFilter:
          var kind = 0x13f'i32
          if Util.toLower(text) != "player":
            kind = int32(GlobalScope.entityTypeFromString(text))
          if kind != 1:
            value = toJson(text)
        elif key == CommandTarget.argNameFilter:
          value = toJson(text)
        elif key == CommandTarget.argM:
          var mode = 0'i32
          if gameModeId(text, mode):
            value = toJson(mode)
        rule.mget(CommandTarget.argValue) = value
        rule.mget(CommandTarget.argInverted) = toJson(inverted)
        list.append(rule)
  if not list.empty():
    json.mget("rules") = list
  json.mget("selector") = toJson(selector)

proc parse(T: typedesc[CommandTarget], level: Level, addPlayerRule: bool, json: JsonValue, output: var JsonValue): MCRESULT {.impl: "commandtarget_parse".} =
  let player = json["player"].asString("")
  if player.len != 0:
    if level == nil:
      return mcInvalidCommandContext
    output.mget("selector") = toJson("allPlayers")
    var rules = jsonNull()
    var rule = jsonNull()
    rule.mget(CommandTarget.argValue) = toJson(player)
    rule.mget(CommandTarget.argName) = toJson(CommandTarget.argNameFilter)
    rules.append(rule)
    output.mget("rules") = rules
    return mcSuccess
  let selector = json["selector"].asString("")
  if selector.len == 0:
    return mcFailedToParseCommand
  if GlobalScope.stringToTargetSelectType(selector) == 4:
    return mcFailedToParseCommand
  output.mget("selector") = toJson(selector)
  var rules = jsonNull()
  if json.isMember("rules"):
    rules = json["rules"]
    if not rules.isArray() or not CommandTarget.validArgTypes(rules):
      return mcFailedToParseCommand
  if addPlayerRule:
    var rule = jsonNull()
    rule.mget(CommandTarget.argName) = toJson(CommandTarget.argTypeFilter)
    rule.mget(CommandTarget.argValue) = toJson("player")
    rule.mget(CommandTarget.argInverted) = toJson(false)
    rules.append(rule)
  if not rules.isNull():
    output.mget("rules") = rules
  mcSuccess

proc validArgTypes(T: typedesc[CommandTarget], json: JsonValue): bool {.impl: "commandtarget_validArgTypes".} =
  for item in json:
    if not item.isObject():
      return false
    let name = item[CommandTarget.argName].asString("")
    let value = item[CommandTarget.argValue]
    if name == CommandTarget.argX or name == CommandTarget.argY or name == CommandTarget.argZ or
        name == CommandTarget.argR or name == CommandTarget.argRM:
      if not value.isIntegral():
        return false
    elif name == CommandTarget.argNameFilter or name == CommandTarget.argTypeFilter:
      if not value.isString():
        return false
    elif name == CommandTarget.argM:
      if not value.isInt():
        return false
  true

proc `!=`(self: CommandTargetIterator, other: CommandTargetIterator): bool {.impl: "commandtarget_operator".} =
  self.index != other.index or self.target != other.target

proc `==`(self: CommandTargetIterator, other: CommandTargetIterator): bool {.impl: "commandtarget_operatorV2".} =
  self.index == other.index and self.target == other.target

proc construct(self: var CommandTargetIterator, target: var CommandTarget) {.impl: "commandtarget_constructV3".} =
  self.target = addr target
  self.index = -1

proc construct(self: var CommandTargetIterator, target: var CommandTarget, index: int32) {.impl: "commandtarget_constructV4".} =
  self.target = addr target
  self.index = index

proc `*`(self: var CommandTargetIterator): Entity {.impl: "commandtarget_operatorV3".} =
  self.target[].get(self.index)

proc incr(self: var CommandTargetIterator) {.impl: "commandtarget_incr".} =
  let prev = self.index
  self.index = prev + 1
  if not self.target.expanded:
    self.target[].expand()
  if prev < -1 or self.target.matches.len <= prev + 1 or self.target.matches[prev + 1] == nil:
    self.index = -1

proc tryExpandTargetNames(T: typedesc[CommandTarget], origin: CommandOrigin, name: string): seq[string] {.impl: "commandtarget_tryExpandTargetNames".} =
  let matcher = compileRegex(CommandTarget.getTargetRegex(9), true)
  if not matcher.valid:
    raiseAssert "regex_error"
  var m: RxMatch
  if not regexSearch(matcher, name, m):
    return
  let position = int(m.position(0))
  let trimmed = Util.stringTrim(m.str(name, 0)).len
  if m.size == 0 or not m.subs[0].matched or m.subs[0].first != m.begin or position + trimmed != name.len:
    return
  var groups: seq[string]
  for g in 0 ..< m.size:
    let sub = m.subs[g]
    groups.add(if sub.first < sub.second: name[sub.first ..< sub.second] else: "")
  let extraction = initCommandParserCommandExtraction(groups, cptTarget, m.str(name, 1))
  var token = jsonNull()
  CommandTarget.serializeToken(token, extraction)
  var parsed = jsonNull()
  if not CommandTarget.parse(origin.getLevel(), false, token, parsed).isSuccess():
    return
  let bag = newCommandPropertyBag()
  bag.set("target", parsed)
  var target = CommandTarget.getCommandTarget(origin, bag, "target")
  if target.getMatchCount() > 0:
    var it = target.begin()
    let last = target.`end`()
    while true:
      result.add MinecraftObjectLayer().getEntityName(`*`(it))
      it.incr()
      if not (it != last):
        break
