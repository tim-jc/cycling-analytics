# Cycling Analytics Roadmap

**Last reviewed:** 2026-11-26

**Operational state:** Slice 2K deployed and published on 26 November 2026,
as confirmed by the owner. Activity Inspector remains local-only.

**Current delivery workstream:** None; Slice 2K closed

**Workstream lifecycle state:** Slice 2K deployed and closed

## Mission

Cycling Analytics is the predominantly read-only presentation and exploration
layer for trusted cycling-platform data. It owns dashboards, reports and local
inspection experiences; production execution and publication are owned by
cycling-infrastructure.

## Current accepted state

- **Activity Inspector:** functional owner acceptance is confirmed from real
  coastal-boundary discovery. Its implementation is committed in `057098e` and
  it supersedes Ride Explorer for that purpose. It remains a standalone local
  Shiny application, so production deployment is not applicable to its current
  design. Coastal Ride Explorer has not been removed; its retirement is a
  separate cleanup task. Repository evidence: [Activity Inspector](activity-inspector.md).
- **TBR family adventures:** the owner explicitly accepted the functional TBR
  updates on 9 November 2026. The committed feature baseline includes the
  family-journal summaries, calendar, milestones and cumulative map with
  geographic focus controls. Repository evidence: [TBR family adventures](tbr-adventures.md).
- **Navigation Instrument:** the presentation baseline through Slice 2H is
  committed at `447f559`. The owner accepted Slice 2H on 17 November 2026.
- **Production publication:** cycling-infrastructure owns deployment and
  publication. The owner confirmed the Slice 2K production revision as
  `a61fb6b`. Repository
  evidence: [runtime contract](runtime-contract.md).

Owner acceptance above is owner-reported evidence now recorded durably in this
repository. Commit references and linked documentation are repository-recorded
implementation evidence; neither alone is treated as deployment evidence.

## Target state

Maintain a clear accepted dashboard and local-inspection baseline, with the
accepted source revision and the production-published revision recorded
separately. Complete current visual acceptance before starting another
presentation slice.

## Delivery phases and milestones

| Phase / milestone | Outcome | State | Acceptance evidence |
| --- | --- | --- | --- |
| Activity Inspector functional baseline | Local read-only boundary discovery using canonical Silver samples | Accepted | Owner-reported successful use on real coastal-boundary work; implementation and operating contract documented in [Activity Inspector](activity-inspector.md) |
| TBR family-adventure baseline | Accepted family journal, temporal summaries, milestones and cumulative map | Accepted | Explicit owner acceptance on 9 November 2026; implementation documented in [TBR family adventures](tbr-adventures.md) |
| Navigation Instrument through Slice 2H | Committed application shell, responsive presentation, charts, maps and iOS corrections | Accepted | Owner accepted Slice 2H on 17 November 2026; source committed at `447f559` |
| Slice 2I visual refinements | Recover summary plotting space, clarify the Best Efforts period and improve historical map legibility | Accepted | Baseline committed at `214b345` |
| Slice 2J dark cartography | MapTiler Streets v4 Dark across all four dark dashboard maps | Deployed and closed | Owner confirmed publication and all four maps on both production hostnames; see the [production acceptance record](runtime-contract.md#slice-2j-production-acceptance) |
| Slice 2K route legibility | Pale slate historical routes on Historical Activity and TBR | Deployed and closed | [Production acceptance record](runtime-contract.md#slice-2k-production-acceptance) |
| Production revision reconciliation | Record the exact accepted SHA deployed and published by infrastructure | Closed | Owner-confirmed revision and production checks recorded in the runtime contract |

## Active work

**Current bounded item:** None. The December usage review is an operational follow-up.

**Position:** The owner validated all four dark dashboard maps in Safari and
approved MapTiler Streets v4 Dark for production. Acceptance covers the shared
Leaflet helper, permanent `CYCLING_ANALYTICS_MAPTILER_KEY` setting, CARTO Dark
Matter when the key is absent or blank, and unchanged CARTO Positron in Activity
Inspector. The production configuration, deployment and rollback procedures
are accepted. All 157 regression tests, the repository smoke check and
`git diff --check` passed.

**Production evidence:** The owner confirmed production refresh, publication
and visual acceptance of `a61fb6b` at 12:16 UTC on 26 November 2026.

## Dependencies

- `cycling-platform` owns the trusted Silver and Gold data consumed by the
  dashboard and Activity Inspector.
- `cycling-infrastructure` owns production image deployment, scheduled render,
  static artefact validation and Cloudflare Pages publication.

## Risks and blockers

- **Shared MapTiler key:** quota exhaustion, abuse or key rotation can affect
  both Analytics and Explorer. See the [runtime contract](runtime-contract.md#shared-key-and-usage).

## Slice 2K — Dark Map Route Legibility

Owner-accepted on 26 November 2026. The owner independently reviewed complete
local dashboard renders with MapTiler Streets v4 Dark and CARTO Dark Matter;
all seven visual acceptance criteria passed. This closes the route overlay
contrast backlog item.

Historical Activity and TBR historical routes share pale slate
(`#B1C2CB`, 2.5 px, 0.62 opacity). TBR's latest mapped route remains
terracotta (`#D18B58`, 4.5 px, 1.0 opacity); Latest Ride and Best Efforts are
unchanged. Route geometry, layer ordering, viewport and controls were
preserved. All 157 regression tests and the local smoke check passed;
`renv.lock` is unchanged. Production delivery and visual acceptance are
confirmed in the [runtime contract](runtime-contract.md#slice-2k-production-acceptance).

## MapTiler attribution — locally accepted, production acceptance pending

The PCRE warning in rmarkdown 2.29's HTML image postprocessor first appeared
in the retained production logs on 26 November 2026 at 09:25:13 UTC, at the
initial Slice 2J MapTiler refresh. The classified successful renders comprised
214 unaffected and 16 affected; all 16 passed artefact validation. No
functional image-processing or publication defect was observed.

The offline production-runtime experiment (rmarkdown 2.29 / PCRE 10.42)
isolated six serialized MapTiler logo tags: masking only those tags at
identical byte length eliminated the warning. The unmodified 25,239,007-byte
control warned once; the 25,238,833-byte empty-anchor candidate did not warn.
Both returned zero callbacks. Document size alone did not explain the warning;
the precise regex failure mechanism remains unverified.

The accepted local implementation creates the official logo in the browser
and restores it after Leaflet rebuilds attribution, without duplicates. It
preserves the logo asset, link, accessible label, text credits, CARTO fallback
and genuine HTML image processing. Dependencies and `renv.lock` are unchanged.

Verification: 157/157 regression tests, local smoke check, static artefact
validation, genuine local image rewriting, and DOM lifecycle checks passed.
The pinned local matcher processed a 21,021,071-byte synthetic input containing
the implemented widget payloads with zero match-limit warnings and zero image
callbacks. The owner independently confirmed the production-runtime candidate
gate and accepted the local implementation in desktop Safari and on a physical
iPhone in Safari on 3 December 2026.

Release requires separate authorisation. After deployment, check the first
normal refresh for the warning and verify attribution on both production
hostnames. The issue is not yet verified as resolved in production.

## Deferred work

- **Historical Activity map — temporary publication recovery (12 December 2026):**
  The 10 December 20:30 UTC and 11 December 02:30 UTC refreshes rendered
  successfully but failed publication: `index.html` was 26,408,896 bytes,
  194,496 bytes over the Pages limit. Phase A attributed 82.1% of the current
  HTML to the historical map. The owner approved suspending that widget
  rather than prototyping geometry externalisation, which remains deferred.
  The Map tab and geographic summary cards remain; the historical widget is
  not generated. Publication recovery has not been independently accepted.
  Review on or after 1 January 2027: the historical map uses the current
  calendar year and should begin with less geometry, but verify a fresh
  artefact and every publishable file before reinstatement. To trial
  reinstatement, set `historical_activity_map_enabled <- TRUE` in the Map
  chunk of `dashboards/index.Rmd`; there is no automatic switch. Explorer is
  expected to assume much of this geographic exploration role longer term.
  A per-file publication preflight and early size warning remain separate
  cycling-infrastructure work.

- Investigate the recurring nested macOS renv library directory.

- Retire Coastal Ride Explorer in a separate bounded cleanup task. Activity
  Inspector is accepted as its functional replacement for boundary discovery,
  but this repository does not claim that the legacy tool has already been
  removed.
- **Best Efforts — detailed dark cartography:** the existing CARTO Dark Matter
  basemap provides limited geographical context for short effort traces. Stadia
  Alidade Smooth Dark has been visually reviewed and is a credible alternative,
  but any new provider decision should follow the broader cartographic
  requirements and provider selection established through Explorer development.
  This is a deliberate deferral, not an unresolved acceptance defect.

## Next action

**5 January 2027 at 09:00 UK time:** Review combined Analytics and Explorer MapTiler usage
for December 2026, the first full production month.

## Revision history

| Date | Change | Reason / evidence |
| --- | --- | --- |
| 2026-11-26 | Slice 2K accepted and closed in production | Owner confirmed refresh, publication and visual acceptance of `a61fb6b`. |
| 2026-11-26 | Slice 2J accepted and closed in production | Owner confirmed deployment, publication and live tiles on both hostnames. |
| 2026-11-17 | Recorded Slice 2H acceptance and opened Slice 2I visual refinements | Owner accepted Slice 2H; Slice 2I remains awaiting visual acceptance |
| 2026-11-14 | Initial durable roadmap and accepted-feature reconciliation | Owner confirmed Activity Inspector acceptance and TBR acceptance dated 9 November 2026; current Git and operational evidence reconciled without making a deployment claim |
