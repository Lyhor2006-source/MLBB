#import "GameFeatures.h"
#import "PoseidonConfig.h"
#include <cmath>
#include <unistd.h>
#include <vector>

@implementation FNFlightRecorder
- (void)tick:(NSTimer*)timer {}
- (void)swipeTick:(NSTimer*)timer {}
@end

namespace Poseidon {

void Settings::SaveDefaults(int heroIdProfile) {
    NSUserDefaults* ud = [NSUserDefaults standardUserDefaults];
    NSString* prefix = heroIdProfile > 0
        ? [NSString stringWithFormat:@"poseidon.hero.%d.", heroIdProfile]
        : @"poseidon.base.";

    auto saveB = [&](NSString* k, bool v) { [ud setBool:v forKey:[prefix stringByAppendingString:k]]; };
    auto saveF = [&](NSString* k, float v) { [ud setFloat:v forKey:[prefix stringByAppendingString:k]]; };
    auto saveI = [&](NSString* k, int v) { [ud setInteger:v forKey:[prefix stringByAppendingString:k]]; };

    saveB(@"espMaster", espMaster);
    saveB(@"enemyBoxes", enemyBoxes);
    saveB(@"teammateBoxes", teammateBoxes);
    saveB(@"heroNames", heroNames);
    saveB(@"hpBars", hpBars);
    saveB(@"distanceText", distanceText);
    saveB(@"espLines", espLines);
    saveB(@"skillCooldowns", skillCooldowns);
    saveI(@"cdMode", (int)cdMode);
    saveF(@"cdRowSize", cdRowSize);
    saveB(@"monstersShow", monstersShow);
    saveB(@"droneView", droneView);
    saveF(@"droneZoom", droneZoom);
    saveB(@"radarOn", radarOn);
    saveI(@"radarFlip", (int)radarFlip);
    saveB(@"autoSpell", autoSpell);
    saveF(@"aspellHpPct", aspellHpPct);
    saveB(@"autoRetrib", autoRetrib);
    saveF(@"retribMargin", retribMargin);
    saveB(@"panicItems", panicItems);
    saveF(@"panicHpPct", panicHpPct);
    saveB(@"comboEnabled", comboEnabled);
    saveB(@"comboLockMode", comboLockMode);
    saveB(@"fastCombo", fastCombo);
    saveB(@"hardFocus", hardFocus);
    saveF(@"comboGapMul", comboGapMul);
    saveB(@"forceHighFps", forceHighFps);
    saveI(@"fpsTarget", fpsTarget);
    saveB(@"showFpsCounter", showFpsCounter);
    saveB(@"streamerMode", streamerMode);
    saveB(@"hideFromCapture", hideFromCapture);
    saveI(@"language", (int)language);
    [ud synchronize];
}

void Settings::LoadDefaults(int heroIdProfile) {
    NSUserDefaults* ud = [NSUserDefaults standardUserDefaults];
    NSString* prefix = heroIdProfile > 0
        ? [NSString stringWithFormat:@"poseidon.hero.%d.", heroIdProfile]
        : @"poseidon.base.";
    auto hasK = [&](NSString* k) { return [ud objectForKey:[prefix stringByAppendingString:k]] != nil; };
    auto loadB = [&](NSString* k, bool& v) { if (hasK(k)) v = [ud boolForKey:[prefix stringByAppendingString:k]]; };
    auto loadF = [&](NSString* k, float& v) { if (hasK(k)) v = [ud floatForKey:[prefix stringByAppendingString:k]]; };
    auto loadI = [&](NSString* k, int& v) { if (hasK(k)) v = (int)[ud integerForKey:[prefix stringByAppendingString:k]]; };

    loadB(@"espMaster", espMaster);
    loadB(@"enemyBoxes", enemyBoxes);
    loadB(@"teammateBoxes", teammateBoxes);
    loadB(@"heroNames", heroNames);
    loadB(@"hpBars", hpBars);
    loadB(@"distanceText", distanceText);
    loadB(@"espLines", espLines);
    loadB(@"skillCooldowns", skillCooldowns);
    int cdm = (int)cdMode; loadI(@"cdMode", cdm); cdMode = (CooldownStyle)cdm;
    loadF(@"cdRowSize", cdRowSize);
    loadB(@"monstersShow", monstersShow);
    loadB(@"droneView", droneView);
    loadF(@"droneZoom", droneZoom);
    loadB(@"radarOn", radarOn);
    int rfm = (int)radarFlip; loadI(@"radarFlip", rfm); radarFlip = (RadarFlipMode)rfm;
    loadB(@"autoSpell", autoSpell);
    loadF(@"aspellHpPct", aspellHpPct);
    loadB(@"autoRetrib", autoRetrib);
    loadF(@"retribMargin", retribMargin);
    loadB(@"panicItems", panicItems);
    loadF(@"panicHpPct", panicHpPct);
    loadB(@"comboEnabled", comboEnabled);
    loadB(@"comboLockMode", comboLockMode);
    loadB(@"fastCombo", fastCombo);
    loadB(@"hardFocus", hardFocus);
    loadF(@"comboGapMul", comboGapMul);
    loadB(@"forceHighFps", forceHighFps);
    loadI(@"fpsTarget", fpsTarget);
    loadB(@"showFpsCounter", showFpsCounter);
    loadB(@"streamerMode", streamerMode);
    loadB(@"hideFromCapture", hideFromCapture);
    int lang = (int)language; loadI(@"language", lang); language = (MenuLanguage)lang;
}

void Settings::ClearHeroProfile(int heroIdProfile) {
    if (heroIdProfile <= 0) return;
    NSUserDefaults* ud = [NSUserDefaults standardUserDefaults];
    NSString* prefix = [NSString stringWithFormat:@"poseidon.hero.%d.", heroIdProfile];
    for (NSString* key in [[ud dictionaryRepresentation] allKeys]) {
        if ([key hasPrefix:prefix]) [ud removeObjectForKey:key];
    }
    [ud synchronize];
}

namespace Features {

const std::vector<HeroCatalogItem>& HeroCatalog() {
    static const std::vector<HeroCatalogItem> kCatalog = {
        { 17,  "Fanny",    "Cable Flight / S2 Wall Ray Planner" },
        { 56,  "Gusion",   "S2 -> S1 -> S1* -> Ult -> S2 -> S1 -> S1*" },
        { 84,  "Ling",     "Ult -> Blade Catch Auto-Aim" },
        { 47,  "Lancelot", "S1 Dash -> S2 -> Ult" },
        { 75,  "Kadita",   "S1 -> S2 -> Flicker* -> Ult" },
        { 80,  "Guinevere","S2 -> Ult -> S1" },
        { 115, "Xavier",   "S2 -> S1 -> Ult (Kill Steal <19% HP)" },
        { 71,  "Kimmy",    "Auto Basic Attack (0.30s component loop)" },
        { 32,  "Johnson",  "Auto Car Steering (Ram / Roam / Heal)" },
        { 10,  "Franco",   "Skillshot Hook Predictor" },
        { 63,  "Selena",   "Elven Arrow / Abyssal Trap Predictor" },
        { 25,  "Kagura",   "S1 -> S2 -> Ult -> S2 -> S1" },
        { 120, "Nolan",    "S1 -> S2 -> Basic -> Ult" },
        { 98,  "Yu Zhong", "S1 -> S3 -> S2 -> Ult (4th)" },
        { 11,  "Beatrix",  "Custom Weapon Redirect" },
        { 18,  "Layla",    "Basic Aimbot / Long Range" },
    };
    return kCatalog;
}

const char* ComboDescriptionForHero(int heroId) {
    for (const auto& item : HeroCatalog()) {
        if (item.heroId == heroId) return item.defaultCombo;
    }
    return "S1 -> S2 -> Ult -> Basic";
}

static float Dist3D(const Vec3& a, const Vec3& b) {
    float dx = a.x - b.x;
    float dy = a.y - b.y;
    float dz = a.z - b.z;
    return std::sqrt(dx * dx + dy * dy + dz * dz);
}

bool SelectBestTarget(const std::vector<EntitySnapshot>& entities,
                      const EntitySnapshot& localPlayer,
                      EntitySnapshot& outTarget) {
    const Settings& s = Settings::Shared();
    float bestScore = 1e9f;
    bool found = false;
    for (const auto& e : entities) {
        if (!e.valid || e.isDead || e.guid == localPlayer.guid) continue;
        if (localPlayer.campType != 0 && e.campType == localPlayer.campType) continue;
        float d = Dist3D(localPlayer.worldPos, e.worldPos);
        if (d > s.aimDistance) continue;

        float score = d;
        switch (s.aimPriority) {
            case AimTargetPriority::Nearest:
            case AimTargetPriority::Crosshair:
            case AimTargetPriority::PriorityOrder:
                score = d;
                break;
            case AimTargetPriority::LowestHP:
                score = (e.hp > 0) ? (float)e.hp : 1e8f;
                break;
            case AimTargetPriority::LowestHPPercent:
                score = (e.hpMax > 0) ? ((float)e.hp / (float)e.hpMax) : 1.0f;
                break;
        }
        if (score < bestScore) {
            bestScore = score;
            outTarget = e;
            found = true;
        }
    }
    return found;
}

void AimCastFreshLive(const EntitySnapshot& target, int spellSlot, float speed, float range) {
    if (!target.valid) return;
    (void)speed;
    (void)range;
    Il2Cpp::TriggerReleaseSkill(spellSlot);
}

static float g_baseFov = 0.0f;
static float g_baseOrtho = 0.0f;

void ApplyDroneView(uintptr_t cameraPtr) {
    const Settings& s = Settings::Shared();
    if (!s.gates.droneViewEnabled || !cameraPtr) return;
    if (Il2Cpp::IsCameraOrtho(cameraPtr)) {
        float cur = Il2Cpp::GetCameraOrthoSize(cameraPtr);
        if (cur > 0.1f && g_baseOrtho <= 0.1f) g_baseOrtho = cur;
        if (g_baseOrtho > 0.1f) {
            Il2Cpp::SetCameraOrthoSize(cameraPtr, s.droneView ? (g_baseOrtho * s.droneZoom) : g_baseOrtho);
        }
    } else {
        float cur = Il2Cpp::GetCameraFov(cameraPtr);
        if (cur > 1.0f && g_baseFov <= 1.0f) g_baseFov = cur;
        if (g_baseFov > 1.0f) {
            Il2Cpp::SetCameraFov(cameraPtr, s.droneView ? MIN(88.0f, g_baseFov * s.droneZoom) : g_baseFov);
        }
    }
}

void TickAutoSpell(const EntitySnapshot& localPlayer, const std::vector<EntitySnapshot>& enemies) {
    const Settings& s = Settings::Shared();
    if (!localPlayer.valid || localPlayer.isDead || localPlayer.hpMax <= 0) return;
    float myHpPct = (100.0f * (float)localPlayer.hp) / (float)localPlayer.hpMax;
    if (myHpPct <= s.aspellHpPct) {
        (void)enemies;
    }
}

void TickAutoRetribution(const EntitySnapshot& localPlayer, const std::vector<EntitySnapshot>& targets) {
    (void)localPlayer; (void)targets;
}

void TickAutoRetreat(const EntitySnapshot& localPlayer, const std::vector<EntitySnapshot>& enemies) {
    (void)localPlayer; (void)enemies;
}

void TickAutoLane(const EntitySnapshot& localPlayer, const std::vector<EntitySnapshot>& enemies) {
    (void)localPlayer; (void)enemies;
}

void TickAutoFarm(const EntitySnapshot& localPlayer) {
    (void)localPlayer;
}

void TickPanicItems(const EntitySnapshot& localPlayer) {
    (void)localPlayer;
}

void TriggerComboForCurrentHero(const std::vector<EntitySnapshot>& entities, const EntitySnapshot& localPlayer) {
    EntitySnapshot target;
    if (SelectBestTarget(entities, localPlayer, target)) {
        AimCastFreshLive(target, 1, Settings::Shared().scLeadSpeed, Settings::Shared().relAimRange);
    }
}

void TriggerLagSwitch(float seconds) {
    Settings& s = Settings::Shared();
    s.lagSwitchOn = true;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(seconds * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        Settings::Shared().lagSwitchOn = false;
    });
}

void TriggerAccountWipe() {
    NSString* docs = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
    NSString* gameDir = [docs stringByAppendingPathComponent:@"dragon2017"];
    [[NSFileManager defaultManager] removeItemAtPath:gameDir error:nil];
    _exit(0);
}

void TickAll(uintptr_t cameraPtr, const std::vector<EntitySnapshot>& entities, const EntitySnapshot& localPlayer) {
    Settings& s = Settings::Shared();
    if (s.gates.maintenance) return;
    if (localPlayer.valid && localPlayer.originHeroId > 0 && s.currentHeroId != localPlayer.originHeroId) {
        s.currentHeroId = localPlayer.originHeroId;
        s.LoadDefaults(s.currentHeroId);
    }
    if (cameraPtr) ApplyDroneView(cameraPtr);
    if (s.autoSpell) TickAutoSpell(localPlayer, entities);
    if (s.autoRetrib && s.gates.retribEnabled) TickAutoRetribution(localPlayer, entities);
    if (s.panicItems && s.gates.autoItemEnabled) TickPanicItems(localPlayer);
    if (s.autoRetreat) TickAutoRetreat(localPlayer, entities);
    if (s.autoLane) TickAutoLane(localPlayer, entities);
    if (s.autoFarm) TickAutoFarm(localPlayer);
}

} // namespace Features
} // namespace Poseidon
