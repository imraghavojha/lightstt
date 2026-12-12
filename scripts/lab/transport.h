#include <sys/mman.h>
#include <fcntl.h>
static inline int transport_open(const char *key, int flags, mode_t mode) {
    return shm_open(key, flags, mode);
}
#include <stddef.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <unistd.h>
#include <stdlib.h>

static inline int pcm_channel(int fd[2]) {
    return socketpair(AF_UNIX, SOCK_STREAM, 0, fd);
}
static inline int pcm_write(int channel, const void *data, size_t bytes, const char *name) {
    int fd = shm_open(name, O_RDWR | O_CREAT | O_EXCL, 0600);
    if (fd < 0) return -1;
    int rc = -1;
    if (shm_unlink(name) != 0 || ftruncate(fd, bytes) != 0) goto cleanup;
    void *mapping = mmap(NULL, bytes, PROT_READ|PROT_WRITE, MAP_SHARED, fd, 0);
    if (mapping == MAP_FAILED) goto cleanup;
    memcpy(mapping, data, bytes);
    munmap(mapping, bytes);

    struct msghdr msg = {0};
    unsigned char id = 1;
    struct iovec body = {&id, 1};
    union { struct cmsghdr align; unsigned char data[CMSG_SPACE(sizeof(int))]; } control = {0};
    msg.msg_iov = &body;
    msg.msg_iovlen = 1;
    msg.msg_control = control.data;
    msg.msg_controllen = sizeof(control.data);
    struct cmsghdr *header = CMSG_FIRSTHDR(&msg);
    header->cmsg_level = SOL_SOCKET;
    header->cmsg_type = SCM_RIGHTS;
    header->cmsg_len = CMSG_LEN(sizeof(int));
    memcpy(CMSG_DATA(header), &fd, sizeof(fd));
    if (sendmsg(channel, &msg, MSG_DONTWAIT) == 1) rc = 0;
cleanup:
    close(fd);
    return rc;
}

static inline int pcm_read(int channel, void *data, size_t bytes) {
    struct msghdr msg = {0};
    unsigned char id = 0;
    struct iovec body = {&id, 1};
    union { struct cmsghdr align; unsigned char data[CMSG_SPACE(sizeof(int))]; } control = {0};
    msg.msg_iov = &body;
    msg.msg_iovlen = 1;
    msg.msg_control = control.data;
    msg.msg_controllen = sizeof(control.data);
    if (recvmsg(channel, &msg, MSG_DONTWAIT) != 1) return -1;
    struct cmsghdr *header = CMSG_FIRSTHDR(&msg);
    if (!header || header->cmsg_level != SOL_SOCKET || header->cmsg_type != SCM_RIGHTS ||
        header->cmsg_len != CMSG_LEN(sizeof(int))) return -2;
    int fd = -1;
    memcpy(&fd, CMSG_DATA(header), sizeof(fd));
    struct stat st = {0};
    if (fd < 0) return -3;
    if (id != 1 || fstat(fd, &st) != 0 || st.st_size < bytes) { close(fd); return -4; }
    void *mapping = mmap(NULL, bytes, PROT_READ, MAP_SHARED, fd, 0);
    close(fd);
    if (mapping == MAP_FAILED) return -5;
    memcpy(data, mapping, bytes);
    return munmap(mapping, bytes);
}
