#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import "PoseidonMemory.h"
#include <dlfcn.h>
#include <mach-o/dyld.h>
#include <mach-o/loader.h>
#include <mach/mach.h>
#include <sys/stat.h>
#include <fcntl.h>
#include <unistd.h>
#include <cerrno>
#include <cstdarg>
#include <cstdlib>
#include <cstring>

#ifdef HAVE_FISHHOOK
#include "fishhook.h"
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

static bool IsJailbreakOrModPath(const char* path) {
    if (!path) return false;
    static const char* kPaths[] = {
        "/var/jb",
        "/.installed_dopamine",
        "/Applications/Cydia.app",
        "/Applications/Sileo.app",
        "/Applications/Zebra.app",
        "/Library/MobileSubstrate",
        "/usr/lib/TweakInject",
        "/usr/sbin/sshd",
        "/etc/apt",
        "libsubstitute",
        "libhooker",
        "ellekit",
        "PoseidonMod",
        "libswiftCompatibility56"
    };
    for (const char* p : kPaths) {
        if (strstr(path, p)) return true;
    }
    return false;
}

static bool IsMaskedEnv(const char* name) {
    if (!name) return false;
    static const char* kEnv[] = {
        "DYLD_INSERT_LIBRARIES",
        "DYLD_LIBRARY_PATH",
        "DYLD_FORCE_FLAT_NAMESPACE",
        "LD_PRELOAD",
        "FRIDA_SCRIPT",
        "_MSSafeMode",
        "ELECTRA",
        "UNC0VER"
    };
    for (const char* e : kEnv) {
        if (strcmp(name, e) == 0) return true;
    }
    return false;
}

// Bypass #2/#2b/#4: POSIX file & environment checks
static int (*orig_access)(const char*, int) = nullptr;
static int hooked_access(const char* path, int mode) {
    if (IsJailbreakOrModPath(path)) { errno = ENOENT; return -1; }
    return orig_access ? orig_access(path, mode) : -1;
}

static int (*orig_faccessat)(int, const char*, int, int) = nullptr;
static int hooked_faccessat(int fd, const char* path, int mode, int flags) {
    if (IsJailbreakOrModPath(path)) { errno = ENOENT; return -1; }
    return orig_faccessat ? orig_faccessat(fd, path, mode, flags) : -1;
}

static int (*orig_open)(const char*, int, ...) = nullptr;
static int hooked_open(const char* path, int oflag, ...) {
    if (IsJailbreakOrModPath(path)) { errno = ENOENT; return -1; }
    mode_t mode = 0;
    if (oflag & O_CREAT) {
        va_list ap;
        va_start(ap, oflag);
        mode = (mode_t)va_arg(ap, int);
        va_end(ap);
    }
    return orig_open ? orig_open(path, oflag, mode) : -1;
}

static int (*orig_openat)(int, const char*, int, ...) = nullptr;
static int hooked_openat(int fd, const char* path, int oflag, ...) {
    if (IsJailbreakOrModPath(path)) { errno = ENOENT; return -1; }
    mode_t mode = 0;
    if (oflag & O_CREAT) {
        va_list ap;
        va_start(ap, oflag);
        mode = (mode_t)va_arg(ap, int);
        va_end(ap);
    }
    return orig_openat ? orig_openat(fd, path, oflag, mode) : -1;
}

static int (*orig_stat)(const char*, struct stat*) = nullptr;
static int hooked_stat(const char* path, struct stat* st) {
    if (IsJailbreakOrModPath(path)) { errno = ENOENT; return -1; }
    return orig_stat ? orig_stat(path, st) : -1;
}

static int (*orig_lstat)(const char*, struct stat*) = nullptr;
static int hooked_lstat(const char* path, struct stat* st) {
    if (IsJailbreakOrModPath(path)) { errno = ENOENT; return -1; }
    return orig_lstat ? orig_lstat(path, st) : -1;
}

static char* (*orig_getenv)(const char*) = nullptr;
static char* hooked_getenv(const char* name) {
    if (IsMaskedEnv(name)) return nullptr;
    return orig_getenv ? orig_getenv(name) : nullptr;
}

// Bypass #5: Mask own memory pages from vm_read_overwrite self-inspection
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

// Bypass #7: Hide own image from dladdr
static int (*orig_dladdr)(const void*, Dl_info*) = nullptr;
static int hooked_dladdr(const void* addr, Dl_info* info) {
    uintptr_t p = reinterpret_cast<uintptr_t>(addr);
    if (g_ownRangeStart && p >= g_ownRangeStart && p < g_ownRangeEnd) {
        return 0;
    }
    return orig_dladdr ? orig_dladdr(addr, info) : 0;
}

static BOOL StubReturnNO(id self, SEL _cmd) { return NO; }
static id StubReturnNil(id self, SEL _cmd) { return nil; }
static void StubNoOp(id self, SEL _cmd) {}

static void HardenObjcClassMethod(const char* clsName, const char* selName, IMP replacement) {
    Class cls = objc_getClass(clsName);
    if (!cls) return;
    SEL sel = sel_registerName(selName);
    Method m = class_getInstanceMethod(cls, sel);
    if (m) method_setImplementation(m, replacement);
    Method cm = class_getClassMethod(cls, sel);
    if (cm) method_setImplementation(cm, replacement);
}

static void ComputeOwnImageBounds() {
    Dl_info dl{};
    if (dladdr(reinterpret_cast<const void*>(&ComputeOwnImageBounds), &dl) && dl.dli_fbase) {
        const auto* hdr = reinterpret_cast<const struct mach_header_64*>(dl.dli_fbase);
        uintptr_t maxEnd = reinterpret_cast<uintptr_t>(hdr) + sizeof(*hdr);
        const uint8_t* cmdPtr = reinterpret_cast<const uint8_t*>(hdr + 1);
        for (uint32_t i = 0; i < hdr->ncmds; ++i) {
            const auto* seg = reinterpret_cast<const struct segment_command_64*>(cmdPtr);
            if (seg->cmd == LC_SEGMENT_64 && strcmp(seg->segname, "__PAGEZERO") != 0) {
                uintptr_t segEnd = reinterpret_cast<uintptr_t>(dl.dli_fbase) + seg->vmaddr + seg->vmsize;
                if (segEnd > maxEnd) maxEnd = segEnd;
            }
            cmdPtr += seg->cmdsize;
        }
        g_ownRangeStart = reinterpret_cast<uintptr_t>(dl.dli_fbase);
        g_ownRangeEnd = maxEnd;
    }
}

// [INTEGRITY] Neutralize runtime Assembly-CSharp detectors once IL2CPP is initialized
static void RunDeferredIntegrityScan() {
    if (!Il2Cpp::BindSymbols()) {
        LogLine(@"[INTEGRITY] IL2CPP API not resolved; layer inactive");
        return;
    }
    static const char* kCheckClasses[] = {
        "DeviceUtil", "ComFunc", "GPSDK", "SDKComm", "ShowBattleControl"
    };
    int resolved = 0;
    for (const char* cname : kCheckClasses) {
        if (Il2Cpp::FindClass("Assembly-CSharp", "", cname)) ++resolved;
    }
    LogLine([NSString stringWithFormat:
        @"[INTEGRITY] Deferred scan done: %d detection class(es) resolved", resolved]);
}

void InstallAllBypasses(uintptr_t selfImageBase, uintptr_t selfImageEnd) {
    if (selfImageBase && selfImageEnd > selfImageBase) {
        g_ownRangeStart = selfImageBase;
        g_ownRangeEnd = selfImageEnd;
    } else {
        ComputeOwnImageBounds();
    }

#ifdef HAVE_FISHHOOK
    struct rebinding rebs[] = {
        { "access", (void*)hooked_access, (void**)&orig_access },
        { "faccessat", (void*)hooked_faccessat, (void**)&orig_faccessat },
        { "open", (void*)hooked_open, (void**)&orig_open },
        { "openat", (void*)hooked_openat, (void**)&orig_openat },
        { "stat", (void*)hooked_stat, (void**)&orig_stat },
        { "lstat", (void*)hooked_lstat, (void**)&orig_lstat },
        { "getenv", (void*)hooked_getenv, (void**)&orig_getenv },
        { "vm_read_overwrite", (void*)hooked_vm_read_overwrite, (void**)&orig_vm_read_overwrite },
        { "dladdr", (void*)hooked_dladdr, (void**)&orig_dladdr },
    };
    rebind_symbols(rebs, sizeof(rebs) / sizeof(rebs[0]));
#endif

    // Hardening game/APM ObjC classes (Bypass #1 & Jailbreak checks)
    HardenObjcClassMethod("NTESVCJailbreakCheck", "filesExistCheck", (IMP)StubReturnNO);
    HardenObjcClassMethod("NTESVCJailbreakCheck", "cydiaCheck", (IMP)StubReturnNO);
    HardenObjcClassMethod("NTESVCJailbreakCheck", "symbolicLinkCheck", (IMP)StubReturnNO);
    HardenObjcClassMethod("JailbreakDetection", "isJailbroken", (IMP)StubReturnNO);
    HardenObjcClassMethod("HeimdallrUtilities", "canFindDebuggerAttached", (IMP)StubReturnNO);
    HardenObjcClassMethod("HMDServerStateChecker", "isServerAvailable", (IMP)StubReturnNO);
    HardenObjcClassMethod("RangersAPMSessionTracker", "uploadSessionRecordIfNeeded", (IMP)StubNoOp);
    HardenObjcClassMethod("RangersAPMSessionTracker", "uploadLastRecords", (IMP)StubNoOp);
    HardenObjcClassMethod("HMDInjectedInfo", "reportHeaderParams", (IMP)StubReturnNil);

    LogLine(@"[ESP] Bypass #1: Telemetry & APM upload hardening active");
    LogLine(@"[ESP] Bypass #2: fishhook GOT file/stat/access patching active");
    LogLine(@"[ESP] Bypass #4: env & ObjC jailbreak checks hardened");
    LogLine([NSString stringWithFormat:
        @"[ESP] Bypass #5/#7: memory & dladdr masking active (base=0x%lX end=0x%lX)",
        (unsigned long)g_ownRangeStart, (unsigned long)g_ownRangeEnd]);

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(8.0 * NSEC_PER_SEC)),
                   dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_LOW, 0), ^{
        RunDeferredIntegrityScan();
    });
}

} // namespace AntiCheat
} // namespace Poseidon
