#include <sys/mman.h>
#include <fcntl.h>
static inline int transport_open(const char *key, int flags, mode_t mode) {
    return shm_open(key, flags, mode);
}
