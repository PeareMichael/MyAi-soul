# Foundation 0.3.6 Skin + 0.4.0 feature map

## Purpose
This branch packages the approved Foundation 0.3.6 visual language as a reusable Flutter theme while retaining the 0.4.0 candidate's feature screens and controls. The skin is presentation-only: it must not own feature logic, navigation state, persistence, Brain, Personality, Mood, Body or model-runtime behaviour.

## Visual source of truth
- Approved reference: `beta/0.3.6-twenty-question-direct-apk`
- Reference commit: `467fc3a9ec44af94bf45f0a877056eae22216779`
- Locked visual contract: `FOUNDATION_0.3.6_VISUAL_BASELINE.md`
- Tokens: `phone_app/lib/foundation_visual_spec.dart`
- Theme: `phone_app/lib/foundation_skin.dart`

The dark theme retains the original background (`#101923`), teal accent (`#71C7B2`), input fill (`#1B2936`), 14 px input radius, Material 3 dark colour scheme, and original input treatment. Chat padding, SoulLine dimensions/stroke, message bubble colours/radius and message typography remain sourced from FoundationVisualSpec.

## Feature and control inventory retained from 0.4.0 candidate

### Model setup
- Download free local model action, progress and loading states.

### Orientation
- Preliminary reflection answer and Begin orientation action.
- Twenty original orientation answers with Save answer.
- Curiosity follow-up answer action.
- Retry curiosity-question generation action when no follow-up is available.

### Chat and voice
- Original animated SoulLine and message bubbles.
- Text composer and Send action.
- Speak / Stop listening action.
- Fictional-memory offer card with Share one and Not now actions, when eligible.

### Settings and navigation
- Settings open/close action.
- Memories screen navigation.
- Developing mind / identity screen navigation.
- Thinking interface navigation.
- Data Report navigation.
- Fictional memory offers on/off switch.
- About information.

### Memory
- Save factual memory.
- Save imagined memory (fiction).
- Share a random fictional memory.
- View original source and interpretation for factual and imagined records.
- Delete factual memory.
- Delete imagined memory.
- Back to settings navigation.

### Thinking interface
- Simple / Detailed segmented control.
- Back to settings navigation.
- Observable activity, retrieved-memory, personality-context, evidence and uncertainty summaries.

### Data Report
- Copy privacy-safe Data Report action.
- Back to settings navigation.
- Recent technical events list.

All feature actions remain wired to their existing 0.4.0 handlers. Do not replace functional controls with decorative placeholders. All standard Material 3 button variants inherit the skin's dark colour scheme; feature-specific enabled/disabled states and semantics remain controlled by the feature widgets.

## Change-control rules
1. Never edit the protected 0.3.6 or 0.3.7 source branches.
2. Keep this work isolated from the 0.4.0 consolidation candidate until reviewed.
3. Do not redesign the chat surface or change locked baseline values without explicit approval.
4. Do not remove, rename or silently disable any 0.4.0 feature action listed above.
5. Keep skin dependencies one-way: feature screens may consume the skin; the skin must not import feature modules.
6. Keep the skin lightweight and static. Avoid runtime asset loading, extra animation controllers, per-frame allocations or expensive effects.
7. Source comparison is not pixel-perfect device validation.

## Current implementation status
- Added a dedicated `FoundationSkin.darkTheme` theme definition.
- Switched the 0.4.0 candidate app's MaterialApp theme to the reusable skin.
- Existing 0.4.0 screen structure and handlers remain in place.
- The chat-specific locked values continue to use FoundationVisualSpec.

## Validation still required
- Dart format and Flutter analyze.
- Full Flutter test suite.
- Android debug APK build.
- Source-level comparison of all locked visual values and feature controls.
- Xperia I3312 / Android 8.1 visual and interaction check.
- Confirm that theme extraction has no measurable regression; a theme abstraction alone is not claimed to improve runtime speed.
