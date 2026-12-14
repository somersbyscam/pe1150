import api
import game/components/componentstypes
import ui/core/uicoretypes

proc tokenFromText(text: string): ExprToken =
  result = ExprToken(unk1c: true)
  if text.len != 0:
    result.parseToken(text)

proc createTokenFromUIDefVal(v: JsonValue): ExprToken =
  if isBool(v):
    newExprToken(asBool(v, false))
  elif isIntegral(v):
    newExprToken(asInt(v, 0))
  elif isNumeric(v):
    newExprToken(asFloat(v, 0.0'f32))
  elif isString(v):
    tokenFromText(asString(v, ""))
  else:
    newExprToken(v)

proc makeToken(text: string, variables: var seq[ptr JsonValue], def: JsonValue): ExprToken =
  if text.len != 0 and text[0] == '$':
    createTokenFromUIDefVal(UIEval.evalVariable(text, variables, def)[])
  else:
    tokenFromText(text)

proc pushToken(e: var UiExpression, tok: ExprToken) =
  e.tokens.add tok
  if tok.tokenType == 4:
    e.isStaticFlag = tok.unk1c
  elif tok.tokenType == 5:
    e.isStaticFlag = false

func isOperatorChar(c: char): bool = c in {'*', '+', '-', '/', '<', '=', '>'}

proc evalVariable(T: typedesc[UIEval], name: string, variables: var seq[ptr JsonValue], def: JsonValue): ptr JsonValue {.impl: "uieval_evalVariable".} =
  result = jsonNullPtr()
  if name.len != 0 and name[0] == '$':
    result = jsonGet(def, name)
    if isNull(result[]):
      for i in countdown(variables.len - 1, 0):
        result = jsonGet(variables[i][], name)
        if not isNull(result[]):
          return
      let fallback = name & "|default"
      result = jsonGet(def, fallback)
      if isNull(result[]):
        for i in countdown(variables.len - 1, 0):
          result = jsonGet(variables[i][], fallback)
          if not isNull(result[]):
            return
        result = jsonNullPtr()

proc evalExpression(T: typedesc[UIEval], expression: string, variables: var seq[ptr JsonValue], def: JsonValue): UiExpression {.impl: "uieval_evalExpression".} =
  var stack = @[UiExpression(isStaticFlag: true)]
  let n = expression.len
  template at(k: int): char =
    (if k >= 0 and k < n: expression[k] else: '\0')
  if n > 0:
    var i = 0
    var j = 0
    while true:
      let c = at(i)
      var next: int
      var tokenStart: int
      if i == j:
        if c == '(' or c == ' ':
          if at(j) == '(':
            stack.add UiExpression(isStaticFlag: true)
          inc j
          next = j
        else:
          next = j + 1
        tokenStart = j
      else:
        var step = 1
        if c == '\'' or c == '"':
          inc j
          step = 0
        if not isOperatorChar(c) and at(j) notin {' ', '$', '(', ')'} and not isOperatorChar(at(j)):
          next = j + step
          tokenStart = i
        else:
          pushToken(stack[^1], makeToken(expression.substr(i, j - 1), variables, def))
          if at(j) == ')':
            let closed = stack.pop()
            let group = ExprToken(expression: closed.tokens, unk1c: closed.isStaticFlag, tokenType: 4)
            pushToken(stack[^1], group)
            inc j
          next = j
          tokenStart = j
      if at(next) == '\0' and at(next - 1) != ')':
        pushToken(stack[^1], makeToken(expression.substr(tokenStart, next - 1), variables, def))
        break
      i = tokenStart
      j = next
      if next >= n:
        break
  result = stack[^1]
