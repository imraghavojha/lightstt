// Only enumerate children of the test process. No process names, paths or arguments.
#include <libproc.h>
#include <sys/proc_info.h>

int workers(int parent, int *pids, int capacity) {
    int size = capacity * sizeof(int);
    int bytes = proc_listpids(PROC_PPID_ONLY, parent, pids, size);
    if (bytes < 0 || bytes >= size || bytes % sizeof(int)) return -1;
    return bytes / sizeof(int);
}

// Count retired workers too. Sum these counters with the one verified live
// helper and the app at each boundary. A missed short-lived PID still counts.
#include <sys/resource.h>

int retired(int parent, uint64_t *out) {
    struct rusage_info_v6 stats = {0};
    if (proc_pid_rusage(parent, RUSAGE_INFO_V6, (rusage_info_t *)&stats)) return -1;
    out[0] = stats.ri_child_user_time + stats.ri_child_system_time;
    out[1] = stats.ri_child_interrupt_wkups;
    out[2] = stats.ri_child_pkg_idle_wkups;
    return 0;
}
