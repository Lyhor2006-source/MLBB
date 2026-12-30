#pragma once

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "PoseidonMemory.h"
#include <vector>

@interface FNFlightRecorder : NSObject
- (void)tick:(NSTimer*)timer;
- (void)swipeTick:(NSTimer*)timer;
@end

namespace Poseidon {
namespace Features {

struct HeroCatalogItem {
    int heroId;
    const char* name;
    const char* defaultCombo;
};

const std::vector<HeroCatalogItem>& HeroCatalog();
const char* ComboDescriptionForHero(int heroId);

// Core tick updates invoked on CADisplayLink / RuntimeTick
void TickAll(uintptr_t cameraPtr, const std::vector<EntitySnapshot>& entities, const EntitySnapshot& localPlayer);

// Aimbot & Skillshot Predictor (_AIMCAST_FreshLive equivalent)
bool SelectBestTarget(const std::vector<EntitySnapshot>& entities, const EntitySnapshot& localPlayer, EntitySnapshot& outTarget);
void AimCastFreshLive(const EntitySnapshot& target, int spellSlot, float speed, float range);

// Drone View (Camera FOV / OrthoSize scaling)
void ApplyDroneView(uintptr_t cameraPtr);

// Automation subsystems
void TickAutoSpell(const EntitySnapshot& localPlayer, const std::vector<EntitySnapshot>& enemies);
void TickAutoRetribution(const EntitySnapshot& localPlayer, const std::vector<EntitySnapshot>& targets);
void TickAutoRetreat(const EntitySnapshot& localPlayer, const std::vector<EntitySnapshot>& enemies);
void TickAutoLane(const EntitySnapshot& localPlayer, const std::vector<EntitySnapshot>& enemies);
void TickAutoFarm(const EntitySnapshot& localPlayer);
void TickPanicItems(const EntitySnapshot& localPlayer);

// Fanny / Johnson / LagSwitch helpers
void TriggerComboForCurrentHero(const std::vector<EntitySnapshot>& entities, const EntitySnapshot& localPlayer);
void TriggerLagSwitch(float seconds);
void TriggerAccountWipe();

} // namespace Features
} // namespace Poseidon
