#import "PoseidonMemory.h"
#import "PoseidonConfig.h"
#include <dlfcn.h>
#include <cstring>

namespace Poseidon {

bool ReadIl2CppString(uintptr_t il2cppStrPtr, char* buf, size_t bufLen) {
    if (!buf || bufLen == 0) return false;
    buf[0] = '\0';
    int32_t len = 0;
    if (!ReadValue(il2cppStrPtr + 0x10, len) || len <= 0 || len > 256) return false;
    uint16_t utf16[256] = {};
    if (!SafeRead(il2cppStrPtr + 0x14, utf16, static_cast<size_t>(len) * sizeof(uint16_t))) {
        return false;
    }
    size_t outIdx = 0;
    for (int32_t i = 0; i < len && outIdx + 1 < bufLen; ++i) {
        uint16_t ch = utf16[i];
        buf[outIdx++] = (ch < 0x80) ? static_cast<char>(ch) : '?';
    }
    buf[outIdx] = '\0';
    return true;
}

namespace Il2Cpp {

struct Api {
    void* (*domain_get)() = nullptr;
    const void** (*domain_get_assemblies)(void* domain, size_t* size) = nullptr;
    void* (*assembly_get_image)(const void* assembly) = nullptr;
    const char* (*image_get_name)(void* image) = nullptr;
    void* (*class_from_name)(void* image, const char* namespaze, const char* name) = nullptr;
    void* (*class_get_method_from_name)(void* klass, const char* name, int argsCount) = nullptr;
    void* (*class_get_field_from_name)(void* klass, const char* name) = nullptr;
    size_t (*field_get_offset)(void* field) = nullptr;
    void (*field_static_get_value)(void* field, void* value) = nullptr;
    void (*field_static_set_value)(void* field, void* value) = nullptr;
    void* (*runtime_invoke)(const void* method, void* obj, void** params, void** exc) = nullptr;
    void* (*thread_attach)(void* domain) = nullptr;
    bool bound = false;
};

static Api g_api;

static void* ResolveSym(const char* name) {
    return dlsym(RTLD_DEFAULT, name);
}

bool BindSymbols() {
    if (g_api.bound) return true;
    g_api.domain_get = reinterpret_cast<decltype(g_api.domain_get)>(ResolveSym("il2cpp_domain_get"));
    g_api.domain_get_assemblies = reinterpret_cast<decltype(g_api.domain_get_assemblies)>(ResolveSym("il2cpp_domain_get_assemblies"));
    g_api.assembly_get_image = reinterpret_cast<decltype(g_api.assembly_get_image)>(ResolveSym("il2cpp_assembly_get_image"));
    g_api.image_get_name = reinterpret_cast<decltype(g_api.image_get_name)>(ResolveSym("il2cpp_image_get_name"));
    g_api.class_from_name = reinterpret_cast<decltype(g_api.class_from_name)>(ResolveSym("il2cpp_class_from_name"));
    g_api.class_get_method_from_name = reinterpret_cast<decltype(g_api.class_get_method_from_name)>(ResolveSym("il2cpp_class_get_method_from_name"));
    g_api.class_get_field_from_name = reinterpret_cast<decltype(g_api.class_get_field_from_name)>(ResolveSym("il2cpp_class_get_field_from_name"));
    g_api.field_get_offset = reinterpret_cast<decltype(g_api.field_get_offset)>(ResolveSym("il2cpp_field_get_offset"));
    g_api.field_static_get_value = reinterpret_cast<decltype(g_api.field_static_get_value)>(ResolveSym("il2cpp_field_static_get_value"));
    g_api.field_static_set_value = reinterpret_cast<decltype(g_api.field_static_set_value)>(ResolveSym("il2cpp_field_static_set_value"));
    g_api.runtime_invoke = reinterpret_cast<decltype(g_api.runtime_invoke)>(ResolveSym("il2cpp_runtime_invoke"));
    g_api.thread_attach = reinterpret_cast<decltype(g_api.thread_attach)>(ResolveSym("il2cpp_thread_attach"));

    g_api.bound = (g_api.domain_get && g_api.domain_get_assemblies &&
                   g_api.assembly_get_image && g_api.image_get_name &&
                   g_api.class_from_name && g_api.class_get_method_from_name &&
                   g_api.runtime_invoke);
    return g_api.bound;
}

bool IsReady() {
    return g_api.bound;
}

void AttachCurrentThread() {
    if (g_api.bound && g_api.thread_attach && g_api.domain_get) {
        void* dom = g_api.domain_get();
        if (dom) g_api.thread_attach(dom);
    }
}

uintptr_t FindClass(const char* assemblyName, const char* namespaze, const char* className) {
    if (!BindSymbols()) return 0;
    void* domain = g_api.domain_get();
    if (!domain) return 0;
    size_t count = 0;
    const void** assemblies = g_api.domain_get_assemblies(domain, &count);
    for (size_t i = 0; i < count; ++i) {
        void* image = g_api.assembly_get_image(assemblies[i]);
        if (!image) continue;
        const char* imgName = g_api.image_get_name(image);
        if (imgName && strstr(imgName, assemblyName)) {
            void* klass = g_api.class_from_name(image, namespaze ? namespaze : "", className);
            if (klass) return reinterpret_cast<uintptr_t>(klass);
        }
    }
    return 0;
}

uintptr_t FindMethod(uintptr_t klass, const char* name, int argCount) {
    if (!g_api.bound || !klass || !name) return 0;
    return reinterpret_cast<uintptr_t>(
        g_api.class_get_method_from_name(reinterpret_cast<void*>(klass), name, argCount)
    );
}

static uintptr_t g_cameraClass = 0;
static uintptr_t g_mGetMain = 0;
static uintptr_t g_mWorldToScreen = 0;
static uintptr_t g_mGetFov = 0;
static uintptr_t g_mSetFov = 0;
static uintptr_t g_mGetOrthoSize = 0;
static uintptr_t g_mSetOrthoSize = 0;
static uintptr_t g_mGetOrtho = 0;
static uintptr_t g_mGetPixelW = 0;
static uintptr_t g_mGetPixelH = 0;

static void EnsureCameraMethods() {
    if (g_cameraClass) return;
    g_cameraClass = FindClass("UnityEngine.CoreModule.dll", "UnityEngine", "Camera");
    if (!g_cameraClass) {
        g_cameraClass = FindClass("UnityEngine", "UnityEngine", "Camera");
    }
    if (!g_cameraClass) return;

    g_mGetMain = FindMethod(g_cameraClass, "get_main", 0);
    g_mWorldToScreen = FindMethod(g_cameraClass, "WorldToScreenPoint_Injected", 3);
    g_mGetFov = FindMethod(g_cameraClass, "get_fieldOfView", 0);
    g_mSetFov = FindMethod(g_cameraClass, "set_fieldOfView", 1);
    g_mGetOrthoSize = FindMethod(g_cameraClass, "get_orthographicSize", 0);
    g_mSetOrthoSize = FindMethod(g_cameraClass, "set_orthographicSize", 1);
    g_mGetOrtho = FindMethod(g_cameraClass, "get_orthographic", 0);
    g_mGetPixelW = FindMethod(g_cameraClass, "get_pixelWidth", 0);
    g_mGetPixelH = FindMethod(g_cameraClass, "get_pixelHeight", 0);
}

static bool InvokeRaw(uintptr_t method, void* obj, void** params, void* outVal, size_t outSize) {
    if (!g_api.bound || !method) return false;
    void* exc = nullptr;
    void* res = g_api.runtime_invoke(reinterpret_cast<const void*>(method), obj, params, &exc);
    if (exc || !res) return false;
    if (outVal && outSize > 0) {
        // il2cpp_runtime_invoke returns pointer to boxed primitive (payload at +0x10)
        return SafeRead(reinterpret_cast<uintptr_t>(res) + 0x10, outVal, outSize);
    }
    return true;
}

uintptr_t GetMainCamera() {
    EnsureCameraMethods();
    if (!g_mGetMain || !g_api.runtime_invoke) return 0;
    void* exc = nullptr;
    void* cam = g_api.runtime_invoke(reinterpret_cast<const void*>(g_mGetMain), nullptr, nullptr, &exc);
    return exc ? 0 : reinterpret_cast<uintptr_t>(cam);
}

bool WorldToScreen(uintptr_t camera, const Vec3& world, Vec3& outScreen) {
    EnsureCameraMethods();
    if (!camera || !g_mWorldToScreen) return false;
    Vec3 inPos = world;
    int32_t eye = 2; // MonoOrStereoscopicEye.Mono
    Vec3 out{};
    void* args[3] = { &inPos, &eye, &out };
    void* exc = nullptr;
    g_api.runtime_invoke(reinterpret_cast<const void*>(g_mWorldToScreen),
                         reinterpret_cast<void*>(camera), args, &exc);
    if (exc) return false;
    outScreen = out;
    return outScreen.z > 0.01f;
}

float GetCameraFov(uintptr_t camera) {
    EnsureCameraMethods();
    float fov = 0.0f;
    InvokeRaw(g_mGetFov, reinterpret_cast<void*>(camera), nullptr, &fov, sizeof(fov));
    return fov;
}

void SetCameraFov(uintptr_t camera, float fov) {
    EnsureCameraMethods();
    if (!camera || !g_mSetFov) return;
    void* args[1] = { &fov };
    void* exc = nullptr;
    g_api.runtime_invoke(reinterpret_cast<const void*>(g_mSetFov),
                         reinterpret_cast<void*>(camera), args, &exc);
}

float GetCameraOrthoSize(uintptr_t camera) {
    EnsureCameraMethods();
    float sz = 0.0f;
    InvokeRaw(g_mGetOrthoSize, reinterpret_cast<void*>(camera), nullptr, &sz, sizeof(sz));
    return sz;
}

void SetCameraOrthoSize(uintptr_t camera, float size) {
    EnsureCameraMethods();
    if (!camera || !g_mSetOrthoSize) return;
    void* args[1] = { &size };
    void* exc = nullptr;
    g_api.runtime_invoke(reinterpret_cast<const void*>(g_mSetOrthoSize),
                         reinterpret_cast<void*>(camera), args, &exc);
}

bool IsCameraOrtho(uintptr_t camera) {
    EnsureCameraMethods();
    uint8_t ortho = 0;
    InvokeRaw(g_mGetOrtho, reinterpret_cast<void*>(camera), nullptr, &ortho, sizeof(ortho));
    return ortho != 0;
}

int GetCameraPixelWidth(uintptr_t camera) {
    EnsureCameraMethods();
    int32_t w = 0;
    InvokeRaw(g_mGetPixelW, reinterpret_cast<void*>(camera), nullptr, &w, sizeof(w));
    return w;
}

int GetCameraPixelHeight(uintptr_t camera) {
    EnsureCameraMethods();
    int32_t h = 0;
    InvokeRaw(g_mGetPixelH, reinterpret_cast<void*>(camera), nullptr, &h, sizeof(h));
    return h;
}

bool ReadShowPlayerSnapshot(uintptr_t showPlayerPtr, EntitySnapshot& out) {
    if (showPlayerPtr < 0x100000) return false;
    const FieldOffsets& o = Settings::Shared().offsets;
    out = EntitySnapshot{};
    out.showEntityPtr = showPlayerPtr;

    if (!ReadValue(showPlayerPtr + o.guid, out.guid)) return false;
    ReadValue(showPlayerPtr + o.entityId, out.entityId);
    ReadValue(showPlayerPtr + o.bornPos, out.worldPos);
    ReadValue(showPlayerPtr + o.originHeroId, out.originHeroId);
    ReadValue(showPlayerPtr + o.logicFighter, out.logicFighterPtr);
    if (out.logicFighterPtr >= 0x100000) {
        ReadValue(out.logicFighterPtr + o.lastTargetId, out.lastTargetId);
    }
    out.valid = (out.guid != 0);
    return out.valid;
}

} // namespace Il2Cpp
} // namespace Poseidon
