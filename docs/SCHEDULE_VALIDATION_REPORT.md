# Bible Reading Schedule Validation Report

Source Document: `SBR_E.pdf` (`sbr-E 190917`, 8 pages)
Bundled JSON Asset: `assets/data/bible_reading_schedule.json`
Plan ID: `sbr_one_year` (Schema Version 1)

## Validation Metrics

| Metric | Expected (SBR_E.pdf) | Verified (JSON + Unit Tests) |
|---|---|---|
| Total Sections | 11 (10 categories; "The Writings of Moses" appears for Pentateuch and Job as printed) | 11 |
| Total Daily Assignments | 364 (52 weeks x 7 days) | 364 |
| Total Bible Books Covered | 66 | 66 |
| Total Unique Chapters Covered | 1,189 | 1,189 |
| Multi-Book Assignments | 5 (`Obadiah/Jonah`, `Nahum/Habakkuk`, `Zephaniah/Haggai`, `Titus/Philemon`, `2 John/3 John/Jude`) | 5 |
| Verse-Split Assignments | 2 (`Psalms 116-119:63`, `Psalms 119:64-176`) | 2 |
| Red Diamond (`historicalOverview`) | 106 | 106 |
| Blue Dot (`chronologicalOverview`) | 17 (Mark: 6, Acts: 11) | 17 |
| Unique Assignment IDs | 364 | 364 |
| Contiguous Days | 1..364 | 1..364 |

## Section Breakdown

1. **The Writings of Moses** (`writings_of_moses`) — Genesis through Deuteronomy (Days 1–66)
2. **Israel Enters the Promised Land** (`israel_enters_promised_land`) — Joshua, Judges, Ruth (Days 67–84)
3. **When the Kings Ruled Israel** (`when_the_kings_ruled_israel`) — 1 Samuel through 2 Chronicles (Days 85–148)
4. **The Jews Return From Exile** (`jews_return_from_exile`) — Ezra, Nehemiah, Esther (Days 149–158)
5. **The Writings of Moses (Job)** (`writings_of_moses_job`) — Job (Days 159–169)
6. **Books of Songs and Practical Wisdom** (`songs_and_practical_wisdom`) — Psalms, Proverbs, Ecclesiastes, Song of Solomon (Days 170–210)
7. **The Prophets** (`the_prophets`) — Isaiah through Malachi (Days 211–287)
8. **Accounts of Jesus' Life and Ministry** (`accounts_of_jesus`) — Matthew, Mark, Luke, John (Days 288–321)
9. **Growth of the Christian Congregation** (`growth_of_christian_congregation`) — Acts (Days 322–332)
10. **The Letters of Paul** (`letters_of_paul`) — Romans through Hebrews (Days 333–354)
11. **The Writings of the Other Apostles and Disciples** (`writings_of_other_apostles`) — James through Revelation (Days 355–364)

## Automated Verification

Validated by `test/unit/reading_schedule_json_test.dart`:
- Asset loads and parses offline via `JsonReadingPlanRepository`.
- All 66 canonical book names match `BibleResourceService.bookNumbers`.
- All chapter numbers are positive integers.
- All 1,189 unique chapters are accounted for with zero gaps.
- Red diamond and blue dot boolean flags match `SBR_E.pdf`.
