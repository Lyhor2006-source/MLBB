#pragma once

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#include <cstdint>
#include <vector>

namespace Poseidon {

// 15 active feature gates + maintenance flag
struct FeatureFlags {
    bool espEnabled = true;
    bool comboEnabled = true;
    bool radarEnabled = true;
    bool aimbotEnabled = true;
    bool retribEnabled = true;
    bool releaseAimEnabled = true;
    bool roomInfoEnabled = true;
    bool skinEnabled = true;
    bool cooldownsEnabled = true;
    bool monstersEnabled = true;
    bool orderAimEnabled = true;
    bool lockTargetEnabled = true;
    bool autoItemEnabled = true;
    bool droneViewEnabled = true;
    bool gpuEspEnabled = true;
    bool maintenance = false;
};

// Verified IL2CPP field offsets extracted from UnityFramework (build 2.2.38.12581)
struct FieldOffsets {
    // BattleManager
    uint64_t bmLocalPlayerShow = 0x50;   // BattleManager.m_LocalPlayerShow
    uint64_t bmShowPlayers = 0x78;       // BattleManager.m_ShowPlayers (List<ShowPlayer>)
    uint64_t bmShowMonsters = 0x80;      // BattleManager.m_ShowMonsters (List<ShowMonster>)

    // ShowEntity (base of ShowPlayer & ShowMonster)
    uint64_t isPlayer = 0x93;            // ShowEntity.IsPlayer
    uint64_t isMonster = 0x9F;           // ShowEntity.IsMonster
    uint64_t isDead = 0xD5;              // ShowEntity.m_bDeath
    uint64_t campType = 0xE0;            // ShowEntity.m_EntityCampType
    uint64_t skillComp = 0xF8;           // ShowEntity.m_SkillComp
    uint64_t cooldownComp = 0x110;       // ShowEntity.m_ShowCoolDownComp
    uint64_t guid = 0x1A0;               // ShowEntity.m_uGuid
    uint64_t entityId = 0x1A4;           // ShowEntity.m_ID
    uint64_t hp = 0x1BC;                 // ShowEntity.m_Hp
    uint64_t hpMax = 0x1C0;              // ShowEntity.m_HpMax
    uint64_t isSelf = 0x260;             // ShowEntity.m_bSelf
    uint64_t cachePos = 0x2A4;           // ShowEntity.m_vCachePosition
    uint64_t unityCachePos = 0x2B0;      // ShowEntity.m_vUnityCachePosition
    uint64_t bornPos = 0x308;            // ShowEntity.bornPosVec3
    uint64_t entityObjPos = 0x320;       // ShowEntity.m_EntityObjPos
    uint64_t canSight = 0x362;           // ShowEntity.canSight
    uint64_t logicFighter = 0x3D8;       // ShowEntity._logicFighter

    // ShowPlayer
    uint64_t heroCfg = 0x908;            // ShowPlayer.m_Config
    uint64_t originHeroId = 0x910;       // ShowPlayer.m_iOriginHeroId
    uint64_t heroName = 0x930;           // ShowPlayer.m_HeroName

    // ShowMonster
    uint64_t monsterType = 0x908;        // ShowMonster.m_MonsterType
    uint64_t monsterSynDead = 0x90C;     // ShowMonster.m_bSynDeadStatus

    // LogicFighter & ShowCoolDownComp / CoolDownData
    uint64_t lastTargetId = 0x838;       // LogicFighter.m_LastTargetId
    uint64_t cdDict = 0x18;              // Battle.ShowCoolDownComp._dicCD
    uint64_t cdSpellId = 0x10;           // Battle.CoolDownData.iSpellID
    uint64_t cdCoolTime = 0x14;          // Battle.CoolDownData.uiCoolTime
    uint64_t cdMaxTime = 0x18;           // Battle.CoolDownData.originalMaxCdTime
    uint64_t cdStartTime = 0x1C;         // Battle.CoolDownData.uiStartTime
    uint64_t cdIsActive = 0x20;          // Battle.CoolDownData.m_isCoolDown
};

enum class AimTargetPriority : int {
    Nearest = 0,
    LowestHP = 1,
    LowestHPPercent = 2,
    Crosshair = 3,
    PriorityOrder = 4
};

enum class RadarFlipMode : int {
    Auto = 0,
    NeverFlipped = 1,
    AlwaysFlipped = 2
};

enum class CooldownStyle : int {
    IconRing = 0,
    TextOnly = 1
};

enum class MenuLanguage : int {
    English = 0,
    Indonesian = 1,
    Turkish = 2,
    Khmer = 3
};

struct Settings {
    bool licenseOk = true;
    bool configOk = true;
    int configVersion = 1;
    FeatureFlags gates;
    FieldOffsets offsets;

    // Vision / ESP
    bool espMaster = true;
    bool enemyBoxes = true;
    bool teammateBoxes = false;
    bool heroNames = true;
    bool hpBars = true;
    bool distanceText = true;
    bool espLines = false;
    bool wallRays6m = false;
    bool wallMapFull = false;
    bool nanaPassive = true;
    bool attackableOnly = true;

    // Prediction & Drone
    bool predictionReticle = false;
    float scLeadSpeed = 12.0f;
    float predSpeed = 14.0f;
    float predRange = 18.0f;
    float liveDelay = 0.0f;
    bool droneView = false;
    float droneZoom = 1.35f;

    // Monsters & Warnings
    bool monstersShow = true;
    bool monsterHp = true;
    bool lordTurtle = true;
    bool jungleCamps = true;
    bool monstersThroughFog = true;
    bool lordAttackWarn = true;
    bool turtleAlert = true;
    bool campRespawnTimer = true;
    bool campTimerOnScreen = true;

    // Skill Cooldowns
    bool skillCooldowns = true;
    bool cdCountdownNumbers = true;
    float cdRowSize = 18.0f;
    CooldownStyle cdMode = CooldownStyle::IconRing;

    // ESP Styling
    int enemyBoxStyle = 0;
    int hpBarStyle = 0;
    int monBoxStyle = 0;
    int monHpStyle = 0;
    int nameFontStyle = 0;
    float boxThickness = 1.5f;
    float hpBarH = 4.0f;
    float hpBarW = 100.0f;
    float nameFont = 11.0f;
    float nameSize = 11.0f;
    float nameOutline = 1.0f;
    int enemyColorIdx = 0;
    int allyColorIdx = 1;
    int nameEnemyColorIdx = 0;
    int nameAllyColorIdx = 1;
    int monBossColorIdx = 2;
    int monCampColorIdx = 3;
    int monTextColorIdx = 4;

    // Damage & Warnings
    bool comboKillCheck = false;
    bool oneHitKill = false;
    bool dangerIcon = false;
    bool gankWarning = false;

    // Radar / Minimap
    bool radarOn = false;
    bool radarTeammates = false;
    bool radarLaneMinions = false;
    bool radarFrame = false;
    float heroIconSize = 100.0f;
    RadarFlipMode radarFlip = RadarFlipMode::Auto;

    // Aim & Skillshot
    bool aimbotOn = false;
    AimTargetPriority aimPriority = AimTargetPriority::Nearest;
    float aimSpeed = 12.0f;
    float aimDistance = 14.0f;
    bool aimBullet = false;
    bool aimLead = true;
    float aimLeadMul = 1.0f;
    bool skillshotAimOn = false;
    int skillshotHero = 0;
    bool hookRememberDodgers = false;
    float hookRange = 14.0f;
    float hookSpeed = 16.0f;
    int orderAimSpace = 0;
    int orderAimMode = 0;

    // Automation
    bool autoSpell = false;
    float aspellHpPct = 28.0f;
    bool autoRetrib = false;
    bool retribEnemyNear = true;
    bool retribLord = true;
    bool retribTurtle = true;
    bool retribBlueBuff = true;
    bool retribRedBuff = true;
    bool retribCreeps = false;
    float retribMargin = 1.05f;
    float retribEnemyRange = 9.0f;
    float retribCastRange = 6.5f;
    bool panicItems = false;
    float panicHpPct = 22.0f;
    bool autoFarm = false;
    bool invadeEnemyJungle = false;
    bool autoRetreat = false;
    float retreatHpPct = 30.0f;
    bool autoLane = false;
    bool secureLastHits = true;
    bool autoFarmHarvest = false;
    bool autoFarmReplant = false;

    // Hero Combo & Hero-Specific Features
    bool comboEnabled = false;
    bool comboLockMode = true;
    int comboLockChoice = 0;
    bool ignoreInvisible = true;
    bool ultInCombo = true;
    bool fastCombo = false;
    bool comboAutoFire = false;
    bool hardFocus = true;
    float comboGapMul = 1.0f;
    bool comboArrange = false;
    float comboSize = 44.0f;
    float comboRowX = 0.0f;
    float comboRowY = 0.0f;
    bool relAimS1 = false;
    bool relAimS2 = false;
    bool relAimS3 = false;
    bool relAimS4 = false;
    bool relAimBasic = false;
    bool selenaAbyssalS1 = false;
    bool selenaAbyssalUlt = false;
    float relAimRange = 12.0f;
    bool spellInCombo = true;
    bool kaditaFlicker = false;
    bool xavierKillSteal = false;
    bool kimmyAutoBasic = false;
    bool kimmyAutoFireNearby = true;
    bool lingAutoBlade = false;
    bool lingBladeEsp = true;
    bool johnsonAutoCar = false;
    bool johnsonShowRoute = true;

    // Fanny Cable
    bool crFabOn = false;
    float fnReach = 10.0f;
    float crRange = 10.0f;
    float crSpeed = 12.0f;
    int crMode = 0;

    // Draft
    bool draftDrawOnScreen = false;

    // System
    MenuLanguage language = MenuLanguage::English;
    bool forceHighFps = false;
    int fpsTarget = 60;
    bool showFpsCounter = false;
    bool lightRepaint = false;
    bool streamerMode = false;
    bool hideFromCapture = false;
    bool lagSwitchOn = false;
    float lagDuration = 2.0f;

    // Runtime state
    int currentHeroId = 0;
    uint32_t currentSkillPriority[5] = {1, 2, 3, 4, 0};

    static Settings& Shared() {
        static Settings instance;
        return instance;
    }

    static NSArray<UIColor*>* SwatchPalette() {
        return @[
            [UIColor colorWithRed:1.00 green:0.24 blue:0.28 alpha:1.0],
            [UIColor colorWithRed:0.22 green:0.72 blue:1.00 alpha:1.0],
            [UIColor colorWithRed:0.20 green:0.95 blue:0.55 alpha:1.0],
            [UIColor colorWithRed:1.00 green:0.80 blue:0.18 alpha:1.0],
            [UIColor colorWithRed:0.78 green:0.42 blue:1.00 alpha:1.0],
            [UIColor colorWithRed:1.00 green:0.52 blue:0.15 alpha:1.0],
            [UIColor whiteColor]
        ];
    }

    UIColor* ColorForSwatch(int idx) const {
        NSArray<UIColor*>* pal = SwatchPalette();
        if (idx < 0 || idx >= (int)pal.count) return pal[0];
        return pal[idx];
    }

    void SaveDefaults(int heroIdProfile = 0);
    void LoadDefaults(int heroIdProfile = 0);
    void ClearHeroProfile(int heroIdProfile);
};

inline const char* PriorityTitle(AimTargetPriority p) {
    switch (p) {
        case AimTargetPriority::Nearest: return "nearest";
        case AimTargetPriority::LowestHP: return "lowest HP";
        case AimTargetPriority::LowestHPPercent: return "lowest HP%";
        case AimTargetPriority::Crosshair: return "crosshair";
        case AimTargetPriority::PriorityOrder: return "priority";
    }
    return "?";
}

} // namespace Poseidon
