import winbase, winthread

type
  FdKind* = enum
    fdFree, fdFile, fdDirectory, fdSocket
  FdRec* = object
    kind*: FdKind
    handle*: uint
    nonBlocking*: bool
    datagram*: bool
    family*: int32
    bound*: bool

const maxFds* = 1024

var
  fds*: array[maxFds, FdRec]
  fdLock: uint32
  fdsOpen*: int32
  fdsPeak*: int32

proc fdAlloc*(kind: FdKind, handle: uint): int32 {.raises: [].} =
  result = -1
  rawLock(addr fdLock)
  for i in 3 ..< maxFds:
    if fds[i].kind == fdFree:
      fds[i] = FdRec(kind: kind, handle: handle)
      result = int32(i)
      inc fdsOpen
      if fdsOpen > fdsPeak:
        fdsPeak = fdsOpen
      break
  rawUnlock(addr fdLock)

proc fdGet*(fd: int32): ptr FdRec {.raises: [].} =
  if fd < 3 or fd >= maxFds or fds[fd].kind == fdFree:
    return nil
  addr fds[fd]

proc fdRelease*(fd: int32) {.raises: [].} =
  rawLock(addr fdLock)
  if fds[fd].kind != fdFree:
    dec fdsOpen
  fds[fd] = FdRec()
  rawUnlock(addr fdLock)
