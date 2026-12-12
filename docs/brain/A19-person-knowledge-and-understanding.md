# A19 — Person Knowledge, Interpretation and Recall

Status: approved requirement; implementation not yet verified.
Target: Foundation 0.4.x candidate, with reusable Brain capability designed for the separate Brain master.
Preservation: do not modify protected masters or the approved 0.3.6 UI. Keep all behaviour local/offline-capable and free of paid services.

## Scope clarification

"Dude" is only an illustrative example, not a special case or the only person this feature should support. MyAI must be able to learn about and recall any person the user discusses, using names, aliases and conversational references. The same underlying knowledge-and-understanding architecture should be reusable for other subjects (such as places, events, experiences and topics) in later stages.

## Goal

MyAI must be able to learn about a person through ordinary conversation, retain the information with its source and context, form and revise its own evidence-aware interpretation, and later answer questions such as "Do you remember [person's name]?" using retrieved knowledge rather than merely repeating a single saved sentence.

## MINDMAP flow

1. BODY detects an ordinary conversational experience; it does not own knowledge rules.
2. Brain identifies a possible entity/person and resolves references conservatively. Ask for clarification when two people could be meant.
3. Brain records source evidence: the user's exact statement, speaker/source, conversation/time reference, subject, and confidence/status. Do not convert opinions into facts.
4. Personality interprets the evidence using relevant existing Memory and context. Keep observations, hypotheses, sentiment/opinion, and unknowns distinct.
5. Memory commits the processed interpretation and links it to immutable source evidence/provenance. New evidence may add to or revise an interpretation but must not rewrite the original evidence.
6. Brain retrieves the person's knowledge profile for later questions. Personality formulates a natural answer that distinguishes what the user said from what MyAI infers and what remains unknown.
7. Corrections and contradictions create traceable updates; preserve prior evidence and interpretation history.

## Person knowledge record

Each person profile should support:
- Stable internal person/entity ID and one or more names/aliases.
- Relationship/context only when supplied or clearly established.
- Evidence records: original wording, source, timestamp/conversation reference, and provenance.
- Interpretation records: Personality-generated observations and hypotheses, linked to evidence, with confidence and created/updated timestamps.
- Explicit opinions attributed to their speaker, never presented as objective fact.
- Unknowns, ambiguity, and conflicting evidence.
- Supersession/correction links without deleting original evidence.

Do not infer sensitive personal attributes. Avoid unnecessary personal data. Do not present a user's opinion or a model inference as an independently verified fact.

## Example acceptance scenario

Input: "I want to tell you about Dude. He's an idiot."

Expected stored distinction:
- Source evidence: user said "He's an idiot" about Dude.
- Attributed opinion: user currently has a negative opinion of Dude's judgement/intelligence (tentative interpretation).
- Unknown: no supporting examples or independent evidence yet.

Later question: "Do you remember Dude?"

Expected response: retrieve the Dude profile and answer naturally, e.g. "Yes. You've described Dude pretty bluntly as an idiot, although I don't know enough about him yet to judge why." Wording is illustrative, not a fixed script. The response must not claim that Dude is objectively unintelligent.

## Required tests

- Introduce any person and recall them in a later conversation/session.
- Introduce multiple people, including similar names; verify identity ambiguity is handled safely.
- Add new evidence and verify profile evolves without overwriting original evidence.
- Add contradictory evidence and verify both sources remain visible and uncertainty is represented.
- Correct a mistaken identity or statement; preserve correction history.
- Verify retrieval returns the right profile and does not leak another person's information.
- Verify source evidence and Personality interpretation remain separately attributable.
- Verify restart, migration, deletion and backup/restore behaviour.
- Verify no network or paid API is required.

## Dependencies and implementation sequence

Depends on A5 (BODY composition/dependency injection), A6 (source provenance), A7 (experience-to-Memory commits), and A9 (evidence-aware retrieval/corrections).
Implement reusable entity/person knowledge primitives in the Brain contract/core first; then wire Personality interpretation and Memory persistence; then BODY conversational capture and natural recall; finally tests and device validation.
