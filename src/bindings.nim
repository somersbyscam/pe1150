import std/macros

type
  Unk* = object
  Raw*[N: static int] = array[N, byte]

var stubHits*: int

proc stubHit*(key: string) {.raises: [].} =
  inc stubHits
  when not defined(nbSoftStubs):
    try:
      stderr.writeLine("not ported: " & key)
    except CatchableError:
      discard
    quit(70)

template stub*() {.dirty.} = stubHit(nbKey)
template todo*() {.dirty.} = stubHit(nbKey)

macro staticinit*(order: static int, body: untyped): untyped =
  let name = ident("nbsi_" & $order)
  result = newProc(name, body = body)
  result.addPragma(newColonExpr(ident"exportc", newLit("nbsi_" & $order)))
  result.addPragma(newColonExpr(ident"raises", newTree(nnkBracket)))

macro impl*(key: static string, p: untyped): untyped =
  result = p
  var kept = newTree(nnkFormalParams, p.params[0])
  for i in 1 ..< p.params.len:
    let paramType = p.params[i][^2]
    if paramType.kind == nnkBracketExpr and paramType[0].eqIdent("typedesc"):
      continue
    kept.add p.params[i]
  result.params = kept
  result.name = ident("nbi_" & key)
  result.addPragma(newColonExpr(ident"exportc", newLit("nb_" & key)))
  result.addPragma(newColonExpr(ident"raises", newTree(nnkBracket)))
  let bindingKey = newTree(nnkConstSection,
    newTree(nnkConstDef, ident"nbKey", newEmptyNode(), newLit(key)))
  result.body = newStmtList(bindingKey, p.body)
