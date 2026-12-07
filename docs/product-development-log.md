# Product Development Log

## 2026-12-07 — Prepare Mac version 1.5.7

- Bundle live embedded-image refresh, more accurate table-row comparisons, and native window refinements into Mac version 1.5.7, build 25. The mobile version and its distribution are unchanged.

## 2026-11-24 — Keep table rows aligned in Changes

- Match unchanged rows before comparing edits. A repeated first-column value no longer shifts the existing rows when a row is inserted or removed.
- For edited rows with a repeated first-column value, look for matching content in the other cells. Keep a synthetic regression for insertions, removals, and an insertion alongside a genuine edit.


## 2026-11-22 — Improve iOS table rendering, PDF output, and document refresh

- Draw reader table rules from the full measured row instead of each cell's content height. Keep wide tables scrollable and leave links interactive.
- Improve mobile PDF page breaks for the first data row, images, and captions. Add heading bookmarks and footnote return links to the exported PDF.
- Refresh open documents and their local images without discarding the last readable copy on a transient failure. Show successful remote images as they finish and let readers turn automatic downloading off without disabling manual download and retry.
- Keep regression inputs synthetic and leave Mac rendering and mobile page setup unchanged.

## 2026-11-19 — Refresh embedded images in open Mac documents

- Rebuild the preview and exports when a referenced local image appears, changes, or disappears, including images in nested folders and images replaced at the same path.
- Show each successfully downloaded HTTPS image as it becomes available. Keep downloads for images still referenced after a Markdown edit, and include arrivals in the latest preview request without resetting the page setup, comparison, or an unrelated error.
- Cover nested image creation, in-place writes, atomic replacement, removal, and monitoring restart. Use controlled downloads to verify that a slow image leaves successful siblings visible and that an edit keeps a retained image request.
- Pass 53 focused tests and the full 660-test Mac gate with 96.51% testable production line coverage, performance checks, and universal app and Quick Look validation. Confirm an atomic image replacement in the native preview without editing or reopening the Markdown, and inspect both showcase PDF pages.

## 2026-11-19 — Preserve preview requests during manual image downloads

- Include newly cached images that the requested document still references when finishing a pending preview. Keep the requested source and page setup, and limit download errors to the preview request that initiated the download.
- Add suspended-download regressions for an explicit page setup, an asynchronous source reload with mixed results, a removed image, and an error from a replaced document.
- Validation: 41 focused tests and all 656 macOS tests pass with 96.52% testable production line coverage. The universal app and Quick Look bundle checks pass. The earlier 1 MB PDF timing failure does not recur in three matched release runs per revision. Every baseline and patched run finishes within the existing six-second budget.

## 2026-11-18 — Avoid title-path menu interference

- Coalesce heading-title updates on the default main run loop instead of rewriting the native window title inside its change notification or during menu tracking. Preserve the represented source URL and use the latest heading after tracking ends.
- Ignore document-path, context, and nested-menu tracking notifications when configuring the application menu bar. Keep correctly configured Help menu items intact across application updates while retaining repairs after native menu regeneration.
- Add native-window and menu regressions for deferred title notifications, event-tracking modes, rapid heading changes, window reattachment, observer cleanup, stable Help items, and unrelated menus. Confirm the new regressions fail against the original behavior.
- Repair the existing Git-picker mouse fixture with a deterministic key window, increasing event numbers/timestamps, and AppKit event-queue dispatch. Keep native hit testing, row selection, double-click comparison, and disabled-state assertions intact while making releases available to native tracking.
- Validation: all 48 focused title/menu/Git-picker tests and the complete 652-test Mac gate pass with 96.49% testable production line coverage, performance checks, and universal app/Quick Look validation. Live title-path menu acceptance remains unverified.

## 2026-10-25 — Keep sidebar colors in sync with appearance

- Resolve the sidebar's layer background using its window's effective appearance whenever AppKit redraws the layer. Keep the Pages and Changes surfaces readable after automatic light/dark transitions and live document refreshes.
- Add a native-window regression covering repeated appearance changes, comparison refreshes, mode switches, and hiding/reopening the sidebar. Preserve the selected change and passage across appearance-only updates. The regression reproduces the fixed-color failure before the correction.
- Validation: all 30 focused tests and the complete 646-test Mac gate pass with 96.44% testable production line coverage, performance checks, and universal app/Quick Look validation. Inspect the real app with a synthetic comparison in light and dark appearances, then confirm live source refresh updates the list and passage while keeping both sidebars readable.

## 2026-10-22 — Public example and publication standards

- Define repository-wide provenance standards for synthetic examples and intentionally selected public material. Apply them consistently to fixtures, screenshots, documentation, agent instructions, skills, project notes, Git history, and distributable artifacts.
- Add content review at fixture creation and staging, plus complete outgoing-history and artifact review before public pushes and releases. Require correction of affected unpushed history and revalidation of affected release assets; retain only generic review outcomes in tracked notes.
- Validation: all three skill validators and policy-reference checks pass. Independent scenario review confirms coverage of transient history and screenshot metadata; executable behavior is unchanged.

## 2026-10-22 — Caption grouping and version 1.5.6 preparation

- Move an image row with its following caption when the image alone fits but keeping the complete figure would require more than the 15% discretionary reduction. Require the figure and its own first-row header to fit the original fresh-page height, preserving the bounded retry rule after header corrections.
- Recognize wrapped, fully italic caption rows beyond the short-row heuristic, measure both cells, and reserve room for a readable image and its baseline. Let ordinary text rows and exceptionally long captions paginate naturally.
- Discard downstream page-height cuts after a successful earlier row, heading, or table-header move. Recalculate image movement attempts for the affected content so obsolete breaks cannot strand a later header; retain the existing heading policy and fixed image shrinking floor.
- Reproduce the reported 1055 × 4067 / 1158 × 1500 image pair and the 1098 × 1859 schedule image opposite explanatory text with exact-size synthetic assets. Check top and bottom image markers, proportions, printable bounds, complete headers and captions, absence of footer-only pages, and synchronous/asynchronous export behavior. Reproduce the caption-only overflow against the previous implementation before correcting it.
- Prepare Mac version 1.5.6, build 24, with feature-focused notes for automatic secure image loading and the General preference for manual download control. Keep Git selection and pagination refinements brief in release notes.
- Keep regression labels, prose, and generated images synthetic throughout the public source history; retain only the reported image dimensions and layout shapes.
- Validation: 47 focused pagination/PDF regressions and the complete 645-test Mac gate pass with 96.44% testable production line coverage, performance budgets, and universal app/Quick Look validation. Inspect the combined reported-size fixture and both showcase pages. In an isolated native app, confirm Open, Find, direct text selection, PDF/Word Save, the five-page Print preview and cancellation, live refresh, and refreshed PDF/Word content. Retain the manual acceptance limitation: physical held-drag PDF/Word drops and Option switching remain unperformed because the UI driver cannot carry a held press into a separate drag.

## 2026-10-22 — Contain table images and prefer modest page-end shrinking

- Confirm that nominal percentage column widths overestimate TextKit's actual cell content area. Fit Mac PDF images against measured cell rectangles, including padding and native column rounding, so left, centered, and right-aligned images stay within their borders.
- Measure complete image rows and short following caption rows against the remaining page height. Permit at most 15% additional proportional shrinking to avoid a mostly empty page; move larger overruns intact to the next page, and cap exceptionally tall images to a fresh page. Repeat image fitting after heading and table-header moves so later reflow cannot reintroduce overflow.
- Clone PDF table attachments before fitting to preserve source rendering, editable Word sizing, and continuous Quick Look. Batch measurements before editing attachments, invalidate pagination ranges after edits or row moves, and share the correction rules across synchronous and asynchronous PDF exports. Retain the app version and mobile behavior.
- Preserve images in cells that TextKit has not laid out yet: borrow the measured width of the same column, fit the height, and remeasure after reflow. Reserve wrapped text and the table header when fitting a portrait to a fresh page, and require visible pixels in both image columns. Add independent regressions for unequal aspect ratios, explicit small widths, multiple wrapped images in one cell, and wrapped text before tall portraits.
- Add regressions for actual per-cell image bounds across alignments, final-row shrinking with captions, larger row moves, tall portraits, painted page/footer bounds, source-attachment preservation, and export parity; retain multi-column and multiple-image pixel checks. Update image documentation.
- Validation: the initial fitting implementation passed the full Mac coverage, performance, and universal app/extension gate. At Pete's request, the follow-up uses abbreviated validation: 60 focused PDF, image, table-header, Word, and annotation regressions, independent code review, and native rendered-page checks. Inspect the one-page modest-fit, tall-portrait, and mixed-text fixtures, the larger-overrun two-page fixture, the three-column/multiple-image fixture, and both showcase pages; confirm intact borders, padding, captions, proportions, page margins, and footer clearance.

## 2026-10-22 — Keep table headers with their first data row

- Extend Mac PDF pagination to move a table's complete header row with its first data row, including wrapped text, empty header cells, and local images. Use native table identity and cell ranges so a multi-column header is not mistaken for several following rows; coordinate table moves with the existing section-heading protection.
- Apply the table check in synchronous and asynchronous exports, including documents beyond the heading scan's size limit. Preserve normal multi-page table flow, header-only tables, and openings too tall to fit together on a fresh page without inserting blank pages. Keep the app version and mobile behavior unchanged.
- Add boundary regressions against uncorrected native TextKit layout, covering searchable first/last rows, wrapped and empty headers, paired images and captions, oversized openings, large documents, and export-path parity. Make the existing heading/table regression find its natural boundary before either pagination correction runs.
- Cache each visited page's glyph range during the correction pass and invalidate affected ranges after moving content, avoiding repeated TextKit range scans. Restrict table lookups to openings that start on the current page; retain large-document protection within the existing performance budget.
- Validation: 32 focused PDF regressions and the full 630-test Mac gate pass with 96.47% testable-production line coverage, performance checks, and universal app/extension validation. The 1 MB fixture completes PDF generation in about 4.7 seconds against the 6-second limit. Visually inspect a two-page image-table fixture and both showcase pages, confirming attached headers, intact images/captions, normal table continuation, typography, and margins.

## 2026-10-19 — Automatic remote-image preference

- Add **Automatically download remote images** to Mac Settings > General, enabled by default and persisted across launches. Share the preference across document windows; enabling it starts missing downloads in open documents, and disabling it cancels automatic work while retaining cached images and manual download controls.
- Reuse the existing HTTPS downloader and disposable cache. Discover images after initial loading and source refresh, deduplicate requests within each document, keep unavailable images as quiet, retryable placeholders, and rebuild the PDF used for preview, save, print, and Word export after successful downloads. Keep Finder Quick Look offline and retain the app version.
- Add deterministic coverage for persistence, sync and async loading, HTML images, cache reuse, duplicate references, manual downloads, shared preference changes, failures without retry loops, cancellation, and document replacement. Update offline Help and the image/privacy documentation.
- Validation: focused image/session/cache/Help tests and the full 624-test Mac gate pass with 96.44% testable-production line coverage, performance checks, and universal app/extension validation. In an isolated native app, confirm the default checked toggle, automatic loading of a real HTTPS image, placeholders while disabled, and immediate loading after re-enabling in an open document. Save and visually inspect the image-bearing PDF and both showcase pages.

## 2026-10-15 — Reliable mouse interaction in Git history

- Use a native AppKit table for the Git version picker so row selection and double-click comparison share the same mouse-event path. Preserve the suggested version, immediate arrow navigation, Return to compare, full-row click targets, and readable dates, commit IDs, and subjects.
- Reopen the picker with the active Git comparison selected and visible, so Up and Down move from that version. Use the normal suggestion for first comparisons, cleared comparisons, older-file comparisons, or revisions no longer present in the document's history.
- Add regression tests that dispatch mouse presses and releases through the actual sheet, select both text and row whitespace, double-click selected and unselected revisions, and reject further clicks during comparison. Cover native selection synchronization, empty-space activation, disabled state, selected-row readability, offscreen active versions, and reopening after comparison changes, cancellation, or clearing; retain the existing keyboard regression.
- Validation: all 23 focused Git picker tests and the full 617-test Mac gate pass with 96.39% testable-production line coverage, performance checks, and universal app/extension validation. The mouse-event regression fails against the original picker. In an isolated native app, confirm text/whitespace clicks, double-clicks on selected and unselected versions, reopening at the active comparison, immediate Up/Down navigation, and Return to compare. Keep this Mac-only and retain the app version.

## 2026-10-14 — Version 1.5.5

- Bundle PDF heading outlines, contributing Git commit descriptions in the Changes sidebar, and improved large-document Word export as minor enhancements in Mac version 1.5.5, build 23.
- Update the release notes, version assertions, and publication-verification example. Retain the existing local document workflow and validate the native app, signed universal archive, notarization, and complete Sparkle asset set before the authorized stable release.
- Validation: 28 focused release regressions and the full 611-test Mac gate pass with 96.38% testable-production line coverage, performance checks, and universal bundle validation. In an isolated native app, confirm Open, Find, selectable PDF text and Copy availability, PDF/Word Save, Print preview, contributing commit descriptions and disclosure, live source refresh, and immediate change navigation. Retain the manual acceptance limitation: physical held-drag PDF/Word drops and Option switching during a drag remain unperformed because the UI driver cannot carry a held press into a separate drag; automated export regressions pass.

## 2026-10-14 — PDF heading outlines

- Add native PDF outlines to the Mac exporter, with headings in source order and all six levels nested under the nearest preceding higher-level heading. Preserve skipped levels, repeated titles, Setext headings, Unicode, inline formatting, image descriptions, and headings inside lists and quotations. Omit empty heading titles and footnote markers from outline labels.
- Use the existing section destinations after pagination so outline entries and section links navigate to the same heading position without changing zoom. Include outlines in synchronous and asynchronous PDF generation and saved files through the existing preview, save, and print path.
- Document macOS Preview's View > Table of Contents command in the Mac guide, Markdown support, and offline Help. Keep this Mac-only and retain the app version.
- The unchanged committed baseline also failed the Word-export scaling gate. Profiling identified repeated XML buffer shifts while injecting bookmarks, links, and tables. Assemble replacement fragments once in source order, preserving Unicode offsets and the existing overlap validation; cover mixed sections, tables, quotes, and hyperlinks with a round-trip regression.
- Validation: 69 focused rendering/navigation/Help tests and 32 focused PDF/Word/revision tests pass. The full 611-test Mac gate passes with 96.38% testable-production line coverage, performance checks, and universal bundle validation. Inspect both showcase PDF pages and confirm all six outline levels expand in macOS Preview and a selected section jumps to its heading on the second page. The 1 MB fixture's Word-export time drops from about 5.3 seconds in the committed baseline to 2.9 seconds.

## 2026-10-13 — Commit descriptions beside selected changes

- Add the approved gray context block above complete Earlier/Current wording in the Mac Changes sidebar. Show only commits that changed the selected passage, place each date beside its title, and expand longer descriptions with native disclosure buttons. Omit Git IDs, separators between commits, and the proposed top-of-pane commit-count line.
- Trace semantic passage ancestry through local Git versions, including structural grouping, renamed paths, removed passages, and merge ancestry. Keep unrelated passages and rename-only commits out of the selected change's descriptions; identify uncommitted edits separately. Read message bodies locally, preserve offline Git safeguards, and leave unavailable history as a readable sidebar state.
- Load context asynchronously per document window, cache unchanged comparisons, cancel superseded or closing work, and preserve PDF rendering, exports, selection, navigation, and sidebar restoration. Update README and offline Help. Keep this Mac-only and retain the app version.
- Validation: focused attribution, local Git, native sidebar, asynchronous selected-text preservation, and light/dark gray-fill regressions pass. Visually confirm the gray block, both description disclosures, and immediate arrow navigation between the two- and one-commit changes in an isolated native app. Require the full Mac coverage, performance, and universal bundle gate before committing.

## 2026-10-13 — Make the GitHub README a product introduction

- Audit the root, development, and fixture READMEs and supporting guides. Reduce the root README from roughly 3,200 words to 650, leading with the practical value of reading, sharing, printing, editable Mac exports, and revision review. Retain clear free Mac and paid mobile downloads, platform requirements, privacy boundaries, and the distinct source licenses.
- Move operating details into a Mac guide and Markdown-support reference, and add a documentation index that separates everyday guides from development instructions and dated project records. Preserve comparison, navigation, footer, command-line, image, compatibility, restoration, and Quick Look guidance. Correct stale mobile version/build wording, the outdated App Store publication hold, and the development README's claim that the default gate runs iOS tests.
- At Pete's request, publish three reviewed native app screenshots as intentional README assets: the Mac PDF preview and Changes sidebar with a synthetic weekend guide, and the existing iOS 1.1 iPad sample reader capture. Keep raw captures, temporary app copies, rendered review HTML, and other QA artifacts outside Git; record asset provenance in `docs/images/README.md`.
- Verify the live stable Mac release and the public paid iPhone/iPad listing against the documented requirements. Recheck CommonMark compatibility at 641/652, inspect GitHub's rendered Markdown with the images, and validate local documentation links and heading fragments. The full Mac gate passes 589 tests with 96.35% testable-production line coverage, performance budgets, and universal app/extension bundle checks. This changes documentation and publication images only.

## 2026-10-08 — Version 1.5.4

- Bundle structural comparison grouping and matching, consistent highlights and change numbering, PDF-to-Changes selection with immediate arrow navigation, and the twenty-file Open Recent list as Mac version 1.5.4, build 22.
- Update Mac bundle metadata, the README download label, release notes, and current release verification assertions. Keep the mobile version independent and use the existing saved signing and notarization credentials for Pete's authorized GitHub and Sparkle publication.
- Validation: 52 focused regressions and the full 589-test Mac gate pass with 96.35% testable-production line coverage, performance checks, and universal bundle validation. Verify native PDF-to-list selection and immediate arrows, Open, Find, text selection and Copy availability, PDF/Word Save, Print preview, and source refresh in isolated apps with synthetic local documents. Inspect both showcase PDF pages and the comparison preview.
- Retain the reported manual acceptance limitation: physical held-drag PDF/Word drops and Option switching during a drag remain unperformed because the automation interface cannot keep a press held into a separate drag. Existing export gesture regressions pass.

## 2026-10-08 — Select Changes entries from the PDF

- With the Changes sidebar visible, select and reveal the matching list entry by clicking its changed passage, paragraph, table row, or removal note in the PDF. Expand its heading group, update the complete Earlier/Current detail and numbered preview emphasis, and focus the list for immediate arrow navigation. Retain the PDF reading position when selecting from its own content.
- Observe completed ordinary clicks without delaying or consuming native mouse events. Preserve text drags and copying, double-click selection, modified clicks, links and interactive annotations, and held export drags. When PDFKit selects table-cell text on a single click, retain PDF focus for Copy and route unmodified arrows into change navigation; a subsequent text-selection gesture restores native arrow handling. Match only the active PDF revision, cancel stale clicks during refresh or sidebar changes, and keep document windows independent.
- Retain exact removal-note rectangles and note-to-review associations alongside the existing preview geometry to disambiguate overlapping note and passage targets, including different removals at one boundary. Preserve associations through note and prose coalescing and section grouping. Keep PDF drawing, pagination, and export data unchanged. Cover native list focus/reveal, collapsed and offscreen groups, arrow events, selection/copy, hit testing, and buffered refresh with focused regressions. Update README and offline Help; retain the app version and keep this Mac-only.
- Validation: 123 focused comparison/preview regressions and the full 589-test Mac gate pass, including the coverage threshold, performance checks, and universal bundle validation. In an isolated native app, confirm paragraph, table-cell, and removal-note clicks select their entries; collapsed groups expand; arrows work immediately; native drag and double-click selections remain usable; and Copy stays available. Verify copying selected PDF text while retaining native focus in the regression suite.

## 2026-10-08 — Expand Open Recent to twenty files

- Set the Mac app's recent-document limit to 20 during application-delegate initialization, before SwiftUI creates its document controller and native menus. Retain the system-managed Open Recent menu and document-opening path.
- Cover upgrading an existing ten-file preference, preserving unrelated preferences, and the native document controller's effective twenty-file limit. Keep this Mac-only and retain the app version.
- Validation: 17 focused lifecycle tests and the full 581-test Mac gate pass with 96.34% testable-production line coverage, performance checks, and universal bundle validation. In an isolated native app, open 22 synthetic files, confirm exactly 20 recent entries, and reopen a closed document through the recent menu.

## 2026-10-08 — Structural comparison grouping and matching

- Align heading sections, lists, and tables before comparing words. Keep whole added lists/sections, removed subsections, and table additions/removals together; retain complete earlier/current evidence for paragraph consolidation and table/list rewrites. Promote surviving content across removed headings and align consolidated tables without re-adding retained rows.
- Match table rows by identifiers and corresponding column headers/roles across insertions and reordering. Keep complete changed rows together and derive exact removal evidence from their cell correspondences. Preserve independent additions/removals when structure and content do not support a replacement.
- Use the same coherent current highlights in the sidebar and PDF, retain exact deleted-word evidence, and tokenize grouped numeric amounts as complete values. Add explicit table/list/section removal summaries without changing current text geometry or literal-code evidence.
- Give the sidebar entries visible numbers and one canonical section sequence shared by navigation, selected-passage emphasis, counts, and restoration. Keep renamed-section changes together. Document grouping and structural summaries in README and offline Help.
- Cover structural matching, complete evidence, table boundaries/consolidation, numeric highlights, native list/navigation order, and unchanged PDF body positions with synthetic regressions. Recheck the supplied documents only through private temporary diagnostics and generated visual artifacts; keep their content and operational details out of Git. Retain the app version and keep this Mac-only.
- Validation: 72 focused comparison regressions pass. The full Mac suite passes 582 tests with 96.35% testable-production line coverage. Inspect representative comparison and showcase PDF pages, confirm unchanged long-document pagination and body positions, and use an isolated native app to verify complete grouped passages, consecutive numbers, and arrow navigation. The universal app and Quick Look extension build and validate successfully.

## 2026-10-08 — Version 1.5.3

- Prepare Mac version 1.5.3, build 21, with the native Changes sidebar, complete Earlier/Current review, numbered passage emphasis, contextual scrolling, immediate arrow navigation, clearer deletion counts, and comparison/sidebar reliability fixes.
- Preserve Pete's approved release-note wording and patch version choice. Update Mac bundle metadata, the README download label, and current release verification assertions. Keep the mobile version independent.
- Validation: 31 focused Help, review-focus, and deletion-summary tests pass; the full Mac gate passes 559 tests with 96.27% testable production line coverage. Native acceptance confirms immediate arrow navigation, numbered passage emphasis, Find, PDF and Word saving, print preview, text selection, file opening, and live refresh in an isolated app using synthetic documents. Physical hold-and-drag drops and Option switching during an active drag remain unperformed because the automation interface cannot continue a held press into a separate drag.

## 2026-10-08 — Focus the selected change when Changes opens

- Reproduce the initially gray Changes row and ineffective Down key with native window events: the row was selected, but the PDF preview retained keyboard focus. Focus the selected outline row when a comparison opens, when switching to Changes, and when reopening its sidebar. Retain the remembered selection after reopening or restoration and keep initial PDF navigation unchanged.
- Defer the focus request until the native window and comparison-sheet dismissal are ready, expose a restored selected row inside its own group, and cancel pending requests when leaving Changes or hiding the sidebar. Return sidebar keyboard focus to the PDF when closing it. Keep ordinary refreshes from taking focus away from selectable details or the PDF, and keep document windows independent.
- Make the preview's delayed initial focus respect a responder elsewhere in the same window. Cover immediate and delayed first focus, real Up/Down/Left/Right events, reopening, Pages/Changes switching, live refresh, restored/collapsed groups, multiple windows, and native sheet dismissal. Keep this Mac-only and retain the app version.
- Pass 78 focused regressions and the full 559-test Mac gate with 96.27% testable-production line coverage, performance checks, and universal bundle validation. In the built native app, confirm a fresh comparison shows its first row in blue and Down immediately advances without a row click; confirm the same behavior after reopening the sidebar.

## 2026-10-08 — Context and selection emphasis for change navigation

- Identify the active Changes entry with a persistent pale yellow preview band, thin amber outline, left accent, and circular change number. Extend the band around related red removal notes, split long passages into separate page fragments, and keep page gaps and footers clear. Hiding the sidebar, returning to Pages, or clearing the comparison removes the emphasis; reopening Changes restores the remembered selection without navigation.
- Place ordinary navigation targets about 25% down the preview; use about 15% for tall passages, preserve comfortably visible targets, and let native clip constraints handle document boundaries. Keep initial comparison reveal and ordinary refresh free of navigation.
- Capture full passage and deletion-note geometry during the existing pagination pass, without changing PDF drawing or PDF/Word export markings. Apply selection and navigation only after the matching buffered PDF revision becomes active, including identical-data handoffs and superseded renders. Keep overlays transparent to text selection, links, Find, and drag gestures.
- Unify unmodified arrow navigation in the Changes list, detail text, and Previous/Next controls: Down/Right advances and Up/Left goes back, including collapsed groups, without wrapping or resetting detail scroll at the ends. Preserve modified arrow text selection and existing Find shortcuts.
- Add focused geometry, adaptive-placement, native scrolling, selected-only drawing, margin expansion, multi-page, empty/trailing removal, mode switching, refresh, multiple-window, and asynchronous-handoff regressions. Update README and bundled Help. Keep this feature Mac-only and retain the app version.

## 2026-10-08 — Avoid redundant thumbnail layout during window resizing

- Skip unchanged PDFKit thumbnail-size assignments during sidebar and window layout, and explicitly keep page thumbnails in one column. A native regression observes 17 identical assignments across three window resizes before the fix and none afterward; an actual sidebar-width change still updates the thumbnail size once.
- Cover a multi-page PDF, repeated ordinary/narrow window sizes, stable preview/document identity, and the independent sidebar resize behavior. Inspect the real Pages sidebar and confirm its five thumbnails retain their ordered column and saved width through native window zoom and restore. Preserve PDF rendering and comparison/navigation behavior.

## 2026-10-08 — Preserve the sidebar while resizing a window

- Reproduce the Changes sidebar disappearing during a physical window-edge drag. Give the native split view explicit window-resize sizing so AppKit cannot proportionally collapse the sidebar or mistake temporary frames for a new width preference.
- Preserve independent Pages and Changes widths, clamp either pane to leave room for the PDF at narrow sizes, and retain deliberate hidden state. Cover repeated native window resizing, mode switching, saved widths, and deferred layout with a regression that fails against the previous implementation.
- Confirm both modes remain visible at their saved widths through native window zoom and restore in an isolated app build. Retain the original PDF rendering path and app version.

## 2026-10-07 — Changes navigation in the Mac sidebar

- Add Pages and Changes to the existing native left sidebar. Open Changes after a committed comparison, retaining a separately scrollable heading-grouped list and complete stacked Earlier/Current passages, with resizable sidebar and list/detail divider. Keep source rendering, PDF/Word markings, and document geometry unchanged.
- Capture structured review items and exact old/new wording ranges alongside the existing semantic comparison. Retain full original passages independently of summarized or shortened page callouts; describe formatting, links, and image references without loading historical images. Cache immutable block signatures and lexical sets to avoid repeated matching work on large comparisons.
- Calculate review destinations and page spans in the existing PDF pagination pass. Commit baseline metadata, review data, destinations, and PDF together; apply navigation only to the matching active preview revision. Preserve selection, collapsed groups, sidebar widths, independent scroll positions, and preferred mode through refresh and local workspace restoration, including legacy thumbnail records.
- Keep this feature Mac-only, without Outline, search/filter controls, expansion, version changes, or release publication. Update bundled Help and README; verify semantic comparison, native interaction/restoration, a 1,000-entry fixture, and representative PDF fidelity through focused tests and the full macOS gate.
- Cover actual sidebar width and divider proportions after delayed window attachment, atomic comparison commits, buffered PDF navigation, and local workspace round trips. Verify 48 unchanged body positions across a five-page synthetic comparison and inspect first, table, later, and showcase PDF pages. Native inspection confirms the visible Changes sidebar; final physical keyboard/divider and VoiceOver acceptance remains pending.

## 2026-10-07 — Prevent a crash when reopening Git comparison

- Replace the Git worker's `Process.waitUntilExit()` with a termination-handler semaphore. The previous wait serviced the worker's run loop and could deliver delayed PDFKit annotation notifications into AppKit thumbnail layout on a background thread after a comparison was displayed.
- Add a deterministic regression with pending worker-thread timer work; confirm it fails against the old wait. Preserve concurrent stdout/stderr draining, exit status, launch errors, and bounded cancellation.
- Pass 32 focused Git tests and the full 531-test macOS gate with 96.30% testable-production line coverage, performance budgets, and universal bundle validation. In an isolated native app copy, complete three Control-Command-G comparisons across two earlier versions with thumbnails visible, including reopening the picker after each displayed comparison. Keep the app version unchanged.

## 2026-10-07 — Summarize substantial text removals

- Replace complete prose deletions with plain red count labels such as `^ removed 3 sentences` or `^ removed 2 paragraphs`, following the removed-image presentation. Prefer whole-paragraph counts, combine compatible summaries at the same boundary, and retain the original removed wording as comparison evidence.
- Preserve struck red wording for short edits. Summarize partial prose fragments longer than 12 words using only exact deleted-word tokens, excluding surviving words in broad rewrite excerpts. Use native sentence tokenization for abbreviations, decimal amounts, Unicode, and soft line breaks; keep heading/list structure distinct from whole paragraphs and preserve literal-code wording.
- Carry explicit summary/strike metadata through PDF and editable Word export. Prefer complete count labels in nearby gaps or margins, retain boundary carets and clear connectors, and preserve the existing safe ellipsis fallback and current body geometry. Document the presentation in README and bundled Help.
- Cover singular/plural counts, paragraph priority, mixed image/text removals, rewrites, lists, table cells, inline code, blocked placement, red unstruck PDF pixels, editable Word runs, and multi-page body positions. Generate mixed PDF/Word comparison fixtures outside Git for visual inspection.
- Pass all 530 macOS tests with 96.30% testable-production line coverage, performance budgets, and universal app, extension, and embedded-CLI validation. Inspect the mixed five-page comparison and the two-page standard showcase PDFs; preserve all 45 continued-paragraph positions in the marked fixture. Keep the app version unchanged.

## 2026-10-07 — Version 1.5.2

- Prepare Mac version 1.5.2, build 20, with double-click and keyboard Git revision selection, comparison and clear-highlighting shortcuts, and adaptive deletion annotations that keep crowded comparisons and narrow Word exports available.
- Focus public release notes on smoother Git comparisons, clearer change highlighting, and a concise bug-fix statement without itemizing individual fixes. Update Mac bundle metadata, the README download label, and release verification assertions.
- Pass 76 focused Git picker, Help, PDF annotation, and Word export regressions and the full 517-test Mac gate with 96.27% testable-production line coverage, performance budgets, and universal app, extension, and CLI validation. Recheck transient responsiveness and scaling misses without changing the performance thresholds.
- Inspect the two-page showcase, prose/table comparison, and crowded-overflow PDFs. Verify native Open, immediate arrow-key selection and Return comparison, double-click comparison, both new shortcuts, Find, text selection, PDF/Word Save, Print cancellation, and live refresh with a fixed original in an isolated app copy. Physical held-drag drops and Option switching during a drag remain unperformed because the UI driver cannot hold the mouse button; report this acceptance limitation before packaging.

## 2026-10-07 — Focus Git history for immediate arrow-key selection

- Give the native Git revision list keyboard focus when loaded history appears. Up and Down select adjacent versions immediately, and Return confirms the selected version through the existing Compare action. Preserve native list boundaries, mouse selection, double-click confirmation, and Escape cancellation.
- Reproduce the unfocused sheet in the real app and with a native hosted-sheet regression that sends arrow and Return events through AppKit. Confirm the regression fails against the previous view. Document the keyboard flow in README and bundled Help.
- Pass 24 focused picker/Help tests and the full 517-test Mac gate with 96.27% testable-production line coverage, performance checks, and universal bundle validation. Verify physical Up/Down presses and both list boundaries before any mouse click, Return comparison, renewed focus after reopening, double-click comparison, and Escape cancellation in an isolated native app copy.

## 2026-10-07 — Keyboard shortcuts for Git comparison and clearing highlights

- Add Control-Command-G to File → Compare with Git Version… and Control-Command-H to File → Clear Change Highlighting. Show the native key equivalents in the menu and use the existing focused-document actions and availability rules.
- Document both shortcuts in the bundled comparison guidance, accessible keyboard reference, and README. Cover their displayed and spoken labels and preserve the existing Find Next/Previous shortcuts.
- Pass 33 focused comparison/Help tests and the full 516-test Mac gate with 96.27% testable-production line coverage, performance checks, and universal bundle validation. Verify both keyboard actions on a synthetic Git-backed document in the native app, and inspect the Help shortcut rows and accessibility labels.

## 2026-10-07 — Keep comparisons visible when deletion annotations cannot fit

- Treat callout space and connector routing as presentation constraints. Keep useful removed wording when it fits, allow shorter excerpts and caret/ellipsis labels in narrow body gaps or margins, and retain a red ellipsis at the original deletion boundary when no floating label or clear connector can fit. Preserve the current document's typography, wrapping, pagination, and comparison evidence.
- Shorten unreachable callouts before retrying other gaps; bound routing attempts and fall back without rejecting a successful comparison. Keep genuine source, Git, comparison, and PDF-generation failures on their existing error paths.
- Apply the same truncation rule to narrow Word table cells instead of refusing export. Preserve editable body paragraphs and cell containment.
- Reproduce the old refusal with narrow-gap, fully blocked, and crowded-comparison regressions. Cover synchronous/asynchronous PDF output, image-removal overflow, the Git picker with a real session, tiny explicit/default page settings, live monitoring, and narrow Word exports. Inspect ordinary, prose, crowded-table, crowded-list, and overflow PDF fixtures outside Git.

## 2026-10-06 — Double-click Git revisions to compare

- Let a double-click anywhere in a Git revision row select that revision and immediately run the existing comparison action, including when the row is already selected. Recognize it simultaneously with ordinary selection so a quick single-click followed by Compare uses the newly clicked row. Retain the Compare button and keyboard confirmation.
- Ignore row activation while loading, comparing, or dismissed, and reject unknown revisions without disturbing the current selection. Cover selected and unselected rows, duplicate completion, invalid/loading/cancelled activation, and in-flight comparison protection; verify the real native row gesture.
- Update bundled Help to describe double-click confirmation. Keep this Mac interaction change separate from versioned release publication.
- Verify selected-row and unselected-row double-clicks in the real app, and reproduce then repair a rapid single-click/Compare selection race. Pass 22 focused picker/Help tests and the full 511-test Mac gate with 96.30% testable-production line coverage, performance budgets, and universal bundle validation.

## 2026-10-06 — Version 1.5.1

- Prepare Mac version 1.5.1, build 19, with native Git comparison, captured original timestamps and styled footer dates, narrower document windows, and a clearly copyable Codex setup prompt for a reusable file-comparison skill.
- Include the PDF deletion-connector repair under other bug fixes in the public notes. Keep connector routing clear of body glyphs while placing labels against whole-line bounds to preserve table text.
- Update Mac bundle metadata, the README download label, release notes, and release verification assertions. Keep the mobile version independent.
- Pass 42 focused rendering regressions and the full 508-test macOS gate with 96.29% testable-production line coverage, performance budgets, and universal app/extension/CLI bundle validation. Inspect representative prose, table, and crowded-list PDF fixtures outside Git.
- Verify native Open, Git selection/comparison, text selection, Find, PDF/Word Save, Print cancellation, and live refresh with a fixed original. Physical held-drag and mid-drag Option switching remain manual because the UI driver cannot hold the mouse button.

## 2026-10-06 — Narrower document windows

- Reduce the document view's minimum width from 680 to 408 points, allowing windows to become 40% narrower. Retain the 560-point minimum height and 760-point default opening width.
- Keep the PDF preview's existing width-responsive scaling and document layout. Cover the hosted formatted-document minimum and PDF page fitting at the narrower width; visually check the native toolbar and optional thumbnails.

## 2026-10-06 — Native Git comparison and revision footer dates

- Add a native document-attached Git version picker with file-specific local history, rename tracking, commit messages/dates/IDs, and a useful initial selection. Read installed Git asynchronously without modifying repositories or fetching remote objects; keep cancellation and updater relaunch coordinated.
- Preserve original-file modification timestamps and optional Git revision identity in local snapshots, including CLI handoffs and workspace restoration. Leave legacy snapshot timestamps unknown.
- Show differing configured footer dates on two lines: current above original, with yellow current-date highlighting and red struck original dates. Share structured footer values across PDF and editable Word exports; preserve body pagination, footer columns, and centered page numbers.
- Document the native Git workflow in Help and README, retaining the optional Codex setup Help. Keep the version unchanged and leave publication outside this change.
- Verify real temporary repositories, snapshot/restoration and cancellation races, date formats and seasonal zones, PDF searchability/pixels, and editable Word runs. Inspect multi-page and narrow-column PDF/Word fixtures and exercise the native picker, cancel, live refresh, reopen, clear, Save, and Print dialog. Isolate this feature for the macOS gate so existing annotation work remains untouched.

## 2026-10-06 — Clearly copyable Codex setup prompt in Help

- Keep Codex setup in its own Help section alongside native comparison guidance. Separate setup instructions, the complete prompt, and the after-setup example; explain that setup is once per Mac and available across projects for that Mac's user.
- Display the selectable prompt in a labeled, padded panel with adaptive neutral colors and a subtle border. Add a gray Copy prompt control below it that copies only the complete plain-text prompt and briefly confirms Copied.
- Cover prompt boundaries and searchability, exact native clipboard content, replacement of old clipboard formats, and copied-feedback expiration, repeated clicks, and failed writes. Verify the native Help presentation and copy action without changing document rendering.

## 2026-10-05 — Clear connections between deletion carets and wording

- Repair displaced PDF deletion connectors that crossed the top of left-shifted wording and looked like red underlines beneath current text. Connect from below the boundary caret to the nearest available wording edge with a dashed path through clear gaps or gutters; avoid current glyph ink, removal wording, carets, and other connectors.
- Reserve every page's deletion markers before placing labels, including later anchors. Keep distinct removals separate, draw one text-removal caret for a shared boundary, and preserve comparison evidence, seven-point type, image-removal labels, table constraints, and body layout. Report an explicit annotation placement error if no clear connector route exists.
- Add synthetic same-line, shifted-label, blocked-route, table/margin, crowded-list, and pixel regressions. Use actual body ink for a preexisting PDFKit selection test, whose merged selection rectangle can include a nearby annotation. Render representative comparisons outside Git and preserve current word geometry and pagination.

## 2026-10-05 — Version 1.5.0

- Release optional original-document revision formatting, the bundled opening CLI, the reusable Codex Help prompt, and session-position restoration as Mac version 1.5.0, build 18. Keep the mobile version independent.
- Include continuous yellow phrase highlights, precise red struck removal wording with boundary carets, changed-image borders, body/cell gap placement, and editable Word markings without changing current body flow.
- Update Mac bundle metadata, the public download label, release notes, and release verification assertions for the signed, notarized GitHub and Sparkle update. Install the verified release locally after publication.
- Review the complete unpublished source range before release; use unrelated library-catalog figures for the rewrite regression and remove private-document figures from unpublished history.
- Pass 48 focused macOS regressions and the full 449-test gate with 95.99% testable-production line coverage, performance budgets, and universal app/extension/CLI bundle validation. Reinspect representative prose and crowded-table PDF fixtures outside Git.
- Retain the native acceptance limitation for physical held-drag/Option switching: the UI driver cannot hold the mouse or switch modifiers during an active drag. Native opening, restoration, comparison, Save, Share cancellation, and Print cancellation passed; export snapshot regressions remain covered.

## 2026-10-05 — Precise removals and usable body gaps

- Separate exact deletion evidence from broad rewrite highlights. Preserve meaningful shared phrases in red excerpts and leave short shared phrases beside substantial unchanged passages unhighlighted across small edits. Keep these rules independent of document wording and verify them with synthetic regressions.
- Anchor inline removals at the next visible token, or the end of the last visible token before generated paragraph separators. Paint text-removal carets at those boundaries independently of displaced wording; retain connecting lines and the existing image-removal presentation.
- Search the free width across nearby body/cell gaps before page margins, accounting for body ink and earlier notes. Use available width instead of an arbitrary annotation-width cap; preserve seven-point text, collision handling, cell boundaries, and body wrapping/pagination.
- Inspect the supplied long comparison outside Git: the surviving phrase is no longer called deleted, its small modifier has its own note, the separate removed sentence is visible below the paragraph, and the sentence-start caret stays at its boundary. Preserve all 9,755 current PDF word positions across 37 pages. Add synthetic gap, displacement, trailing-boundary, table-ink, and comparison tests.
- Pass 449 macOS tests, 95.99% testable-production line coverage, performance budgets, universal bundle validation, and the local long-document Word body-flow check. Keep source content and generated review artifacts outside Git.

## 2026-10-05 — Strike removed wording in revision callouts

- Replace text-deletion labels with an unstruck red caret followed by red wording with strikethrough, omitting “deleted.” Preserve the existing seven-point Avenir Next font/fallback, floating placement, anchors, leaders, collision handling, table boundaries, and four-line PDF margin fallback. Recalculate widths for the shorter label to retain more removed wording before truncation.
- Draw PDF strikes only over wording and export separate Word runs for the plain caret and struck wording. Keep true image-removal callouts unchanged; distinguish their metadata from ordinary removed text that happens to say “removed image.” Preserve comparison logic, other revision styling, and body wrapping/pagination.
- Use visual glyph advances for PDF strike spans, including mixed English/Arabic wording; logical string endpoints can fall inside a bidirectional run. Verify the strike reaches all removed wording and excludes the caret in both directions.
- Cover caret/image pixel preservation, struck wording, shorter-label truncation, table/margin placement, Word run formatting, and unchanged PDF/Word body geometry. Inspect real prose, image-removal, and crowded-table PDFs outside Git.
- Pass 442 macOS tests, 96.05% testable-production line coverage, performance budgets, and universal app/extension/CLI bundle validation. Render and inspect the ordinary showcase as well as the annotated fixtures; keep generated artifacts outside Git.

## 2026-10-05 — Copy-and-paste Codex comparison skill prompt in Help

- Add a previous-version Help entry with the native compare/clear actions and a complete selectable prompt for creating a user-level Codex skill available across projects.
- Document the installed app's quoted CLI command, explicit local-file or Git baselines, ambiguity handling, read-only Git retrieval, alternate app locations, and temporary-original cleanup after the app snapshots it.
- Cover the prompt's discoverability, portable installation, launch syntax, and source-preservation instructions with focused Help tests.

## 2026-10-05 — Optional revision formatting from an original Markdown document

- Extend the existing document session and opening path with an optional fixed original snapshot. Add in-place File menu actions to choose or clear the original, and bundle an explicit `MarkdownPrinterCLI open current.md --original older.md` command alongside normal multi-file opening and the existing renderer/benchmark commands.
- Compare mapped Markdown structure and words before pagination. Highlight changed phrases, new/moved paragraphs, formatting, and changed link references. Compare image references only; outline current images in yellow and label removed images in red.
- Paint yellow highlights and small red deletion callouts on the existing PDF layout. Prefer snug 7-point callouts near their anchors, with truncation, collision handling, nearby gaps, and margin fallback. Preserve current body geometry and use the same marked PDF for preview, save, share, drag, and print.
- Reduce deletion noise by suppressing minor punctuation-only and initial-capitalization callouts and combining fragmented sentence rewrites into coherent old-phrase excerpts. Keep meaningful numbers, negations, symbols, code, and images. Use actual glyph ink for available gaps and choose the nearest gap before a margin. In a local long-document review, reduce 118 notes to 24 while preserving all 9,755 current PDF words at identical PDF positions across 37 pages; keep source content and generated review artifacts outside Git.
- Carry decorations into editable Word export, including links, table cells, image borders, and floating deletion text boxes. Preserve paragraph boundaries, code whitespace, and body text when injecting Word runs. Preserve fixed originals through live current-file refresh, tab/session restoration, and update relaunch; keep queued snapshots alive and expire abandoned CLI handoffs after 24 hours.
- Highlight coherent changed phrases with their internal spaces; ignore standalone prose whitespace/punctuation and trim highlights at visual line boundaries. Keep substantial unchanged phrases as rewrite anchors instead of rescuing incidental shared words. Bound table callouts to their current cells, including a native Word sizing allowance without changing body flow. Prefer cell gaps before actual page margins; displaced PDF labels omit the caret, wrap up to four lines, retain removed wording, and route leaders away from neighboring cell text.
- Cover nested formatting independently of container font overrides, protect pending current/page-setting revisions, restore monitoring after first-render recovery, and verify image borders against actual PDF image pixels. Protect the comparison chooser against updater relaunch using the same activity coordinator as other native panels; reproduce its missing protection and verify both acceptance and cancellation release the deferred relaunch.
- Pass 440 macOS tests, 96.03% testable-production line coverage, performance budgets, and universal app/extension/embedded-CLI validation. Inspect real PDFs and open prose/table/image/page-boundary DOCX fixtures in Microsoft Word; the long marked and ordinary Word documents retain the same 788 body paragraphs and 17 tables and both have 38 Word pages. Verify Word cell containment at 250% zoom. Exercise native cold/warm CLI opening, multiple ordinary documents, same-window compare/clear, live refresh, restoration, Save PDF/Word, Share cancellation, and Print cancellation. Physical held-drag/Option-switch acceptance remains unperformed because the UI automation API lacks mouse-hold controls; export snapshot tests pass. Deliver a local build with no version bump or publication.

## 2026-10-05 — Restore window geometry, zoom, and exact scrolling after layout

- Use the PDF preview's actual native window for frame capture and restoration when SwiftUI's separate background attachment loses its window reference. Apply saved frames after initial native placement, then wait for an attached, sized preview before consuming its saved zoom and reading position. Resume from preview layout and buffered-document completion; preserve later user moves and zoom changes.
- Persist exact native scroll offsets with document and viewport dimensions, retaining horizontal panning and page-gap positions when geometry matches. Keep older records compatible and fall back to page-relative reading position when pagination or available window size changes.
- Reproduce lost frame, zoom, vertical position, and horizontal panning against the prior implementation. Add native regressions for delayed layout, update relaunch, ordinary session persistence across controller instances, exact scroll offsets, cancellation, changed geometry, and invalid records. Clarify the behavior in README and bundled Help.
- Pass all 380 Mac tests, 96.21% testable-production line coverage, performance budgets, and universal app/extension validation. In an isolated native app copy, quit and reopen two windows through the File menu; confirm matching saved frames, zoom, pages, and both scroll offsets, and visually confirm the same reading location.

## 2026-10-04 — Version 1.4.8

- Release the preview hold-and-drag repairs as Mac version 1.4.8, build 17: explicit native hold recognition and a complete paper outline in both PDF and Word miniatures from the initial hold.
- Update Mac bundle metadata, the public download label, release notes, and release verification assertions for the signed, notarized GitHub and Sparkle update.
- Pass the complete macOS release gate: 372 tests, 96.19% testable-production line coverage, performance budgets, and universal app/extension validation. Retain the manual acceptance limitation recorded with the hold-recognition change.

## 2026-10-04 — Show the complete export miniature on hold

- Add opaque white paper and a subtle gray page outline to the shared PDF/Word drag thumbnail. The held image previously lacked a visible edge against the white PDF preview; moving into AppKit's drag session made the page boundary appear later.
- Add a real text-page pixel regression for white paper and opaque, visible edges in both formats, while retaining content and badge checks. The new regression fails against the prior thumbnail's transparent outer edge.
- Pass 58 focused thumbnail/preview tests and the full macOS gate: 372 tests, 96.19% testable-production line coverage, performance budgets, and universal app/extension validation. Visually inspect the actual thumbnail code rendered for both held formats at the preview's opacity on a white background.

## 2026-10-04 — Make preview export presses explicit and test their mouse callbacks

- Investigate a report that holding the PDF preview no longer shows the PDF/Word export thumbnail. The existing 63 preview/drag tests passed because they entered the export handler directly or tested materialized files, leaving native press recognition outside their coverage.
- Give preview export its own native primary-button recognizer, with a hold timer that runs during mouse tracking, retained mouse events, and explicit readiness, movement, release, and cancellation callbacks. Prevent competing PDFKit selection recognizers from defeating the hold; release ordinary clicks and early selection movement through gesture failure.
- Exercise the recognizer's mouse callbacks through the preview before and after live refresh, for both preferred formats and Option overrides. Cover tracking-mode timers, small and early movement, quick clicks, cancellation, repeated presses, and event retention. Keep the distinction between these automated callbacks and a physical mouse gesture explicit.
- Require physical PDF/Word drag acceptance in the versioned-release checklist, including native drop results and legacy preview interactions; automated handler or callback tests alone do not establish that acceptance.
- Pass 68 focused preview/drag tests and the complete macOS gate: 371 tests, 96.18% testable-production line coverage, performance budgets, and universal app/extension validation. Open the verified native build and confirm text selection and Find. Physical hold-and-drop acceptance remains pending.

## 2026-10-03 — Version 1.4.7

- Promote GitHub-style automatic links, task-list compatibility, heading navigation, and quiet recovery from unavailable or renamed sources together as Mac version 1.4.7, build 16.
- Update Mac bundle metadata, the public download label, release notes, and release verification assertions for the signed, notarized GitHub and Sparkle update.
- Describe same-document Quick Look navigation and its host-controlled cross-file limitation in the release notes. Keep the mobile app version independent.

## 2026-10-02 — Automatic recovery from unavailable or renamed sources

- Keep the last successful PDF visible during background read failures. Retry quietly, show a compact status banner after a two-second grace period, and clear the status after a successful read even when content and metadata are unchanged. No Locate, Retry, or dismissal buttons are required.
- Separate source availability from opening/export action errors. Stop recovery when a window closes or a different document replaces its source; keep recovery active while output settings change.
- Follow confirmed file and parent-folder moves using file-presenter notifications and the monitored file descriptor's verified identity. Reattach watchers and update the native document URL, filename, relative image/link resolution, and workspace restoration together.
- Cover disappearance, unchanged recovery without another event, invalid writes, short absences, unrelated action errors, monitor lifetime, source replacement, plain filesystem moves, subsequent writes, relative assets, and native window/restoration identity. Document the automatic flow in README and built-in help.

## 2026-10-02 — GitHub-style links and task lists

- Add GFM extended autolinks and first-paragraph task markers, including tab whitespace and uppercase checks, while retaining the core CommonMark compatibility configuration.
- Share a heading catalog across Mac, Quick Look, mobile rendering, and export, with Unicode anchors, nested heading paths, and collision resolution in source order. Separate escaped local filenames from decoded heading fragments.
- Add saved PDF heading destinations and wrapped GoTo link hit areas, Word-safe bookmarks and table hyperlinks, and standard cross-file export URLs with fragments.
- Route section requests by document and unique request ID, wait for the rendered snapshot or reader presentation, and preserve repeated navigation. Quick Look scrolls local sections and hands cross-file requests to the host app through its registered local URL route.
- Defer mobile link handling, scroll-restoration persistence, and error clearing outside view updates; consume section requests with both document and request revisions.
- Use native hardware-key events with per-character synchronization in the iPad keyboard-search UI test; retain every shortcut and result-navigation assertion.
- Check concurrent remote-image test requests without assuming task-start order, while still requiring each expected request exactly once.
- Document syntax, read-only checkboxes, missing headings, and external viewer behavior in the README and built-in help.
- Native validation found Finder declining host-mediated cross-file app launches; direct workspace launches from the isolated preview session are also rejected by macOS. Keep the supported host request and a readable fallback notice, without private entitlements or wider file access. Automatic cross-file handoff from Finder remains a platform validation blocker; same-document Quick Look navigation and the app's registered route work.

## 2026-09-28 — Prepare Mac 1.4.6 for review

- Prepare version 1.4.6, build 15, with narrative release notes grouping output controls, document-workspace improvements, and everyday fixes. Include timezone footers, live PDF/Word drag switching, window cascading, Quick Look filename placeholders, Find paste, PDF footnote navigation, and Open Recent reliability.
- Commit the remaining Mac implementation and regression tests now that the footnote fix has cleared the earlier verification blocker. Keep unrelated iOS project edits outside this release.
- Pass focused Mac regressions and the full verification gate: 337 tests, 95.76% production line coverage, performance budgets, and universal app/extension validation. Retain the existing manual acceptance note for toggling Option during a physical drag.
- Hold publication for Pete’s review of the completed release draft.

## 2026-09-28 — Repair exported PDF footnote navigation

- Replace the PDFKit post-render annotation rewrite with Core Graphics named destinations and link rectangles written during the original PDF page generation. The previous rewrite serialized invalid destination page references; links now retain their target pages after reopening the PDF.
- Preserve forward links for every reference and return links to each note's first reference. Use the same navigation generation for synchronous and asynchronous export, with no second PDF serialization pass.
- Pass the original multi-page regression for both export paths, and add a saved-file regression for same-page notes, Unicode labels, distinct destinations, repeated references, and exact first-reference return positions. Regenerate and visually inspect the showcase PDF with footnotes and timezone footers.
- Pass the full macOS verification gate: all 337 tests, 95.76% production line coverage, performance budgets, universal release build, and native app/extension bundle validation.

## 2026-09-28 — Optional time zone in date/time footers

- Add “Date & Time with Time Zone” immediately after “Date & Time” in both Mac footer menus. Preserve the localized date/time and file modification timestamp, appending a short localized time zone label for that timestamp (for example, EDT in summer and EST in winter).
- Preserve the existing footer choices and defaults. Persist the new choice independently on either side and keep missing timestamps blank.
- Pass nine focused regressions covering seasonal abbreviations, regional formatting, missing metadata, menu ordering, preference persistence, and searchable PDF footers with room around the centered page number. Visually inspect both pages of a showcase PDF with the new footer on both sides.
- The initial full gate reproduced the existing footnote navigation failure; repair it in the companion change above. The combined changes pass all 337 macOS tests with 95.76% testable-production line coverage (100% for `PageConfiguration.swift`).

## 2026-09-25 — Cascade newly opened Mac document windows

- Coalesce new standalone windows after SwiftUI's initial layout and place them in AppKit's actual stacking order: backmost at upper left, each window in front down and to the right. Keep the native horizontal cascade offset and reveal the full unified-toolbar title vertically.
- Start a fresh cascade at the top of the usable screen so tall portrait windows have room for subsequent title bars; retain native screen-edge wrapping. Apply placement only once per window and preserve manually moved windows, requested tabs, and saved workspace positions. Skip hidden, minimized, and full-screen windows.
- Add native-window regressions for simultaneous opens, file-loading order differing from stacking order, tall windows, retained sizes, visible title bars, screen-edge wrapping, hidden windows, repeated attachment, manual movement, tabs, and restored geometry. Pass 23 focused window and restoration tests.
- Verify three simultaneously opened documents in the rebuilt native app: the front-to-back order matches a 29-point horizontal and 52-point vertical cascade, exposing every toolbar title. Pass the universal build and strict bundle signatures, and measure 95.74% testable-production line coverage. Of 333 macOS tests, 332 pass; the existing PDF-footnote destination failure still blocks the full gate and commit.

## 2026-09-25 — Filename boxes for unavailable Quick Look images

- Replace Quick Look's inline unavailable-image text with a lightly shaded, rounded rectangle and a centered Avenir Next filename. Strip directory paths, query strings, and fragments, decode escaped filenames, and truncate long names within the box.
- Size placeholders to the preview's reading width, table cells, and explicit HTML image widths. Use adaptive light/dark colors and a bounded height when the image dimensions are unavailable; retain the offline sandbox and existing accessible-image rendering.
- Keep the full Mac app's PDF/Word placeholders and download actions unchanged through an optional Quick Look attachment provider in the AppKit renderer.
- Add native rendering, filename privacy, missing/corrupt/local/remote image, table, requested-width, responsive resizing, accessibility-label, and light/dark pixel-centering regressions. Verify 34 focused tests and inspect native Quick Look fixture captures in light, dark, and narrow layouts.
- Run all 329 macOS tests: 328 pass, while the previously documented `PDFExporterTests.testPDFFootnoteReferencesAndDefinitionsLinkInBothDirections` still fails with missing destination pages, matching the untouched baseline result. Measure 95.70% testable-production line coverage, pass performance budgets, inspect the two-page showcase PDF, and validate the universal app and extension with strict signatures on a metadata-free temporary copy. The full gate and commit remain blocked by the existing footnote failure.

## 2026-09-24 — Switch export format during an active Mac drag

- Track Option throughout the initial hold and native drag session, including a stationary pointer and drags outside the source window. Update the first-page thumbnail's PDF/Word badge when the key changes.
- Change the existing drag pasteboard item's file URL together with the badge. Generate each requested format once per drag, preserve the saved preference, and retain only the final dropped export for delayed cleanup.
- Keep the previous usable file and badge if an alternate export fails, avoid retrying on every tracking tick, and report the failure after the drag finishes.
- Add regressions for both preferred formats, Option held at drag start, repeated toggles, actual published URLs and export bytes, tracking-loop modifier observation, readiness thumbnails, cancellation, accepted-drop cleanup, and failure recovery.
- Validate 54 focused tests, the other 324 tests with the known footnote failure excluded, 95.74% combined production line coverage, performance budgets, and the universal app build. Launch and inspect the rebuilt native preview. The full gate remains blocked by `PDFExporterTests.testPDFFootnoteReferencesAndDefinitionsLinkInBothDirections`, reproduced on untouched commit `c53267c`; leave the change uncommitted pending that separate failure. A physical mid-drag Option toggle remains a manual check because the available UI driver cannot hold the mouse while changing modifiers.

## 2026-09-22 — Preserve the native Open Recent submenu

- Hide duplicate generated New Window and New Tab commands in place instead of removing them from SwiftUI's menu. Removing those items disrupted the next menu rebuild, replacing Open Recent with an empty `NSMenuItem` placeholder.
- Preserve generated menu-item identity and order, keep one visible copy of each window command, and restore visibility when a scene rebuild leaves a previously hidden copy first.
- Add a regression covering repeated cleanup, native recent-menu preservation, and changing command copies; confirm it fails before the repair.
- Verify the rebuilt native app keeps Open Recent after opening a document and restarting, then successfully reopens the document from that submenu. Pass the full macOS gate with 319 tests and 95.71% production line coverage.

## 2026-09-22 — Paste into the Mac Find field

- Preserve the standard Cut, Paste, Delete, Undo, and Redo menu commands so editable fields retain native keyboard shortcuts and menu actions. Let AppKit validate them against the focused control instead of removing them globally for read-only documents.
- Add a native Find-panel regression covering Edit > Paste into an empty query, Command-V replacing the selected query, updated search matches, and Paste validation for the read-only PDF. Preserve and restore the clipboard around the test.
- Confirm the menu-preservation and Find-paste regressions fail before the fix.
- Verify clipboard paste and selected-query replacement in the rebuilt Mac app, with matching search results and an available Edit > Paste command.
- Make the existing deferred-menu test wait for queued main-thread updates instead of relying on a 10-millisecond delay.

## 2026-09-22 — Version 1.4.5

- Promoted the Find-panel visibility repair, Option-key PDF/Word export overrides, format badges on drag previews, clearer heading hierarchy, pagination repair, and in-app release-history links together as Mac version 1.4.5, build 14.
- Updated the Mac bundle metadata, public download label, release notes, and release verification assertions for the signed, notarized GitHub and Sparkle update.

## 2026-09-22 — Keep Mac Find controls on screen

- Set the floating Find panel's content size after attaching its SwiftUI hosting controller and complete layout before calculating its initial position.
- On Command-F, recover a panel that is not fully inside a display's usable bounds even when AppKit still reports it visible. Preserve the user's placement when the panel remains on screen, along with its query, selected match, and native text-field focus.
- Add native-window regressions for initial placement, an off-screen panel that still accepts keyboard focus, document movement and reopening, retained query selection and text entry, and stable visible placement across resizing and document refresh. Confirm the sizing and recovery tests fail before the repair.

## 2026-09-21 — Option switches the Mac drag and share export format

- Use the Settings export preference for ordinary preview drags and Share actions; holding Option selects Microsoft Word for a PDF default or PDF for a Word default for that action only.
- Resolve the drag's local file bytes, filename extension, and thumbnail together when it starts, and preserve the alternate exporter across preview refreshes. Retain deferred export generation and existing temporary-file cleanup.
- Keep the first-page thumbnail for both export formats and overlay a native file icon with an explicit PDF or Word badge, visible during the initial hold and the outbound drag.
- Explain the override in Settings, the Share tooltip, and in-app Help. Add regressions for both directions, subsequent ordinary actions, unchanged saved preferences, export bytes and filenames, modifier-event forwarding, and refresh/error handling.

## 2026-09-18 — Clearer heading hierarchy on Mac, iPhone, and iPad

- Define all six heading levels together: PDF sizes 26/20/16/13/11/10 points, Bold for H1–H2, Demi Bold for H3–H5, and Demi Bold Italic for H6, with regular 10-point body text.
- Share the hierarchy across Mac PDF preview/save/print and Word export, Finder Quick Look, the iPhone/iPad reader, and mobile PDF sharing/printing. Use screen-specific sizes and preserve Dynamic Type, inline emphasis, and system-font fallbacks.
- Replace extra Mac heading blank lines with graduated paragraph spacing, account for preceding block spacing, and keep headings close to their following content.
- Preserve the exact preceding-line boundary when moving a heading group to the next PDF page, preventing repeated backward page breaks in compact outlines; cover both synchronous and asynchronous export.
- Add all-level typography, spacing, scaling, inline-style, Word export, and native reader regressions, plus a reusable heading fixture and inspectable mobile PDF/screenshot artifacts.

## 2026-09-17 — iOS 1.1 release preparation

- Promoted native iPad support to iOS version 1.1, build 2, in both app build configurations; kept the Mac version independent and local signing settings out of the release commit.
- Added iOS-specific release notes and an App Store Connect handoff covering the existing app record, distribution upload, required iPad screenshots, review information, and deliberate release selection.
- Prepared the release workflow to run the full Mac/iPhone/iPad gate before signing and exporting the versioned App Store package. Physical-device acceptance remains separate from simulator verification; upload and submission are subsequent release steps.
- Explicitly select the native SwiftPM build engine for Mac verification, benchmarks, and packaging so their existing artifact paths remain consistent after Xcode 27 changed the default engine.
- Removed an immediately invoked nested weak-capture closure in incoming-document handoff after iOS 27 tests exposed a weak-reference crash; retain weak ownership in the asynchronous completion and cover completion after the coordinator closes.
- Defer and coalesce native Find-field focus changes outside SwiftUI view updates to prevent an iOS 27 responder/layout loop when dismissing search; cover asynchronous focus, superseded requests, and closed-field lifetime.
- Give each UI fixture session its own remote-image cache so SwiftUI view reconstruction cannot delete the active session's downloaded image, and wait for the native Files controls independently of the app's status bar. Keep XCTest results and screenshots while disabling the optional simulator sysdiagnose collection that stalled failed runs on Xcode 27.

## 2026-09-16 — Release history links on Mac

- Added **Help > Release Notes** below **Keyboard Shortcuts** and a matching link above the license in **About Markdown Printer**. Both open the GitHub release history in the default browser, giving access to the newest published notes and earlier releases.
- Added regression coverage for both About links, the Help action's destination and availability, and menu rebuilding without duplicate release-note entries.

## 2026-09-14 — App Store presentation and mobile source licensing

- Prepared prominent paid App Store installation links and customer-focused iPhone/iPad copy, with the free Mac download clearly identified and optional source-build instructions in the development guide.
- Scoped the mobile source-available license to the iOS app and mobile support code: personal and workplace use and free sharing are allowed, while monetized redistribution requires written permission. Kept the Mac app and shared core under MIT and preserved earlier MIT grants and third-party terms.
- Held publication until the public App Store listing offers the paid app for both iPhone and iPad; the completed iPad implementation and its separate physical-device acceptance record remain the basis for capability claims.

## 2026-09-14 — Native iPad document windows

- Enable native iPhone/iPad builds, all iPad orientations, and resizable multiple scenes while retaining the read-only document loader and continuous reader.
- Route incoming iPad documents and Files drops to separate or matching windows, keep linked navigation and reader state per scene, and restore local document bookmarks with permission/retry recovery.
- Add menu and keyboard actions for document windows, Find, PDF sharing, and printing; use an anchored activity popover with completion-owned temporary files.
- Adapt search controls and tables to available space and accessibility text sizes, and keep custom screen-edge navigation limited to iPhone.
- Expand verification to iPhone, iPad mini, and 13-inch iPad suites plus an 11-inch smoke check, with explicit universal-bundle and scene configuration checks. Physical file-provider, keyboard/trackpad, VoiceOver, and AirPrint acceptance is recorded separately from simulator results.
- Passed the full Mac and mobile gate at 95.19% Mac, 96.74% mobile, and 98.08% new window/presentation support coverage; reviewed native reader, share/print, and PDF artifacts. Preserve per-run result bundles and coverage, resolve pinned test dependencies before running, and capture the whole iPad screen to avoid rotated app-bound screenshot cropping.

## 2026-09-12 — Version 1.4.4

- Promoted user-initiated remote image downloads, HTML image support, table-image fitting, and the window-closing thumbnail cleanup fix together as version 1.4.4, build 13.
- Updated the Mac app version, public download label, release notes, and release verification assertions for the signed, notarized GitHub and Sparkle update.

## 2026-09-11 — Table images fit the printable width

- Scale Mac table images to their content-aware column width after allowing for cell padding and borders, preserving aspect ratios and existing smaller image-size limits.
- Apply the cell limit to final attachments so Markdown, nested or linked images, HTML image tags, and cached images all fit consistently, including multiple images within one cell.
- Added regressions for narrower pages, image headers, adjacent images, placeholders, and small images, plus a rendered-PDF pixel check for visible image columns, page margins, searchable captions, and unnecessary page breaks.

## 2026-09-11 — Platform-scoped verification

- Made verification and the staged commit gate run Mac checks by default, so Mac-only fixes no longer launch iPhone simulator tests or validate iOS signing settings.
- Added an explicit `--include-ios` option to both commands for changes affecting iOS, and documented the platform-selection rule in the repository working agreement.

## 2026-09-11 — Safe thumbnail cleanup when closing windows

- Fixed the thumbnail sidebar publishing command-state changes while SwiftUI destroys a document window, which could abort the app when closing with Command-W.
- Disconnect the closing preview immediately and defer observable state cleanup until after teardown, matching the existing search and viewing controllers. A pending reset leaves a newly attached preview's state intact.
- Added native preview teardown regressions for hidden and visible thumbnails, repeated cleanup, commands after disconnection, replacement previews, and cleanup of an older container.

## 2026-09-08 — Direct iPhone viewing controls and handoff

- Removed the document-browser sample action, placed the icon-only PDF share action beside the filename, and made the bottom Find field visible with the viewing bars while keeping its keyboard and result controls dormant until the field receives focus.
- Made a rightward back swipe from the main viewer perform the same browser return as the visible Back button, while preserving linked-document swipe navigation.
- Made files sent to Markdown Printer dismiss and replace an already open document immediately instead of waiting for the user to return to the browser.
- Made secure remote images load automatically in the full iPhone viewer and remain readable placeholders when unavailable; the disposable-cache boundary remains unchanged and Finder Quick Look stays offline.

## 2026-09-07 — Read-only iPhone source coordination

- Marked coordinated iPhone Markdown reads as **without changes**, so opening or refreshing a document no longer asks another registered file presenter to save before Markdown Printer reads it.
- Added a deterministic presenter-backed regression proving that a read does not request a save and preserves the selected file's bytes, creation date, and content-modification date on the local filesystem.
- Kept the guarantee scoped honestly: iCloud and other File Providers may still materialize a cloud-only file, reconcile provider metadata, update last-used or access metadata, or create a separately dated imported copy.

## 2026-09-05 — User-initiated remote image caching

- Made remote-image placeholders actionable in the full Mac and iPhone apps without adding automatic network access. Clicking or tapping downloads one secure image; right-clicking or touching and holding also offers **Download All Images** for the current document.
- Store validated downloads only in Markdown Printer's disposable cache, keyed by source URL, with a 25 MB per-image limit. Cached images refresh the open preview and exports without changing the Markdown file or writing into its folder; Finder Quick Look remains offline.
- Added recursive remote-image discovery across Markdown structure and standalone HTML `<img>` tags, deduplication, in-progress and partial-failure handling, Mac PDF action links and context menus, and native iPhone placeholder controls.
- Added deterministic cache/downloader, renderer, session, PDF annotation, menu-routing, iPhone unit, and real-app UI coverage. Visually verified that a cached remote image replaces its placeholder inline on iPhone without disturbing nearby document or table layout.

# 2026-09-05 — Stable iPhone tables and safe HTML image tags

- Reworked iPhone PDF tables so every cell is wrapped to its own content-aware column before the logical row is assembled. Short columns no longer consume equal shares of the page, wrapped cells remain top-aligned, and one border encloses the complete row instead of each visual line.
- Recognize a standalone HTML `<img>` tag in block or inline Markdown and route it through the same image pipeline on Mac and iPhone. Local images render inline, the optional HTML `width` is honored, and remote images remain offline as readable placeholders rather than appearing as raw markup; all other HTML stays inert.
- Added Mac renderer and iPhone PDF regression coverage for HTML image tags, requested image widths, remote-image safety, wrapped table alignment, row advancement, and column alignment, then visually inspected native Mac and iPhone-generated PDFs.

## 2026-09-04 — Cancellable iPhone document opening

- Kept the filename and a top-left **Back** action visible from the first frame of the iPhone opening screen, including while iCloud or another file provider is still downloading the selected document.
- Made cancellation propagate into the detached file-read task so leaving a stalled opening screen cannot later publish that abandoned document into its session.
- Added deterministic cancellation and real-app UI coverage proving that a deliberately stalled open can immediately return to the document browser state.

## 2026-09-04 — Honest iCloud document-browser status

- Kept Apple's native iPhone document browser as the one Recents, Shared, and Browse surface while adding one compact status strip that never blocks files already available on the device.
- Added distinct checking, successful-check timestamp, slow-network, offline, failed-check with Retry, and unavailable-account messages, with an automatic refresh after five minutes, an eight-second slow threshold, and a 30-second timeout.
- Described successful work as **Checked for updates**, not “Synced” or “Up to date,” and left individual download state to Apple's per-file cloud indicators because iOS does not expose an authoritative provider-wide pending-item count to the app.
- Added deterministic status-state, refresh-generation, browser-return, and visible browser/error coverage so simulator tests do not depend on an iCloud account or network timing.

## 2026-09-04 — Focused iPhone document controls

- Simplified the document viewer to one clear action area: a static filename in the top navigation bar and only **Find** and **Share PDF** in the bottom toolbar, with the search field appearing only after **Find** is chosen.
- Removed viewer-level Rename, Move, Duplicate, original-Markdown sharing, file information, separate PDF export, direct Print, and app-information actions. Source-file management remains in Files, while About, Privacy, and Support remain in the document browser.
- Consolidated PDF sending, saving, and printing into the system **Share PDF** sheet and removed the now-unused mobile file-operation, metadata, direct-export, and direct-print support.
- Routed Markdown files sent to the iPhone app from ChatGPT, Codex, and other apps through the native document browser's import-and-reveal path, with a direct security-scoped fallback for providers that import the file but cannot complete the reveal, so both cold and already-running launches open the received file in the viewer.
- Kept simulator validation deterministic by testing the app-owned PDF preparation and handoff separately from Apple’s Share Sheet service, retained unit coverage for the Print payload, and moved generated iOS test products outside the file-provider-backed repository so normal simulator signing remains reliable.

## 2026-08-27 — iPhone App Store submission readiness

- Added an Apple privacy manifest declaring no tracking or collected data and the required reasons for local preferences and user-selected file timestamps, plus the non-exempt-encryption declaration used by App Store Connect.
- Added an always-available About, Privacy, and Support screen with public policy and support destinations from both the Files browser and document viewer.
- Added a local, non-destructive sample document action to the Files browser so first-time users and App Review can exercise rendering, search, PDF sharing, export, and printing without bringing a test file.
- Added public iPhone support and privacy-policy documents describing local processing, remembered folder permissions, user-directed sharing, and the remote-image boundary.
- Added a paid-team App Store archive and IPA-export workflow that keeps the Apple team ID out of source control and validates the bundle identifier, privacy manifest, signature, and encryption metadata before handoff.
- Kept the duplicate-copy hygiene gate focused on source-area files and resolved coverage artifacts from SwiftPM's reported binary directory, avoiding multi-minute scans of disposable simulator and SwiftPM caches without weakening repository or coverage checks.
- Made iOS verification retain Xcode's resolved package checkout while clearing build, profile, and test-result products for each run, and run unit/coverage and UI targets separately. This preserves clean coverage inputs while avoiding repeated Sparkle checkout creation and intermittent combined-harness waits.

## 2026-08-27 — Preview-style Markdown viewer for iPhone

- Replaced per-file linked-document authorization with a one-time containing-folder grant. The app keeps the folder's security scope active, persists its bookmark across launches, and then opens linked Markdown and local resources anywhere inside that user-authorized folder without another picker.
- Added edge-swipe Back navigation for linked Markdown documents: swipe left from the right edge as requested, or use the standard inward swipe from the left edge, while preserving horizontal table and code scrolling in the document body.
- Fixed **Share PDF → Print** by giving the system Print activity the cached PDF bytes while other share destinations retain the named temporary file, avoiding iOS's erroneous protected-PDF failure.
- Added a separate iPhone-only iOS 26 Xcode project with Apple’s native document browser, Viewer registration for `.md`, `.markdown`, `.mdown`, and `.mkd`, automatic signing without a tracked team ID, and reusable app artwork.
- Added continuous native SwiftUI rendering for headings, inline formatting, lists and task states, quotations, footnotes, horizontal rules, raw HTML, local images and readable placeholders, horizontally scrollable code and aligned tables, Dynamic Type, adaptive appearances, selectable text, linked-document navigation, and exact-phrase search with case and whole-word options.
- Added coordinated security-scoped document sessions, provider-aware Rename/Move/Duplicate availability, original-Markdown sharing, Info metadata, source refresh, Preview-style toolbar hiding, and one revision-cached PDF result shared by Share PDF, Export, and AirPrint.
- Added a dedicated mobile TextKit/Core Graphics exporter for searchable, linked, page-numbered portrait US Letter output with fixed 54-point margins, Avenir Next prose, monospaced code, local images, placeholders, footnotes, tables, and multi-page flow without changing macOS output.
- Added iOS unit, structural PDF, and UI coverage plus a simulator gate enforcing at least 95% testable mobile-support line coverage, real-device paid-team signature/profile validation that rejects seven-day Personal Team builds, and local-device installation support.

## 2026-08-27 — Version 1.4.3

- Promoted the native tabs, thumbnail and sharing controls, workspace reopening, Page Setup and footer parity, Preview-style viewing commands, broader CommonMark compatibility, performance work, bundled Help, dark-mode refinements, and restored Command-W behavior together as version 1.4.3, build 12.
- Framed the release around a more consistent, polished Mac experience across windows, menus, previewing, output, and session continuity.

## 2026-08-27 — Restored native Command-W closing

- Reconnected the File → Close command to the focused native window so Command-W closes the selected document tab when tabbed and closes standalone document, welcome, and Help windows otherwise.
- Kept one standard Close item immediately after the session-reopening command and disabled it when no closable window is focused.

## 2026-08-27 — Bundled offline Help

- Added a reusable native Help window with selectable, accessible, locally bundled guidance for opening, exporting, navigating, searching, thumbnails, tabs, restoration, page setup, printing, Finder, Quick Look, local images, and privacy.
- Added Help → Markdown Printer Help and Help → Keyboard Shortcuts, with both commands reusing the same resizable window and routing directly to the requested section.
- Documented app-specific keyboard shortcuts, including both Space/Shift-Space and Option-arrow page navigation.

## 2026-08-27 — Consistent dark-mode canvas surfaces

- Made the welcome and preparing views expand with resized windows while preserving their existing minimum size, and left their background transparent so the native window surface remains continuous in dark mode.
- Removed the custom PDF background override so PDFKit uses its standard neutral under-page canvas instead of tinting the document surround like an ordinary window.
- Added native layout, transparency, and PDF-view regression tests for the dark-mode surface corrections.

## 2026-08-27 — Immediate Page Setup inheritance reset

- Added an official native Page Setup accessory for documents with explicit layout overrides, without changing the default Page Setup sheet in Settings.
- Made Use Default Page Setup dismiss the sheet immediately, discard unconfirmed controls, regenerate from the current app default, and restore inheritance for later default changes.
- Kept the explicit override and last valid preview intact when regeneration fails, with the existing document error presentation handling the failure.

## 2026-08-27 — State-aware PDF viewing commands

- Separated page and zoom commands from PDF search into a focused per-window viewing controller backed by PDFKit's live capabilities.
- Made Zoom In, Zoom Out, Previous Page, and Next Page disable at their actual boundaries while retaining Actual Size, Zoom to Fit, Option-arrow, Space/Shift-Space, and Command zoom shortcuts.
- Kept viewing state synchronized across page and scale changes, buffered live-preview swaps, restored viewports, and SwiftUI attachment and teardown boundaries.

## 2026-08-27 — Broader CommonMark compatibility and performance guardrails

- Expanded the parser from the seven previously missing feature families into the high-frequency CommonMark interactions around delimiter runs, exact code-span fences, hard and soft breaks, ATX closing sequences, tabs, lazy block-quote continuation, nested lists, list marker identity, tight and loose lists, and inline-link precedence.
- Pinned all 652 normative CommonMark 0.31.2 examples in the test target with a shared normalized serializer and raised the non-regression floor to 620 examples; the current implementation matches 641 examples (98.3%), with the remaining gaps isolated to unusual block-quote, link-label, list-item, and deeply nested-list cases.
- Parsed each opened document once and reused its block tree for the app, PDF/Word export, and Finder Quick Look instead of reparsing independently for each rendering surface.
- Moved parsing and attributed rendering off the main actor for document-window preparation, kept AppKit TextKit pagination on its required actor, and divided pagination and drawing into cancellation-aware yielding units so large documents do not freeze interaction.
- Replaced repeated whole-document Word XML scans and mutations with indexed token lookup and reverse-ordered batch replacement, removing the dominant large-document export bottleneck.
- Added a deterministic release benchmark and verification gate for 100 KB and 1 MB feature-heavy documents, covering absolute parser/render/export latency, main-actor stalls, peak resident memory, and bounded 10× scaling. The gate keeps 100 KB PDF and Word preparation below one and 1.5 seconds respectively, 1 MB output below six and eight seconds, and sampled main-actor stalls below 150 ms at the stress size.

## 2026-08-26 — Export-backed Save As command

- Removed the read-only Markdown source document's generated **Save** command and replaced the generated **Save As…** behavior with the same PDF/Microsoft Word export flow used by the toolbar Save button.
- Kept Command-S on the toolbar export action, added the standard Shift-Command-S shortcut to **File → Save As…**, and covered preferred-format suggestions, one-save format overrides, cancellation, write errors, updater activity deferral, and regenerated File-menu cleanup.

## 2026-08-26 — Preview-style menus, zoom, and page navigation

- Replaced the generated source-document Share submenu with the focused **Share PDF… / Share Microsoft Word…** command, placed **Show in Finder** with the native import/export group, and kept Page Setup and Print in the standard print group.
- Made **Reopen Windows from Last Session** reinstall itself whenever SwiftUI rebuilds the File menu, while remaining visibly disabled when the stored workspace has nothing additional to open.
- Reduced the read-only Edit menu to relevant selection and Find actions, removing unavailable editing, writing, autofill, dictation, and character-entry commands.
- Removed the custom Window-menu tab-bar command so macOS supplies one standard **View → Show/Hide Tab Bar** item instead of duplicate Window entries.
- Added Preview-style **Actual Size** (Command-0), **Zoom to Fit** (Command-9), **Zoom In/Out** (Command-Plus/Minus), and **Previous/Next Page** (Option-Up/Down) commands under View.
- Kept Space and Shift-Space as secondary next/previous-page shortcuts while displaying the canonical Option-arrow equivalents in the menu, and added focused controller, PDFKit key-event, and menu-rebuilding coverage.

## 2026-08-26 — Native page setup, printing, and footer parity

- Added focused **File → Page Setup…** and **File → Print…** commands backed by the native macOS sheets, with the toolbar Print button using the same generated-PDF-at-100-percent path.
- Added persisted Letter/portrait/100% defaults with fixed 0.75-inch print-safe margins, transactional per-document overrides, immediate preview regeneration, inherited-default propagation, and workspace restoration of explicit setups.
- Reorganized Settings into General and Page tabs, with a native default Page Setup sheet plus independently configurable left and right footer menus for blank, source date, source date and time, document title, filename, or normalized custom text.
- Added searchable, non-overlapping Avenir Next PDF footer columns around the existing centered page number, including ellipsis truncation, and editable Word three-column footers with a native PAGE field.
- Made PDF, save, drag, share, print, and Word output share paper, orientation, scale, fixed margins, and source metadata; Word section XML now matches the PDF page while retaining editable body content and scaled typography.
- Prevented the production Sparkle bridge from starting update or UI work inside an XCTest host, so verification cannot surface misleading “xctest” updater alerts.
- Added focused validation for page-model persistence and fallback, source modification timestamps, inherited and explicit setup behavior, print fidelity, localized footer resolution, PDF footer positioning and truncation, Word relationships/content types/footer fields/section properties, and workspace round trips.

## 2026-08-26 — Manual full-workspace reopening

- Added **File → Reopen Windows from Last Session** immediately after Open Recent, disabled when every saved document is already open, while keeping normal launches on the welcome window and preserving the last snapshot until the next normal termination.
- Added a versioned, local-only workspace schema that restores document windows, frames, tab groups, tab order, selected tabs, mixed welcome tabs, PDF zoom/page/scroll position, thumbnail visibility/width/scroll position, and tab-bar visibility without storing Markdown or generated PDF content.
- Moved automatic updater relaunches onto the same consume-once workspace payload while retaining compatibility with legacy path-only and per-window update records, and kept update-triggered termination from replacing the normal last-session snapshot.
- Added skip-and-continue restoration for already-open, missing, unreadable, or failed documents with one concise error summary after the remaining workspace opens.
- Added deterministic coverage for version validation, manual snapshot lifetime, updater compatibility, menu placement and enablement, tab topology, welcome-tab rules, selection, sidebar state, duplicate avoidance, and partial-failure restoration.

## 2026-08-26 — Native thumbnails, sharing, and Finder actions

- Added an off-by-default, resizable PDFKit thumbnail sidebar with a leading title-bar toggle and a focused **View → Show/Hide Thumbnails** command; thumbnails scale with the 120–260 point sidebar, the divider has a generous invisible drag target, dragging fully left collapses it, the divider disappears completely when closed, and the persistent sidebar follows page selection and rebinds across buffered PDF refreshes without replacing the visible preview.
- Added **File → Show in Finder** for source-backed documents and removed only macOS's generated **Duplicate** item while preserving the rest of the standard File menu.
- Added a standard Share toolbar item and dynamic **File → Share PDF… / Share Microsoft Word…** command that anchors the picker to the toolbar control, shares the selected export format as an exact, private temporary file, and participates in updater activity deferral until the picker completes or is cancelled.
- Added deterministic coverage for sidebar visibility, sizing, rebinding, Finder routing, share bytes, filenames, cleanup, cancellation, activity deferral, errors, and targeted File-menu filtering.

## 2026-08-26 — Entirely missing CommonMark families

- Added two-phase block and inline parsing for Setext headings, indented code blocks, forward and backward reference links and images with titles, core angle-bracket autolinks, HTML5 named and numeric entities, and all seven CommonMark HTML-block forms plus inline raw HTML.
- Kept raw HTML entirely inert and offline by rendering inline forms like inline code and block forms like fenced code; raw links and images never become annotations, attachments, interpreted markup, or network requests, while the existing `<u>` and `<br>` extensions retain precedence.
- Generated a compiled production entity lookup from the authoritative WHATWG HTML5 snapshot with its checksum, without adding a runtime resource, network lookup, or package dependency.
- Pinned all 166 normative CommonMark 0.31.2 examples from the seven added sections in the test target with source, version, checksum, and license attribution, and validated them through a normalized test-only AST-to-HTML serializer.
- Added focused parser, document-title, renderer, PDF annotation/searchability, editable Word link/image/style, local-only image, and Finder Quick Look parity regressions, and expanded the showcase and public support wording without claiming complete CommonMark conformance.

## 2026-08-26 — Native window tabs

- Added direct **File → New Window** and **File → New Tab** commands with Command-N and Command-T, removing the generated New submenu and its misleading New Document option while preserving Open and Open Recent.
- Made both Command-T and the tab bar's plus button create a new tab that uses the existing blank welcome view until a Markdown file is chosen.
- Added the standard **Window → Show/Hide Tab Bar** command with Shift-Command-T, keeping the command disabled when multiple tabs make the tab bar mandatory.
- Converted the welcome scene to independent window instances and explicitly grouped new home tabs with the active welcome or document window, while closing only the chosen home tab after its file opens.
- Added deterministic AppKit coverage for tab grouping, concurrent tab requests, tab-bar visibility, key-window changes, and standalone fallback behavior.

## 2026-08-26 — Version 1.4.2

- Promoted the native File-menu bug fix, update-relaunch window restoration, Fit Page command, drag-readiness feedback, and larger welcome artwork together as version 1.4.2, build 11.
- Updated the public download label, release notes, host and extension metadata, and release verification assertions for the signed, notarized polish update.

## 2026-08-25 — Larger welcome artwork

- Doubled the welcome screen's document artwork from 64×70 to 128×140 points so it reads as a deliberate focal element in the empty window.
- Kept the Finder document icon, app icon, preview drag thumbnail, and underlying artwork asset unchanged.
- Added deterministic coverage for the welcome-only display dimensions.

## 2026-08-25 — Visible hold-to-drag readiness

- Made the preview thumbnail appear as soon as the PDF or Word hold gesture becomes ready, before the pointer starts moving.
- Kept file materialization deferred until actual dragging begins, and removed the readiness thumbnail on release or cancellation.
- Added deterministic native-view coverage for configured and unavailable export payloads.

## 2026-08-24 — Current-page Fit Page command

- Added **View → Fit Page** with Command-0, fitting the complete current PDF page inside the document window while retaining continuous vertical scrolling.
- Kept the command scoped to the focused document window and disabled it when no PDF is available.
- Added deterministic coverage for command routing, current-page retention, and complete viewport containment.

## 2026-08-19 — Update relaunch window restoration

- Extended the existing successful-update relaunch path to preserve each open document window's size, screen position, PDF zoom, page, and normalized scroll location immediately before Sparkle installs the update.
- Restored window geometry through the same document-window lifecycle used by normal opens, clamping saved frames to the currently available screens before restoring the PDF viewport after native layout settles.
- Kept persisted viewport state local, numeric, build-specific, and single-use; no Markdown text or PDF text anchors are written to preferences, and older path-only relaunch records remain compatible.
- Added focused round-trip coverage for multipage scrolling, zoom, window geometry, invalid stored state, legacy records, and changed screen arrangements.

## 2026-08-19 — Native File Open command

- Restored SwiftUI's native **File → Open…** command with Command-O plus **Open Recent** and **Clear Menu** by removing the welcome scene's empty new-item command override.
- Kept all three commands on the existing `DocumentGroup` path so system-maintained recents, Finder events, drag-and-drop, Markdown links, and the welcome chooser continue to open the same document windows.

## 2026-08-18 — Version 1.4.1

- Promoted the crash-free PDF search attachment and document-window teardown fix as version 1.4.1, build 10.
- Updated the public download label, release notes, host and extension metadata, and release verification assertions for the signed, notarized bug-fix update.

## 2026-08-18 — Crash-free document-window teardown

- Prevented PDF search-state publication from re-entering SwiftUI while a document window's native PDF preview is being attached or dismantled, eliminating an exclusivity abort seen when closing or quitting with a document open and the corresponding undefined-behavior warning during window creation.
- Kept search-target disconnection and highlight cleanup immediate, deferred observable attachment and command-state resets past SwiftUI's representable update boundary, and added focused lifecycle coverage for both publication boundaries.

## 2026-08-18 — Version 1.4.0

- Promoted bundled continuous Finder Quick Look, the opt-in default-Markdown-app action, Finder document artwork, and the consolidated Settings controls together as version 1.4.0, build 9.
- Updated the public download label, release notes, host and extension metadata, and release verification assertions for the signed, notarized update.

## 2026-08-18 — Manual update check in Settings

- Added a **Check for Updates…** button beside the automatic-update-check preference, reusing the same Sparkle availability state and manual-check action as the application menu.

## 2026-08-18 — Bundled continuous Finder Quick Look

- Added a sandboxed, network-free Finder Quick Look preview extension inside the app bundle, backed by a testable SwiftPM support library and the existing native Markdown parser and attributed-text renderer before PDF pagination.
- Added continuous, selectable, screen-optimized Avenir Next rendering with adaptive colors, a responsive 680-point reading column, full Markdown structure, links, bidirectional footnote navigation, offline image behavior, and path-free error presentation while leaving the full app's PDF preview, save, print, and export bytes unchanged.
- Added a Finder Quick Look Settings section with Space and Command-Y instructions, app-removal behavior, the durable activation path, a normal System Settings button, and an opt-in, verified default-Markdown-app request using public `NSWorkspace` APIs.
- Added a dedicated transparent Markdown document icon, reused it on the app's open screen, and bundled multi-resolution `.icns` registration so Finder can display the same document-and-mountains artwork when Markdown Printer becomes the default, without changing the app icon.
- Stabilized the provider identity, path, executable, content-type declarations, matching host version/build metadata, universal architecture, read-only sandbox entitlements, nested signing order, hardened release validation, and notarized ZIP checks so in-place updates replace the same provider.
- Added focused rendering, loader, resizing, selection, footnote, invalid-input, Settings-copy, System Settings navigation, default-handler state/error, and bundle-contract tests plus native Quick Look and update-path QA instructions.
- Verified the real Finder provider with both Space and Command-Y, continuous scrolling, full-screen resizing, selection/copying, links, bidirectional footnotes, tables, code, offline placeholders, and light/dark appearance; confirmed the Settings controls and macOS's enabled provider state, with screenshots kept outside the repository.
- Consolidated the opt-in default-app action to one request for Markdown Printer's declared Markdown content type, which covers all four supported extensions and avoids repeated macOS consent prompts.
- Exercised Sparkle's actual download, replacement, and relaunch flow with disposable Developer ID- and EdDSA-signed QA builds: build 800 had no provider, build 801 introduced it, and build 802 replaced it at the same path and identity while System Settings retained the enabled state. Removing the disposable host removed its provider registration, and no QA files or registration remained.

## 2026-08-18 — Reliable release linkage validation

- Made the ZIP-metadata and Sparkle runtime-linkage gates inspect captured command output, preventing `pipefail` from mistaking an early successful `grep` match for a missing runtime search path when the producer receives `SIGPIPE`.

## 2026-08-18 — Historical release-notes backfill

- Added durable Markdown release notes for every previously published version from 1.0 through 1.2.0, reconstructed from the matching GitHub Release descriptions and repository tag history.
- Preserved the historical distribution boundary: versions 1.0 through 1.0.2 were ad-hoc signed, while Developer ID signing and Apple notarization began with 1.0.3.

## 2026-08-17 — Codified updater release operations

- Expanded the Markdown Printer change-gate skill so requests to prepare or publish a GitHub/Sparkle release trigger the complete version, signing, notarization, three-asset appcast, authorization, stable-publication, and public-verification workflow.
- Made the pre-publication stopping point and Pete's separate publication authorization explicit, and documented the three generated assets as one immutable signed set.

## 2026-08-17 — Version 1.3.0 and secure self-updates

- Added a native Sparkle 2.9.2 update experience with manual **Check for Updates…**, daily checks enabled by default, a directly bound Settings preference, standard install/remind/skip choices, and quiet scheduled-network failures.
- Required EdDSA-signed feeds, release notes, and ZIP archives; disabled system profiling and automatic downloads; and required validation before archive extraction.
- Preserved open Markdown document URLs across the one successful update relaunch and postponed installation relaunch while a Save or Print sheet is active.
- Embedded Sparkle in the custom universal SwiftPM app bundle with preserved framework symlinks, an explicit runtime search path, inside-out signing for every helper, and architecture/signature validation.
- Kept local ad-hoc builds launchable without same-team library validation while reserving the hardened runtime for the production bundle, where the app and every Sparkle component receive the same Developer ID identity.
- Extended the notarized release workflow to generate and locally verify the three GitHub Release assets with immutable tag URLs, plus a post-publication verifier for the stable release, `latest` feed, notarization, Gatekeeper, and ZIP digest.
- Added focused updater, document-restoration, and relaunch-deferral regressions; updated privacy and developer documentation; and promoted the updater-enabled baseline as version 1.3.0, build 8.

## 2026-08-17 — Version 1.2.0

- Promoted seamless live Markdown refresh, stable viewport preservation, and native PDF find together as version 1.2.0, build 7.
- Updated the public download label and release verification metadata for the signed, notarized GitHub release ZIP.

## 2026-08-17 — Native PDF find

- Added per-document search of the generated PDF with a compact movable floating panel, live result counts, case-insensitive matching, viewport-relative initial selection, and wrapping next/previous navigation.
- Added the standard Command-F, Command-G, and Shift-Command-G shortcuts plus one Edit > Find submenu, while keeping search chrome off-screen when it is not in use.
- Used a native search field so the first Command-F focuses an empty query without selecting the document, later invocations select only the retained query, and Escape closes the panel without clearing search state.
- Preserved each window's query and current match after dismissal, showed secondary match highlights only while searching, and prepared refreshed-PDF search state behind the visible preview before its atomic swap.
- Added deterministic coverage for controller lifecycle, independent windows, search matching and navigation, buffered refreshes, removed and returning matches, and query changes during staging; verified the complete workflow in the native app.

## 2026-08-17 — Seamless live Markdown refresh

- Added per-window local source monitoring with coordinated-file notifications, re-arming file and parent-directory filesystem watchers for both in-place and atomic saves, and a 150 ms trailing debounce so open previews update automatically after external Markdown edits.
- Published each regenerated document, styled text, and PDF as one session snapshot while retaining the last valid preview across read or render failures.
- Buffered the native PDFKit preview so every replacement is laid out, drawn, and restored in a fresh PDF view behind the visible preview before an animation-free atomic swap; no later refresh reuses a PDFKit surface that has already been displayed and retired.
- Kept the outgoing PDF continuously painted above staging, retired it only after handoff and a compositor settling delay, and disabled AppKit and Core Animation transitions so every refresh follows the same no-blank path while exposing only the active PDF to accessibility.
- Preserved zoom and the actual visible page-boundary position instead of trusting PDFKit's potentially stale current destination, distributed semantic anchors across the complete viewport, discarded non-finite PDFKit table geometry, limited repeated anchors to their closest occurrence, and rejected anchors whose cross-page placement would otherwise clamp to a page top.
- Preserved page-offset fallbacks, rejected stale prepared revisions, and corrected initial PDF navigation to the true top of page one instead of its lower edge beside page two.
- Preserved the Markdown H1 as the window title throughout refreshes with one window-attached title authority.
- Added deterministic coverage for monitoring, atomic snapshots, fresh staging across consecutive updates, stale revisions, prose and table viewport anchors, early and later-page boundary fallbacks, distant duplicate and impossible cross-page anchors, title stability, accessibility handoff, and first-page positioning; verified repeated later-page edits in the native app without a blank redraw.

## 2026-08-13 — Version 1.1.0

- Promoted heading-aware pagination, optional editable Word export, linked footnotes, and Word blockquote fidelity together as version 1.1.0, build 6.
- Updated the public download label and release verification metadata for the signed, notarized GitHub release ZIP.

## 2026-08-13 — Word blockquote fidelity

- Preserved Markdown blockquotes as editable Word paragraphs while adding the same visual hierarchy used by PDF: a thin gray left rule, modest left indent, and italic text.
- Applied the Word-specific paragraph treatment to every line of a multi-line quote without changing PDF preview, print, or pagination behavior.
- Added DOCX regression coverage for multi-line quotes containing bold text, external links, and linked footnote references, plus a nearby code block to prevent false-positive quote styling.

## 2026-08-12 — Linked, print-friendly footnotes

- Added labeled Markdown footnotes with numbering by first citation, compact superscript references, repeated-reference reuse, and small-format definitions collected after the document body.
- Added bidirectional reference-to-note navigation in PDF and Microsoft Word exports without exposing valid footnote Markdown markers in rendered content.
- Added parser, typography, numbering, PDF annotation, DOCX bookmark, and multi-page navigation regressions plus a representative showcase fixture for native visual review.

## 2026-08-12 — Optional Microsoft Word export

- Added editable Microsoft Word (`.docx`) export alongside the unchanged PDF preview and print path, preserving styled text, links, tables, Unicode, local images, and offline-image placeholders.
- Added a standard Settings window whose persistent PDF-or-Word preference controls the initial Save format and the concrete file produced when dragging from the preview; PDF remains the default.
- Replaced the fixed Save PDF action with a neutral Save dialog that can override the format for one export without changing Settings.
- Generalized private drag-file materialization and cleanup for exact PDF or DOCX bytes, filenames, type information, permissions, cancellation, and accepted-drop retention.
- Added focused regressions for DOCX package structure and editable content, exporter failures, session data and filenames, preferences, per-save overrides, and both drag formats.

## 2026-08-12 — Keep headings with following content

- Marked every rendered H1–H6 paragraph with native heading metadata for pagination without changing its typography.
- Added a TextKit pagination pass that moves a bottom-of-page heading group forward unless it already has two following visual rows, while using all available content for shorter sections.
- Added regressions for every heading level, wrapped and consecutive headings, paragraphs, lists, quotations, code, tables, images, and end-of-document behavior.

## 2026-08-12 — Version 1.0.4

- Released concrete PDF file-URL dragging for destinations such as Microsoft Teams as version 1.0.4, build 5.
- Refreshed the public README download label and the signed, notarized GitHub release ZIP.

## 2026-08-12 — Compatible PDF attachments for Microsoft Teams

- Replaced preview file-promise drags with concrete local PDF file URLs so destinations such as Microsoft Teams receive the same attachment form as a Finder drag.
- Preserved the original Markdown basename for the dragged PDF while isolating repeated names in private temporary directories.
- Added bounded cleanup for canceled, accepted, and abandoned drag artifacts without changing preview, save, print, or PDF bytes.
- Added regression coverage for file-URL pasteboard data, exact bytes and filenames, private permissions, cleanup timing, and error forwarding.

## 2026-08-11 — Version 1.0.3 and notarized distribution

- Replaced ad-hoc release signing with Developer ID Application signing, hardened runtime, and a secure timestamp.
- Added automated Apple notarization, ticket stapling, final signature validation, and Gatekeeper assessment to the release packager.
- Released the notarized distribution workflow and support link as version 1.0.3, build 4.
- Updated installation guidance for the normal macOS security flow while keeping credentials in the local Keychain.

## 2026-07-27 — Version 1.0.2

- Released the width-responsive preview and direct PDF-dragging improvements as version 1.0.2, build 3.
- Refreshed the public README download label and the GitHub latest-release ZIP.

## 2026-07-27 — Drag PDFs directly from the preview

- Added a native hold-then-drag gesture to the PDF preview so the complete generated PDF can be dropped onto the Desktop or into apps that accept PDF attachments.
- Kept quick PDF drags available for text selection and used a standard macOS file promise so the destination receives the same bytes shown in the preview.
- Changed Save PDF and dragged-file defaults to preserve the original Markdown filename while replacing its extension with `.pdf`; H1 text remains the window title only.
- Added regressions for source-filename precedence, compound extensions, file-promise type, exact promised bytes, write failures, and press-gesture configuration.

## 2026-07-22 — Local Markdown links and version 1.0.1

- Resolved relative document links against the open Markdown file's folder before writing PDF annotations.
- Routed clicks on local Markdown links back through the app's document opener so linked files open in their own Markdown Printer windows; web and other file links retain normal macOS handling.
- Bumped the app to version 1.0.1, build 2.
- Added an explicit release gate requiring the distributable ZIP to be rebuilt and validated before a version push, followed by verification of the refreshed public release asset.

## 2026-07-22 — MIT license and public About link

- Licensed Markdown Printer under the MIT License and linked the license from the public README.
- Added a clickable MIT License link to the standard macOS About panel while preserving the app name, version, icon, and Peter Edstrom copyright metadata.
- Removed references to unrelated private project names from the current public documentation.

## 2026-07-21 — Public 1.0 release

- Promoted the app to version 1.0 and added Peter Edstrom's name to the standard macOS About panel metadata.
- Rewrote the public README around direct app download, local-first product benefits, multi-document use, and the afternoon vibe-coding origin story.
- Moved build and run utilities into a dedicated folder, added a developer guide, and added a reproducible ZIP packager for GitHub releases.
- Made the downloadable app universal so the same 1.0 ZIP runs natively on both Apple Silicon and Intel Macs that support macOS 14.

## 2026-07-21 — Multi-document windows

- Added native multi-document handling so batches sent from Finder, Open With, the file chooser, or drag-and-drop open one independent preview window per Markdown file.
- Made the welcome chooser accept multiple selections and changed drop handling to collect every Markdown file instead of stopping after the first one.
- Preserved per-document H1 window titles and independent Save PDF and Print actions in every window.

## 2026-07-21 — Quit after the final window closes

- Added native macOS lifecycle handling so closing the last Markdown Printer window terminates the app instead of leaving it running without a window.
- Preserved normal multi-window behavior: the app remains active while any document window is still open.

## 2026-07-21 — Centered page-number footers

- Added a small Avenir Next page number centered in the existing bottom margin of every generated PDF page.
- Kept page numbers outside the document text area so pagination and content placement remain unchanged across preview, save, and print.

## 2026-07-21 — Compact heading and list transitions

- Removed the redundant blank line after level-two through level-six headings, cutting their visible following space roughly in half while retaining the renderer's intentional paragraph spacing.
- Removed the extra blank line between an introductory paragraph and the list that immediately follows it, keeping the paragraph and its bullets visually connected.

## 2026-07-21 — Content-aware table columns

- Replaced equal-width table columns with a constrained content-aware layout: each column retains a readable minimum, while prose-heavy columns receive more of the remaining page width.
- Kept balanced tables balanced and added regressions for both equal two-column layouts and narrow/wide/narrow three-column layouts.
- Made PDF foreground, secondary, and link colors appearance-independent so rendering while macOS is in Dark Mode cannot produce white text on white paper.

## 2026-07-27 — Width-responsive PDF preview

- Made the continuous PDF preview refit to the available width whenever the document window becomes wider or narrower.
- Preserved the initial full-page launch fit and limited responsive zoom changes to width changes, so resizing only the window height does not unexpectedly alter the PDF scale.
- Added native PDFView regressions for both width-responsive scaling and height-only resizing.

## 2026-07-21 — More compact document typography

- Reduced body copy from 12 to 10 points and tightened the complete heading scale, with a larger reduction at the oversized top levels.
- Kept inline and fenced code proportional to the smaller body text so documents fit materially more content on each page without losing their typographic hierarchy.

## 2026-07-21 — Retro printer app icon

- Added a simple, original macOS app icon that combines a printer and Markdown page with a restrained mid-century travel-poster palette and screen-print texture.
- Added a reproducible icon builder and package verification so every release bundle includes the full macOS icon set.

## 2026-07-21 — Simplified document window

- Removed the Open Markdown toolbar button from document windows, leaving only Save PDF and Print; the empty welcome screen still provides its initial file chooser.
- Removed the duplicate filename/font-status strip above the PDF preview.
- Made the first level-one Markdown heading the live macOS window title, with the filename retained as the fallback when a document has no H1.
- Added standard Command-S and Command-P shortcuts for the Save PDF and Print dialogs.

## 2026-07-21 — Full-page launch and Space navigation

- Changed the initial window to a portrait-oriented size and made the continuous PDF preview initially use PDFKit's best-fit scale, so the complete first Letter page is visible at launch.
- Made the preview the initial keyboard focus and mapped an unmodified Space key to advance exactly one PDF page.
- Added native PDFView regressions for full first-page visibility and one-page Space navigation.

## 2026-07-21 — Print margin fidelity

- Removed the print path's second 54-point margin layer and disabled page-to-fit scaling, so printing and Print-dialog PDF saves preserve the generated Letter page's original size and placement.
- Added a print-to-PDF regression that compares the printed page size and heading position with the in-app preview PDF.

## 2026-07-21 — Continuous quotation borders

- Replaced the quotation's first-line `│` glyph with a native TextKit left border, so the rule spans the full height of wrapped and explicit multi-line quoted text.
- Added left and vertical insets that keep italic quotation text comfortably separated from the rule.

## 2026-07-21 — Code typography and spacing

- Switched inline and fenced code from Avenir Next to the native monospaced system font so code alignment and character widths are correct.
- Rebuilt fenced code backgrounds with native text-block padding, giving code consistent breathing room on all four sides instead of letting the background begin at the first glyph.

## 2026-07-21 — Native Markdown-to-PDF foundation

- Created a native macOS app that accepts Markdown through an Open panel, app file-open events, and drag-and-drop.
- Chose a dependency-free native rendering pipeline: a testable Markdown parser and Avenir Next attributed renderer, TextKit pagination, CoreGraphics PDF generation, and PDFKit preview/print. This keeps documents local and ensures preview, save, and print use identical PDF bytes.
- Added formatted headings, inline emphasis, strong text, `<u>` underlining, strikethrough, code, links, quotes, ordered/unordered/task lists, horizontal rules, native searchable tables, and aspect-fitted local images with visible missing/remote-image placeholders.
- Registered Markdown document extensions in a real macOS `.app` bundle and added build, run, and command-line fixture-rendering workflows.
- Added local agent instructions, product and change-gate skills, a product log, focused commit workflow, release verification, and an enforced 95% testable-production line-coverage floor.
- Added a rendered-page visual QA pass and corrected the CoreGraphics coordinate transform so PDF text is upright and begins at the intended top margin; an integration assertion now guards heading placement.
- A native app-window smoke test found PDFKit initially preserving an offset that clipped the first heading beneath the toolbar; the preview now explicitly opens at the top of page one.
- Hardened repeatable local packaging by removing Finder/resource-fork metadata from the generated app bundle before ad-hoc signing.
