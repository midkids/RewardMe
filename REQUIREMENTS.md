# RewardMe — Approved functional specification

## Scope
Personal iPhone application to help choose the credit card offering the highest listed reward percentage for a purchase category. Use SwiftUI and SwiftData (iOS 17 or later); prioritize functionality, ease of use and maintainability. Local persistence, no external services, card numbers, credentials, transaction tracking or special authentication. Reward rates are user supplied, not live issuer data.

## Home
- HOME-01: Display Home on launch, with navigation choices Credit Cards, Rewards and Search.

## Credit Cards
- CARD-01: List saved credit card names alphabetically.
- CARD-02: Provide a plus button to add a card; tapping a card opens Details.
- CARD-03: Allow renaming a card without losing rewards.
- CARD-04: Swipe left to delete; confirm deletion first. Cascade-delete associated rewards and refresh dependent screens.

## Details
- DETAIL-01: Display all saved rewards for the selected card, including future quarterly rewards. Allow adding, editing and deleting entries.
- DETAIL-02: Support ongoing rewards (category, percentage, optional conditions/notes) and quarterly rewards (same fields plus year and quarter 1–4). A card can have either or both types.
- DETAIL-03: Default new quarterly percentages to 5%; allow override and subsequent editing. Store actual percentage; support fractional percentages such as 1.5%.
- DETAIL-04: Allow future year/quarter entries. Ongoing rewards have no applicable year/quarter.
- DETAIL-05: For both reward types, allow selection of an existing category or creation of a new category. Present unique existing categories alphabetically, derived from stored rewards. Trim whitespace and match category names case-insensitively to avoid duplicates; reuse the existing spelling. Editing an entry changes only that entry.
- DETAIL-06: Conditions are optional text, separate from category. Show them when present; do not automatically evaluate eligibility.
- DETAIL-07: Reject blank card names and categories, percentages outside 0–100 inclusive, and invalid or partially populated quarterly periods. Prevent an exact duplicate on the same card with the same category, percentage, conditions and period; exclude the entry itself when editing. Allow entries differing in percentage, conditions or period.

## Quarter lifecycle
- TIME-01: Use Gregorian calendar and device local date. Q1 Jan–Mar, Q2 Apr–Jun, Q3 Jul–Sep, Q4 Oct–Dec.
- TIME-02: At launch and on return to foreground, delete every quarterly entry earlier than the current year/quarter, including multiple missed quarters. Retain ongoing, current and future rewards. Refresh results after cleanup.

## Rewards
- REWARD-01: For each category, show only the highest active stored percentage and every card tied at that percentage. Active means ongoing or current-quarter; exclude future and expired entries.
- REWARD-02: Show category, card name, percentage and conditions when present. Sort by category then card name. Do not show lower percentages for the same category. Avoid redundant identical rows while preserving distinct conditions.
- REWARD-03: Treat categories literally; no automatic general-purchase fallback or synonym mapping beyond the approved seed corrections. Compare categories independently of conditions; displayed winners are listed rates, not guaranteed eligibility.

## Search
- SEARCH-01: Live case-insensitive substring matching of category text; empty or whitespace-only query shows no results.
- SEARCH-02: Include all matching active reward entries, not just winners; exclude future and expired quarterly entries.
- SEARCH-03: Show category, card name, percentage and optional conditions. Sort by category ascending, percentage descending, card name ascending. No automatic All purchases fallback.

## Initial data
- SEED-01: Populate a fresh SwiftData store once from SAMPLE_DATA.txt using its corrected categories and separated conditions. Quarterly rows without explicit percentage are 5%. Preserve all cards, percentages and periods.
- SEED-02: Persist a successful initialization marker independent of card count. Never reseed on relaunch or after deleting all cards. Make initialization retry-safe and avoid duplicates on failure. Apply expiration after initialization before displaying current results.
- SEED-03: Treat * and - as equivalent entry markers with no reward-ranking significance. Preserve source data.

## Error handling
- ERROR-01: Display meaningful errors for store opening, initialization, saving, editing, deletion and quarterly expiration failures. Preserve user-entered information on failure. Never automatically destroy and recreate the store after an error.
