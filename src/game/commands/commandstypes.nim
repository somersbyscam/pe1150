import api
import std/parseutils
import game/components/componentstypes
import core/util/jsontext

const
  mcFailedToParseCommand* = MCRESULT(success: false, category: 0, code: 0)
  mcCommandNotFound* = MCRESULT(success: false, category: 0, code: 1)
  mcNotEnoughPermissions* = MCRESULT(success: false, category: 0, code: 2)
  mcCommandVersionMismatch* = MCRESULT(success: false, category: 0, code: 3)
  mcInvalidOverloadSyntax* = MCRESULT(success: false, category: 0, code: 4)
  mcInvalidCommandContext* = MCRESULT(success: false, category: 0, code: 5)
  mcInvalidCommandCall* = MCRESULT(success: false, category: 0, code: 6)
  mcCommandsDisabled* = MCRESULT(success: false, category: 0, code: 7)
  mcNoChatPermissions* = MCRESULT(success: false, category: 0, code: 8)
  mcNoTargetsFound* = MCRESULT(success: false, category: 0, code: 9)
  mcChatMuted* = MCRESULT(success: false, category: 0, code: 10)
  mcExpectedRequestMsg* = MCRESULT(success: false, category: 1, code: 0)
  mcMalformedRequest* = MCRESULT(success: false, category: 1, code: 1)
  mcVersionMismatch* = MCRESULT(success: false, category: 1, code: 2)
  mcTooManyPendingRequests* = MCRESULT(success: false, category: 1, code: 3)
  mcMustSpecifyVersion* = MCRESULT(success: false, category: 1, code: 4)
  mcEncryptionRequired* = MCRESULT(success: false, category: 1, code: 5)
  mcExecutionFail* = MCRESULT(success: false, category: 2, code: 0)
  mcCommandStepFail* = MCRESULT(success: false, category: 2, code: 1)
  mcAllTargetsWillFail* = MCRESULT(success: false, category: 2, code: 2)
  mcFailWithoutFailMsg* = MCRESULT(success: false, category: 2, code: 3)
  mcSuccess* = MCRESULT(success: true, category: 0, code: 0)
  mcCommandStepDone* = MCRESULT(success: true, category: 2, code: 1)
  mcCommandExecIncomplete* = MCRESULT(success: true, category: 2, code: 2)
  mcCommandRequestInitiated* = MCRESULT(success: true, category: 2, code: 3)
  mcNewCommandVersionAvailable* = MCRESULT(success: true, category: 2, code: 4)

const
  emptyGuid* = "00000000-0000-0000-0000-000000000000"
  abilityMuted* = "mute"
  ruleGlobalMute* = "globalmute"
  ruleSendCommandFeedback* = "sendcommandfeedback"
  ruleCommandBlockOutput* = "commandblockoutput"

proc jsonToRelativeRotation*(v: JsonValue): RelativeRotation =
  if v.isObject() and v["rotation"].isNumeric():
    result = RelativeRotation(rotation: v["rotation"].asFloat(0), relative: v["relative"].asBool(false))

proc jsonToRelativeBlockPos*(v: JsonValue): RelativeBlockPos =
  initRelativeBlockPos(v["x"].asInt(0), v["xrelative"].asBool(false), v["y"].asInt(0), v["yrelative"].asBool(false), v["z"].asInt(0), v["zrelative"].asBool(false))

func cAtoi*(s: string): int32 =
  var i = 0
  while i < s.len and s[i] in {' ', '\t', '\n', '\v', '\f', '\r'}:
    inc i
  var neg = false
  if i < s.len and s[i] in {'+', '-'}:
    neg = s[i] == '-'
    inc i
  var acc = 0'i64
  while i < s.len and s[i] in {'0' .. '9'}:
    acc = acc * 10 + int64(ord(s[i]) - ord('0'))
    if acc > 2147483648'i64:
      acc = 2147483648'i64
    inc i
  if neg:
    acc = -acc
  if acc > 2147483647'i64:
    acc = 2147483647'i64
  int32(acc)

func cStrtod*(s: string): float64 =
  var i = 0
  while i < s.len and s[i] in {' ', '\t', '\n', '\v', '\f', '\r'}:
    inc i
  let start = i
  if i < s.len and s[i] in {'+', '-'}:
    inc i
  var digits = 0
  while i < s.len and s[i] in {'0' .. '9'}:
    inc i
    inc digits
  if i < s.len and s[i] == '.':
    inc i
    while i < s.len and s[i] in {'0' .. '9'}:
      inc i
      inc digits
  if digits == 0:
    return 0
  if i < s.len and s[i] in {'e', 'E'}:
    var j = i + 1
    if j < s.len and s[j] in {'+', '-'}:
      inc j
    if j < s.len and s[j] in {'0' .. '9'}:
      while j < s.len and s[j] in {'0' .. '9'}:
        inc j
      i = j
  var value = 0.0
  if parseFloat(s[start ..< i], value) == 0:
    return 0
  value

proc parseJsonText*(text: string, dest: var JsonValue): bool {.raises: [].} =
  jsonParse(text, dest, true)

proc statusCodeIn(json: JsonValue, fallback: int32): int32 =
  result = fallback
  if not json.isNull() and json.isObject():
    let status = json["statusCode"]
    if status.isInt() or status.isUInt():
      result = status.asInt(0)

proc outputStatus*(output: CommandPropertyBag): MCRESULT =
  initMCRESULT(statusCodeIn(output.bag.json, mcSuccess.getFullCode()))
