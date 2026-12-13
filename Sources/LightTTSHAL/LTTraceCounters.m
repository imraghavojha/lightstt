#import "LightTTSHAL.h"
#import <libproc.h>
#import <mach/mach_time.h>
#import <sys/resource.h>

BOOL LTReadCounters(pid_t pid, LTTraceCounters *out) {
    struct rusage_info_v6 info = {0};
    if (proc_pid_rusage(pid, RUSAGE_INFO_V6, (rusage_info_t *)&info)) return NO;
    mach_timebase_info_data_t timebase;
    if (mach_timebase_info(&timebase) != KERN_SUCCESS || !timebase.denom) return NO;
    double scale = (double)timebase.numer / timebase.denom;
    out->cpuUS = (uint64_t)((info.ri_user_time + info.ri_system_time) * scale / 1000);
    out->footprint = info.ri_phys_footprint;
    out->peak = info.ri_lifetime_max_phys_footprint;
    out->resident = info.ri_resident_size;
    out->readBytes = info.ri_diskio_bytesread;
    out->writtenBytes = info.ri_diskio_byteswritten;
    out->wakeups = info.ri_interrupt_wkups;
    out->idleWakeups = info.ri_pkg_idle_wkups;
    out->energyNJ = info.ri_energy_nj;
    return YES;
}
