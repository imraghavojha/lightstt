// Snapshot counts in the observed tree only. Never export descriptors,
// paths, thread names, register values or virtual addresses.
#include <libproc.h>
#include <sys/proc_info.h>

int lifetime(int pid, uint64_t *out) {
    struct proc_taskinfo task = {0};
    struct proc_fdinfo files[4096];
    if (proc_pidinfo(pid, PROC_PIDTASKINFO, 0, &task, sizeof(task)) != sizeof(task)) return -1;
    int bytes = proc_pidinfo(pid, PROC_PIDLISTFDS, 0, files, sizeof(files));
    if (bytes <= 0 || bytes >= sizeof(files) || bytes % sizeof(*files)) return -1;
    out[0] = bytes / sizeof(*files);
    out[1] = task.pti_threadnum;
    out[2] = task.pti_csw;
    out[3] = task.pti_faults;
    out[4] = task.pti_pageins;
    return 0;
}
