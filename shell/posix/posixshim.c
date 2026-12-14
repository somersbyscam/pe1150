#define _GNU_SOURCE
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <linux/futex.h>
#include <pthread.h>
#include <stdint.h>
#include <stdio.h>
#include <sys/stat.h>
#include <sys/syscall.h>
#include <time.h>
#include <unistd.h>

int *synErrno(void) {
    return &errno;
}

void synWait(void *word, uint32_t expected, uint32_t ms) {
    struct timespec timeout = {ms / 1000, (ms % 1000) * 1000000L};
    int saved = errno;
    syscall(SYS_futex, word, FUTEX_WAIT_PRIVATE, expected, ms == UINT32_MAX ? NULL : &timeout, NULL, 0);
    errno = saved;
}

void synWake(void *word, int count) {
    int saved = errno;
    syscall(SYS_futex, word, FUTEX_WAKE_PRIVATE, count, NULL, NULL, 0);
    errno = saved;
}

int synSpawn(uintptr_t *handle, void *(*entry)(void *), void *arg, uint32_t stack) {
    pthread_attr_t attr;
    pthread_t tid;
    int status = pthread_attr_init(&attr);
    if (status) return status;
    status = pthread_attr_setstacksize(&attr, stack);
    if (!status && !handle)
        status = pthread_attr_setdetachstate(&attr, PTHREAD_CREATE_DETACHED);
    if (!status)
        status = pthread_create(&tid, &attr, entry, arg);
    if (!status && handle)
        *handle = (uintptr_t)tid;
    pthread_attr_destroy(&attr);
    return status;
}

int synJoin(uintptr_t handle) {
    return pthread_join((pthread_t)handle, NULL);
}

void synSetName(const char *name) {
    char label[16];
    snprintf(label, sizeof(label), "%.15s", name);
    pthread_setname_np(pthread_self(), label);
}

uint32_t synCpuCount(void) {
    long n = sysconf(_SC_NPROCESSORS_ONLN);
    return n > 0 ? (uint32_t)n : 1;
}

int64_t synClock(int monotonic) {
    struct timespec ts;
    if (clock_gettime(monotonic ? CLOCK_MONOTONIC : CLOCK_REALTIME, &ts)) return 0;
    return (int64_t)ts.tv_sec * 1000000000 + ts.tv_nsec;
}

void synSleep(int32_t us) {
    if (us <= 0) {
        sched_yield();
        return;
    }
    struct timespec delay = {us / 1000000, (us % 1000000) * 1000L};
    while (nanosleep(&delay, &delay) && errno == EINTR) {}
}

int synStat(const char *path, uint32_t *mode, uint32_t *low, uint32_t *high, int32_t *mtime) {
    struct stat info;
    if (stat(path, &info)) return -1;
    *mode = info.st_mode;
    *low = (uint32_t)info.st_size;
    *high = (uint32_t)((uint64_t)info.st_size >> 32);
    *mtime = (int32_t)info.st_mtime;
    return 0;
}

char *synReadDir(void *dir) {
    struct dirent *entry = readdir(dir);
    return entry ? entry->d_name : NULL;
}

int synLock(int fd, int16_t type) {
    struct flock lock = {.l_type = type, .l_whence = SEEK_SET};
    return fcntl(fd, F_SETLK, &lock);
}

FILE *synStderr(void) {
    return stderr;
}
