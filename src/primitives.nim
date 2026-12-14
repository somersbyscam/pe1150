{.experimental: "dotOperators".}

import std/hashes
import simdmath
export simdmath

type
  SortedMap*[K, V] = object

    ks: seq[K]
    vs: seq[V]

  SortedSet*[K] = object

    ks: seq[K]

  SortedMultiMap*[K, V] = object

    ks: seq[K]
    vs: seq[V]

  SortedMultiSet*[K] = object

    ks: seq[K]

  HashNode[K, V] = ref object
    next: int32
    hash: uint32
    key: K
    val: V

  HashMap*[K, V] = object

    nodes: seq[HashNode[K, V]]
    free: seq[int32]
    buckets: seq[int32]
    head: int32
    count: int32
    nextResize: uint32

  NoVal = object

  HashSetStd*[K] = object

    t: HashMap[K, NoVal]

  Unowned*[T] = object

    p {.cursor.}: T

  WeakCtl {.acyclic.} = ref object
    target: pointer
    busy: uint8

  WeakAnchor* = object

    ctl: WeakCtl

  WeakRef*[T] = object

    ctl: WeakCtl

  ListLink* = object

    owner*: pointer

  ReleaseLink* = object

    owner*: pointer
    release*: proc (owner: pointer) {.nimcall, raises: [], gcsafe.}

const
  beforeBegin = -1'i32

  fastBuckets = [2'u32, 2, 2, 3, 5, 5, 7, 7, 11, 11, 11, 11]

  primeList = [
    2'u32, 3, 5, 7, 11, 13, 17, 19, 23, 29,
    31, 37, 41, 43, 47, 53, 59, 61, 67, 71,
    73, 79, 83, 89, 97, 103, 109, 113, 127, 137,
    139, 149, 157, 167, 179, 193, 199, 211, 227, 241,
    257, 277, 293, 313, 337, 359, 383, 409, 439, 467,
    503, 541, 577, 619, 661, 709, 761, 823, 887, 953,
    1031, 1109, 1193, 1289, 1381, 1493, 1613, 1741, 1879, 2029,
    2179, 2357, 2549, 2753, 2971, 3209, 3469, 3739, 4027, 4349,
    4703, 5087, 5503, 5953, 6427, 6949, 7517, 8123, 8783, 9497,
    10273, 11113, 12011, 12983, 14033, 15173, 16411, 17749, 19183, 20753,
    22447, 24281, 26267, 28411, 30727, 33223, 35933, 38873, 42043, 45481,
    49201, 53201, 57557, 62233, 67307, 72817, 78779, 85229, 92203, 99733,
    107897, 116731, 126271, 136607, 147793, 159871, 172933, 187091, 202409, 218971,
    236897, 256279, 277261, 299951, 324503, 351061, 379787, 410857, 444487, 480881,
    520241, 562841, 608903, 658753, 712697, 771049, 834181, 902483, 976369, 1056323,
    1142821, 1236397, 1337629, 1447153, 1565659, 1693859, 1832561, 1982627, 2144977, 2320627,
    2510653, 2716249, 2938679, 3179303, 3439651, 3721303, 4026031, 4355707, 4712381, 5098259,
    5515729, 5967347, 6456007, 6984629, 7556579, 8175383, 8844859, 9569143, 10352717, 11200489,
    12117689, 13109983, 14183539, 15345007, 16601593, 17961079, 19431899, 21023161, 22744717, 24607243,
    26622317, 28802401, 31160981, 33712729, 36473443, 39460231, 42691603, 46187573, 49969847, 54061849,
    58488943, 63278561, 68460391, 74066549, 80131819, 86693767, 93793069, 101473717, 109783337, 118773397,
    128499677, 139022417, 150406843, 162723577, 176048909, 190465427, 206062531, 222936881, 241193053, 260944219,
    282312799, 305431229, 330442829, 357502601, 386778277, 418451333, 452718089, 489790921, 529899637, 573292817,
    620239453, 671030513, 725980837, 785430967, 849749479, 919334987, 994618837, 1076067617, 1164186217, 1259520799,
    1362662261, 1474249943, 1594975441, 1725587117, 1866894511, 2019773507, 2185171673'u32, 2364114217'u32,
    2557710269'u32, 2767159799'u32, 2993761039'u32, 3238918481'u32, 3504151727'u32, 3791104843'u32,
    4101556399'u32, 4294967291'u32, 4294967291'u32]

proc `=copy`*[K, V](dst: var HashMap[K, V], src: HashMap[K, V]) =
  if addr(dst) == unsafeAddr(src):
    return
  dst.free = src.free
  dst.buckets = src.buckets
  dst.head = src.head
  dst.count = src.count
  dst.nextResize = src.nextResize
  dst.nodes.setLen(0)
  dst.nodes.setLen(src.nodes.len)
  for i in 0 ..< src.nodes.len:
    let n = src.nodes[i]
    if n != nil:
      dst.nodes[i] = HashNode[K, V](next: n.next, hash: n.hash, key: n.key, val: n.val)

proc `=dup`*[K, V](src: HashMap[K, V]): HashMap[K, V] =
  `=copy`(result, src)

func stdHashBytes*(data: openArray[byte], seed = 0xc70f6907'u32): uint32 =
  const m = 0x5bd1e995'u32
  var h = seed xor uint32(data.len)
  var i = 0
  var left = data.len
  while left >= 4:
    var k = uint32(data[i]) or (uint32(data[i + 1]) shl 8) or
            (uint32(data[i + 2]) shl 16) or (uint32(data[i + 3]) shl 24)
    k = k * m
    k = k xor (k shr 24)
    k = k * m
    h = (h * m) xor k
    i += 4
    left -= 4
  if left == 3:
    h = h xor (uint32(data[i + 2]) shl 16)
  if left >= 2:
    h = h xor (uint32(data[i + 1]) shl 8)
  if left >= 1:
    h = h xor uint32(data[i])
    h = h * m
  h = h xor (h shr 13)
  h = h * m
  h xor (h shr 15)

func stdStringHash*(s: string): uint32 =
  stdHashBytes(s.toOpenArrayByte(0, s.high))

func stdHashCombine*(seed: var uint32, h: uint32) =
  seed = seed xor (h + 0x9e3779b9'u32 + (seed shl 6) + (seed shr 2))

func stdHash*(k: string): uint32 = stdStringHash(k)
func stdHash*(k: int8 | int16 | int32): uint32 = cast[uint32](int32(k))
func stdHash*(k: uint8 | uint16 | uint32): uint32 = uint32(k)
func stdHash*(k: bool | char): uint32 = uint32(ord(k))
func stdHash*(k: enum): uint32 = cast[uint32](int32(ord(k)))

func stdHash*(k: int64 | int): uint32 =
  uint32(cast[uint64](int64(k)) and 0xffffffff'u64)

func stdHash*(k: uint64 | uint): uint32 = uint32(uint64(k) and 0xffffffff'u64)

proc stdHash*[T: object | tuple](k: T): uint32 =
  stdHashBytes(toOpenArray(cast[ptr UncheckedArray[byte]](unsafeAddr k), 0, sizeof(T) - 1))

proc stdHash*[T: ref | ptr | pointer](k: T): uint32 =
  cast[uint32](cast[uint](cast[pointer](k)) and 0xffffffff'u)

func stdHash*(k: float32): uint32 =
  if k == 0: 0'u32 else: stdHashBytes(cast[array[4, byte]](k))

func stdHash*(k: float64): uint32 =
  if k == 0: 0'u32 else: stdHashBytes(cast[array[8, byte]](k))

func minss*(a, b: float32): float32 {.inline.} =
  if a < b: a else: b

func maxss*(a, b: float32): float32 {.inline.} =
  if a > b: a else: b

func minsd*(a, b: float64): float64 {.inline.} =
  if a < b: a else: b

func maxsd*(a, b: float64): float64 {.inline.} =
  if a > b: a else: b

func ftoi*(v: float32): int32 {.inline.} =
  if v >= -2147483648.0'f32 and v < 2147483648.0'f32: int32(v) else: low(int32)

func ftoi*(v: float64): int32 {.inline.} =
  if v > -2147483649.0 and v < 2147483648.0: int32(v) else: low(int32)

func absw*(x: int32): int32 {.inline.} =
  if x < 0: 0'i32 -% x else: x

func ftoiFloor*(v: float32): int32 {.inline.} =
  let i = ftoi(v)
  i -% int32(float32(i) > v)

func ftoi64*(v: float32 | float64): int64 {.inline.} =
  if v >= -9223372036854775808.0 and v < 9223372036854775808.0: int64(v) else: low(int64)

template whileRot*(first, again: untyped, body: untyped) =
  if first:
    while true:
      body
      if not again: break

func fne*(a, b: float32): bool {.inline.} =
  a < b or a > b

func fne*(a, b: float64): bool {.inline.} =
  a < b or a > b

func feq*(a, b: float32): bool {.inline.} =
  not (a < b or a > b)

func feq*(a, b: float64): bool {.inline.} =
  not (a < b or a > b)

func lowerIdx[K](ks: seq[K], k: K): int =
  var lo = 0
  var hi = ks.len
  while lo < hi:
    let mid = (lo + hi) shr 1
    if ks[mid] < k:
      lo = mid + 1
    else:
      hi = mid
  lo

func upperIdx[K](ks: seq[K], k: K): int =
  var lo = 0
  var hi = ks.len
  while lo < hi:
    let mid = (lo + hi) shr 1
    if k < ks[mid]:
      hi = mid
    else:
      lo = mid + 1
  lo

proc delRange[T](s: var seq[T], lo, hi: int) =
  let n = hi - lo
  for i in hi ..< s.len:
    s[i - n] = move s[i]
  s.setLen(s.len - n)

func find[K](ks: seq[K], k: K): (bool, int) =
  let lo = lowerIdx(ks, k)
  (lo < ks.len and not (k < ks[lo]), lo)

func len*[K, V](m: SortedMap[K, V]): int = m.ks.len
func contains*[K, V](m: SortedMap[K, V], k: K): bool = find(m.ks, k)[0]

proc `[]=`*[K, V](m: var SortedMap[K, V], k: K, v: sink V) =
  let (found, i) = find(m.ks, k)
  if found:
    m.vs[i] = v
  else:
    m.ks.insert(k, i)
    m.vs.insert(v, i)

func getOrDefault*[K, V](m: SortedMap[K, V], k: K): V =
  let (found, i) = find(m.ks, k)
  if found:
    result = m.vs[i]

func getOrDefault*[K, V](m: SortedMap[K, V], k: K, default: V): V =
  let (found, i) = find(m.ks, k)
  if found: m.vs[i] else: default

proc getPtr*[K, V](m: var SortedMap[K, V], k: K): ptr V =
  let (found, i) = find(m.ks, k)
  if found:
    result = addr m.vs[i]

proc mgetOrPut*[K, V](m: var SortedMap[K, V], k: K, v: V): var V =
  let (found, i) = find(m.ks, k)
  if not found:
    m.ks.insert(k, i)
    m.vs.insert(v, i)
  m.vs[i]

proc emplace*[K, V](m: var SortedMap[K, V], k: K, v: sink V): bool {.discardable.} =
  let (found, i) = find(m.ks, k)
  if not found:
    m.ks.insert(k, i)
    m.vs.insert(v, i)
  not found

proc del*[K, V](m: var SortedMap[K, V], k: K): bool {.discardable.} =
  let (found, i) = find(m.ks, k)
  if found:
    m.ks.delete(i)
    m.vs.delete(i)
  found

proc clear*[K, V](m: var SortedMap[K, V]) =
  m.ks.setLen(0)
  m.vs.setLen(0)

func lowerBound*[K, V](m: SortedMap[K, V], k: K): int = lowerIdx(m.ks, k)
func upperBound*[K, V](m: SortedMap[K, V], k: K): int = upperIdx(m.ks, k)
func keyAt*[K, V](m: SortedMap[K, V], i: int): lent K = m.ks[i]
func valAt*[K, V](m: SortedMap[K, V], i: int): lent V = m.vs[i]
proc valAt*[K, V](m: var SortedMap[K, V], i: int): var V = m.vs[i]

proc delAt*[K, V](m: var SortedMap[K, V], i: int) =
  m.ks.delete(i)
  m.vs.delete(i)

iterator pairs*[K, V](m: SortedMap[K, V]): (K, V) =
  for i in 0 ..< m.ks.len:
    yield (m.ks[i], m.vs[i])

iterator mpairs*[K, V](m: var SortedMap[K, V]): (K, var V) =
  for i in 0 ..< m.ks.len:
    yield (m.ks[i], m.vs[i])

iterator keys*[K, V](m: SortedMap[K, V]): K =
  for k in m.ks:
    yield k

iterator values*[K, V](m: SortedMap[K, V]): V =
  for v in m.vs:
    yield v

iterator mvalues*[K, V](m: var SortedMap[K, V]): var V =
  for i in 0 ..< m.vs.len:
    yield m.vs[i]

func len*[K](s: SortedSet[K]): int = s.ks.len
func contains*[K](s: SortedSet[K], k: K): bool = find(s.ks, k)[0]

proc incl*[K](s: var SortedSet[K], k: K): bool {.discardable.} =
  let (found, i) = find(s.ks, k)
  if not found:
    s.ks.insert(k, i)
  not found

proc excl*[K](s: var SortedSet[K], k: K): bool {.discardable.} =
  let (found, i) = find(s.ks, k)
  if found:
    s.ks.delete(i)
  found

proc clear*[K](s: var SortedSet[K]) = s.ks.setLen(0)
func lowerBound*[K](s: SortedSet[K], k: K): int = lowerIdx(s.ks, k)
func upperBound*[K](s: SortedSet[K], k: K): int = upperIdx(s.ks, k)
func keyAt*[K](s: SortedSet[K], i: int): lent K = s.ks[i]
proc delAt*[K](s: var SortedSet[K], i: int) = s.ks.delete(i)

iterator items*[K](s: SortedSet[K]): K =
  for k in s.ks:
    yield k

func len*[K, V](m: SortedMultiMap[K, V]): int = m.ks.len
func contains*[K, V](m: SortedMultiMap[K, V], k: K): bool = find(m.ks, k)[0]
func lowerBound*[K, V](m: SortedMultiMap[K, V], k: K): int = lowerIdx(m.ks, k)
func upperBound*[K, V](m: SortedMultiMap[K, V], k: K): int = upperIdx(m.ks, k)
func count*[K, V](m: SortedMultiMap[K, V], k: K): int = upperIdx(m.ks, k) - lowerIdx(m.ks, k)
func keyAt*[K, V](m: SortedMultiMap[K, V], i: int): lent K = m.ks[i]
func valAt*[K, V](m: SortedMultiMap[K, V], i: int): lent V = m.vs[i]
proc valAt*[K, V](m: var SortedMultiMap[K, V], i: int): var V = m.vs[i]

proc add*[K, V](m: var SortedMultiMap[K, V], k: K, v: sink V): int {.discardable.} =
  result = upperIdx(m.ks, k)
  m.ks.insert(k, result)
  m.vs.insert(v, result)

func getOrDefault*[K, V](m: SortedMultiMap[K, V], k: K): V =
  let (found, i) = find(m.ks, k)
  if found:
    result = m.vs[i]

proc getPtr*[K, V](m: var SortedMultiMap[K, V], k: K): ptr V =
  let (found, i) = find(m.ks, k)
  if found:
    result = addr m.vs[i]

proc delAt*[K, V](m: var SortedMultiMap[K, V], i: int) =
  m.ks.delete(i)
  m.vs.delete(i)

proc del*[K, V](m: var SortedMultiMap[K, V], k: K): int {.discardable.} =
  let lo = lowerIdx(m.ks, k)
  let hi = upperIdx(m.ks, k)
  result = hi - lo
  if result > 0:
    delRange(m.ks, lo, hi)
    delRange(m.vs, lo, hi)

proc clear*[K, V](m: var SortedMultiMap[K, V]) =
  m.ks.setLen(0)
  m.vs.setLen(0)

iterator pairs*[K, V](m: SortedMultiMap[K, V]): (K, V) =
  for i in 0 ..< m.ks.len:
    yield (m.ks[i], m.vs[i])

iterator mpairs*[K, V](m: var SortedMultiMap[K, V]): (K, var V) =
  for i in 0 ..< m.ks.len:
    yield (m.ks[i], m.vs[i])

iterator keys*[K, V](m: SortedMultiMap[K, V]): K =
  for k in m.ks:
    yield k

iterator values*[K, V](m: SortedMultiMap[K, V]): V =
  for v in m.vs:
    yield v

iterator valuesOf*[K, V](m: SortedMultiMap[K, V], k: K): V =
  for i in lowerIdx(m.ks, k) ..< upperIdx(m.ks, k):
    yield m.vs[i]

func len*[K](s: SortedMultiSet[K]): int = s.ks.len
func contains*[K](s: SortedMultiSet[K], k: K): bool = find(s.ks, k)[0]
func lowerBound*[K](s: SortedMultiSet[K], k: K): int = lowerIdx(s.ks, k)
func upperBound*[K](s: SortedMultiSet[K], k: K): int = upperIdx(s.ks, k)
func count*[K](s: SortedMultiSet[K], k: K): int = upperIdx(s.ks, k) - lowerIdx(s.ks, k)
func keyAt*[K](s: SortedMultiSet[K], i: int): lent K = s.ks[i]
proc delAt*[K](s: var SortedMultiSet[K], i: int) = s.ks.delete(i)

proc incl*[K](s: var SortedMultiSet[K], k: K): int {.discardable.} =
  result = upperIdx(s.ks, k)
  s.ks.insert(k, result)

proc excl*[K](s: var SortedMultiSet[K], k: K): int {.discardable.} =
  let lo = lowerIdx(s.ks, k)
  let hi = upperIdx(s.ks, k)
  result = hi - lo
  if result > 0:
    delRange(s.ks, lo, hi)

proc clear*[K](s: var SortedMultiSet[K]) = s.ks.setLen(0)

iterator items*[K](s: SortedMultiSet[K]): K =
  for k in s.ks:
    yield k

proc nextBucketCount[K, V](m: var HashMap[K, V], n: uint32): uint32 =
  if n <= 11:
    result = fastBuckets[n]
  else:
    var lo = 5
    var hi = 256
    while lo < hi:
      let mid = (lo + hi) shr 1
      if primeList[mid] < n:
        lo = mid + 1
      else:
        hi = mid
    result = primeList[lo]
  m.nextResize = result

proc setBuckets[K, V](m: var HashMap[K, V], n: uint32) =
  m.buckets.setLen(0)
  m.buckets.setLen(int(n))

proc ensure[K, V](m: var HashMap[K, V]) {.inline.} =
  if m.buckets.len == 0:
    let n = m.nextBucketCount(10)
    m.setBuckets(n)

proc nextOf[K, V](m: HashMap[K, V], before: int32): int32 {.inline.} =
  if before == beforeBegin: m.head else: m.nodes[before - 1].next

proc setNext[K, V](m: var HashMap[K, V], before, id: int32) {.inline.} =
  if before == beforeBegin: m.head = id else: m.nodes[before - 1].next = id

proc rehashAux[K, V](m: var HashMap[K, V], n: uint32) =
  var fresh = newSeq[int32](int(n))
  var p = m.head
  m.head = 0
  var beginBucket = 0
  while p != 0:
    let node = m.nodes[p - 1]
    let next = node.next
    let b = int(node.hash mod n)
    if fresh[b] == 0:
      node.next = m.head
      m.head = p
      fresh[b] = beforeBegin
      if node.next != 0:
        fresh[beginBucket] = p
      beginBucket = b
    else:
      let before = fresh[b]
      if before == beforeBegin:
        node.next = m.head
        m.head = p
      else:
        node.next = m.nodes[before - 1].next
        m.nodes[before - 1].next = p
    p = next
  m.buckets = move fresh

proc findBefore[K, V](m: HashMap[K, V], k: K, hash: uint32): int32 =
  mixin `==`
  if m.buckets.len == 0:
    return 0
  let n = uint32(m.buckets.len)
  let b = hash mod n
  var before = m.buckets[b]
  if before == 0:
    return 0
  var p = m.nextOf(before)
  while true:
    let node = m.nodes[p - 1]
    if node.hash == hash and node.key == k:
      return before
    if node.next == 0 or m.nodes[node.next - 1].hash mod n != b:
      return 0
    before = p
    p = node.next

proc findId[K, V](m: HashMap[K, V], k: K): int32 =
  mixin stdHash
  let before = m.findBefore(k, stdHash(k))
  if before != 0:
    result = m.nextOf(before)

proc insertNode[K, V](m: var HashMap[K, V], hash: uint32, k: K, v: sink V): int32 =
  m.ensure()
  let total = uint32(m.count) + 1
  if total >= m.nextResize:

    let have = uint32(m.buckets.len)
    if total >= have:
      let n = m.nextBucketCount(max(total + 1, have * 2))
      m.rehashAux(n)
    else:
      m.nextResize = have
  let node = HashNode[K, V](hash: hash, key: k, val: v)
  if m.free.len > 0:
    result = m.free.pop()
    m.nodes[result - 1] = node
  else:
    m.nodes.add(node)
    result = int32(m.nodes.len)
  let n = uint32(m.buckets.len)
  let b = hash mod n
  let before = m.buckets[b]
  if before != 0:
    node.next = m.nextOf(before)
    m.setNext(before, result)
  else:
    node.next = m.head
    m.head = result
    if node.next != 0:
      m.buckets[m.nodes[node.next - 1].hash mod n] = result
    m.buckets[b] = beforeBegin
  inc m.count

proc eraseAfter[K, V](m: var HashMap[K, V], before: int32): int32 =
  let id = m.nextOf(before)
  let node = m.nodes[id - 1]
  let n = uint32(m.buckets.len)
  let b = node.hash mod n
  let next = node.next
  if m.buckets[b] == before:
    var keep = false
    if next != 0:
      let nb = m.nodes[next - 1].hash mod n
      if nb == b:
        keep = true
      else:
        m.buckets[nb] = before
    if not keep:
      m.buckets[b] = 0
  elif next != 0:
    let nb = m.nodes[next - 1].hash mod n
    if nb != b:
      m.buckets[nb] = before
  m.setNext(before, next)
  m.nodes[id - 1] = nil
  m.free.add(id)
  dec m.count
  next

proc beforeOf[K, V](m: HashMap[K, V], id: int32): int32 =
  let n = uint32(m.buckets.len)
  result = m.buckets[m.nodes[id - 1].hash mod n]
  while m.nextOf(result) != id:
    result = m.nextOf(result)

func initHashMap*[K, V](bucketHint = 10): HashMap[K, V] =
  let n = result.nextBucketCount(uint32(bucketHint))
  result.setBuckets(n)

proc len*[K, V](m: HashMap[K, V]): int = int(m.count)
proc bucketCount*[K, V](m: HashMap[K, V]): int =
  if m.buckets.len == 0: 11 else: m.buckets.len
proc contains*[K, V](m: HashMap[K, V], k: K): bool = m.findId(k) != 0

proc `[]=`*[K, V](m: var HashMap[K, V], k: K, v: sink V) =
  mixin stdHash
  let h = stdHash(k)
  let before = m.findBefore(k, h)
  if before != 0:
    m.nodes[m.nextOf(before) - 1].val = v
  else:
    discard m.insertNode(h, k, v)

proc emplace*[K, V](m: var HashMap[K, V], k: K, v: sink V): bool {.discardable.} =
  mixin stdHash
  let h = stdHash(k)
  if m.findBefore(k, h) != 0:
    return false
  discard m.insertNode(h, k, v)
  true

proc getOrDefault*[K, V](m: HashMap[K, V], k: K): V =
  let id = m.findId(k)
  if id != 0:
    result = m.nodes[id - 1].val

proc getOrDefault*[K, V](m: HashMap[K, V], k: K, default: V): V =
  let id = m.findId(k)
  if id != 0: m.nodes[id - 1].val else: default

proc getPtr*[K, V](m: var HashMap[K, V], k: K): ptr V =
  let id = m.findId(k)
  if id != 0:
    result = addr m.nodes[id - 1].val

proc getPtr*[K, V](m: HashMap[K, V], k: K): ptr V =
  let id = m.findId(k)
  if id != 0:
    result = unsafeAddr m.nodes[id - 1].val

proc mgetOrPut*[K, V](m: var HashMap[K, V], k: K, v: V): var V =
  mixin stdHash
  let h = stdHash(k)
  let before = m.findBefore(k, h)
  let id = if before != 0: m.nextOf(before) else: m.insertNode(h, k, v)
  m.nodes[id - 1].val

proc del*[K, V](m: var HashMap[K, V], k: K): bool {.discardable.} =
  mixin stdHash
  let before = m.findBefore(k, stdHash(k))
  if before == 0:
    return false
  discard m.eraseAfter(before)
  true

proc clear*[K, V](m: var HashMap[K, V]) =
  m.nodes.setLen(0)
  m.free.setLen(0)
  for b in m.buckets.mitems:
    b = 0
  m.head = 0
  m.count = 0

proc rehash*[K, V](m: var HashMap[K, V], n: int) =
  m.ensure()
  let saved = m.nextResize
  let want = m.nextBucketCount(max(uint32(m.count) + 1, uint32(n)))
  if want != uint32(m.buckets.len):
    m.rehashAux(want)
  else:
    m.nextResize = saved

proc reserve*[K, V](m: var HashMap[K, V], n: int) =
  m.rehash(n)

proc firstNode*[K, V](m: HashMap[K, V]): int32 =
  m.head

proc nextNode*[K, V](m: HashMap[K, V], id: int32): int32 = m.nodes[id - 1].next
proc findNode*[K, V](m: HashMap[K, V], k: K): int32 = m.findId(k)
proc nodeKey*[K, V](m: HashMap[K, V], id: int32): lent K = m.nodes[id - 1].key
proc nodeVal*[K, V](m: HashMap[K, V], id: int32): lent V = m.nodes[id - 1].val
proc nodeVal*[K, V](m: var HashMap[K, V], id: int32): var V = m.nodes[id - 1].val

proc delNode*[K, V](m: var HashMap[K, V], id: int32): int32 {.discardable.} =
  m.eraseAfter(m.beforeOf(id))

iterator pairs*[K, V](m: HashMap[K, V]): (K, V) =
  var p = m.head
  while p != 0:
    let node = m.nodes[p - 1]
    p = node.next
    yield (node.key, node.val)

iterator mpairs*[K, V](m: var HashMap[K, V]): (K, var V) =
  var p = m.head
  while p != 0:
    let node = m.nodes[p - 1]
    p = node.next
    yield (node.key, node.val)

iterator keys*[K, V](m: HashMap[K, V]): K =
  var p = m.head
  while p != 0:
    let node = m.nodes[p - 1]
    p = node.next
    yield node.key

iterator values*[K, V](m: HashMap[K, V]): V =
  var p = m.head
  while p != 0:
    let node = m.nodes[p - 1]
    p = node.next
    yield node.val

iterator mvalues*[K, V](m: var HashMap[K, V]): var V =
  var p = m.head
  while p != 0:
    let node = m.nodes[p - 1]
    p = node.next
    yield node.val

func initHashSetStd*[K](bucketHint = 10): HashSetStd[K] =
  result.t = initHashMap[K, NoVal](bucketHint)

proc len*[K](s: HashSetStd[K]): int = s.t.len
proc bucketCount*[K](s: HashSetStd[K]): int = s.t.bucketCount
proc contains*[K](s: HashSetStd[K], k: K): bool = s.t.findId(k) != 0

proc incl*[K](s: var HashSetStd[K], k: K): bool {.discardable.} =
  s.t.emplace(k, NoVal())

proc excl*[K](s: var HashSetStd[K], k: K): bool {.discardable.} = s.t.del(k)
proc clear*[K](s: var HashSetStd[K]) = s.t.clear()
proc rehash*[K](s: var HashSetStd[K], n: int) = s.t.rehash(n)
proc reserve*[K](s: var HashSetStd[K], n: int) = s.t.rehash(n)
proc firstNode*[K](s: HashSetStd[K]): int32 = s.t.head
proc nextNode*[K](s: HashSetStd[K], id: int32): int32 = s.t.nodes[id - 1].next
proc findNode*[K](s: HashSetStd[K], k: K): int32 = s.t.findId(k)
proc nodeKey*[K](s: HashSetStd[K], id: int32): lent K = s.t.nodes[id - 1].key
proc delNode*[K](s: var HashSetStd[K], id: int32): int32 {.discardable.} = s.t.delNode(id)

iterator items*[K](s: HashSetStd[K]): K =
  var p = s.t.head
  while p != 0:
    let node = s.t.nodes[p - 1]
    p = node.next
    yield node.key

proc pushHeapAt[T](a: var openArray[T], first, hole, top: int, value: sink T,
                   less: proc (x, y: T): bool) {.effectsOf: less.} =

  var hole = hole
  var parent = (hole - 1) div 2
  while hole > top and less(a[first + parent], value):
    a[first + hole] = move a[first + parent]
    hole = parent
    parent = (hole - 1) div 2
  a[first + hole] = value

proc adjustHeap[T](a: var openArray[T], first, hole, len: int, value: sink T,
                   less: proc (x, y: T): bool) {.effectsOf: less.} =

  let top = hole
  var hole = hole
  var child = hole
  while child < (len - 1) div 2:
    child = 2 * (child + 1)
    if less(a[first + child], a[first + child - 1]):
      dec child
    a[first + hole] = move a[first + child]
    hole = child
  if (len and 1) == 0 and child == (len - 2) div 2:
    child = 2 * (child + 1)
    a[first + hole] = move a[first + child - 1]
    hole = child - 1
  pushHeapAt(a, first, hole, top, value, less)

proc makeHeapAt[T](a: var openArray[T], first, last: int,
                   less: proc (x, y: T): bool) {.effectsOf: less.} =

  let len = last - first
  if len < 2:
    return
  var parent = (len - 2) div 2
  while true:
    var value = move a[first + parent]
    adjustHeap(a, first, parent, len, value, less)
    if parent == 0:
      return
    dec parent

proc popHeapAt[T](a: var openArray[T], first, last, res: int,
                  less: proc (x, y: T): bool) {.effectsOf: less.} =

  var value = move a[res]
  a[res] = move a[first]
  adjustHeap(a, first, 0, last - first, value, less)

proc heapSelect[T](a: var openArray[T], first, middle, last: int,
                   less: proc (x, y: T): bool) {.effectsOf: less.} =

  makeHeapAt(a, first, middle, less)
  for i in middle ..< last:
    if less(a[i], a[first]):
      popHeapAt(a, first, middle, i, less)

proc sortHeapAt[T](a: var openArray[T], first, last: int,
                   less: proc (x, y: T): bool) {.effectsOf: less.} =
  var last = last
  while last - first > 1:
    dec last
    popHeapAt(a, first, last, last, less)

proc partialSortAt[T](a: var openArray[T], first, middle, last: int,
                      less: proc (x, y: T): bool) {.effectsOf: less.} =

  heapSelect(a, first, middle, last, less)
  sortHeapAt(a, first, middle, less)

proc stdPushHeap*[T](a: var openArray[T], less: proc (x, y: T): bool) {.effectsOf: less.} =
  if a.len > 0:
    var value = move a[a.high]
    pushHeapAt(a, 0, a.high, 0, value, less)

proc stdPopHeap*[T](a: var openArray[T], less: proc (x, y: T): bool) {.effectsOf: less.} =
  if a.len > 1:
    popHeapAt(a, 0, a.high, a.high, less)

proc stdMakeHeap*[T](a: var openArray[T], less: proc (x, y: T): bool) {.effectsOf: less.} =
  makeHeapAt(a, 0, a.len, less)

proc stdSortHeap*[T](a: var openArray[T], less: proc (x, y: T): bool) {.effectsOf: less.} =
  sortHeapAt(a, 0, a.len, less)

proc stdQueuePush*[T](q: var seq[T], v: sink T, less: proc (x, y: T): bool) {.effectsOf: less.} =
  q.add(v)
  stdPushHeap(q, less)

proc stdQueuePop*[T](q: var seq[T], less: proc (x, y: T): bool) {.effectsOf: less.} =
  if q.len > 0:
    stdPopHeap(q, less)
    q.setLen(q.len - 1)

proc unguardedLinearInsert[T](a: var openArray[T], last: int,
                              less: proc (x, y: T): bool) {.effectsOf: less.} =
  var last = last
  var value = move a[last]
  var next = last - 1
  while less(value, a[next]):
    a[last] = move a[next]
    last = next
    dec next
  a[last] = move value

proc insertionSort[T](a: var openArray[T], first, last: int,
                      less: proc (x, y: T): bool) {.effectsOf: less.} =

  if first == last:
    return
  for i in first + 1 ..< last:
    if less(a[i], a[first]):
      var value = move a[i]
      var j = i
      while j > first:
        a[j] = move a[j - 1]
        dec j
      a[first] = move value
    else:
      unguardedLinearInsert(a, i, less)

proc moveMedianToFirst[T](a: var openArray[T], res, x, y, z: int,
                          less: proc (x, y: T): bool) {.effectsOf: less.} =
  if less(a[x], a[y]):
    if less(a[y], a[z]):
      swap(a[res], a[y])
    elif less(a[x], a[z]):
      swap(a[res], a[z])
    else:
      swap(a[res], a[x])
  elif less(a[x], a[z]):
    swap(a[res], a[x])
  elif less(a[y], a[z]):
    swap(a[res], a[z])
  else:
    swap(a[res], a[y])

proc unguardedPartitionPivot[T](a: var openArray[T], first, last: int,
                                less: proc (x, y: T): bool): int {.effectsOf: less.} =
  let mid = first + (last - first) div 2
  moveMedianToFirst(a, first, first + 1, mid, last - 1, less)
  let pivot = first
  var lo = first + 1
  var hi = last
  while true:
    while less(a[lo], a[pivot]):
      inc lo
    dec hi
    while less(a[pivot], a[hi]):
      dec hi
    if not (lo < hi):
      return lo
    swap(a[lo], a[hi])
    inc lo

func stdLg(n: int): int =
  var n = n
  while n > 1:
    n = n shr 1
    inc result

proc introsortLoop[T](a: var openArray[T], first, last, depth: int,
                      less: proc (x, y: T): bool) {.effectsOf: less.} =

  var last = last
  var depth = depth
  while last - first > 16:
    if depth == 0:
      partialSortAt(a, first, last, last, less)
      return
    dec depth
    let cut = unguardedPartitionPivot(a, first, last, less)
    introsortLoop(a, cut, last, depth, less)
    last = cut

proc stdIntrosortLoop*[T](a: var openArray[T], depth: int,
                          less: proc (x, y: T): bool) {.effectsOf: less.} =

  introsortLoop(a, 0, a.len, depth, less)

proc stdInsertionSort*[T](a: var openArray[T], less: proc (x, y: T): bool) {.effectsOf: less.} =
  insertionSort(a, 0, a.len, less)

proc stdSort*[T](a: var openArray[T], less: proc (x, y: T): bool) {.effectsOf: less.} =
  let n = a.len
  if n == 0:
    return
  introsortLoop(a, 0, n, stdLg(n) * 2, less)
  if n > 16:
    insertionSort(a, 0, 16, less)
    for i in 16 ..< n:
      unguardedLinearInsert(a, i, less)
  else:
    insertionSort(a, 0, n, less)

proc stdPartialSort*[T](a: var openArray[T], middle: int,
                        less: proc (x, y: T): bool) {.effectsOf: less.} =

  partialSortAt(a, 0, middle, a.len, less)

proc stdNthElement*[T](a: var openArray[T], nth: int,
                       less: proc (x, y: T): bool) {.effectsOf: less.} =

  var first = 0
  var last = a.len
  if first == last or nth == last:
    return
  var depth = stdLg(last - first) * 2
  while last - first > 3:
    if depth == 0:
      heapSelect(a, first, nth + 1, last, less)
      swap(a[first], a[nth])
      return
    dec depth
    let cut = unguardedPartitionPivot(a, first, last, less)
    if cut <= nth:
      first = cut
    else:
      last = cut
  insertionSort(a, first, last, less)

proc stdStableSort*[T](a: var openArray[T], less: proc (x, y: T): bool) {.effectsOf: less.} =
  let n = a.len
  if n < 2:
    return
  var src = newSeq[T](n)
  for i in 0 ..< n:
    src[i] = move a[i]
  var dst = newSeq[T](n)
  var width = 1
  while width < n:
    var lo = 0
    while lo < n:
      let mid = min(lo + width, n)
      let hi = min(lo + 2 * width, n)
      var i = lo
      var j = mid
      var k = lo
      while i < mid and j < hi:
        if less(src[j], src[i]):
          dst[k] = move src[j]
          inc j
        else:
          dst[k] = move src[i]
          inc i
        inc k
      while i < mid:
        dst[k] = move src[i]
        inc i
        inc k
      while j < hi:
        dst[k] = move src[j]
        inc j
        inc k
      lo = hi
    swap(src, dst)
    width = width * 2
  for i in 0 ..< n:
    a[i] = move src[i]

proc stdSort*[T](a: var openArray[T]) =
  stdSort(a, proc (x, y: T): bool = x < y)

proc stdStableSort*[T](a: var openArray[T]) =
  stdStableSort(a, proc (x, y: T): bool = x < y)

proc stdPushHeap*[T](a: var openArray[T]) =
  stdPushHeap(a, proc (x, y: T): bool = x < y)

proc stdPopHeap*[T](a: var openArray[T]) =
  stdPopHeap(a, proc (x, y: T): bool = x < y)

proc stdMakeHeap*[T](a: var openArray[T]) =
  stdMakeHeap(a, proc (x, y: T): bool = x < y)

proc stdPartialSort*[T](a: var openArray[T], middle: int) =
  stdPartialSort(a, middle, proc (x, y: T): bool = x < y)

proc stdNthElement*[T](a: var openArray[T], nth: int) =
  stdNthElement(a, nth, proc (x, y: T): bool = x < y)

proc stdLowerBound*[T, U](a: openArray[T], v: U,
                          less: proc (x: T, y: U): bool): int {.effectsOf: less.} =

  var lo = 0
  var hi = a.len
  while lo < hi:
    let mid = (lo + hi) shr 1
    if less(a[mid], v):
      lo = mid + 1
    else:
      hi = mid
  lo

proc stdUpperBound*[T, U](a: openArray[T], v: U,
                          less: proc (x: U, y: T): bool): int {.effectsOf: less.} =

  var lo = 0
  var hi = a.len
  while lo < hi:
    let mid = (lo + hi) shr 1
    if less(v, a[mid]):
      hi = mid
    else:
      lo = mid + 1
  lo

proc stdLowerBound*[T](a: openArray[T], v: T): int =
  stdLowerBound(a, v, proc (x, y: T): bool = x < y)

proc stdUpperBound*[T](a: openArray[T], v: T): int =
  stdUpperBound(a, v, proc (x, y: T): bool = x < y)

proc stdUnique*[T](a: var openArray[T], equal: proc (x, y: T): bool): int {.effectsOf: equal.} =
  if a.len == 0:
    return 0
  var dest = 0
  for i in 1 ..< a.len:
    if not equal(a[dest], a[i]):
      inc dest
      if dest != i:
        a[dest] = move a[i]
  dest + 1

proc stdUnique*[T](a: var openArray[T]): int =
  stdUnique(a, proc (x, y: T): bool = x == y)

proc stdUnique*[T](a: var seq[T]) =
  let n = stdUnique(a.toOpenArray(0, a.high))
  a.setLen(n)

proc stdRemoveIf*[T](a: var openArray[T], pred: proc (x: T): bool): int {.effectsOf: pred.} =
  var dest = 0
  for i in 0 ..< a.len:
    if not pred(a[i]):
      if dest != i:
        a[dest] = move a[i]
      inc dest
  dest

proc stdRemoveIf*[T](a: var seq[T], pred: proc (x: T): bool) {.effectsOf: pred.} =
  let n = stdRemoveIf(a.toOpenArray(0, a.high), pred)
  a.setLen(n)

proc stdReverse*[T](a: var openArray[T]) =
  var i = 0
  var j = a.high
  while i < j:
    swap(a[i], a[j])
    inc i
    dec j

proc reverseRange[T](a: var openArray[T], first, last: int) =
  var i = first
  var j = last - 1
  while i < j:
    swap(a[i], a[j])
    inc i
    dec j

proc stdRotate*[T](a: var openArray[T], middle: int): int {.discardable.} =
  reverseRange(a, 0, middle)
  reverseRange(a, middle, a.len)
  reverseRange(a, 0, a.len)
  a.len - middle

proc stdRandomShuffle*[T](a: var openArray[T], rnd: proc (n: int): int) {.effectsOf: rnd.} =
  for i in 1 ..< a.len:
    let j = rnd(i + 1)
    swap(a[i], a[j])

proc stdUniformInt*(next: proc (): uint32, lo, hi: int32): int32 {.effectsOf: next.} =
  let urange = cast[uint32](hi) - cast[uint32](lo)
  var ret: uint32
  if urange == 0xffffffff'u32:
    ret = next()
  else:
    let uerange = urange + 1
    let scaling = 0xffffffff'u32 div uerange
    let past = uerange * scaling
    while true:
      ret = next()
      if ret < past:
        break
    ret = ret div scaling
  cast[int32](ret + cast[uint32](lo))

proc stdShuffle*[T](a: var openArray[T], next: proc (): uint32) {.effectsOf: next.} =
  var i = a.high
  while i > 0:
    let j = stdUniformInt(next, 0, int32(i))
    swap(a[i], a[j])
    dec i

converter toRef*[T](u: Unowned[T]): T {.inline.} = u.p
func unowned*[T: ref](r: T): Unowned[T] {.inline.} = Unowned[T](p: r)
func get*[T](u: Unowned[T]): T {.inline.} = u.p
func isNil*[T](u: Unowned[T]): bool {.inline.} = u.p.isNil
func `==`*[T](a, b: Unowned[T]): bool {.inline.} = cast[pointer](a.p) == cast[pointer](b.p)
func `<`*[T](a, b: Unowned[T]): bool {.inline.} = cast[uint](cast[pointer](a.p)) < cast[uint](cast[pointer](b.p))
proc stdHash*[T](k: Unowned[T]): uint32 {.inline.} =
  cast[uint32](cast[uint](cast[pointer](k.p)) and 0xffffffff'u)
proc hash*[T](k: Unowned[T]): Hash {.inline.} = hashes.hash(cast[pointer](k.p))
template `.`*[T](u: Unowned[T], field: untyped): untyped = u.p.field
template `.=`*[T](u: Unowned[T], field: untyped, value: untyped) = u.p.field = value

const weakThreads = compileOption("threads")

when weakThreads:
  when not defined(gcAtomicArc):
    {.warning: "weak references are only safe across threads with --mm:atomicArc".}
  elif not defined(nimNoAtomicArcFastPath):
    {.error: "threads with weak references need -d:nimNoAtomicArcFastPath: the last owner must lower the count".}

  var weakInit: uint8

  template spinLock(flag: var uint8) =
    while atomicExchangeN(addr flag, 1'u8, ATOMIC_ACQUIRE) != 0:
      discard

  template spinUnlock(flag: var uint8) =
    atomicStoreN(addr flag, 0'u8, ATOMIC_RELEASE)

  proc retainUnlessGone(target: pointer): bool {.inline.} =
    let rc = cast[ptr int](cast[uint](target) - uint(sizeof(int)))
    var seen = atomicLoadN(rc, ATOMIC_ACQUIRE)
    while true:
      if seen < 0:
        return false
      if atomicCompareExchangeN(rc, addr seen, seen + 8, false, ATOMIC_ACQ_REL, ATOMIC_ACQUIRE):
        return true

proc `=destroy`*(a: WeakAnchor) =
  if a.ctl != nil:
    when weakThreads:

      spinLock(a.ctl.busy)
      a.ctl.target = nil
      spinUnlock(a.ctl.busy)
    else:
      a.ctl.target = nil
  `=destroy`(a.ctl)

proc `=copy`*(dst: var WeakAnchor, src: WeakAnchor) =
  discard

proc `=dup`*(src: WeakAnchor): WeakAnchor =
  discard

var listLinkGone*: proc (owner: pointer) {.nimcall, raises: [], gcsafe.}

proc `=destroy`*(a: ListLink) =
  if a.owner != nil and listLinkGone != nil:
    listLinkGone(a.owner)

proc `=destroy`*(a: ReleaseLink) =
  if a.owner != nil and a.release != nil:
    a.release(a.owner)

proc `=copy`*(dst: var ReleaseLink, src: ReleaseLink) =
  discard

proc `=dup`*(src: ReleaseLink): ReleaseLink =
  discard

proc `=copy`*(dst: var ListLink, src: ListLink) =
  discard

proc `=dup`*(src: ListLink): ListLink =
  discard

proc weak*[T: ref](r: T): WeakRef[T] =
  if r != nil:
    when weakThreads:
      spinLock(weakInit)
      if r.weakAnchor.ctl == nil:
        r.weakAnchor.ctl = WeakCtl(target: cast[pointer](r))
      spinUnlock(weakInit)
    else:
      if r.weakAnchor.ctl == nil:
        r.weakAnchor.ctl = WeakCtl(target: cast[pointer](r))
    result.ctl = r.weakAnchor.ctl

proc lock*[T](w: WeakRef[T]): T =
  when weakThreads and defined(gcAtomicArc):
    if w.ctl != nil:
      spinLock(w.ctl.busy)
      let target = w.ctl.target

      if target != nil and retainUnlessGone(target):

        copyMem(addr result, addr target, sizeof(pointer))
      spinUnlock(w.ctl.busy)
  else:
    if w.ctl != nil and w.ctl.target != nil:
      result = cast[T](w.ctl.target)

proc expired*[T](w: WeakRef[T]): bool =
  when weakThreads and defined(gcAtomicArc):
    if w.ctl == nil:
      return true
    spinLock(w.ctl.busy)
    let target = w.ctl.target
    result = target == nil or
      atomicLoadN(cast[ptr int](cast[uint](target) - uint(sizeof(int))), ATOMIC_ACQUIRE) < 0
    spinUnlock(w.ctl.busy)
  else:
    w.ctl == nil or w.ctl.target == nil
proc reset*[T](w: var WeakRef[T]) = w.ctl = nil

func sameTarget*[T](a, b: WeakRef[T]): bool =
  a.ctl == b.ctl

proc toHashMap*[K, V](entries: openArray[(K, V)]): HashMap[K, V] =
  mixin stdHash
  result = initHashMap[K, V](entries.len)
  for e in entries:
    result.emplace(e[0], e[1])

func zfEq*[T: SomeFloat](a, b: T): bool {.inline.} =
  not (a < b or a > b)

func zfNe*[T: SomeFloat](a, b: T): bool {.inline.} =
  a < b or a > b
