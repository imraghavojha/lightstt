// Only enumerate children of the test process. No process names, paths or arguments.
#include <libproc.h>
#include <sys/proc_info.h>

int workers(int parent, int *pids, int capacity) {
    int size = capacity * sizeof(int);
    int bytes = proc_listpids(PROC_PPID_ONLY, parent, pids, size);
    if (bytes < 0 || bytes >= size || bytes % sizeof(int)) return -1;
    return bytes / sizeof(int);
}
