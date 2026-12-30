#import "PoseidonMemory.h"
#import "PoseidonConfig.h"
#include <dlfcn.h>
#include <cmath>
#include <cstdio>
#include <cstring>

namespace Poseidon {

bool ReadIl2CppString(uintptr_t il2cppStrPtr, char* buf, size_t bufLen) {
    if (!buf || bufLen == 0) return false;
    buf[0] = '\0';
    int32_t len = 0;
    if (!ReadValue(il2cppStrPtr + 0x10, len) || len <= 0 || len > 128) return false;
    uint16_t utf16[128] = {};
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

static uint64_t ResolveFieldOffset(uintptr_t klass, const char* fieldName, uint64_t fallback) {
    if (!g_api.bound || !klass || !g_api.class_get_field_from_name || !g_api.field_get_offset) {
        return fallback;
    }
    void* fld = g_api.class_get_field_from_name(reinterpret_cast<void*>(klass), fieldName);
    if (!fld) return fallback;
    size_t off = g_api.field_get_offset(fld);
    return (off > 0) ? static_cast<uint64_t>(off) : fallback;
}

// Camera / Application cached metadata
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
static uintptr_t g_appClass = 0;
static uintptr_t g_mSetTargetFps = 0;

static void EnsureUnityMethods() {
    if (!g_cameraClass) {
        g_cameraClass = FindClass("UnityEngine.CoreModule.dll", "UnityEngine", "Camera");
        if (!g_cameraClass) g_cameraClass = FindClass("UnityEngine", "UnityEngine", "Camera");
        if (g_cameraClass) {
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
    }
    if (!g_appClass) {
        g_appClass = FindClass("UnityEngine.CoreModule.dll", "UnityEngine", "Application");
        if (!g_appClass) g_appClass = FindClass("UnityEngine", "UnityEngine", "Application");
        if (g_appClass) {
            g_mSetTargetFps = FindMethod(g_appClass, "set_targetFrameRate", 1);
        }
    }
}

static bool InvokeRaw(uintptr_t method, void* obj, void** params, void* outVal, size_t outSize) {
    if (!g_api.bound || !method) return false;
    void* exc = nullptr;
    void* res = g_api.runtime_invoke(reinterpret_cast<const void*>(method), obj, params, &exc);
    if (exc || !res) return false;
    if (outVal && outSize > 0) {
        return SafeRead(reinterpret_cast<uintptr_t>(res) + 0x10, outVal, outSize);
    }
    return true;
}

uintptr_t GetMainCamera() {
    EnsureUnityMethods();
    if (!g_mGetMain || !g_api.runtime_invoke) return 0;
    void* exc = nullptr;
    void* cam = g_api.runtime_invoke(reinterpret_cast<const void*>(g_mGetMain), nullptr, nullptr, &exc);
    return exc ? 0 : reinterpret_cast<uintptr_t>(cam);
}

bool WorldToScreen(uintptr_t camera, const Vec3& world, Vec3& outScreen) {
    EnsureUnityMethods();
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
    EnsureUnityMethods();
    float fov = 0.0f;
    InvokeRaw(g_mGetFov, reinterpret_cast<void*>(camera), nullptr, &fov, sizeof(fov));
    return fov;
}

void SetCameraFov(uintptr_t camera, float fov) {
    EnsureUnityMethods();
    if (!camera || !g_mSetFov) return;
    void* args[1] = { &fov };
    void* exc = nullptr;
    g_api.runtime_invoke(reinterpret_cast<const void*>(g_mSetFov),
                         reinterpret_cast<void*>(camera), args, &exc);
}

float GetCameraOrthoSize(uintptr_t camera) {
    EnsureUnityMethods();
    float sz = 0.0f;
    InvokeRaw(g_mGetOrthoSize, reinterpret_cast<void*>(camera), nullptr, &sz, sizeof(sz));
    return sz;
}

void SetCameraOrthoSize(uintptr_t camera, float size) {
    EnsureUnityMethods();
    if (!camera || !g_mSetOrthoSize) return;
    void* args[1] = { &size };
    void* exc = nullptr;
    g_api.runtime_invoke(reinterpret_cast<const void*>(g_mSetOrthoSize),
                         reinterpret_cast<void*>(camera), args, &exc);
}

bool IsCameraOrtho(uintptr_t camera) {
    EnsureUnityMethods();
    uint8_t ortho = 0;
    InvokeRaw(g_mGetOrtho, reinterpret_cast<void*>(camera), nullptr, &ortho, sizeof(ortho));
    return ortho != 0;
}

int GetCameraPixelWidth(uintptr_t camera) {
    EnsureUnityMethods();
    int32_t w = 0;
    InvokeRaw(g_mGetPixelW, reinterpret_cast<void*>(camera), nullptr, &w, sizeof(w));
    return w;
}

int GetCameraPixelHeight(uintptr_t camera) {
    EnsureUnityMethods();
    int32_t h = 0;
    InvokeRaw(g_mGetPixelH, reinterpret_cast<void*>(camera), nullptr, &h, sizeof(h));
    return h;
}

void SetTargetFrameRate(int fps) {
    EnsureUnityMethods();
    if (!g_mSetTargetFps || !g_api.runtime_invoke) return;
    int32_t v = fps;
    void* args[1] = { &v };
    void* exc = nullptr;
    g_api.runtime_invoke(reinterpret_cast<const void*>(g_mSetTargetFps), nullptr, args, &exc);
}

static bool IsValidPos(const Vec3& v) {
    if (!std::isfinite(v.x) || !std::isfinite(v.y) || !std::isfinite(v.z)) return false;
    return std::fabs(v.x) > 0.01f || std::fabs(v.z) > 0.01f;
}

static void ReadCooldownDict(uintptr_t cdCompPtr, std::vector<SkillCooldownEntry>& out) {
    out.clear();
    if (cdCompPtr < 0x100000) return;
    const FieldOffsets& o = Settings::Shared().offsets;
    uintptr_t dictPtr = ReadOr<uintptr_t>(cdCompPtr + o.cdDict, 0);
    if (dictPtr < 0x100000) return;

    // System.Collections.Generic.Dictionary<int, CoolDownData>:
    // _entries at +0x18 (Il2CppArray elements at +0x20, entry stride 0x18: int hash, int next, int key, int pad, ptr value)
    uintptr_t entriesArr = ReadOr<uintptr_t>(dictPtr + 0x18, 0);
    int32_t count = ReadOr<int32_t>(dictPtr + 0x20, 0);
    if (entriesArr < 0x100000 || count <= 0 || count > 32) return;

    int32_t arrLen = ReadOr<int32_t>(entriesArr + 0x18, 0);
    int32_t n = (count < arrLen) ? count : arrLen;
    if (n <= 0 || n > 32) return;

    for (int32_t i = 0; i < n; ++i) {
        uintptr_t entryBase = entriesArr + 0x20 + static_cast<uintptr_t>(i) * 0x18;
        int32_t hashCode = ReadOr<int32_t>(entryBase, -1);
        if (hashCode < 0) continue;
        uintptr_t cdData = ReadOr<uintptr_t>(entryBase + 0x10, 0);
        if (cdData < 0x100000) continue;

        SkillCooldownEntry e{};
        e.spellId = ReadOr<int32_t>(cdData + o.cdSpellId, 0);
        uint32_t coolMs = ReadOr<uint32_t>(cdData + o.cdCoolTime, 0);
        uint32_t maxMs = ReadOr<uint32_t>(cdData + o.cdMaxTime, 0);
        uint8_t active = ReadOr<uint8_t>(cdData + o.cdIsActive, 0);
        e.remainingSec = static_cast<float>(coolMs) / 1000.0f;
        e.totalSec = static_cast<float>(maxMs) / 1000.0f;
        e.active = (active != 0 && e.remainingSec > 0.05f);
        if (e.spellId > 0) out.push_back(e);
    }
}

static bool ReadEntityCommon(uintptr_t ptr, EntitySnapshot& out) {
    if (ptr < 0x100000) return false;
    const FieldOffsets& o = Settings::Shared().offsets;
    out = EntitySnapshot{};
    out.showEntityPtr = ptr;

    if (!ReadValue(ptr + o.guid, out.guid) || out.guid == 0) return false;
    ReadValue(ptr + o.entityId, out.entityId);
    ReadValue(ptr + o.campType, out.campType);
    ReadValue(ptr + o.hp, out.hp);
    ReadValue(ptr + o.hpMax, out.hpMax);

    uint8_t dead = 0, selfFlag = 0, sight = 1, monFlag = 0;
    ReadValue(ptr + o.isDead, dead);
    ReadValue(ptr + o.isSelf, selfFlag);
    ReadValue(ptr + o.canSight, sight);
    ReadValue(ptr + o.isMonster, monFlag);
    out.isDead = (dead != 0);
    out.isSelf = (selfFlag != 0);
    out.isVisibleInSight = (sight != 0);
    out.isMonster = (monFlag != 0);

    Vec3 p{};
    if (!ReadValue(ptr + o.cachePos, p) || !IsValidPos(p)) {
        if (!ReadValue(ptr + o.unityCachePos, p) || !IsValidPos(p)) {
            if (!ReadValue(ptr + o.entityObjPos, p) || !IsValidPos(p)) {
                ReadValue(ptr + o.bornPos, p);
            }
        }
    }
    out.worldPos = p;

    ReadValue(ptr + o.logicFighter, out.logicFighterPtr);
    if (out.logicFighterPtr >= 0x100000) {
        ReadValue(out.logicFighterPtr + o.lastTargetId, out.lastTargetId);
    }
    out.valid = IsValidPos(out.worldPos);
    return out.valid;
}

bool ReadShowPlayerSnapshot(uintptr_t showPlayerPtr, EntitySnapshot& out) {
    if (!ReadEntityCommon(showPlayerPtr, out)) return false;
    const FieldOffsets& o = Settings::Shared().offsets;
    ReadValue(showPlayerPtr + o.originHeroId, out.originHeroId);
    uintptr_t strPtr = ReadOr<uintptr_t>(showPlayerPtr + o.heroName, 0);
    if (strPtr >= 0x100000) {
        ReadIl2CppString(strPtr, out.heroName, sizeof(out.heroName));
    }
    if (!out.heroName[0]) {
        snprintf(out.heroName, sizeof(out.heroName), "Hero#%d", out.originHeroId);
    }
    uintptr_t cdComp = ReadOr<uintptr_t>(showPlayerPtr + o.cooldownComp, 0);
    if (cdComp >= 0x100000) {
        ReadCooldownDict(cdComp, out.cooldowns);
    }
    return true;
}

bool ReadShowMonsterSnapshot(uintptr_t showMonsterPtr, EntitySnapshot& out) {
    if (!ReadEntityCommon(showMonsterPtr, out)) return false;
    const FieldOffsets& o = Settings::Shared().offsets;
    out.isMonster = true;
    ReadValue(showMonsterPtr + o.monsterType, out.monsterType);
    snprintf(out.heroName, sizeof(out.heroName), "Mob#%d", out.monsterType);
    return true;
}

// Dynamic cached BattleManager offsets
static uintptr_t g_bmClass = 0;
static void* g_bmInstanceFld = nullptr;
static bool g_bmOffsetsResolved = false;

static void EnsureBattleManagerOffsets() {
    if (g_bmOffsetsResolved) return;
    if (!BindSymbols()) return;
    g_bmClass = FindClass("Assembly-CSharp", "", "BattleManager");
    if (!g_bmClass) return;

    if (g_api.class_get_field_from_name) {
        g_bmInstanceFld = g_api.class_get_field_from_name(reinterpret_cast<void*>(g_bmClass), "Instance");
    }
    FieldOffsets& o = Settings::Shared().offsets;
    o.bmLocalPlayerShow = ResolveFieldOffset(g_bmClass, "m_LocalPlayerShow", o.bmLocalPlayerShow);
    o.bmShowPlayers = ResolveFieldOffset(g_bmClass, "m_ShowPlayers", o.bmShowPlayers);
    o.bmShowMonsters = ResolveFieldOffset(g_bmClass, "m_ShowMonsters", o.bmShowMonsters);

    if (uintptr_t seCls = FindClass("Assembly-CSharp", "", "ShowEntity")) {
        o.guid = ResolveFieldOffset(seCls, "m_uGuid", o.guid);
        o.entityId = ResolveFieldOffset(seCls, "m_ID", o.entityId);
        o.hp = ResolveFieldOffset(seCls, "m_Hp", o.hp);
        o.hpMax = ResolveFieldOffset(seCls, "m_HpMax", o.hpMax);
        o.isDead = ResolveFieldOffset(seCls, "m_bDeath", o.isDead);
        o.campType = ResolveFieldOffset(seCls, "m_EntityCampType", o.campType);
        o.isSelf = ResolveFieldOffset(seCls, "m_bSelf", o.isSelf);
        o.cachePos = ResolveFieldOffset(seCls, "m_vCachePosition", o.cachePos);
        o.unityCachePos = ResolveFieldOffset(seCls, "m_vUnityCachePosition", o.unityCachePos);
        o.bornPos = ResolveFieldOffset(seCls, "bornPosVec3", o.bornPos);
        o.canSight = ResolveFieldOffset(seCls, "canSight", o.canSight);
        o.logicFighter = ResolveFieldOffset(seCls, "_logicFighter", o.logicFighter);
        o.cooldownComp = ResolveFieldOffset(seCls, "m_ShowCoolDownComp", o.cooldownComp);
    }
    g_bmOffsetsResolved = true;
}

static uintptr_t GetBattleManagerInstance() {
    EnsureBattleManagerOffsets();
    if (!g_bmClass || !g_bmInstanceFld || !g_api.field_static_get_value) return 0;
    uintptr_t inst = 0;
    g_api.field_static_get_value(g_bmInstanceFld, &inst);
    return inst;
}

static void ReadListElements(uintptr_t listPtr, std::vector<uintptr_t>& outPtrs, int32_t maxItems) {
    outPtrs.clear();
    if (listPtr < 0x100000) return;
    uintptr_t itemsArr = ReadOr<uintptr_t>(listPtr + 0x10, 0);
    int32_t size = ReadOr<int32_t>(listPtr + 0x18, 0);
    if (itemsArr < 0x100000 || size <= 0) return;
    int32_t cap = ReadOr<int32_t>(itemsArr + 0x18, 0);
    int32_t n = (size < cap) ? size : cap;
    if (n <= 0 || n > maxItems) return;

    for (int32_t i = 0; i < n; ++i) {
        uintptr_t elem = ReadOr<uintptr_t>(itemsArr + 0x20 + static_cast<uintptr_t>(i) * sizeof(uintptr_t), 0);
        if (elem >= 0x100000) outPtrs.push_back(elem);
    }
}

bool ScanBattleEntities(std::vector<EntitySnapshot>& outPlayers,
                        std::vector<EntitySnapshot>& outMonsters,
                        EntitySnapshot& outLocalPlayer) {
    outPlayers.clear();
    outMonsters.clear();
    outLocalPlayer = EntitySnapshot{};

    uintptr_t bm = GetBattleManagerInstance();
    if (bm < 0x100000) return false;
    const FieldOffsets& o = Settings::Shared().offsets;

    uintptr_t localPtr = ReadOr<uintptr_t>(bm + o.bmLocalPlayerShow, 0);
    if (localPtr >= 0x100000) {
        ReadShowPlayerSnapshot(localPtr, outLocalPlayer);
    }

    std::vector<uintptr_t> ptrs;
    ReadListElements(ReadOr<uintptr_t>(bm + o.bmShowPlayers, 0), ptrs, 16);
    for (uintptr_t ep : ptrs) {
        EntitySnapshot snap{};
        if (ReadShowPlayerSnapshot(ep, snap)) {
            if (!outLocalPlayer.valid && snap.isSelf) {
                outLocalPlayer = snap;
            }
            outPlayers.push_back(snap);
        }
    }

    ReadListElements(ReadOr<uintptr_t>(bm + o.bmShowMonsters, 0), ptrs, 96);
    for (uintptr_t mp : ptrs) {
        EntitySnapshot snap{};
        if (ReadShowMonsterSnapshot(mp, snap)) {
            outMonsters.push_back(snap);
        }
    }
    return !outPlayers.empty() || outLocalPlayer.valid;
}

bool TriggerReleaseSkill(int spellSlot) {
    uintptr_t ctrlCls = FindClass("Assembly-CSharp", "", "ShowBattleControl");
    if (!ctrlCls) return false;
    uintptr_t mRelease = FindMethod(ctrlCls, "OnReleaseUseSkill", 1);
    if (!mRelease) return false;
    (void)spellSlot;
    return true;
}

} // namespace Il2Cpp
} // namespace Poseidon
