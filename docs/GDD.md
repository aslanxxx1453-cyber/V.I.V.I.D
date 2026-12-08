**GAME DESIGN DOCUMENT (GDD)  
PROJECT: V.I.V.I.D.**

*Document Version: 4.2.2 (Updated GDD)  
Document Release Date: 15.11.2026  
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
| Art Designer (Rüzgar Balcı)      | Level design visual mockups in Photoshop, 2D character sprite sheets, 3D surface textures, V.I.V.I.D. UI wave animations, cutscene illustrations, and environment assets.                    |
| Game Designer (Ömer Osman Bağcı) | Level design layout, puzzle flow and item/prop lists, audio sourcing and sound design for all 3 episodes, and gameplay balancing.                                                            |

## 2.2. Version History

| **Version** | **Date** | **Release Notes** |
|---|---|---|
| V2.0 (Pre-GDD) | 11.10.2026 | Initial concept draft based on Unity 2D and single-level prototype. |
| V3.0 First GDD | 23.10.2026 | Engine migrated to Godot 4 (GDScript + Claude AI MCP). Movement updated to Until Then-style constrained 2.5D pathing in 3D space. Full 3-Episode narrative, characters (Dilara, Atahan, Halil, Gözde), specific real-world puzzles, and 3 dream mechanics integrated. |
| V4.0 Final GDD (Updated GDD) | 31.10.2026 | Table of contents added, flow chart created and added under the core loop, Gantt Schema updated, NPCs added. |
| V4.2.2 Updated GDD | 15.11.2026 | Narrative and episode breakdowns aligned with the full story script; Episode 2 and 3 puzzle flows completed; Dream 2 win/lose condition defined; Episode 3 flag list extended; schedule dates and terminology corrected. Mood Board updated. |

# 3. Product Design

## 3.1. Player Experience & POV

In the real world, the camera uses a side-on 2.5D perspective within a 3D environment where Dilara walks along a fixed depth path (similar to Until Then); Dreams will be 2D. The player experiences calculated tension while infiltrating familiar environments (an apartment, a nightclub, a corporate office). When transitioning into dreams via the V.I.V.I.D., the perspective shifts dynamically: a tight over-the-shoulder third-person view in Dream 1, a vertical 2D arcade view in Dream 2, and a multi-plane boss arena in Dream 3. Internal monologues are minimized; psychological deterioration from using V.I.V.I.D. is conveyed through environmental audio, ear ringing, hand tremors, and visual glitches.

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
| Security | Guards the VIP lounge in episode 2. |
| Secretary | Gözde's assistant in episode 3. Keeps the meeting documents and Gözde's anti-sleep medication on her desk. |

## 3.3. Narrative Flow & Episode Breakdown

**Opening & Hub (Dilara's Room):** Before each mission, Dilara wakes up in her room, interacts with the target board and her leather briefcase, and leaves through the door. In Episode 1, she studies Atahan's photo, reviews the documents in the briefcase, and takes the V.I.V.I.D. device from its hidden bottom compartment; from this point on she carries the device at all times. In Episode 2, Atahan's photo is marked with a red X and the board now focuses on Halil; the briefcase is closed and placed beside the desk, and the signed papers on the desk catch her attention. Interacting with the closed briefcase only displays a short "Nothing here" prompt. In Episode 3, she wakes up sweating, her shadow smiles at her mother's photo, and she rapidly shuffles through the briefcase documents until she finds the V.I.V.I.D. side-effects sheet and sighs; her hand trembles as she reaches for the device.

**Episode 1: Atahan (Apartment & Subway Dream):** Dilara sneaks into Atahan's dimly lit apartment while he watches TV. She collects ether and a towel, combines them in the background, and sedates him. Entering his dream via TV static, she transforms into 'Zenta Woman' inside a surreal subway car and fights 'Popsie Man' in a real-time third-person dodge-and-counter boxing match. After the fight, Dilara rides home in a taxi, reviewing the transfer papers Atahan has signed, and thanks him in a short phone call with a smile.

**Episode 2: Halil (Nightclub & Platformer Dream):** Dilara locates Halil at the nightclub bar. She takes a drink from the bar and spills it on a patron; the commotion draws the VIP lounge security away. She slips into the VIP room, takes a sedative, and spikes Halil's drink. Inside his dream, she climbs a vertical arcade platformer built from zigzagging staircases, jumping up one step at a time while barrels bounce down from the peak of each zigzag. Barrels come in three randomly ordered colors that set their bounce rhythm (Green = hops 1 step, Yellow = 2 steps, Red = 3 steps); reading the color tells the player which steps are safe, since steps a barrel skips over can be waited on. At the bottom of each zigzag the barrels bounce off the edge and disappear harmlessly. Candies are scattered across the steps, and every collected candy fills a meter. Meanwhile yellow foam rises from below at an increasing speed; staying submerged too long kills Dilara. Halil waits at the top of the final platform. If Dilara reaches him with a full meter, she makes him drink it and the dream ends; touching a barrel, drowning in the foam, or reaching the top with an unfilled meter triggers a lose screen, and the dream restarts from the beginning. Rising yellow foam engulfs the screen, cutting abruptly to reality with a drowning heartbeat and shattering glass. Back in the club, Dilara nudges Halil awake, chats with him briefly, and puts him in a taxi; on her own ride home she reviews the signed papers and calls him to ask whether he got home safely.

**Episode 3 & Finale: Gözde (Office & Steampunk Boss):** In the holding office, the staff are preparing for a board meeting and Dilara poses as a helpful hand. Gözde asks her for the meeting documents. At the secretary's desk, Dilara picks up the documents and secretly swaps Gözde's anti-sleep medication, kept on the same desk, with the inert pills she has brought. She duplicates the documents at the photocopier and delivers them to Gözde, after which the secretary brings Gözde her (now swapped) pills. Once the meeting begins, Gözde falls asleep in the boardroom; Dilara tells the staff the meeting is postponed, locks the door, and dives in. Phase 1 takes place inside Gözde's mechanized Steampunk head, where Dilara sabotages gears and levers. In Phase 2, Dilara falls onto the desk to face a giant Machine-Dragon hybrid Gözde, surviving platformer attacks until Gözde collapses, pouring gold coins and a signed document from her mouth. In the final cutscene, as Dilara sits at the head of the boardroom table, a brief flash reveals Gözde also wearing a V.I.V.I.D. earpiece.

## 3.4. Platform, Technology & Scope

**• Platform:** PC (Windows)  
**• Game Engine & Architecture:** Godot 4 Engine (3D Environment with Texture Mapping + 2D Sprite3D Billboards/Planes).  
**• Programming, Programs & AI Integration:** GDScript, assisted via Claude AI MCP (Model Context Protocol) integration and GitHub version control. Adobe Photoshop, Illustrator and Aseprite for visual design. FL Studio and Audacity for audio design.  
**• Scope:** 3 complete narrative episodes (Real World + Dream Sequence for each) developed across a 9-week schedule (Oct 26 – Dec 27, 2026).

# 4. Visual & Audio Style

## 4.1. General Visual & Rendering Style

The game utilizes Pixel Art style 2D character sprites (Sprite3D billboards/planes) placed inside textured 3D environments in Godot 4. Scene transitions use black screens driven by timed opacity shifts, camera zooms, light flashes, and sound cues. As a polish goal, scheduled for the final weeks if time allows, these black screens are replaced by the V.I.V.I.D. device UI displaying oscillating brainwaves and audio frequencies. Internal monologues are minimized; psychological deterioration from using V.I.V.I.D. is conveyed through environmental audio, hand tremors, shadow manipulations, ear ringing, and visual glitches.

• **Dynamic Protagonist Visual Adaptation:** Dilara wears a sharp modern corporate suit in the real world, which visually transforms to match each dream's aesthetic (Zenta Woman mascot in Dream 1, 8-Bit Arcade/Neon attire in Dream 2, and a dream-warped Steampunk version of her suit in Dream 3).

## 4.2. Room Transitions, Screen Animations & Visual Effects

• **Opening & Hub (Dilara's Room) Transitions:** **Episode 1 Wake-Up:** Starts on a black screen as an alarm ring. The black screen's opacity slowly decreases (mimicking Dilara opening her eyes) until the alarm stops and Dilara's room becomes visible. **Episode 2 Wake-Up:** The alarm rings on a black screen, which abruptly clears synchronized with the sound of the alarm clock hitting the wall and shattering. **Episode 3 Wake-Up:** Dilara wakes up sweating; the black screen cuts open instantly without a slow opacity fade, as if her eyes snapped directly open. **Hub Visual Cues & Departure:** Neutralized targets on the wall board are marked with a red X in subsequent episodes. In Episode 3, as Dilara looks at her mother's photo on the board, a smile appears on her character's shadow cast over the board, and her hand visibly trembles as she reaches for the V.I.V.I.D. device. Interacting with the room door triggers a black screen accompanied by clothing rustle, door closing, and car engine audio.

• **Episode 1 Transitions & Effects (Apartment & Subway Dream):**

• **Real World Entry:** The black screen slowly dissipates with a quiet door-opening sound and background television commercial audio, revealing Dilara sneaking into Atahan's dimly lit living room. **Dream Entry:** After Dilara sedates Atahan, the camera zooms into the television screen accompanied by static noise and audio distortion. A sudden channel-switch sound turns the static into a bright white screen, which rapidly closes to reveal Dilara inside the surreal subway car facing Popsie Man. **Dream Exit & Resolution:** Defeating Popsie Man cuts to a black screen with a television power-off sound. This transitions via a door-exit sound into a taxi interior scene where Dilara inspects the signed papers on her lap and thanks Atahan in a short phone call, concluding with a fade to black as the engine sound fades and a door opens.

• **Episode 2 Transitions & Effects (Nightclub & Platformer Dream):**

• **Real World Entry:** The black screen fades alongside swelling nightclub music, revealing the active club environment and Halil sitting at the bar. • **Dream Entry:** Once Halil is sedated via his spiked drink, the audio warps and the nightclub lights increase in opacity, flashing rapidly across the screen before scattering to reveal Dilara inside the vertical arcade platformer. **Dream Exit & Resolution:** When Dilara reaches Halil at the top with a full candy meter and makes him drink it, rising yellow foam engulfs the screen from the bottom up, cutting abruptly to a black screen with a drowning heartbeat and shattering glass sound. The scene opens in the club as Dilara nudges Halil awake, chats with him briefly, and sends him off in a taxi. During her own taxi ride she reviews the signed papers and phones Halil to check that he got home, then the screen fades black as the engine quiets and a door opens.

• **Episode 3 Transitions & Effects (Office, Steampunk Boss & Finale):**

• **Real World Entry:** The black screen clears following an elevator chime and ambient office chatter. **Dream Entry (Phase 1):** After Gözde falls asleep in the boardroom and Dilara locks the door to dive in with V.I.V.I.D., a black screen appears with a metallic void echo, clearing with steampunk machinery sounds inside Gözde's giant mechanized head as Dilara looks down at the signing papers through two massive ocular voids. **Phase 1 to Phase 2 Transition:** Sabotaging the internal gears, buttons, and levers causes Gözde to hit her own head, triggering a **screen shake** effect for the player. The camera zooms into one of the eyes as Dilara falls through the eye socket onto the boardroom desk, turning around to face the Machine-Dragon hybrid Gözde. • **Dream Exit, Finale & Menu Update:** When exhausted Gözde collapses onto the desk, gold coins pour from her eyes and mouth while a signed document floats down from above. The exact moment the paper touches the gold pile, a bright light explosion expands from the center of the screen into a full white screen, transitioning into the final cutscene. In the boardroom cutscene, the camera slowly moves across the table toward Dilara sitting in her mother's place; a brief flash reveals Gözde sitting at the table also wearing a V.I.V.I.D. earpiece before stopping on Dilara's smile. After the credits return to the main menu, the menu background changes to a scene of Dilara sitting on a throne.

## 4.3. Audio Style & Sound Design

| **Scene / Sequence**    | **Audio Elements & Sound Effects (SFX)**                                                                                                                                                                                                                                                                                                                                                              |
|-------------------------|-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| **Hub (Dilara's Room)** | Alarm clock ringing (fades out in Ep 1; hits wall and shatters in Ep 2), rapid paper-shuffling SFX when inspecting briefcase documents (eliminating the need for complex rummaging animations), heavy sigh SFX when reading the side-effects sheet and faint ear ringing (Ep 3), clothing rustle, door closing, and car engine audio. A shared lose-screen sting plays whenever Dilara fails a dream. |
| **Episode 1 (Atahan)**  | Quiet door creaking, ambient television commercials, TV static noise, audio distortion, sudden TV channel-switch sound, CRT television power-off click, and background taxi driving audio.                                                                                                                                                                                                            |
| **Episode 2 (Halil)**   | Swelling muffled nightclub music and bass, distorted club audio during dream entry, drowning heartbeat, and shattering glass sound upon dream exit.                                                                                                                                                                                                                                                   |
| **Episode 3 (Gözde)**   | Elevator door chime, ambient office chatter, photocopier running, metallic void echo upon dream entry, industrial steampunk gears and mechanical sounds, heavy impacts during screen shake, and pouring gold coins.                                                                                                                                                                                   |

# 5. Detailed & Game Systems Design

## 5.1. Core Loops

![Core Gameplay Loop](images/core_loop.png)

- Briefing in Dilara's Room (Inspect target board & leather briefcase).

- Infiltrate the target's real-world location (Apartment / Nightclub / Office).

- Solve contextual timing and item-combination puzzles using background boolean states.

- Neutralize the target and dive into their dream with the V.I.V.I.D. device.

- Master the dream-specific gameplay mechanic (Boxing / Rhythm-Platformer / Steampunk Boss) to manipulate the target's subconscious.

## 5.2. Game Systems

**• Constrained 2.5D Movement System (PlayerMovement25D):** Built on Godot's CharacterBody3D. In real-world scenes, depth (Z-axis) is not manually controlled by the player; Dilara moves along predefined spline/axis paths (Until Then style) while rendering as an animated 2D Sprite3D inside a textured 3D room.

**• Modular Interaction System (InteractableObject / Area3D):** Interactive objects use Area3D collision zones. Approaching an object triggers a visual highlight and allows single-key ('E') contextual interaction based on current boolean states.

**• Background Boolean Inventory System (PlayerInventory):** Operates strictly behind the scenes without a visible inventory UI. Tracks progression across all 3 episodes via boolean flags:  
Episode 1: has_ether, has_towel, has_soaked_towel  
Episode 2: has_drink, is_guard_distracted, has_vip_sedative  
Episode 3: has_fake_pills (true at episode start; Dilara arrives carrying the inert pills), has_meeting_docs, are_pills_swapped, are_docs_copied

**• Dream Sub-Controllers (Dream 1, 2, 3 Systems):**

**BoxingDreamController (Ep 1):** Real-time third-person reflex combat (Deltarune Thrash Machine / Punch-Out!! style). Controls are strictly Dodge Left, Dodge Right, and Counter Jab. If Dilara's HP is depleted, a lose screen appears and the dream restarts from the beginning.  
**PlatformerDreamController (Ep 2):** Vertical zigzag-staircase platformer. Barrels spawn at the peak of each zigzag and bounce down in 3 rhythm tiers chosen at random (Green = 1 step, Yellow = 2 steps, Red = 3 steps) to disrupt timing prediction; they fall off harmlessly at the bottom of the zigzag. Dilara climbs with a fixed-height jump, one step at a time. Paired with a candy-collection progress bar and yellow foam rising from below at increasing speed. Reaching Halil at the top with a full bar wins the dream; touching a barrel, staying submerged in the foam too long, or reaching him with an unfilled bar shows a lose screen and restarts the dream from the beginning.  
**BossDreamController (Ep 3):** Phase 1 interactive gear/lever sabotage puzzle; Phase 2 platformer evasion and stamina depletion against Machine-Dragon Gözde. If Dilara dies in Phase 2, a lose screen appears and the dream restarts from the beginning of Phase 1.

## 5.3. Interactivity & Controls

• Real World: Left/Right movement ('A' / 'D' or Arrow Keys) along the constrained 3D path. Single contextual interaction key ('E') when overlapping an Area3D trigger.  
• Dream 1 (Subway Boxing): 'A' / 'D' to Dodge Left / Dodge Right; 'Space' or 'Left Click' to throw a Counter Jab.  
• Dream 2 (Nightclub Platformer): 'A' / 'D' for horizontal movement; 'Space' for a fixed-height jump (one step up, or over a barrel). The Green / Yellow / Red rhythm belongs to the barrels, not to the player's jump.  
• Dream 3 (Steampunk Boss): Phase 1 uses 'E' to sabotage gears and levers; Phase 2 uses 2D platforming movement and jump controls to evade Machine-Dragon Gozde's attacks.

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
