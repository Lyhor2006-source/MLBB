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
    saveI(@"enemyBoxStyle", enemyBoxStyle);
    saveI(@"hpBarStyle", hpBarStyle);
    saveI(@"monBoxStyle", monBoxStyle);
    saveI(@"monHpStyle", monHpStyle);
    saveI(@"nameFontStyle", nameFontStyle);
    saveF(@"boxThickness", boxThickness);
    saveF(@"hpBarH", hpBarH);
    saveF(@"hpBarW", hpBarW);
    saveF(@"nameFont", nameFont);
    saveF(@"nameOutline", nameOutline);
    saveI(@"enemyColorIdx", enemyColorIdx);
    saveI(@"allyColorIdx", allyColorIdx);
    saveI(@"monBossColorIdx", monBossColorIdx);
    saveI(@"monCampColorIdx", monCampColorIdx);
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
    loadI(@"enemyBoxStyle", enemyBoxStyle);
    loadI(@"hpBarStyle", hpBarStyle);
    loadI(@"monBoxStyle", monBoxStyle);
    loadI(@"monHpStyle", monHpStyle);
    loadI(@"nameFontStyle", nameFontStyle);
    loadF(@"boxThickness", boxThickness);
    loadF(@"hpBarH", hpBarH);
    loadF(@"hpBarW", hpBarW);
    loadF(@"nameFont", nameFont);
    loadF(@"nameOutline", nameOutline);
    loadI(@"enemyColorIdx", enemyColorIdx);
    loadI(@"allyColorIdx", allyColorIdx);
    loadI(@"monBossColorIdx", monBossColorIdx);
    loadI(@"monCampColorIdx", monCampColorIdx);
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
    static const std::vector<HeroCatalogItem> kCatalog = [] {
        static const char* const kNames[] = {
            "Miya", "Balmond", "Saber", "Alice", "Nana", "Tigreal", "Alucard", "Karina", "Akai", "Franco",
            "Bane", "Bruno", "Clint", "Rafaela", "Eudora", "Zilong", "Fanny", "Layla", "Minotaur", "Lolita",
            "Hayabusa", "Freya", "Gord", "Natalia", "Kagura", "Chou", "Sun", "Alpha", "Ruby", "Yi Sun-shin",
            "Moskov", "Johnson", "Cyclops", "Estes", "Hilda", "Aurora", "Lapu-Lapu", "Vexana", "Roger", "Karrie",
            "Gatotkaca", "Harley", "Irithel", "Grock", "Argus", "Odette", "Lancelot", "Diggie", "Hylos", "Zhask",
            "Helcurt", "Pharsa", "Lesley", "Jawhead", "Angela", "Gusion", "Valir", "Martis", "Uranus", "Hanabi",
            "Chang'e", "Kaja", "Selena", "Aldous", "Claude", "Vale", "Leomord", "Lunox", "Hanzo", "Belerick",
            "Kimmy", "Thamuz", "Harith", "Minsitthar", "Kadita", "Faramis", "Badang", "Khufra", "Granger", "Guinevere",
            "Esmeralda", "Terizla", "X.Borg", "Ling", "Dyrroth", "Lylia", "Baxia", "Masha", "Wanwan", "Silvanna",
            "Cecilion", "Carmilla", "Atlas", "Popol and Kupa", "Yu Zhong", "Luo Yi", "Benedetta", "Khaleed", "Barats", "Brody",
            "Yve", "Mathilda", "Paquito", "Gloo", "Beatrix", "Phoveus", "Natan", "Aulus", "Aamon", "Valentina",
            "Edith", "Floryn", "Yin", "Melissa", "Xavier", "Julian", "Fredrinn", "Joy", "Novaria", "Arlott",
            "Ixia", "Nolan", "Cici", "Chip", "Zhuxin", "Suyou", "Lukas", "Kalea", "Zetian", "Obsidia",
            "Sora", "Marcel", "Hirara"
        };
        auto comboFor = [](int id) -> const char* {
            switch (id) {
                case 10:  return "Skillshot Hook Predictor (S1 > Ult > S2)";
                case 17:  return "Cable Flight / S2 Wall Ray Planner";
                case 25:  return "S1 > S2 > Ult > S2 > S1";
                case 32:  return "Auto Car Steering (Ram / Roam / Heal)";
                case 47:  return "S1 Dash > S2 > Ult";
                case 56:  return "Tap only: S2 > Ult > S1 | group: Ult > S2 > S1 | ult down: S2 > S1";
                case 63:  return "Elven Arrow / Abyssal Trap Predictor";
                case 71:  return "Auto Basic Attack (0.30s component loop)";
                case 75:  return "S1 > S2 > Flicker* > Ult";
                case 80:  return "S2 > Ult > S1";
                case 84:  return "Ult > Blade Catch Auto-Aim";
                case 95:  return "S1 > S3 > S2 > Ult (4th slot)";
                case 105: return "Custom Weapon Redirect";
                case 115: return "S2 > S1 > Ult (Kill Steal <19% HP)";
                case 119: return "S2 Astral Snipe Auto-Aim";
                case 122: return "S1 > S2 > Basic > Ult";
                default:  return "S1 > S2 > Ult > Basic";
            }
        };
        std::vector<HeroCatalogItem> out;
        int n = (int)(sizeof(kNames) / sizeof(kNames[0]));
        out.reserve(n);
        for (int i = 0; i < n; ++i) {
            int id = i + 1;
            out.push_back({id, kNames[i], comboFor(id)});
        }
        return out;
    }();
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
