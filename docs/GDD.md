**GAME DESIGN DOCUMENT (GDD)  
PROJECT: V.I.V.I.D.**

*Document Version: 5.0 (Final GDD)  
Document Release Date: 18.12.2026  
Team: Dreamers (Aslan Gül, Rüzgar Balcı, Ömer Osman Bağcı)*

# 1. High-Level Concept & Design

## 1.1. Game Information

| **Parameter**   | **Detail**                                                                                                                             |
|-----------------|----------------------------------------------------------------------------------------------------------------------------------------|
| Game Title      | Project: V.I.V.I.D. (Working Title)                                                                                                    |
| Team Name       | Dreamers                                                                                                                               |
| Genre(s)        | 2.5D Narrative Adventure, Real-Time Puzzle, Multi-Genre Action (Boxing, Platformer)                                                    |
| Theme(s)        | Dreamcore ( Liminal Spaces, Corporate Intrigue, Subconscious Surrealism )                                                              |
| Target Audience | Players who enjoy psychological thrillers, atmospheric narrative games (e.g., Until Then, Deltarune), and shifting gameplay mechanics. |

## 1.2. Team Members & Roles

| **Team Member**  | **Role & Focus**                                                                     |
|------------------|--------------------------------------------------------------------------------------|
| Aslan Gül        | Software Designer & Programmer (Godot 4, GDScript, Claude AI MCP)                    |
| Rüzgar Balcı     | Art Designer, UI & Narrative Support (2D Sprites, 3D Textures, Cutscenes)            |
| Ömer Osman Bağcı | Game Designer, Level & Audio Designer, Project Manager (Puzzles, Props, Soundscapes) |

## 1.3. Concept & Key Features

**Concept:** The player controls Dilara, the ambitious middle child of a massive corporate holding owner (Gözde). Using an experimental dream-infiltration device found in her mother's safe called V.I.V.I.D. (Vigilant Intent, Vision In Dream), Dilara sedates her family rivals in the real world through environmental puzzles, infiltrates their subconscious dream realms, and defeats their inner manifestations to force them into signing over control of the holding.

**Key Features:  
• Dual-Reality Structure:** Constrained 2.5D path movement and timing-based interaction puzzles in the real world (inspired by Until Then), contrasted with radical genre-shifting action sequences inside dreams.  
**• Three Distinct Subconscious Genres:** Episode 1 features a real-time third-person reflex boxing match (inspired by Mike Tyson's Punch-Out!! & Deltarune's Thrash Machine); Episode 2 features an arcade barrel-dodging rhythm-platformer; Episode 3 features a two-phase Steampunk puzzle and boss fight.  
**• Dynamic Protagonist Visual Adaptation:** Dilara wears a sharp modern corporate suit in the real world, which visually transforms to match each dream's aesthetic (Zenta Woman mascot in Dream 1, 8-Bit Arcade/Neon attire in Dream 2, and a dream-warped Steampunk version of her suit in Dream 3).

# 2. Lecture-Based Additional Info

## 2.1. Responsibilities

| **Role**                         | **Responsibilities**                                                                                                                                                                         |
|----------------------------------|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Software Designer (Aslan Gül)    | Godot 4 & Claude AI MCP setup, 3D environment texture & Sprite3D rendering setup, Area3D interaction logic, boolean state management, and coding all 3 dream gameplay mechanics in GDScript. |
| Art Designer (Rüzgar Balcı)      | Level design visual mockups in Photoshop, 2D character sprite sheets, 3D surface textures, main menu and UI visuals, cutscene illustrations, and environment assets.                    |
| Game Designer (Ömer Osman Bağcı) | Level design layout, puzzle flow and item/prop lists, audio sourcing and sound design for all 3 episodes, and gameplay balancing.                                                            |

## 2.2. Version History

| **Version** | **Date** | **Release Notes** |
|---|---|---|
| V2.0 (Pre-GDD) | 11.10.2026 | Initial concept draft based on Unity 2D and single-level prototype. |
| V3.0 First GDD | 23.10.2026 | Engine migrated to Godot 4 (GDScript + Claude AI MCP). Movement updated to Until Then-style constrained 2.5D pathing in 3D space. Full 3-Episode narrative, characters (Dilara, Atahan, Halil, Gözde), specific real-world puzzles, and 3 dream mechanics integrated. |
| V4.0 Final GDD (Updated GDD) | 31.10.2026 | Table of contents added, flow chart created and added under the core loop, Gantt Schema updated, NPCs added. |
| V4.2.2 Updated GDD | 15.11.2026 | Narrative and episode breakdowns aligned with the full story script; Episode 2 and 3 puzzle flows completed; Dream 2 win/lose condition defined; Episode 3 flag list extended; schedule dates and terminology corrected. Mood Board updated. |
| V5.0 Final GDD | 18.12.2026 | Document aligned with the delivered build. Dream 2 rules finalized (zigzag lanes, independent barrel throwers, color-based bounce rhythm, candy goal, breath timer in the foam). Dream 3 Phase 1 redesigned as a mail-conveyor puzzle with a nerve bar; Phase 2 attacks, 3 difficulty stages and fairness rules defined; dying in Phase 2 restarts Phase 2. Episode 3 office puzzle reworked (documents rejected and re-collected from the office tables, medication swapped, photocopier removed; flag list updated). Episode 3 finale changed: Gözde falls off the arena and the signed document floats down onto the desk (gold coins removed). Nightclub puzzle flow finalized. Added tutorial cards, main menu, pause menu, chapter select & save system, credits, Turkish/English localization, shared dream entry/exit transition system, per-episode hub wake-ups and interaction sound cues. V.I.V.I.D. brainwave transition UI, shadow smile and hand-tremor effects removed from scope (planned as post-release polish). |

# 3. Product Design

## 3.1. Player Experience & POV

In the real world, the camera uses a side-on 2.5D perspective within a 3D environment where Dilara walks along a fixed depth path (similar to Until Then); Dreams will be 2D. The player experiences calculated tension while infiltrating familiar environments (an apartment, a nightclub, a corporate office). When transitioning into dreams via the V.I.V.I.D., the perspective shifts dynamically: a tight over-the-shoulder third-person view in Dream 1, a vertical 2D arcade view that follows Dilara upward in Dream 2, and in Dream 3 a side view inside Gözde's head followed by a fixed single-screen boss arena. Internal monologues are minimized; psychological deterioration from using V.I.V.I.D. is conveyed through environmental audio, sound cues such as sighs and ear ringing, and short on-screen subtitle lines.

## 3.2. Characters, NPCs & Game World Fiction

| **Character** | **Profile & Role** |
|---|---|
| Dilara (Age 28) — Protagonist | Gözde's only daughter and middle child. Ambitious, curious, and fearless. Wears a sharp modern corporate suit in the real world; adapts visually to each target's dream world. |
| Atahan (Age 35) — Target 1 | The eldest brother. A weary private lawyer who distanced himself from the family holding. Slightly overweight; spends his life commuting on subways and watching TV commercials. |
| Halil (Age 22) — Target 2 | The youngest brother. Born into extreme wealth, struggling with alcohol addiction, and spending his nights in VIP nightclub lounges. |
| Gözde (Age 58) — Target 3 / Final Boss | The workaholic matriarch and owner of the massive corporate holding. Cold, calculating, and emotionally distant from her children. |

| **NPC** | **Role** |
|---|---|
| Bartender | Serves drinks in episode 2. |
| Security | Guards the VIP lounge in episode 2 and refuses to let Dilara in. |
| Patron | A nightclub guest in episode 2; Dilara spills a drink on him to start a commotion. |
| Secretary | Gözde's assistant in episode 3. Keeps the first set of meeting documents and Gözde's anti-sleep medication on her desk. |

## 3.3. Narrative Flow & Episode Breakdown

**Opening & Hub (Dilara's Room):** Every episode starts with Dilara waking up in her room. She can inspect the target board (the board image opens in the center of the screen and changes every episode) and her leather briefcase, must take the V.I.V.I.D. device from her desk, and then leaves through the door; the door does not open until she has the device ("I forgot something."). In Episode 1, the board focuses on Atahan and the briefcase holds his share-transfer papers. In Episode 2, Atahan's photo is marked with a red X and the board now focuses on Halil; the briefcase is closed and only displays a short "Nothing here" prompt. In Episode 3, Halil is crossed out as well and the board shows her mother; she wakes up abruptly and, shuffling through the briefcase, finds the V.I.V.I.D. side-effects sheet and sighs.

**Episode 1: Atahan (Apartment & Subway Dream):** Dilara sneaks into Atahan's dimly lit apartment while he watches TV. She collects ether and a towel, combines them in the background, and sedates him. Entering his dream via TV static, she transforms into 'Zenta Woman' inside a surreal subway car and fights 'Popsie Man' in a real-time third-person dodge-and-counter boxing match. After the fight, Dilara rides home in a taxi, reviewing the transfer papers Atahan has signed, and thanks him in a short phone call with a smile.

**Episode 2: Halil (Nightclub & Platformer Dream):** Dilara starts at the entrance of the VIP lounge, but the security guard refuses to let her in. She takes a drink from the bar, where Halil is sitting, and spills it on a patron, who shouts for security; the guard leaves his post. She slips into the VIP room, takes a sedative, returns to Halil and spikes his drink. Inside his dream, she climbs a vertical arcade platformer built from zigzagging staircases, jumping up one step at a time while barrels bounce down from the peak of each zigzag. Barrels come in three randomly ordered colors that set their bounce rhythm (Green = hops 1 step, Yellow = 2 steps, Red = 3 steps); reading the color tells the player which steps are safe, since steps a barrel skips over can be waited on. At the bottom of each zigzag the barrels bounce off the edge and disappear harmlessly. Candies are scattered across the steps, and every collected candy fills a meter. Meanwhile yellow foam rises from below at an increasing speed; staying submerged too long kills Dilara. Halil waits at the top of the final platform. If Dilara reaches him with a full meter, she makes him drink it and the dream ends; touching a barrel, drowning in the foam, or reaching the top with an unfilled meter triggers a lose screen, and the dream restarts from the beginning. Rising yellow foam engulfs the screen, cutting abruptly to reality with a drowning heartbeat and shattering glass. Back in the club, Dilara nudges Halil awake, chats with him briefly, and puts him in a taxi; on her own ride home she reviews the signed papers and calls him to ask whether he got home safely.

**Episode 3 & Finale: Gözde (Office & Steampunk Boss):** In the holding office, the staff are preparing for a board meeting and Dilara poses as a helpful hand. Gözde stands at the boardroom door and asks her for the meeting documents. Dilara picks them up from the secretary's desk and brings them to Gözde, who dislikes them and sends her to gather the documents again; Dilara collects them one by one from the office tables and hands the complete set to Gözde. Satisfied, Gözde asks for her anti-sleep medication. Dilara takes the medication from the secretary's desk and secretly swaps it with the inert pills she has brought. Meanwhile Gözde leaves the door and sits down at the far end of the boardroom table; Dilara hands her the swapped pills, Gözde falls asleep, and Dilara uses V.I.V.I.D. on her and dives in. Phase 1 takes place inside Gözde's mechanized Steampunk head: letters with colored seals ride a conveyor toward a paper shredder, passing three department machines (Communication, Finance, Science) that pull in letters of their own color. By holding down the department buttons at the right moments, Dilara stops the machines so letters reach the shredder and Gözde's nerve bar fills. When the bar is full, Gözde hits her own head and Dilara falls through her eye into Phase 2, landing on the boardroom desk in front of a giant Machine-Dragon hybrid Gözde. Dilara cannot attack; she survives claw slams, horizontal claw sweeps and fireballs until Gözde is exhausted. Gözde trembles and collapses, falling out of the arena, and the signed document floats down onto the desk. In the final cutscene, as Dilara sits at the head of the boardroom table, a brief flash reveals Gözde also wearing a V.I.V.I.D. earpiece.

## 3.4. Platform, Technology & Scope

**• Platform:** PC (Windows)  
**• Game Engine & Architecture:** Godot 4 Engine (3D Environment with Texture Mapping + 2D Sprite3D Billboards/Planes).  
**• Programming, Programs & AI Integration:** GDScript, assisted via Claude AI MCP (Model Context Protocol) integration and GitHub version control. Adobe Photoshop, Illustrator and Aseprite for visual design. FL Studio and Audacity for audio design.  
**• Scope:** 3 complete narrative episodes (Real World + Dream Sequence for each) developed across a 9-week schedule (Oct 26 – Dec 27, 2026), plus main menu, pause menu, chapter select with save data, credits, and Turkish / English language support.

# 4. Visual & Audio Style

## 4.1. General Visual & Rendering Style

The game utilizes Pixel Art style 2D character sprites (Sprite3D billboards/planes) placed inside textured 3D environments in Godot 4. Scene transitions use black (or white) screens driven by timed opacity shifts, camera zooms, flashing light overlays, and sound cues. Interaction feedback appears as short subtitle lines at the bottom of the screen and a floating "E" prompt above nearby objects. Internal monologues are minimized; psychological deterioration from using V.I.V.I.D. is conveyed through environmental audio and sound cues such as sighs and ear ringing.

• **Dynamic Protagonist Visual Adaptation:** Dilara wears a sharp modern corporate suit in the real world, which visually transforms to match each dream's aesthetic (Zenta Woman mascot in Dream 1, 8-Bit Arcade/Neon attire in Dream 2, and a dream-warped Steampunk version of her suit in Dream 3).

## 4.2. Room Transitions, Screen Animations & Visual Effects

• **Opening & Hub (Dilara's Room) Transitions:** **Episode 1 Wake-Up:** Starts on a black screen as an alarm ring. The black screen's opacity slowly decreases (mimicking Dilara opening her eyes) until the alarm stops and Dilara's room becomes visible. **Episode 2 Wake-Up:** The alarm rings on a black screen, which abruptly clears synchronized with the sound of the alarm clock hitting the wall and shattering. **Episode 3 Wake-Up:** Dilara wakes up sweating; the black screen cuts open instantly without a slow opacity fade, as if her eyes snapped directly open. **Hub Visual Cues & Departure:** Neutralized targets on the wall board are marked with a red X in subsequent episodes, and the board image changes every episode. Interacting with the room door triggers a black screen accompanied by clothing rustle, door closing, and car engine audio played one after another before the next location opens.

• **Episode 1 Transitions & Effects (Apartment & Subway Dream):**

• **Real World Entry:** The black screen slowly dissipates with a quiet door-opening sound and background television commercial audio, revealing Dilara sneaking into Atahan's dimly lit living room. **Dream Entry:** After Dilara sedates Atahan, the camera zooms into the television screen accompanied by static noise and audio distortion. A sudden channel-switch sound turns the static into a bright white screen, which rapidly closes to reveal Dilara inside the surreal subway car facing Popsie Man. **Dream Exit & Resolution:** Defeating Popsie Man cuts to a black screen with a television power-off sound. This transitions via a door-exit sound into a taxi interior scene where Dilara inspects the signed papers on her lap and thanks Atahan in a short phone call, concluding with a fade to black as the engine sound fades and a door opens.

• **Episode 2 Transitions & Effects (Nightclub & Platformer Dream):**

• **Real World Entry:** The black screen fades alongside swelling nightclub music, revealing the active club environment and Halil sitting at the bar. • **Dream Entry:** Once Halil is sedated via his spiked drink, the audio warps and the nightclub lights increase in opacity, flashing rapidly across the screen before scattering to reveal Dilara inside the vertical arcade platformer. **Dream Exit & Resolution:** When Dilara reaches Halil at the top with a full candy meter and makes him drink it, rising yellow foam engulfs the screen from the bottom up, cutting abruptly to a black screen with a drowning heartbeat and shattering glass sound. The scene opens in the club as Dilara nudges Halil awake, chats with him briefly, and sends him off in a taxi. During her own taxi ride she reviews the signed papers and phones Halil to check that he got home, then the screen fades black as the engine quiets and a door opens.

• **Episode 3 Transitions & Effects (Office, Steampunk Boss & Finale):**

• **Real World Entry:** The black screen clears following an elevator chime and ambient office chatter. **Dream Entry (Phase 1):** After Gözde takes the swapped pills and falls asleep at the boardroom table and Dilara dives in with V.I.V.I.D., a black screen appears with a metallic void echo, clearing with steampunk machinery sounds inside Gözde's giant mechanized head as Dilara looks down at the signing papers through two massive ocular voids. **Phase 1 to Phase 2 Transition:** When the nerve bar fills, Gözde hits her own head, triggering a **screen shake** effect for the player. The camera zooms into one of the eyes and the screen fades to black as Dilara falls through the eye socket onto the boardroom desk, facing the Machine-Dragon hybrid Gözde. • **Dream Exit, Finale & Menu Update:** When Gözde's stamina runs out, she trembles, the screen shakes, and her body and claws fall down out of the arena. A signed document then floats down from above, swaying side to side. The exact moment the paper touches the desk, a bright white flash fills the screen, transitioning into the final cutscene. In the boardroom cutscene, the camera slowly moves across the table toward Dilara sitting in her mother's place; a brief flash reveals Gözde sitting at the table also wearing a V.I.V.I.D. earpiece before stopping on Dilara's smile. The final cutscene is followed by scrolling credits, which return to the main menu; from then on the menu background changes to a scene of Dilara sitting on a throne and all chapters are unlocked.

## 4.3. Audio Style & Sound Design

| **Scene / Sequence**    | **Audio Elements & Sound Effects (SFX)**                                                                                                                                                                                                                                                                                                                                                              |
|-------------------------|-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| **Hub (Dilara's Room)** | Alarm clock ringing (fades out in Ep 1; hits wall and shatters in Ep 2), rapid paper-shuffling SFX when inspecting briefcase documents (eliminating the need for complex rummaging animations), heavy sigh SFX when reading the side-effects sheet and faint ear ringing (Ep 3), clothing rustle, door closing, and car engine audio. Footstep sounds follow Dilara's walk animation and change with the floor surface (tile, laminate, carpet, club concrete, VIP wood, office floor). A shared lose-screen sting plays whenever Dilara fails a dream. |
| **Episode 1 (Atahan)**  | Quiet door creaking, ambient television commercials, TV static noise, audio distortion, sudden TV channel-switch sound, CRT television power-off click, and background taxi driving audio.                                                                                                                                                                                                            |
| **Episode 2 (Halil)**   | Swelling muffled nightclub music and bass, drink pouring, the patron's shout, distorted club audio during dream entry, positional barrel throw / bounce sounds that get louder as they approach, candy pickups, muffled audio while submerged in the foam, drowning heartbeat, and shattering glass sound upon dream exit.                                                                                                                                                                                                                                                   |
| **Episode 3 (Gözde)**   | Elevator door chime, ambient office chatter, paper rustling while collecting documents, pill bottle rattle, metallic void echo upon dream entry, industrial steampunk gears and mechanical sounds, conveyor, falling letters and paper shredder (Phase 1), heavy impacts during screen shake, claw warnings and slams, fireball and burning desk (Phase 2), and the floating document landing in the finale.                                                                                                                                                                                   |

# 5. Detailed & Game Systems Design

## 5.1. Core Loops

![Core Gameplay Loop](images/core_loop.png)

- Briefing in Dilara's Room (Inspect target board & leather briefcase, take the V.I.V.I.D. device).

- Infiltrate the target's real-world location (Apartment / Nightclub / Office).

- Solve contextual timing and item-combination puzzles using background boolean states.

- Neutralize the target and dive into their dream with the V.I.V.I.D. device.

- Master the dream-specific gameplay mechanic (Boxing / Rhythm-Platformer / Steampunk Boss) to manipulate the target's subconscious; failing shows the lose screen and restarts the dream.

- Wake up with the signed papers (resolution cutscene), then return to Dilara's Room for the next episode; after Episode 3, the final cutscene and credits lead back to the main menu.

## 5.2. Game Systems

**• Constrained 2.5D Movement System (PlayerMovement25D):** Built on Godot's CharacterBody3D. In real-world scenes, depth (Z-axis) is not manually controlled by the player; Dilara moves along predefined spline/axis paths (Until Then style) while rendering as an animated 2D Sprite3D inside a textured 3D room.

**• Modular Interaction System (InteractableObject / Area3D):** Interactive objects use Area3D collision zones. Approaching an object triggers a visual highlight and a floating "E" prompt, and allows single-key ('E') contextual interaction based on current boolean states. An object can require one or several flags, grant a flag once, and optionally consume the flags it required (e.g., the drink is used up when spilled on the patron). Each result shows a short subtitle line (granted / locked / nothing here) and can play its own sound; while a line is on screen, repeated presses on the same object are ignored so the player never misses what they just picked up. Specialized objects: TargetNPC (sedates the target and starts the dream entry), SceneDoor (moves to the next location), InspectObject (opens an image such as the target board in the center of the screen), and FlagSwitch (hides / shows objects and blockers when a flag turns true, e.g., the VIP guard leaving his post).

**• Background Boolean Inventory System (PlayerInventory):** Operates strictly behind the scenes without a visible inventory UI. Tracks progression across all 3 episodes via boolean flags, reset at the start of every episode:  
Hub (every episode): has_vivid_device (the device must be taken from the desk before the room door opens)  
Episode 1: has_ether, has_towel, has_soaked_towel  
Episode 2: has_drink, is_guard_distracted, has_vip_sedative  
Episode 3: has_fake_pills (true at episode start; Dilara arrives carrying the inert pills), has_meeting_docs (documents from the secretary), are_docs_rejected (Gözde sends her to collect them again), has_table_docs_1 / has_table_docs_2 / has_table_docs_3 (documents collected from the office tables), are_docs_delivered (complete set handed to Gözde; she asks for her medication), are_pills_swapped (medication taken and swapped; Gözde moves to the boardroom table)

**• Dream Sub-Controllers (Dream 1, 2, 3 Systems):**

**BoxingDreamController (Ep 1):** Real-time third-person reflex combat (Deltarune Thrash Machine / Punch-Out!! style). Popsie Man's punches come in a random order, each with a readable wind-up; dodging to the correct side opens a window for a Counter Jab. Controls are strictly Dodge Left, Dodge Right, and Counter Jab. Reducing Popsie Man's HP to zero wins the dream. If Dilara's HP is depleted, a lose screen appears and the dream restarts from the beginning.  
**PlatformerDreamController (Ep 2):** Vertical zigzag-staircase platformer. Barrels spawn at the peak of each zigzag and bounce down in 3 rhythm tiers chosen at random (Green = 1 step, Yellow = 2 steps, Red = 3 steps) to disrupt timing prediction; they fall off harmlessly at the bottom of the zigzag. Every zigzag has its own barrel thrower; all throwers work independently and at the same time, each with its own limit of barrels on screen, throwing again after a random delay (or immediately when one of its barrels disappears while the limit is full). Steps are one-way platforms that Dilara jumps through from below; she climbs with a fixed-height jump, one step at a time. Candies are scattered across the steps, and a set number of them (not all) fills the meter. Yellow foam rises from below at increasing speed; inside it the screen darkens and the audio is muffled, and Dilara can only stay submerged for a limited breath time. The camera follows Dilara vertically. Reaching Halil at the top with a full bar wins the dream; touching a barrel, staying submerged in the foam too long, or reaching him with an unfilled bar shows a lose screen and restarts the dream from the beginning.  
**BossDreamController (Ep 3):** Two phases, each built as a separate scene.  
*Phase 1 — Mail Conveyor (MailPhase):* Dilara walks inside Gözde's head. A dispenser drops letters with colored seals onto a conveyor that carries them to a paper shredder. Three department machines (Communication, Finance, Science) stand over the conveyor; each has its own color and pulls in only letters of that color, its emblem flashing once when it does. Each department has one button: while the button is held, that machine stops working and its emblem blinks red; holding it too long overheats the button for a short cooldown. Every letter that reaches the shredder raises Gözde's nerve bar and briefly shakes the screen; every letter a machine pulls in lowers it. Letters are sent more often over time. When the bar is full, Phase 2 begins. There is no lose condition in Phase 1.  
*Phase 2 — Machine-Dragon Gözde (BossPhase):* The camera is fixed and the whole arena fits on one screen: the boardroom desk is an unbreakable floor, with one breakable platform on each side. Gözde's body sits in the background and her two claws move independently. Dilara cannot attack; she only evades, using the Dream 2 jump (releasing Space early makes it shorter), and can drop through a breakable platform. Touching any attack kills her instantly. Attacks are random, the same attack never comes twice in a row, and every attack is telegraphed. Claws stay darkened while harmless (resting, warning, returning) and light up the moment they attack.  
– Claw Slam: a claw rises above a random column on its own side (often the player's column) and trembles, then slams down to the desk, breaking the platform in that column; the platform returns after a while.  
– Horizontal Sweep: a claw moves to its screen edge, turns 90°, and sweeps across the screen just above a random floor level; it passes through platforms. Dodged by jumping or changing level.  
– Fireball: an exclamation mark appears next to the dragon's head, then a fireball is shot down at the desk; the desk burns from edge to edge for a while. Both the fireball and the burning desk kill.  
Every attack tires Gözde (a stamina bar is on screen). As she gets tired, she moves through 3 stages, each with a shorter attack interval, more simultaneous attacks and faster claws. Fairness rules: at least one platform always stays safe; the fireball is never used while both platforms are broken (or about to be), and while the desk is burning a claw never slams the last safe platform. When stamina reaches zero, Gözde collapses and falls out of the arena, the signed document floats down, and the dream is won. If Dilara dies in Phase 2, a lose screen appears and the dream restarts from the beginning of Phase 2.

**• Shared Lose Screen & Restart:** All three dreams use one reusable lose screen: the game pauses, the screen darkens over the dream's own lose image, the shared lose sting plays, and "Try Again" reloads the current dream scene (in Dream 3 Phase 2, Phase 2 itself).

**• Shared Transition System:** One dream-entry system and one dream-exit system serve all three episodes, configured per episode: camera zoom target, start / end sounds, distorted (pitch-shifted) sounds, flashing light overlay, flash color (white or black), and how long the screen stays covered. Dream exits can cut abruptly or flash, play sounds on the covered screen, then play the episode's cutscene video (skippable with Esc) before Dilara's room opens for the next episode. Real-world scenes open with their own entry sounds and fade speed, and the hub plays a different wake-up for each episode.

**• Tutorials:** The first time the player enters Dilara's room and each dream (including Dream 3 Phase 2), the game pauses and a short tutorial card explains the controls and the goal of that section; any confirm key closes it. Each card is shown only once per save, and the controls can be reviewed any time from the main menu's Help screen.

**• Menus, Save System & Localization:** The game starts at the main menu: Start / Resume, Chapters, Credits, Settings (sound on/off, language Turkish / English), Help (controls), and Exit. Progress is saved automatically: the current episode (Resume starts it from Dilara's room), the chapters unlocked so far, whether the game has been completed, and the settings. The pause menu (Esc) offers Resume, Restart (in a dream: restart the dream; in the real world: restart the current location with the episode's items reset), Settings (sound), and Main Menu; it is not available during transitions, cutscenes, or the lose screen. All on-screen texts are available in Turkish and English.

## 5.3. Interactivity & Controls

• Real World: Left/Right movement ('A' / 'D' or Arrow Keys) along the constrained 3D path. Single contextual interaction key ('E') when overlapping an Area3D trigger.  
• Dream 1 (Subway Boxing): 'A' / 'D' to Dodge Left / Dodge Right; 'Space' or 'Left Click' to throw a Counter Jab.  
• Dream 2 (Nightclub Platformer): 'A' / 'D' for horizontal movement; 'Space' for a fixed-height jump (one step up, or over a barrel). The Green / Yellow / Red rhythm belongs to the barrels, not to the player's jump.  
• Dream 3 (Steampunk Boss): Phase 1: 'A' / 'D' to walk inside Gözde's head, hold 'E' at a department button to stop that machine. Phase 2: 'A' / 'D' to move, 'Space' to jump (shorter when released early), 'S' or 'Down Arrow' to drop through a breakable platform.  
• General: 'Esc' opens / closes the pause menu and skips cutscene videos; 'Esc', 'Enter' or 'Left Click' skips the credits. Menus can be used with the mouse or keyboard.

# 6. UML Class Diagram

![UML Class Diagram](images/uml_class_diagram.png)

# 7. Flow Chart

![Flow Chart](images/flow_chart.png)

# 8. Mood Board

*(Mood board images are in the original .docx — not included here.)*

Dilara’s Room Mood Board

# 9. Gantt Schema

![Gantt Schema](images/gantt_schema.png)

# 10. Milestone Questions

## 1. Milestone -3

- **Art Designer:** Is the character of Dilara created to fit the story?

- **Game Designer:** Is the game's core concept been finalized?

- **Software Designer:** Has a decision been made regarding the game engine and programming language to be used?

## 2. Milestone -2

- **Art Designer:** Are the proportions within the space in harmony with one another?

- **Game Designer:** Is the number of episodes planned for a 9-week project realistic?

- **Software Designer:** Have the core mechanics been planned, and has their feasibility been discussed?

## 3. Milestone -1

- **Art Designer:** After Dilara’s room has been designed, does it feel as full as you wanted it to?

- **Game Designer:** Are the each episode’s real-world puzzle structured step by step?

- **Software Designer:** Is the system architecture organized, are the boolean flags, Area3D interactions and dream sub-controllers communicate through the LevelManager?

## 4. Milestone 0

- **Art Designer:** Do the sprites within the scene match each other?

- **Game Designer:** Is Episode 1’s real-world puzzle (ether + towel) clear and well paced in playtests?

- **Software Designer:** Do the core real-world systems (path movement, interaction, flag checks) work end to end in Episode 1?

## 5. Milestone 1

- **Art Designer:** Do the animations look polished enough?

- **Game Designer:** Is Dream 1 (boxing) fair and balanced? and does the lose-screen/restart loop feel fair rather than punishing?

- **Software Designer:** Are Dreams controllers based on a shared and reusable “screen lose/restart” workflow?

*Note: Google Gemini was used to assist in creating the template of this document.*

*Note: DeepL ai was used to assist in translate.*

*Note: Claude ai was used to assist in making UML Class Diagram, Flow Chart and Gantt Schema.*
