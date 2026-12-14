import std/[bitops, locks, typetraits]
import api

const sectionsPerPage = 8

type
  SectionSlot = object
    value: SubChunk
    page: ptr SectionPage
    bit: uint32
  SectionPage = object
    prev, next: ptr SectionPage
    available: uint32
    slots: array[sectionsPerPage, SectionSlot]

const allAvailable = (1'u32 shl sectionsPerPage) - 1

static:
  doAssert supportsCopyMem(SectionSlot)
  doAssert offsetOf(SectionSlot, value) == 0

var
  pageLock: Lock
  availablePage: ptr SectionPage

initLock(pageLock)

proc allocatePage(size: csize_t): ptr SectionPage {.importc: "malloc", header: "<stdlib.h>".}
proc freePage(page: ptr SectionPage) {.importc: "free", header: "<stdlib.h>".}

proc link(page: ptr SectionPage) =
  page.prev = nil
  page.next = availablePage
  if availablePage != nil:
    availablePage.prev = page
  availablePage = page

proc unlink(page: ptr SectionPage) =
  if page.prev == nil:
    availablePage = page.next
  else:
    page.prev.next = page.next
  if page.next != nil:
    page.next.prev = page.prev

# only pages with free slots are linked
proc allocateSection*(): ptr SubChunk =
  withLock pageLock:
    var page = availablePage
    if page == nil:
      page = allocatePage(csize_t(sizeof(SectionPage)))
      if page == nil:
        raise newException(OutOfMemDefect, "cannot allocate terrain sections")
      page.available = allAvailable
      link(page)
    let index = countTrailingZeroBits(page.available)
    let slot = addr page.slots[index]
    slot.page = page
    slot.bit = 1'u32 shl index
    page.available = page.available xor slot.bit
    if page.available == 0:
      unlink(page)
    result = addr slot.value

proc releaseSection*(section: ptr SubChunk) =
  let slot = cast[ptr SectionSlot](section)
  let page = slot.page
  withLock pageLock:
    if page.available == 0:
      link(page)
    page.available = page.available or slot.bit
    if page.available == allAvailable:
      unlink(page)
      freePage(page)
