# ScrapStorm v22.24 / code 64 local QA
Candidate based on frozen v22.23 with the non-color hazard language. The original main is not modified. Local signed candidate with the same QA application ID and certificate. Android API 24 minimum. Earlier QA save format unchanged.

## Acceptance
The native lane identity gate passes 1433/1433 assertions; see V64-HAZARD-VISUAL-LANGUAGE.md. Twelve actual matched WebGL frame pairs preserve draws and lane scale. Three unseeded automated complete 22-chapter campaign routes (first person, third person with alternate story decisions, Hard) pass and match v22.23 chapter-by-chapter records exactly. The full native regression run has 155 independently invoked gates, including the new lane gate. Counts are assertions and invocations, not people or physical-device tests.

## Limits
No physical-device measurements for code 64. Code 62 is the latest physically tested matching Orison route and is a different APK. Gameplay quality remains subject to human review; the WebGL fixtures only freeze and compare specific real engine warning states.
