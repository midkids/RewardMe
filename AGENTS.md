# RewardMe — Development instructions

- Read REQUIREMENTS.md, SAMPLE_DATA.txt and ACCEPTANCE_TESTS.md before work. REQUIREMENTS.md is the functional source of truth. Do not treat the earlier preliminary package as current.
- Use SwiftUI and SwiftData, native controls, accessibility, simple architecture and no unnecessary dependencies. Respect the existing project deployment target; flag targets below iOS 17.
- Prefer two related models (CreditCard and Reward), with cascade deletion, optional conditions and quarter fields, and accurate fractional percentages (Decimal preferred; verify SwiftData compatibility). Choose a durable initialization marker. Keep date and comparison logic testable. Derive results rather than persisting copies.
- Keep development documents out of app targets. For approved initial seeding, use a dedicated bundled fixture or equivalent deterministic seed representation; verify it matches SAMPLE_DATA.txt.
- Identify remaining ambiguities before implementation. Do not silently alter requirements, category meanings, conditions or sample data. No unrequested features.
- Build and run available tests after meaningful changes; report actual outcomes, errors and unverified behavior. Do not claim a build or simulator run that did not occur.
- Do not modify specification or sample data, commit or push without owner approval.
