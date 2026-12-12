#import <Foundation/Foundation.h>
#import <libproc.h>
#import <mach/mach_time.h>
#import <sys/resource.h>
#import <time.h>
#import <unistd.h>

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

// Run outside the measurement windows in the observer. Two consecutive
// proc_pid_rusage calls bound the cost of reading our *own* process. The
// actual idle measurement reads another process and has a separate sleeper.
int counter_control(uint64_t target_ns, uint64_t *out) {
    struct rusage_info_v6 a = {0}, b = {0};
    int pid = getpid();
    if (proc_pid_rusage(pid, RUSAGE_INFO_V6, (rusage_info_t *)&a)) return -1;
    uint64_t begin = clock_gettime_nsec_np(CLOCK_PROCESS_CPUTIME_ID);
    uint64_t elapsed = 0;
    uint64_t limit = clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW) + 5000000000ull;
    if (target_ns) {
        volatile uint64_t x = begin;
        do {
            for (int i = 0; i < 128; ++i) x = (x ^ (x >> 5)) * 6364136223846793005ull + 1;
            if (clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW) > limit) return -1;
            elapsed = clock_gettime_nsec_np(CLOCK_PROCESS_CPUTIME_ID) - begin;
        } while (elapsed < target_ns);
    }
    if (proc_pid_rusage(pid, RUSAGE_INFO_V6, (rusage_info_t *)&b)) return -1;
    out[0] = elapsed;
    out[1] = b.ri_system_time + b.ri_user_time - a.ri_system_time - a.ri_user_time;
    out[2] = b.ri_energy_nj - a.ri_energy_nj;
    out[3] = b.ri_billed_energy - a.ri_billed_energy;
    out[4] = b.ri_instructions - a.ri_instructions;
    out[5] = b.ri_cycles - a.ri_cycles;
    return 0;
}
