#include <libproc.h>
#include <sys/proc_info.h>
#include <stdint.h>

int context(int pid,uint64_t *out) {
    struct proc_taskinfo task = {0};
    if (proc_pidinfo(pid, PROC_PIDTASKINFO,0,&task,sizeof(task)) != sizeof(task)) return -1;
    out[0] = task.pti_csw;
    out[1] = task.pti_faults;
    out[2] = task.pti_pageins;
    out[3] = task.pti_syscalls_mach;
    out[4] = task.pti_syscalls_unix;
    out[5] = task.pti_messages_sent;
    out[6] = task.pti_messages_received;
    out[7] = task.pti_threadnum;
    return 0;
}
