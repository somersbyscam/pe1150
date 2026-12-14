import std/strutils

{.push raises: [].}

type
  RxOp = enum
    opAlt, opChar, opAny, opBracket, opBegin, opEnd, opLineBegin, opLineEnd, opWordBound,
    opLookahead, opDummy, opAccept

  RxBracket = object
    negate: bool
    chars: seq[char]
    ranges: seq[(char, char)]
    classes: uint16
    negClasses: seq[uint16]

  RxState = object
    op: RxOp
    next, alt: int32
    neg: bool
    ch: char
    sub: int32
    bracket: int32

  Regex* = object
    states: seq[RxState]
    brackets: seq[RxBracket]
    start: int32
    subCount*: int32
    quantCount: int32
    icase: bool
    valid*: bool

  RxSub* = object
    first*, second*: int32
    matched*: bool

  RxMatch* = object
    subs*: seq[RxSub]
    begin*: int32

  RxTok = enum
    tkOrdChar, tkAnyChar, tkSubBegin, tkSubNoGroupBegin, tkLookaheadBegin, tkSubEnd,
    tkBracketBegin, tkBracketNegBegin, tkBracketEnd, tkIntervalBegin, tkIntervalEnd,
    tkQuotedClass, tkCharClassName, tkComma, tkDupCount, tkOpt, tkOr, tkClosure0, tkClosure1,
    tkLineBegin, tkLineEnd, tkWordBound, tkBackref, tkHexNum, tkEof

  RxScanState = enum ssNormal, ssBracket, ssBrace

  RxSeq = object
    first, last: int32

  RxParser = object
    pattern: string
    pos: int
    scanState: RxScanState
    tok: RxTok
    value: string
    re: Regex
    stack: seq[RxSeq]
    parens: seq[int32]
    failed: bool

const
  ctUpper = 1'u16
  ctLower = 2'u16
  ctDigit = 4'u16
  ctSpace = 8'u16
  ctPunct = 16'u16
  ctXdigit = 32'u16
  ctUnder = 64'u16
  ctAlpha = ctUpper or ctLower
  ctAlnum = ctAlpha or ctDigit

func ctypeBits(c: char): uint16 =
  case c
  of 'A' .. 'F': ctUpper or ctXdigit
  of 'G' .. 'Z': ctUpper
  of 'a' .. 'f': ctLower or ctXdigit
  of 'g' .. 'z': ctLower
  of '0' .. '9': ctDigit or ctXdigit
  of ' ', '\t', '\n', '\v', '\f', '\r': ctSpace
  of '!' .. '/', ':' .. '@', '[' .. '`', '{' .. '~': ctPunct
  else: 0'u16

func isCtype(c: char, mask: uint16): bool =
  (ctypeBits(c) and mask) != 0 or ((mask and ctUnder) != 0 and c == '_')

func lowerC(c: char): char =
  if c in {'A' .. 'Z'}: char(ord(c) + 32) else: c

func lookupClass(name: string, icase: bool): uint16 =
  var lowered = ""
  for c in name:
    lowered.add lowerC(c)
  let mask = case lowered
    of "d", "digit": ctDigit
    of "w": ctAlnum or ctUnder
    of "s", "space": ctSpace
    of "alnum": ctAlnum
    of "alpha": ctAlpha
    of "lower": ctLower
    of "upper": ctUpper
    of "punct": ctPunct
    of "xdigit": ctXdigit
    else: 0'u16

  if icase and (mask and ctAlpha) != 0:
    return ctAlpha
  mask

proc fail(p: var RxParser) =
  p.failed = true
  p.tok = tkEof

proc eatEscape(p: var RxParser) =
  if p.pos >= p.pattern.len:
    p.fail()
    return
  let c = p.pattern[p.pos]
  inc p.pos
  var mapped = '\0'
  var found = true
  case c
  of '0': mapped = '\0'
  of 'b': mapped = '\b'
  of 'f': mapped = '\f'
  of 'n': mapped = '\n'
  of 'r': mapped = '\r'
  of 't': mapped = '\t'
  of 'v': mapped = '\v'
  else: found = false
  if found and (c != 'b' or p.scanState == ssBracket):
    p.tok = tkOrdChar
    p.value = $mapped
  elif c == 'b':
    p.tok = tkWordBound
    p.value = "p"
  elif c == 'B':
    p.tok = tkWordBound
    p.value = "n"
  elif c in {'d', 'D', 's', 'S', 'w', 'W'}:
    p.tok = tkQuotedClass
    p.value = $c
  elif c == 'c':
    if p.pos >= p.pattern.len:
      p.fail()
      return
    p.tok = tkOrdChar
    p.value = $p.pattern[p.pos]
    inc p.pos
  elif c == 'x' or c == 'u':
    p.value = ""
    for i in 0 ..< (if c == 'x': 2 else: 4):
      if p.pos >= p.pattern.len or (ctypeBits(p.pattern[p.pos]) and ctXdigit) == 0:
        p.fail()
        return
      p.value.add p.pattern[p.pos]
      inc p.pos
    p.tok = tkHexNum
  elif c in {'0' .. '9'}:
    p.value = $c
    while p.pos < p.pattern.len and p.pattern[p.pos] in {'0' .. '9'}:
      p.value.add p.pattern[p.pos]
      inc p.pos
    p.tok = tkBackref
  else:
    p.tok = tkOrdChar
    p.value = $c

proc advance(p: var RxParser) =
  if p.failed:
    return
  if p.pos >= p.pattern.len:
    p.tok = tkEof
    return
  case p.scanState
  of ssNormal:
    let c = p.pattern[p.pos]
    inc p.pos
    case c
    of '\\':
      p.eatEscape()
    of '(':
      if p.pos < p.pattern.len and p.pattern[p.pos] == '?':
        inc p.pos
        if p.pos >= p.pattern.len:
          p.fail()
        elif p.pattern[p.pos] == ':':
          inc p.pos
          p.tok = tkSubNoGroupBegin
        elif p.pattern[p.pos] == '=':
          inc p.pos
          p.tok = tkLookaheadBegin
          p.value = "p"
        elif p.pattern[p.pos] == '!':
          inc p.pos
          p.tok = tkLookaheadBegin
          p.value = "n"
        else:
          p.fail()
      else:
        p.tok = tkSubBegin
    of ')': p.tok = tkSubEnd
    of '[':
      p.scanState = ssBracket
      if p.pos < p.pattern.len and p.pattern[p.pos] == '^':
        p.tok = tkBracketNegBegin
        inc p.pos
      else:
        p.tok = tkBracketBegin
    of '{':
      p.scanState = ssBrace
      p.tok = tkIntervalBegin
    of '^': p.tok = tkLineBegin
    of '$': p.tok = tkLineEnd
    of '.': p.tok = tkAnyChar
    of '*': p.tok = tkClosure0
    of '+': p.tok = tkClosure1
    of '?': p.tok = tkOpt
    of '|': p.tok = tkOr
    else:
      p.tok = tkOrdChar
      p.value = $c
  of ssBracket:
    let c = p.pattern[p.pos]
    inc p.pos
    if c == '[':
      if p.pos < p.pattern.len and p.pattern[p.pos] == ':':
        inc p.pos
        let close = p.pattern.find(":]", p.pos)
        if close < 0:
          p.fail()
          return
        p.value = p.pattern[p.pos ..< close]
        p.pos = close + 2
        p.tok = tkCharClassName
      elif p.pos < p.pattern.len and p.pattern[p.pos] in {'.', '='}:
        p.fail()
      else:
        p.tok = tkOrdChar
        p.value = $c
    elif c == ']':
      p.tok = tkBracketEnd
      p.scanState = ssNormal
    elif c == '\\':
      p.eatEscape()
    else:
      p.tok = tkOrdChar
      p.value = $c
  of ssBrace:
    let c = p.pattern[p.pos]
    inc p.pos
    if c in {'0' .. '9'}:
      p.tok = tkDupCount
      p.value = $c
      while p.pos < p.pattern.len and p.pattern[p.pos] in {'0' .. '9'}:
        p.value.add p.pattern[p.pos]
        inc p.pos
    elif c == ',':
      p.tok = tkComma
    elif c == '}':
      p.scanState = ssNormal
      p.tok = tkIntervalEnd
    else:
      p.fail()

proc matchToken(p: var RxParser, t: RxTok, value: var string): bool =
  if not p.failed and p.tok == t:
    value = p.value
    p.advance()
    return true
  false

proc matchToken(p: var RxParser, t: RxTok): bool =
  var ignored: string
  p.matchToken(t, ignored)

proc insert(p: var RxParser, s: RxState): int32 =
  p.re.states.add s
  int32(p.re.states.len - 1)

proc state(op: RxOp): RxState = RxState(op: op, next: -1, alt: -1, sub: -1, bracket: -1)

proc insertDummy(p: var RxParser): int32 = p.insert(state(opDummy))

proc insertAlt(p: var RxParser, next, alt: int32, neg: bool): int32 =
  inc p.re.quantCount
  var s = state(opAlt)
  s.next = next
  s.alt = alt
  s.neg = neg
  p.insert(s)

proc single(id: int32): RxSeq = RxSeq(first: id, last: id)

proc append(p: var RxParser, s: var RxSeq, id: int32) =
  p.re.states[s.last].next = id
  s.last = id

proc append(p: var RxParser, s: var RxSeq, other: RxSeq) =
  p.re.states[s.last].next = other.first
  s.last = other.last

proc pop(p: var RxParser): RxSeq =
  if p.stack.len == 0:
    p.fail()
    return single(p.insertDummy())
  p.stack.pop()

proc clone(p: var RxParser, s: RxSeq): RxSeq =
  var map = newSeq[int32](p.re.states.len)
  for i in 0 ..< map.len:
    map[i] = -1
  var work = @[s.first]
  while work.len != 0:
    let u = work.pop()
    let dup = p.re.states[u]
    p.re.states.add dup
    map[u] = int32(p.re.states.len - 1)
    if u == s.last:
      continue
    if dup.next != -1 and map[dup.next] == -1:
      work.add dup.next
    if dup.op in {opAlt, opLookahead} and dup.alt != -1 and map[dup.alt] == -1:
      work.add dup.alt
  for v in map:
    if v == -1:
      continue
    if p.re.states[v].next != -1 and p.re.states[v].next < int32(map.len):
      p.re.states[v].next = map[p.re.states[v].next]
    if p.re.states[v].op in {opAlt, opLookahead} and p.re.states[v].alt != -1 and
        p.re.states[v].alt < int32(map.len):
      p.re.states[v].alt = map[p.re.states[v].alt]
  RxSeq(first: map[s.first], last: map[s.last])

proc disjunction(p: var RxParser)

proc tryChar(p: var RxParser, c: var char): bool =
  var value: string
  if p.matchToken(tkHexNum, value):
    var n = 0
    for d in value:
      n = n * 16 + (if d in {'0' .. '9'}: ord(d) - 48 elif d in {'a' .. 'f'}: ord(d) - 87 else: ord(d) - 55)
    c = char(n and 0xff)
    return true
  if p.matchToken(tkOrdChar, value):
    c = value[0]
    return true
  false

proc addChar(p: RxParser, b: var RxBracket, c: char) =
  b.chars.add(if p.re.icase: lowerC(c) else: c)

proc addClass(p: var RxParser, b: var RxBracket, name: string, neg: bool) =
  let mask = lookupClass(name, p.re.icase)
  if mask == 0:
    p.fail()
  elif not neg:
    b.classes = b.classes or mask
  else:
    b.negClasses.add mask

proc expressionTerm(p: var RxParser, b: var RxBracket) =
  var value: string
  var c, second: char
  if p.matchToken(tkCharClassName, value):
    p.addClass(b, value, false)
  elif p.tryChar(c):
    if p.tryChar(second):
      if second == '-':
        var high: char
        if p.tryChar(high):

          b.ranges.add((c, high))
          return
        if p.tok != tkBracketEnd:
          p.fail()
          return
      p.addChar(b, second)
    p.addChar(b, c)
  elif p.matchToken(tkQuotedClass, value):
    p.addClass(b, value, value[0] in {'A' .. 'Z'})
  else:
    p.fail()

proc pushBracket(p: var RxParser, b: RxBracket) =
  p.re.brackets.add b
  var s = state(opBracket)
  s.bracket = int32(p.re.brackets.len - 1)
  p.stack.add single(p.insert(s))

proc bracketExpression(p: var RxParser): bool =
  let neg = p.matchToken(tkBracketNegBegin)
  if not (neg or p.matchToken(tkBracketBegin)):
    return false
  var b = RxBracket(negate: neg)
  while not p.matchToken(tkBracketEnd):
    if p.failed or p.tok == tkEof:
      p.fail()
      return true
    p.expressionTerm(b)
  p.pushBracket(b)
  true

proc assertion(p: var RxParser): bool =
  var value: string
  if p.matchToken(tkLineBegin):
    p.stack.add single(p.insert(state(opLineBegin)))
  elif p.matchToken(tkLineEnd):
    p.stack.add single(p.insert(state(opLineEnd)))
  elif p.matchToken(tkWordBound, value):
    var s = state(opWordBound)
    s.neg = value[0] == 'n'
    p.stack.add single(p.insert(s))
  elif p.matchToken(tkLookaheadBegin, value):
    let neg = value[0] == 'n'
    p.disjunction()
    if not p.matchToken(tkSubEnd):
      p.fail()
      return true
    var inner = p.pop()
    p.append(inner, p.insert(state(opAccept)))
    var s = state(opLookahead)
    s.alt = inner.first
    s.neg = neg
    p.stack.add single(p.insert(s))
  else:
    return false
  true

proc atom(p: var RxParser): bool =
  var value: string
  var c: char
  if p.matchToken(tkAnyChar):
    p.stack.add single(p.insert(state(opAny)))
  elif p.tryChar(c):
    var s = state(opChar)
    s.ch = if p.re.icase: lowerC(c) else: c
    p.stack.add single(p.insert(s))
  elif p.matchToken(tkBackref):
    p.fail()
  elif p.matchToken(tkQuotedClass, value):
    var b = RxBracket(negate: value[0] in {'A' .. 'Z'})
    p.addClass(b, value, false)
    p.pushBracket(b)
  elif p.matchToken(tkSubNoGroupBegin):
    var r = single(p.insertDummy())
    p.disjunction()
    if not p.matchToken(tkSubEnd):
      p.fail()
      return true
    p.append(r, p.pop())
    p.stack.add r
  elif p.matchToken(tkSubBegin):
    var s = state(opBegin)
    s.sub = p.re.subCount
    inc p.re.subCount
    p.parens.add s.sub
    var r = single(p.insert(s))
    p.disjunction()
    if not p.matchToken(tkSubEnd):
      p.fail()
      return true
    p.append(r, p.pop())
    var e = state(opEnd)
    e.sub = p.parens.pop()
    p.append(r, p.insert(e))
    p.stack.add r
  else:
    return p.bracketExpression()
  true

proc quantifier(p: var RxParser): bool =
  var value: string
  var neg = true
  template init() =
    if p.stack.len == 0:
      p.fail()
      return false
    neg = neg and p.matchToken(tkOpt)
  if p.matchToken(tkClosure0):
    init()
    var e = p.pop()
    let r = single(p.insertAlt(-1, e.first, neg))
    p.append(e, r)
    p.stack.add r
  elif p.matchToken(tkClosure1):
    init()
    var e = p.pop()
    p.append(e, p.insertAlt(-1, e.first, neg))
    p.stack.add e
  elif p.matchToken(tkOpt):
    init()
    var e = p.pop()
    let done = p.insertDummy()
    var r = single(p.insertAlt(-1, e.first, neg))
    p.append(e, done)
    p.append(r, done)
    p.stack.add r
  elif p.matchToken(tkIntervalBegin):
    if p.stack.len == 0:
      p.fail()
      return false
    if not p.matchToken(tkDupCount, value):
      p.fail()
      return false
    let r = p.pop()
    var e = single(p.insertDummy())
    var minRep = 0
    for d in value:
      minRep = minRep * 10 + (ord(d) - 48)
    var infinite = false
    var n = 0
    if p.matchToken(tkComma):
      if p.matchToken(tkDupCount, value):
        for d in value:
          n = n * 10 + (ord(d) - 48)
        n -= minRep
      else:
        infinite = true
    if not p.matchToken(tkIntervalEnd):
      p.fail()
      return false
    neg = neg and p.matchToken(tkOpt)
    if minRep > 1000 or n > 1000:
      p.fail()
      return false
    for i in 0 ..< minRep:
      p.append(e, p.clone(r))
    if infinite:
      var tmp = p.clone(r)
      let s = single(p.insertAlt(-1, tmp.first, neg))
      p.append(tmp, s)
      p.append(e, s)
    else:
      if n < 0:
        p.fail()
        return false
      let done = p.insertDummy()
      var alts: seq[int32]
      for i in 0 ..< n:
        let tmp = p.clone(r)
        let a = p.insertAlt(tmp.first, done, neg)
        alts.add a
        p.append(e, RxSeq(first: a, last: tmp.last))
      p.append(e, done)
      for a in alts:
        swap(p.re.states[a].next, p.re.states[a].alt)
    p.stack.add e
  else:
    return false
  true

proc term(p: var RxParser): bool =
  if p.assertion():
    return true
  if p.atom():
    while not p.failed and p.quantifier():
      discard
    return true
  false

proc alternative(p: var RxParser) =
  if p.failed:
    return
  if p.term():
    var re = p.pop()
    p.alternative()
    p.append(re, p.pop())
    p.stack.add re
  else:
    p.stack.add single(p.insertDummy())

proc disjunction(p: var RxParser) =
  p.alternative()
  while not p.failed and p.matchToken(tkOr):
    var left = p.pop()
    p.alternative()
    var right = p.pop()
    let done = p.insertDummy()
    p.append(left, done)
    p.append(right, done)

    p.stack.add RxSeq(first: p.insertAlt(left.first, right.first, false), last: done)

proc compileRegex*(pattern: string, icase = false): Regex =
  var p = RxParser(pattern: pattern)
  p.re.icase = icase
  p.re.subCount = 1
  var s = state(opBegin)
  s.sub = 0
  var whole = single(p.insert(s))
  p.advance()
  p.disjunction()
  if p.tok != tkEof:
    p.fail()
  if not p.failed:
    p.append(whole, p.pop())
    var e = state(opEnd)
    e.sub = 0
    p.append(whole, p.insert(e))
    p.append(whole, p.insert(state(opAccept)))
    p.re.start = whole.first
    p.re.valid = true

    for i in 0 ..< p.re.states.len:
      template s: untyped = p.re.states[i]
      while s.next >= 0 and p.re.states[s.next].op == opDummy:
        s.next = p.re.states[s.next].next
      if s.op in {opAlt, opLookahead}:
        while s.alt >= 0 and p.re.states[s.alt].op == opDummy:
          s.alt = p.re.states[s.alt].next
  result = p.re
  result.valid = not p.failed

type
  RxTask = object
    state: int32
    res: seq[RxSub]

  RxExec = object
    re: ptr Regex
    text: ptr string
    begin, last: int32
    cur: int32
    matchMode: bool
    notNull: bool
    prevAvail: bool
    hasSol: bool
    res: seq[RxSub]
    results: seq[RxSub]
    visited: seq[bool]
    queue: seq[RxTask]
    budget: int

const rxBudget = 4_000_000

func isWord(c: char): bool = isCtype(c, ctAlnum or ctUnder)

func backtracks(re: Regex): bool = re.quantCount <= 1

proc bracketMatches(re: Regex, b: RxBracket, c: char): bool =
  var hit = false
  let translated = if re.icase: lowerC(c) else: c
  if translated in b.chars:
    hit = true
  else:
    for r in b.ranges:
      if r[0] <= c and c <= r[1]:
        hit = true
        break
    if not hit:
      if isCtype(c, b.classes):
        hit = true
      else:
        for mask in b.negClasses:
          if not isCtype(c, mask):
            hit = true
            break
  hit != b.negate

proc consumes(x: RxExec, s: RxState): bool =
  if x.cur == x.last:
    return false
  let c = x.text[][x.cur]
  case s.op
  of opChar: (if x.re.icase: lowerC(c) else: c) == s.ch
  of opAny: c notin {'\n', '\r'}
  of opBracket: bracketMatches(x.re[], x.re.brackets[s.bracket], c)
  else: false

proc wordBoundary(x: RxExec): bool =
  var left = false
  if x.cur != x.begin or x.prevAvail:
    left = isWord(x.text[][x.cur - 1])
  let right = x.cur != x.last and isWord(x.text[][x.cur])
  left != right

proc mainLoop(x: var RxExec, start: int32): bool

proc lookahead(x: var RxExec, start: int32): bool =
  var sub = RxExec(re: x.re, text: x.text, begin: x.cur, last: x.last, cur: x.cur,
    matchMode: false, notNull: x.notNull, prevAvail: x.prevAvail, budget: x.budget)
  sub.results = newSeq[RxSub](x.res.len)
  let found = sub.mainLoop(start)
  x.budget = sub.budget
  if found:

    for i in 0 ..< sub.results.len:
      if sub.results[i].matched:
        x.res[i] = sub.results[i]
    return true
  false

proc step(x: var RxExec, i: int32) =
  if i < 0 or x.budget <= 0:
    return
  dec x.budget
  let dfsMode = x.re[].backtracks
  if not dfsMode:
    if x.visited[i]:
      return
    x.visited[i] = true
  let s = x.re.states[i]
  case s.op
  of opAlt:
    if dfsMode:
      if not s.neg:
        x.step(s.alt)
        if not x.hasSol:
          x.step(s.next)
      else:
        x.step(s.next)
        if not x.hasSol:
          x.step(s.alt)
    elif not s.neg:
      x.step(s.alt)
      x.step(s.next)
    elif not x.hasSol:
      x.step(s.next)
      if not x.hasSol:
        x.step(s.alt)
  of opBegin:
    if not x.res[s.sub].matched or x.res[s.sub].first != x.cur:
      let back = x.res[s.sub].first
      x.res[s.sub].first = x.cur
      x.step(s.next)
      x.res[s.sub].first = back
  of opEnd:
    if x.res[s.sub].second != x.cur or not x.res[s.sub].matched:
      let back = x.res[s.sub]
      x.res[s.sub].second = x.cur
      x.res[s.sub].matched = true
      x.step(s.next)
      x.res[s.sub] = back
    else:
      x.step(s.next)
  of opLineBegin:
    if x.cur == x.begin and not x.prevAvail:
      x.step(s.next)
  of opLineEnd:
    if x.cur == x.last:
      x.step(s.next)
  of opWordBound:
    if x.wordBoundary() == (not s.neg):
      x.step(s.next)
  of opLookahead:
    if x.lookahead(s.alt) == (not s.neg):
      x.step(s.next)
  of opChar, opAny, opBracket:
    if x.consumes(s):
      if dfsMode:
        inc x.cur
        x.step(s.next)
        dec x.cur
      else:
        x.queue.add RxTask(state: s.next, res: x.res)
  of opDummy:
    discard
  of opAccept:
    if dfsMode:
      x.hasSol = if x.matchMode: x.cur == x.last else: true
      if x.cur == x.begin and x.notNull:
        x.hasSol = false
      if x.hasSol:
        x.results = x.res
    elif not (x.cur == x.begin and x.notNull):
      if (not x.matchMode or x.cur == x.last) and not x.hasSol:
        x.hasSol = true
        x.results = x.res

proc mainLoop(x: var RxExec, start: int32): bool =
  if x.re[].backtracks:
    x.hasSol = false
    x.res = x.results
    x.step(start)
    return x.hasSol
  x.visited = newSeq[bool](x.re.states.len)
  x.queue.setLen(0)
  x.queue.add RxTask(state: start, res: x.results)
  var found = false
  while true:
    x.hasSol = false
    if x.queue.len == 0:
      break
    for i in 0 ..< x.visited.len:
      x.visited[i] = false
    var old: seq[RxTask]
    swap(old, x.queue)
    for task in old.mitems:
      x.res = move(task.res)
      x.step(task.state)
    if not x.matchMode:
      found = found or x.hasSol
    if x.cur == x.last:
      break
    inc x.cur
  if x.matchMode:
    found = x.hasSol
  found

proc finish(x: RxExec, m: var RxMatch, prefixFirst: int32) =
  m.subs = x.results
  m.begin = x.begin
  let whole = m.subs[0]
  m.subs.add RxSub(first: prefixFirst, second: whole.first, matched: prefixFirst != whole.first)
  m.subs.add RxSub(first: whole.second, second: x.last, matched: whole.second != x.last)

proc searchFrom(re: Regex, text: string, first: int32, notNull, continuous, prevAvail: bool,
                matchMode: bool, m: var RxMatch): bool =

  m = RxMatch()
  if not re.valid:
    return false
  var x = RxExec(re: unsafeAddr re, text: unsafeAddr text, begin: first, last: int32(text.len),
    matchMode: matchMode, notNull: notNull, prevAvail: prevAvail, budget: rxBudget)
  var start = first
  while true:
    x.cur = start
    x.results = newSeq[RxSub](re.subCount)
    if x.mainLoop(re.start):
      x.finish(m, first)
      return true
    if matchMode or continuous or start == x.last or x.budget <= 0:
      break
    inc start
  m.subs = newSeq[RxSub](re.subCount + 2)
  m.begin = first
  false

proc regexSearch*(re: Regex, text: string, m: var RxMatch): bool =
  searchFrom(re, text, 0, false, false, false, false, m)

proc regexMatch*(re: Regex, text: string, m: var RxMatch): bool =
  searchFrom(re, text, 0, false, false, false, true, m)

func size*(m: RxMatch): int = max(m.subs.len - 2, 0)

func str*(m: RxMatch, text: string, i: int): string =
  if i >= 0 and i < m.size and m.subs[i].matched:
    result = text[m.subs[i].first ..< m.subs[i].second]

func matched*(m: RxMatch, i: int): bool = i >= 0 and i < m.size and m.subs[i].matched

func position*(m: RxMatch, i: int): int32 =
  if m.matched(i): m.subs[i].first - m.begin else: -1

proc format(m: RxMatch, text: string, fmt: string, dest: var string) =
  var i = 0
  while true:
    let next = fmt.find('$', i)
    if next < 0:
      break
    dest.add fmt[i ..< next]
    var j = next + 1
    if j == fmt.len:
      dest.add '$'
    elif fmt[j] == '$':
      dest.add '$'
      inc j
    elif fmt[j] == '&':
      dest.add m.str(text, 0)
      inc j
    elif fmt[j] == '`':
      let prefix = m.subs[m.subs.len - 2]
      if prefix.matched:
        dest.add text[prefix.first ..< prefix.second]
      inc j
    elif fmt[j] == '\'':
      let suffix = m.subs[m.subs.len - 1]
      if suffix.matched:
        dest.add text[suffix.first ..< suffix.second]
      inc j
    elif fmt[j] in {'0' .. '9'}:
      var num = ord(fmt[j]) - 48
      inc j
      if j != fmt.len and fmt[j] in {'0' .. '9'}:
        num = num * 10 + (ord(fmt[j]) - 48)
        inc j
      if num < m.size:
        dest.add m.str(text, num)
    else:
      dest.add '$'
    i = j
  dest.add fmt[i .. ^1]

proc regexReplace*(text: string, re: Regex, fmt: string): string =
  var m: RxMatch
  if not searchFrom(re, text, 0, false, false, false, false, m):
    return text
  var prevAvail = false
  var suffix: RxSub
  while true:
    let whole = m.subs[0]
    let prefix = m.subs[m.subs.len - 2]
    result.add text[prefix.first ..< prefix.second]
    m.format(text, fmt, result)
    suffix = m.subs[m.subs.len - 1]

    var start = whole.second
    let prefixFirst = whole.second
    var found = false
    if whole.first == whole.second:
      if start == int32(text.len):
        break
      if searchFrom(re, text, start, true, true, prevAvail, false, m):
        found = true
      else:
        inc start
    if not found:
      prevAvail = true
      found = searchFrom(re, text, start, false, false, true, false, m)
    if not found:
      break
    m.subs[m.subs.len - 2] = RxSub(first: prefixFirst, second: m.subs[0].first,
      matched: prefixFirst != m.subs[0].first)
  result.add text[suffix.first ..< suffix.second]
