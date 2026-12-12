#import <Foundation/Foundation.h>
#import <libproc.h>
#import <mach/mach_time.h>
#import <sys/resource.h>

double nanos(void) {
    mach_timebase_info_data_t info;
    mach_timebase_info(&info);
    return (double)info.numer / info.denom;
}

int counters(int pid, uint64_t *out) {
    struct rusage_info_v6 stats = {0};
    if (proc_pid_rusage(pid, RUSAGE_INFO_V6, (rusage_info_t *)&stats)) return -1;
    out[0] = stats.ri_user_time + stats.ri_system_time;
    out[1] = stats.ri_interrupt_wkups;
    out[2] = stats.ri_pkg_idle_wkups;
    out[3] = stats.ri_energy_nj;
    out[4] = stats.ri_phys_footprint;
    out[5] = stats.ri_lifetime_max_phys_footprint;
    out[6] = stats.ri_resident_size;
    out[7] = stats.ri_diskio_bytesread;
    out[8] = stats.ri_diskio_byteswritten;
    return 0;
}
