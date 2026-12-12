# Foundation 0.3.6 visual baseline contract

This document records the approved visual baseline for Foundation 0.3.6 and the source-level comparison rules for later versions. The visual baseline is a preservation contract: new capabilities must fit the existing interface and must not redesign it without explicit user approval.

## Reference

- Repository: `PeareMichael/MyAi-soul`
- Reference branch: `beta/0.3.6-twenty-question-direct-apk`
- Reference commit: `467fc3a9ec44af94bf45f0a877056eae22216779`
- Candidate branch: `consolidation/0.4.0-master-candidate`

## Locked visual properties

| Element | Approved 0.3.6 property |
|---|---|
| App theme | Dark |
| Scaffold background | `#101923` |
| Seed/accent colour | `#71C7B2` |
| Input fill | `#1B2936` |
| Input corners | 14 px radius |
| Chat content padding | 18 px left/right, 18 px top, 12 px bottom |
| Animated SoulLine | Full available width, 92 px height |
| User message bubble | `#24443F` |
| Assistant message bubble | `#1B2936` |
| Message bubble corners | 16 px radius |
| Message text | 15 px, line height 1.4 |
| Composer safe-area padding | 12 px left/right, 6 px top, 10 px bottom |
| SoulLine stroke | 2.4 px, round caps, `#71C7B2` |

The original app bar structure, title placement, settings action, chat column, message alignment, composer row, text field, send action and voice action are also part of the baseline.

## 0.4.0 source comparison

The following values were checked in both the 0.3.6 reference and the 0.4.0 candidate:
- Theme background, seed colour and input fill.
- Input border radius.
- Chat content padding and SoulLine dimensions.
- User and assistant bubble colours, radius and text style.
- Composer safe-area padding and controls.
- SoulLine painter colour and stroke width.

The fictional-memory offer card is now a child of the scrollable chat content, not a separate row between the message list and the composer. It therefore does not displace the baseline composer.

New Thinking, Memory and Settings capabilities are placed within the existing app navigation and settings structure. They must not alter the baseline chat surface.

## Change-control rules

1. Do not change the locked values above without explicit user approval.
2. Add new capabilities inside existing screens or navigation rather than redesigning the chat surface.
3. Keep new chat content scrollable so the original composer remains anchored.
4. Any future source comparison must use the same baseline branch and commit.
5. A source-level match is not a pixel-perfect rendering claim. Device/render validation may be performed later, but lack of screenshots must not block source-level work.

## Validation status

Source-level comparison confirms the listed baseline values are preserved in the candidate. This is the approved alternative validation method while no matched screenshots are available. Flutter analyzer, widget tests, Android build and device validation are tracked separately; passing source comparison does not imply those checks have passed.
