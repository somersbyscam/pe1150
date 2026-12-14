import api

proc perfTimerLocal(): ref PerfTimer =
  PerfTimer.test.getLocal()

proc construct(self: var ScopedProfileTag, group: cstring, name: cstring, line: int32) {.impl: "scopedprofiletag_construct".} =
  perfTimerLocal()[].push(group, name, line)

proc destruct(self: var ScopedProfileTag) {.impl: "scopedprofiletag_destruct".} =
  let timer = perfTimerLocal()
  if timer.depth != 0:
    dec timer.depth
    let node = timer.stack[^1]
    node.duration = getTimeS() - node.start
    if timer.depth == 0:
      inc timer.frameCount
      let top = timer.stack[^1]
      timer[].serialize(top)
      timer[].releaseNodeChildren(top)
    timer.stack.setLen(timer.stack.len - 1)
