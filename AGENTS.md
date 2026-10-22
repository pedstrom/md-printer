# Markdown Printer Agent Instructions

These instructions apply to the whole repository.

## Working Agreement

- Treat this as a native, local-first macOS app for turning Markdown files into polished PDFs.
- Keep all document content on the Mac. Do not add uploads, analytics, cloud services, remote image fetching, or a WebView rendering dependency unless Pete explicitly asks.
- Use Avenir Next for rendered prose and headings, with an explicit system-font fallback only when the font is unavailable. Use a true monospaced system font for inline and fenced code.
- Favor small, coherent changes with clear commits. Do not leave meaningful completed work uncommitted.
- Update `docs/product-development-log.md` for meaningful product, architecture, rendering, testing, or workflow changes.

## Public Content Standards

- Treat the repository and its publication surfaces as public. Never include non-public source material or identifying details in code, tests, fixtures, comments, documentation, agent instructions, skills, product logs, commit/tag messages, issues, pull requests, release notes, screenshots, or packaged assets.
- Create examples from scratch with synthetic text, labels, data, and images, or use intentionally selected public material with clear reuse rights. Inputs provided for local diagnosis are not permission to redistribute their contents. Renaming, paraphrasing, or redacting an original does not establish that it is suitable for publication.
- Reproduce behavior with the minimum non-identifying layout properties needed, such as image proportions, text lengths, wrapping, and table shape. Exclude non-public names, acronyms, terminology, filenames, URLs, excerpts, images, and operational metadata. If suitability is uncertain, use a new synthetic substitute.
- Keep non-public inputs and detailed review findings outside Git and public channels. Tracked validation notes should describe software behavior and synthetic coverage without original identifiers or source narratives. Apply this standard to the policy and skill text itself.
- Before any public push or publication, review the complete outgoing history against the intended remote baseline, including every commit's patch and message, and inspect the actual artifacts to be shared. A clean final tree or a passing secret scan is insufficient. Remove unsuitable content from every affected unpushed commit, recheck the range, and revalidate affected release assets before publishing.

## Architecture

- Use Swift, SwiftUI, AppKit, TextKit, CoreGraphics, PDFKit, SwiftPM, and XCTest.
- Keep parsing, rich-text rendering, image resolution, pagination, and PDF generation independent from the SwiftUI composition layer.
- The generated PDF is the source of truth for preview, save, and print; do not maintain three subtly different rendering paths.
- Finder Quick Look is the intentional exception to PDF pagination: keep it as one continuous, screen-optimized view that reuses the core parser and attributed renderer before pagination. It must not alter the full app's PDF preview, save, or print behavior.
- Route File > Open, Finder Open With, Dock/open events, and drag-and-drop through the same `DocumentSession` loading path.
- Resolve embedded images from local file URLs relative to the Markdown file. Download secure remote images automatically when the General preference is enabled (the default), and show a readable placeholder for missing, corrupt, or unavailable images. Keep manual download controls available when automatic downloads are off.
- Markdown underline syntax is `<u>text</u>`. Preserve standard `__strong__` behavior.

## Testing Bar

- Add or update tests with every production behavior change.
- Maintain at least 95% line coverage across testable production Swift. The only coverage exclusions may be minimal executable entry points and thin SwiftUI/AppKit composition views; core rendering and platform adapters stay covered.
- Run the narrowest relevant XCTest set first, then `scripts/verify.sh` before committing.
- Verification and the commit gate default to macOS. Do not run iOS tests for Mac-only changes. Add `--include-ios` to `scripts/verify.sh` and `scripts/commit_staged.sh` only when the intended change affects the iOS app, mobile support, or shared code used by iOS; unrelated local iOS edits are not a reason to expand a Mac-only check.
- For an app-version change, commit the verified source, then run `scripts/build-and-run/package_release.sh` with the Developer ID identity and notarytool Keychain profile. Require Apple acceptance, a stapled ticket, a passing Gatekeeper assessment, and a validated universal ZIP before pushing. If Pete authorized publishing the release, refresh the matching GitHub tag and release asset after the push and verify the public download matches the notarized local archive.
- Cover headings, inline styles, underline, lists, quotes, tables, code, links, Unicode, image success/failure, multi-page text, multi-page tables, PDF page size, searchable text, link annotations, saving, and printing seams.
- For rendering changes, build a real PDF fixture and inspect its rendered pages in addition to structural tests.
- If a test, coverage check, release build, bundle check, or visual check fails, keep iterating until it is green or report the exact blocker.

## Commit Discipline

- Stage intentionally and inspect the staged diff for non-trivial work.
- Commit through `scripts/commit_staged.sh "Message"` so the staged verification gate and commit remain paired.
- Keep generated PDFs, app bundles, DerivedData, local machine state, and secrets out of Git.
- Treat Finder/sync duplicate-copy artifacts as repository hygiene failures.

## Local Skills

- Use `.codex/skills/md-printer-macos/SKILL.md` for product behavior, native architecture, Markdown formatting, images, PDF fidelity, and XCTest expectations.
- Use `.codex/skills/md-printer-change-gate/SKILL.md` for focused tests, full verification, coverage, staging, and commits.
- Use `.codex/skills/md-printer-native-screenshots/SKILL.md` for real app and rendered-PDF visual checks.
