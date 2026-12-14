import api
import game/components/componentstypes
import ui/core/uicoretypes
import std/strutils

proc cloneToken(t: ExprToken): ExprToken =
  ExprToken(value: t.value, expression: t.expression, unk1c: t.unk1c,
    operatorType: t.operatorType, literalType: t.literalType, tokenType: t.tokenType)

proc deepCloneToken(t: ExprToken): ExprToken =
  result = cloneToken(t)
  for i in 0 ..< result.expression.len:
    result.expression[i] = deepCloneToken(result.expression[i])

proc createTokenFromUIDefVal(v: JsonValue): ExprToken =
  if isBool(v):
    newExprToken(asBool(v, false))
  elif isIntegral(v):
    newExprToken(asInt(v, 0))
  elif isNumeric(v):
    newExprToken(asFloat(v, 0.0'f32))
  elif isString(v):
    let s = asString(v, "")
    let tok = ExprToken(unk1c: true)
    if s.len != 0:
      tok.parseToken(s)
    tok
  else:
    newExprToken(v)

proc getPropertyValue(tok: ExprToken, bag: UIPropertyBag) =
  if bag == nil:
    tok.value = toJson(tok.asString())
    tok.tokenType = 1
    tok.literalType = 4
    tok.operatorType = 0
    return
  let name = tok.asString()
  var v: JsonValue
  if not isNull(bag.bag.json) and isObject(bag.bag.json):
    v = jsonGet(bag.bag.json, name)[]
  tok.value = v
  tok.expression = @[]
  tok.unk1c = true
  tok.operatorType = 0
  tok.literalType = 5
  tok.tokenType = 1

func precedence(op: int32): int32 =
  case op
  of 1, 2: 1
  of 3, 4, 5: 2
  of 6, 7: 3
  of 8, 9: 4
  else: 0

func isUnaryOp(op: int32): bool = op == 6 or op == 7 or op == 10

proc evaluate(self: UiExpression, bag: UIPropertyBag): JsonValue {.impl: "uiexpression_evaluate".} =
  var work: seq[ExprToken]
  for idx in 0 ..< self.tokens.len:
    var tok = cloneToken(self.tokens[idx])
    while tok.tokenType == 4:
      let sub = UiExpression(tokens: tok.expression, isStaticFlag: tok.unk1c)
      tok = createTokenFromUIDefVal(sub.evaluate(bag))
    if tok.tokenType == 5:
      getPropertyValue(tok, bag)
    work.add tok
    if tok.tokenType == 3:
      continue
    var unary = false
    if work.len == 2:
      unary = isUnaryOp(work[0].operatorType)
    elif work.len > 2:
      unary = isUnaryOp(work[^2].operatorType) and work[^3].tokenType == 3
    if unary:
      while true:
        let a = work[^1]
        let op = work[^2]
        if (work.len > 2 and work[^3].tokenType != 3) or not isUnaryOp(op.operatorType):
          break
        work.setLen(work.len - 2)
        case op.operatorType
        of 6:
          if a.literalType == 3: work.add newExprToken(asFloat(a.value, 0.0'f32))
          else: work.add newExprToken(asInt(a.value, 0))
        of 7:
          if a.literalType == 3: work.add newExprToken(-asFloat(a.value, 0.0'f32))
          else: work.add newExprToken(0'i32 -% asInt(a.value, 0))
        of 10:
          work.add newExprToken(not asBool(a.value, false))
        else: discard
        if work.len <= 1:
          break
    var nextOp = 0'i32
    if idx < self.tokens.len - 1:
      nextOp = self.tokens[idx + 1].operatorType
    if work.len > 1 and work[^2].operatorType != 0:
      let threshold = precedence(nextOp)
      if threshold <= precedence(work[^2].operatorType) and work.len > 2:
        while true:
          let r = work[^1]
          let op = work[^2]
          let l = work[^3]
          if precedence(op.operatorType) < threshold or op.tokenType != 3:
            break
          work.setLen(work.len - 3)
          let lStr = l.literalType == 4
          let rStr = r.literalType == 4
          let anyFloat = l.literalType == 3 or r.literalType == 3
          case op.operatorType
          of 1:
            work.add newExprToken(asBool(l.value, false) and asBool(r.value, false))
          of 2:
            work.add newExprToken(asBool(l.value, false) or asBool(r.value, false))
          of 3:
            if lStr and rStr:
              work.add newExprToken(cmp(l.asString(), r.asString()) > 0)
            elif not lStr and not rStr:
              let lf = asFloat(l.value, 0.0'f32)
              let rf = asFloat(r.value, 0.0'f32)
              work.add newExprToken(lf > rf)
            else:
              let lb = asBool(l.value, false)
              let rb = asBool(r.value, false)
              work.add newExprToken(lb and not rb)
          of 4:
            if lStr and rStr:
              work.add newExprToken(cmp(l.asString(), r.asString()) < 0)
            elif not lStr and not rStr:
              let lf = asFloat(l.value, 0.0'f32)
              let rf = asFloat(r.value, 0.0'f32)
              work.add newExprToken(not (lf >= rf))
            else:
              let lb = asBool(l.value, false)
              let rb = asBool(r.value, false)
              work.add newExprToken(rb and not lb)
          of 5:
            if lStr and rStr:
              work.add newExprToken(l.asString() == r.asString())
            elif not lStr and not rStr:
              if l.literalType == 1 or r.literalType == 1:
                let lb = asBool(l.value, false)
                let rb = asBool(r.value, false)
                work.add newExprToken(lb == rb)
              else:
                let lf = asFloat(l.value, 0.0'f32)
                let rf = asFloat(r.value, 0.0'f32)
                work.add newExprToken(zfEq(lf, rf))
            else:
              if asBool(l.value, false): work.add newExprToken(false)
              else: work.add newExprToken(not asBool(r.value, false))
          of 6:
            if lStr or rStr:
              let ls = l.asString()
              let rs = r.asString()
              work.add newExprToken(ls & rs)
            elif anyFloat:
              let lf = asFloat(l.value, 0.0'f32)
              let rf = asFloat(r.value, 0.0'f32)
              work.add newExprToken(lf + rf)
            else:
              let li = asInt(l.value, 0)
              let ri = asInt(r.value, 0)
              work.add newExprToken(ri +% li)
          of 7:
            if lStr:
              var ls = l.asString()
              let rs = r.asString()
              if rs.len != 0:
                var pos = ls.find(rs)
                while pos != -1:
                  ls.delete(pos .. pos + min(rs.len, ls.len - pos) - 1)
                  pos = ls.find(rs)
              work.add newExprToken(ls)
            elif rStr:
              work.add cloneToken(l)
            elif anyFloat:
              let lf = asFloat(l.value, 0.0'f32)
              let rf = asFloat(r.value, 0.0'f32)
              work.add newExprToken(lf - rf)
            else:
              let li = asInt(l.value, 0)
              let ri = asInt(r.value, 0)
              work.add newExprToken(li -% ri)
          of 8:
            if lStr:
              let ls = l.asString()
              let rs = r.asString()
              work.add newExprToken(Util.format(ls, [fmtArg(rs)]))
            elif rStr:
              work.add cloneToken(l)
            elif anyFloat:
              let lf = asFloat(l.value, 0.0'f32)
              let rf = asFloat(r.value, 0.0'f32)
              work.add newExprToken(lf * rf)
            else:
              let li = asInt(l.value, 0)
              let ri = asInt(r.value, 0)
              work.add newExprToken(ri *% li)
          of 9:
            if lStr:
              let ls = l.asString()
              let rs = r.asString()
              var count = 0'i32
              var pos = ls.find(rs)
              while pos != -1:
                inc count
                let next = pos + rs.len
                if ls.len <= next:
                  break
                pos = ls.find(rs, next)
              work.add newExprToken(count)
            elif rStr:
              if l.literalType == 3: work.add newExprToken(0.0'f32)
              else: work.add newExprToken(0'i32)
            else:
              let rf = asFloat(r.value, 0.0'f32)
              if zfEq(rf, 0.0'f32):
                work.add cloneToken(l)
              elif anyFloat:
                let lf = asFloat(l.value, 0.0'f32)
                let rf2 = asFloat(r.value, 0.0'f32)
                work.add newExprToken(lf / rf2)
              else:
                let li = asInt(l.value, 0)
                let ri = asInt(r.value, 0)
                work.add newExprToken(li div ri)
          else: discard
          if work.len <= 2:
            break
  if work.len == 1:
    let tok = cloneToken(work[0])
    if tok.tokenType == 5:
      getPropertyValue(tok, bag)
    case tok.literalType
    of 1: result = toJson(asBool(tok.value, false))
    of 3: result = toJson(float64(asFloat(tok.value, 0.0'f32)))
    of 4: result = toJson(tok.asString())
    of 5: result = tok.value
    else: result = toJson(asInt(tok.value, 0))

proc addToken(self: var UiExpression, token: ExprToken) {.impl: "uiexpression_addToken".} =
  self.tokens.add token
  if token.tokenType == 4:
    self.isStaticFlag = token.unk1c
  elif token.tokenType == 5:
    self.isStaticFlag = false

proc setStatic(self: var UiExpression, value: bool) {.impl: "uiexpression_setStatic".} = self.isStaticFlag = value

proc isStatic(self: UiExpression): bool {.impl: "uiexpression_isStatic".} = self.isStaticFlag

proc empty(self: UiExpression): bool {.impl: "uiexpression_empty".} = self.tokens.len == 0

proc getProperties(self: UiExpression): seq[string] {.impl: "uiexpression_getProperties".} =
  var stack = self.tokens
  while stack.len != 0:
    let tok = stack.pop()
    if tok.tokenType == 4:
      for child in tok.expression:
        stack.add child
    elif tok.tokenType == 5:
      result.add tok.asString()

proc updatePropertiesWithOverride(self: var UiExpression, name: string) {.impl: "uiexpression_updatePropertiesWithOverride".} =
  if name.len == 0:
    return
  for i in 0 ..< self.tokens.len:
    self.tokens[i] = deepCloneToken(self.tokens[i])
  var stack = self.tokens
  while stack.len != 0:
    let tok = stack.pop()
    if tok.tokenType == 4:
      for child in tok.expression:
        stack.add child
    elif tok.tokenType == 5:
      let parsed = ExprToken(unk1c: true)
      parsed.parseToken(name)
      tok.value = parsed.value
      tok.expression = parsed.expression
      tok.unk1c = parsed.unk1c
      tok.operatorType = parsed.operatorType
      tok.literalType = parsed.literalType
      tok.tokenType = parsed.tokenType
