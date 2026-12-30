#pragma once

#include <cstdint>
#include <cstddef>
#include <vector>
#include <mach/mach.h>

namespace Poseidon {

struct Vec3 {
    float x = 0.0f;
    float y = 0.0f;
    float z = 0.0f;
};

struct SkillCooldownEntry {
    int32_t spellId = 0;
    float remainingSec = 0.0f;
    float totalSec = 0.0f;
    bool active = false;
};

struct EntitySnapshot {
    uintptr_t showEntityPtr = 0;
    uintptr_t logicFighterPtr = 0;
    uint32_t guid = 0;
    int32_t entityId = 0;
    int32_t originHeroId = 0;
    int32_t monsterType = 0;
    int32_t campType = 0;
    int32_t hp = 0;
    int32_t hpMax = 0;
    int32_t lastTargetId = 0;
    Vec3 worldPos{};
    char heroName[64] = {};
    std::vector<SkillCooldownEntry> cooldowns;
    bool isSelf = false;
    bool isMonster = false;
    bool isDead = false;
    bool isVisibleInSight = true;
    bool valid = false;
};

// Safe memory primitives backed by vm_read_overwrite
inline bool SafeRead(uintptr_t addr, void* out, size_t size) {
    if (addr < 0x100000 || !out || size == 0) return false;
    vm_size_t outSize = 0;
    kern_return_t kr = vm_read_overwrite(
        mach_task_self(),
        static_cast<vm_address_t>(addr),
        static_cast<vm_size_t>(size),
        reinterpret_cast<vm_address_t>(out),
        &outSize
    );
    return kr == KERN_SUCCESS && outSize == size;
}

template <typename T>
inline bool ReadValue(uintptr_t addr, T& out) {
    return SafeRead(addr, &out, sizeof(T));
}

template <typename T>
inline T ReadOr(uintptr_t addr, T fallback = T{}) {
    T v{};
    return SafeRead(addr, &v, sizeof(T)) ? v : fallback;
}

bool ReadIl2CppString(uintptr_t il2cppStrPtr, char* buf, size_t bufLen);

namespace Il2Cpp {

bool BindSymbols();
bool IsReady();
uintptr_t FindClass(const char* assemblyName, const char* namespaze, const char* className);
uintptr_t FindMethod(uintptr_t klass, const char* name, int argCount);
void AttachCurrentThread();

// UnityEngine.Camera & Application wrappers
uintptr_t GetMainCamera();
bool WorldToScreen(uintptr_t camera, const Vec3& world, Vec3& outScreen);
float GetCameraFov(uintptr_t camera);
void SetCameraFov(uintptr_t camera, float fov);
float GetCameraOrthoSize(uintptr_t camera);
void SetCameraOrthoSize(uintptr_t camera, float size);
bool IsCameraOrtho(uintptr_t camera);
int GetCameraPixelWidth(uintptr_t camera);
int GetCameraPixelHeight(uintptr_t camera);
void SetTargetFrameRate(int fps);

// Live battle entity enumeration via BattleManager.Instance -> m_ShowPlayers / m_ShowMonsters
bool ReadShowPlayerSnapshot(uintptr_t showPlayerPtr, EntitySnapshot& out);
bool ReadShowMonsterSnapshot(uintptr_t showMonsterPtr, EntitySnapshot& out);
bool ScanBattleEntities(std::vector<EntitySnapshot>& outPlayers,
                        std::vector<EntitySnapshot>& outMonsters,
                        EntitySnapshot& outLocalPlayer);

// Cast / skill release trigger via Battle.ShowBattleControl
bool TriggerReleaseSkill(int spellSlot);

} // namespace Il2Cpp
} // namespace Poseidon
