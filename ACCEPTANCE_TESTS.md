# RewardMe — Acceptance tests

Use injectable fixed dates and isolated test stores. Seed expectations below use November 30, 2026, not the actual execution date.

| Requirements | Expected behavior |
|---|---|
| HOME-01, CARD-01–04 | Home has three destinations; cards sorted; add, rename, navigate; cancel deletion preserves data; confirmed deletion removes associated rewards. |
| DETAIL-01–04 | Add/edit/delete both types, retain future entries, default 5% and override, preserve 1.5% on relaunch. |
| DETAIL-05–07 | Reuse existing categories, create new category, trim and case-match, preserve notes, reject invalid required fields/percentages/partial or invalid periods; prevent exact duplicates, excluding the edited entry itself; allow differing percentage, conditions or period. |
| TIME-01–02 | With injectable dates, verify Q4 2026 remains active Dec 31, expires Jan 1 2027, Q1 2027 expires Apr 1, and earlier quarters expire Oct 1; retain ongoing and future entries and test multiple missed quarters and foreground refresh. |
| REWARD-01–03 | Q4 2026 Restaurants winners: Chase Freedom Visa, Citi MasterCard, Discover at 5%; Gas: Sam's Club MasterCard 5%; Grocery stores: Chase Freedom Visa 5%; Best Buy: Best Buy Citi Visa 6%. Show all tied cards, conditions, correct sorting and no future entries. All purchases: Apple Card and Wells Fargo at 2%, with Apple Pay condition shown only for Apple Card. |
| SEARCH-01–03 | `gas` / `GAS` gives Sam's Club 5%, Best Buy Citi 3%, Chase Amazon 2%; `rest` matches Restaurants; empty and unmatched input show no rows; exclude inactive quarters, include lower rates, show notes. No general fallback for unrelated categories. |
| SEED-01–03 | Fresh store in Q4 2026 has 11 cards, 30 ongoing and 8 quarterly rewards; 38 total. Verify each row against fixture; repeat launch does not duplicate; deleting all cards does not reseed; simulated failed initialization is retry-safe; fresh launch after Q4 2026 removes expired seed rewards. |

Verify meaningful errors for store opening, seeding, saving, editing, deletion and expiration failures, preservation of entered data, and no automatic store destruction or recreation. Verify persistence after restarting, refresh after editing/deletion, and behavior on an iPhone simulator or device where available. Report failures and unverified tests explicitly. Rates and conditions are supplied by owner, not independently verified.
