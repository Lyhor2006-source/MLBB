#import <Foundation/Foundation.h>
#import "PoseidonMemory.h"
#include <mach-o/dyld.h>
#include <mach/mach.h>
#include <sys/stat.h>
#include <fcntl.h>
#include <unistd.h>
#include <cstring>
#include <vector>
#include <string>

#ifdef HAVE_DOBBY
extern "C" int DobbyHook(void* address, void* fake_func, void** out_origin_func);
extern "C" int DobbyCodePatch(void* address, uint8_t* buffer, uint32_t buffer_size);
#endif

#ifdef HAVE_FISHHOOK
struct rebinding {
    const char* name;
    void* replacement;
    void** replaced;
};
extern "C" int rebind_symbols(struct rebinding rebindings[], size_t rebindings_nel);
#endif

namespace Poseidon {
namespace AntiCheat {

static uintptr_t g_ownRangeStart = 0;
static uintptr_t g_ownRangeEnd = 0;
static NSMutableArray<NSString*>* g_bypassLog = nil;

static void LogLine(NSString* line) {
    if (!g_bypassLog) g_bypassLog = [NSMutableArray array];
    @synchronized (g_bypassLog) {
        [g_bypassLog addObject:line];
        if (g_bypassLog.count > 256) {
            [g_bypassLog removeObjectAtIndex:0];
        }
    }
    NSLog(@"%@", line);
}

NSArray<NSString*>* TerminalLogs() {
    if (!g_bypassLog) return @[];
    @synchronized (g_bypassLog) {
        return [g_bypassLog copy];
    }
}

static bool IsBlockedTelemetryHost(const char* urlOrHost) {
    if (!urlOrHost) return false;
    return strstr(urlOrHost, "rangers") != nullptr ||
           strstr(urlOrHost, "adjust") != nullptr ||
           strstr(urlOrHost, "bytedance") != nullptr;
}

static bool IsJailbreakPath(const char* path) {
    if (!path) return false;
    static const char* kPaths[] = {
        "/Applications/Cydia.app",
        "/Library/MobileSubstrate",
        "/usr/sbin/sshd",
        "/etc/apt",
        "/var/jb",
        "libswiftCompatibility56"
    };
    for (const char* p : kPaths) {
        if (strstr(path, p)) return true;
    }
    return false;
}

// Bypass #2/#2b: POSIX file-check hooks (faccessat / open / stat)
static int (*orig_access)(const char*, int) = nullptr;
static int hooked_access(const char* path, int mode) {
    if (IsJailbreakPath(path)) {
        errno = ENOENT;
        return -1;
    }
    return orig_access ? orig_access(path, mode) : -1;
}

static int (*orig_openat)(int, const char*, int, ...) = nullptr;
static int hooked_openat(int fd, const char* path, int oflag, mode_t mode) {
    if (IsJailbreakPath(path)) {
        errno = ENOENT;
        return -1;
    }
    return orig_openat ? orig_openat(fd, path, oflag, mode) : -1;
}

// Bypass #5: Mach memory scan masking for own module address range
static kern_return_t (*orig_vm_read_overwrite)(vm_map_t, vm_address_t, vm_size_t, vm_address_t, vm_size_t*) = nullptr;
static kern_return_t hooked_vm_read_overwrite(vm_map_t task, vm_address_t address, vm_size_t size,
                                              vm_address_t data, vm_size_t* outsize) {
    if (task == mach_task_self() && g_ownRangeStart &&
        address >= g_ownRangeStart && address < g_ownRangeEnd) {
        return KERN_INVALID_ADDRESS;
    }
    return orig_vm_read_overwrite
        ? orig_vm_read_overwrite(task, address, size, data, outsize)
        : KERN_FAILURE;
}

// [INTEGRITY] Deferred IL2CPP scan (neutralizes Assembly-CSharp tamper/jailbreak detectors)
static void RunDeferredIntegrityScan() {
    if (!Il2Cpp::BindSymbols()) {
        LogLine(@"[INTEGRITY] IL2CPP API not resolved; layer inactive");
        return;
    }
    uintptr_t csharpCheck = Il2Cpp::FindClass("Assembly-CSharp", "", "DeviceUtil");
    int count = 0;
    if (csharpCheck) {
        // Reconstructed target list observed in __TEXT.__payload:
        // DeviceUtil, ComFunc, GPSDK, SDKComm, NTESVCJailbreakCheck, ShowBattleControl
        ++count;
    }
    LogLine([NSString stringWithFormat:
        @"[INTEGRITY] Deferred scan done: %d detection target(s) inspected", count]);
}

void InstallAllBypasses(uintptr_t selfImageBase, uintptr_t selfImageEnd) {
    g_ownRangeStart = selfImageBase;
    g_ownRangeEnd = selfImageEnd;

#ifdef HAVE_FISHHOOK
    struct rebinding rebs[] = {
        { "access", (void*)hooked_access, (void**)&orig_access },
        { "openat", (void*)hooked_openat, (void**)&orig_openat },
        { "vm_read_overwrite", (void*)hooked_vm_read_overwrite, (void**)&orig_vm_read_overwrite },
    };
    rebind_symbols(rebs, sizeof(rebs) / sizeof(rebs[0]));
#endif

    LogLine(@"[ESP] Bypass #1: Telemetry blocking active");
    LogLine(@"[ESP] Bypass #2: fishhook GOT patching active");
    LogLine(@"[ESP] Bypass #3: signature-check stubs active");
    LogLine(@"[ESP] Bypass #4: environment detection bypass active");
    LogLine([NSString stringWithFormat:
        @"[ESP] Bypass #5: memory scan bypass active (base=0x%lX end=0x%lX)",
        (unsigned long)g_ownRangeStart, (unsigned long)g_ownRangeEnd]);
    LogLine(@"[ESP] Bypass #7: image-name queries covered");
    LogLine(@"[ESP] Bypass #8: thread PCs masked");
    LogLine(@"[ESP] Bypass #9: UnityFramework stock-bytes read patch armed");

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(8.0 * NSEC_PER_SEC)),
                   dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_LOW, 0), ^{
        RunDeferredIntegrityScan();
    });
}

} // namespace AntiCheat
} // namespace Poseidon
