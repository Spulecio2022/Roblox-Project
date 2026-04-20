# 🐎 Roblox Mount System  
### Full Documentation for All 20 Scripts

A modular, server‑authoritative mount system for Roblox featuring:

- Mount summoning & despawning  
- Riding with WASD movement  
- Server‑side physics  
- Jumping with cooldown  
- Follow‑behind behavior (in progress)  
- Full animation pipeline (idle, trot, ride)  
- Collision and interaction management  
- Clean client/server separation  

This README documents all 20 scripts, their responsibilities, and the current system status.

---

# 📦 Project Overview

This mount system is designed to be:

- **Secure** — server‑authoritative physics, ownership checks, and event validation  
- **Modular** — each system is isolated and replaceable  
- **Responsive** — client handles input, animations, and UX  
- **Extensible** — supports multiple mount types via `OriginalMountName` and animation dictionaries  

---

# 🧱 Architecture Overview (All 20 Scripts)

## 🟦 ServerScriptService (10 scripts)

1. **MainScript.lua**  
2. **JumpHandler.lua**  
3. **MountMovementController.lua**  
4. **MountFollowController.lua**  
5. **MountToggleServer.lua**  
6. **SetMountOwnerOnClone.lua**  
7. **AssignRiderCollisionGroup.lua**  
8. **DismountHandler.lua**  
9. **InitializeMountWeld.lua**  
10. **Leaderstats.lua**

---

## 🟩 StarterPlayerScripts (7 scripts)

11. **LocalScriptDismount.lua**  
12. **LocalScriptJumpControl.lua**  
13. **LocalScriptMount.lua**  
14. **LocalScriptMountAnimation.lua**  
15. **LocalScriptMovement.lua**  
16. **MountProximityPromptManager.lua**  
17. **MountToggleClient.lua**

---

## 🟨 ReplicatedStorage Modules (3 scripts)

18. **MountAnimationDictionary.lua**  
19. **MountAttachmentHelper.lua**  
20. **SetOriginalMountName.lua**

---

# 🧩 Script‑by‑Script Documentation

---

# 🟦 ServerScriptService Scripts

---

## **MainScript.lua**  
**Role:** Core mounting logic.  
**Responsibilities:**

- Validates mount + seat  
- Unanchors mount parts  
- Welds mount together  
- Seats the player  
- Creates SeatWeld  
- Fires `MountedEvent`  

**Status:** Fully working.

---

## **JumpHandler.lua**  
**Role:** Server‑side mount jumping.  
**Responsibilities:**

- Validates mount  
- Enforces jump cooldown  
- Applies upward velocity  
- Preserves horizontal movement  

**Status:** Functional but jump feels short due to gravity + cooldown.

---

## **MountMovementController.lua**  
**Role:** Server‑side movement physics.  
**Responsibilities:**

- Receives movement vectors  
- Applies BodyVelocity + BodyGyro  
- Smooth turning  
- Broadcasts idle/trot animation states  
- Detects mounted/dismounted state  

**Status:** Excellent; riding movement is responsive.

---

## **MountFollowController.lua**  
**Role:** Follow behavior (in progress).  
**Responsibilities:**

- Uses AlignPosition/AlignOrientation  
- Keeps mount behind owner  
- Switches animations  

**Issues:**

- Movement is slidey  
- Animations trigger based on radius, not velocity  

**Status:** Functional but needs refinement.

---

## **MountToggleServer.lua**  
**Role:** Spawns/despawns mounts.  
**Responsibilities:**

- Listens to toggle event  
- Clones mount  
- Sets `OriginalMountName`  
- Positions mount  
- Cleans up old mounts  

**Status:** Fully working.

---

## **SetMountOwnerOnClone.lua**  
**Role:** Assigns `Owner` attribute to mounts.  
**Responsibilities:**

- Detects new mounts  
- Matches naming pattern  
- Sets `Owner` to player UserId  

**Status:** Fully working.

---

## **AssignRiderCollisionGroup.lua**  
**Role:** Assigns all player character parts to `"Rider"` collision group.  
**Responsibilities:**

- Applies collision group on spawn and respawn  
- Ensures riders don’t collide with mounts  
- Supports clean physics for riding and follow  

**Status:** Fully working.

---

## **DismountHandler.lua**  
**Role:** Handles server‑side dismounting.  
**Responsibilities:**

- Validates mount  
- Locates seat  
- Removes SeatWeld  
- Re‑enables ProximityPrompt  
- Resets humanoid state  
- Fires `MountedEvent` with `false`  

**Status:** Fully working.

---

## **InitializeMountWeld.lua**  
**Role:** Ensures mount seat is welded to RootPart.  
**Responsibilities:**

- Finds VehicleSeat + RootPart  
- Creates WeldConstraint  
- Processes existing and new mounts  
- Supports manual weld requests  

**Status:** Fully working.

---

## **Leaderstats.lua**  
**Role:** Player data setup.  
**Responsibilities:**

- Creates `leaderstats`  
- Adds `HasTycoon` BoolValue  

**Status:** Working (not mount‑related).

---

# 🟩 StarterPlayerScripts

---

## **LocalScriptDismount.lua**  
**Role:** Press **E** to dismount.  
**Responsibilities:**

- Tracks mounted state  
- Fires `DismountEvent`  
- Prevents accidental dismount  

**Status:** Fully working.

---

## **LocalScriptJumpControl.lua**  
**Role:** Press **Space** to jump.  
**Responsibilities:**

- Tracks mounted state  
- Fires `MountJumpEvent`  
- Sinks normal jump input  

**Status:** Fully working.

---

## **LocalScriptMount.lua**  
**Role:** Riding animation + collision group reassignment.  
**Responsibilities:**

- Loads riding animation  
- Plays/Stops ride animation  
- Reassigns mount collision groups  
- Handles mount removal  

**Status:** Fully working.

---

## **LocalScriptMountAnimation.lua**  
**Role:** Global mount animation manager.  
**Responsibilities:**

- Sets up AnimationControllers  
- Loads idle/trot animations  
- Handles replication delays  
- Plays animations based on server state  

**Status:** Working; follow animation logic needs refinement.

---

## **LocalScriptMovement.lua**  
**Role:** Client‑side WASD input.  
**Responsibilities:**

- Tracks key states  
- Computes camera‑relative vector  
- Throttles remote calls  
- Sends movement to server  

**Status:** Fully working.

---

## **MountProximityPromptManager.lua**  
**Role:** Controls mount interaction.  
**Responsibilities:**

- Enables prompt only for owner  
- Connects prompt to MountEvent  
- Handles dynamic mounts  

**Status:** Fully working.

---

## **MountToggleClient.lua**  
**Role:** Press **Q** to summon/dismiss mount.  
**Responsibilities:**

- Toggles mountActive  
- Fires PlayerMountToggleEvent  

**Status:** Fully working.

---

# 🟨 ReplicatedStorage Modules

---

## **MountAnimationDictionary.lua**  
Maps mount types → animation IDs (idle, trot, ride).  
**Status:** Core animation data.

---

## **MountAttachmentHelper.lua**  
Creates attachments + constraints for follow system.  
**Status:** Supports follow behavior.

---

## **SetOriginalMountName.lua**  
Tags mount clones with their original mount type.  
**Status:** Essential for multi‑mount support.

---

# 🚀 Current System Status

### ✔️ Mount Spawning  
Perfect — mount appears instantly and reliably.

### ✔️ Riding & Movement  
Smooth, responsive, server‑authoritative.

### ✔️ Animations (Riding, Idle, Trot)  
Working, but follow animations trigger incorrectly.

### ✔️ Dismounting  
Clean and reliable.

### ✔️ Jumping  
Functional but:

- Jump height is short  
- Gravity pulls mount down quickly  
- Cooldown makes it feel stiff  

### ✔️ Follow System  
Functional but needs refinement:

- Movement is slidey  
- Animations trigger based on radius, not movement  

---

# 🛠 Known Issues / In‑Progress Work

### 1. Follow System Slidey Movement  
Likely due to AlignPosition responsiveness + damping.

### 2. Follow Animations Trigger Incorrectly  
Currently based on distance instead of velocity.

### 3. Jump Feels Weak  
Increase upward impulse or adjust mount gravity.

### 4. Follow Logic Should Eventually Move Client‑Side  
Would improve responsiveness and eliminate slideiness.

---

# 🧭 Roadmap

### Short‑Term  
- Improve follow responsiveness  
- Fix animation state logic  
- Tune jump physics  

### Mid‑Term   
- Add mount selection UI  
- Add mount stats (speed, jump height, abilities)

### Long‑Term  
- Multiple mount categories  
- Mount leveling  
- Mount cosmetics  
