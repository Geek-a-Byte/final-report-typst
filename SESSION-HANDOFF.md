# Session handoff

Use this file to resume work in a fresh Codex session. The repo is at `/home/josh/code/6341-robotics/final-report-typst`.

## Current goal

Improve the general final report (`main.typ`) for the CS 6341 Robotics Group 5 project. The report is a Typst paper; using Typst instead of the ICRA LaTeX template is an accepted choice. Keep the report focused on one general method: failure-guided Sim2Real2Sim. It may discuss three tasks, but Tasks 2 and 3 are in progress and need clearly marked `TODO` placeholders for their pending hardware validation/work.

The user asked that the currently complete text be concise, around 3.5 pages of report content, leaving room for the two tasks' future additions. Latest build measured four letter-size PDF pages total. Page 4 contains the conclusion and then references; the report text ends around the middle of page 4, roughly the requested 3.5 content pages. To build and verify: run `./build.sh`, then `pdfinfo build/main.pdf` and inspect page 4 with `pdftotext -f 4 -l 4 -layout build/main.pdf -`. `main.pdf` at repo root and `build/` output are generated/ignored.

## User requirements and decisions from this session

- Organize around one shared Sim2Real2Sim methodology rather than separate method sections per task.
- Shared comparison uses A = uniform scenes, B = simulated-failure variants, C = physical-failure variants, at matched extra simulation effort.
- Three tasks are acceptable in the report, but the final presentation may not have time for all three; Yu Xiang specifically advised choosing one for presentation.
- Put literal TODOs for unfinished Task 2 and Task 3 work, especially hardware validation and physical-failure reconstruction.
- Account for both `MEGA-RESOURCES/SUMMARY.md` and `MEGA-RESOURCES/COMMENTS-FROM-XIANG.md`.
- Shorten the currently present content to about 3.5 pages to reserve space for future TODO completion.
- The project has previously included work on a Typst install script/README, font path errors, release workflow, PDF attachment, and GitHub Pages. The Pages attempt was blocked by repository-plan/private-repo eligibility, according to prior chat. These are historical context, not the current report-edit goal.
- User asked how model switching affects an active session and said they did not want Astra running; no repo action was requested for that.
- User asked whether Codex usage limits exist and whether better models consume usage; this was informational only.

## Current report state

`main.typ` was edited in this session and is currently the only tracked modified file at handoff time. It has a shared section titled `Method: Shared Sim2Real2Sim Framework`, task setup subsections, experiment sections, a conclusion, and TODO markers. Last `./build.sh` succeeded (PDF and HTML); `git diff --check` was clean. Latest PDF reports 4 pages. The ignored root `main.pdf` was refreshed from `build/main.pdf` after that build.

The report includes tube-placement A/B/C results (simulation only for the comparative evaluation), sling-puck simulation results and preliminary OpenCV detector work, and push-puzzle simulation results. Preserve careful distinctions between simulation and physical trials. In particular, do not claim the A/B/C gains as physical-robot gains.

## Important next checks before calling the report done

1. The placement subsection's repeated follow-up and physical-trial summaries have been removed. Check table/figure labels and references after future edits.
2. The latest build succeeded and is four pages total; page 4 has the conclusion followed by references. Rebuild and verify actual page count/layout after further edits.
3. Read the submission instructions in `INSTRUCTIONS-from-elearning.md` (notably page/content limits and deliverables) and retain the user's explicit choice of Typst.
4. Reconcile `MEGA-RESOURCES/SUMMARY.md` with its stale checklist (it says there is no conclusion and six pages, which no longer matches the report). Update only if useful and factual.
5. Consult actual repository evidence before updating numbers. The summary points to later runs in `MEGA-RESOURCES/so101-rl/docs/real-ledger.md`, `README.md`, and `lift_and_place/HANDOFF.md`; counts vary by policy/arm/calibration/protocol, so don't collapse them into one rate. Failure-loop comparison evidence is in `lift_and_place/failure_loop/results/round1_20261126/README.md` and the follow-up JSON files. OpenCV source is a still-image Hough-circle experiment, not validated real-time tracking.
6. Keep TODOs for finishing sling-puck moving-puck/hand perception, physical timing measurement, and real-match feedback; plus reconstructing push-puzzle physical failures and validating policies on the arm.

## Useful project files

- `main.typ` — report source (current in-progress edits).
- `INSTRUCTIONS-from-elearning.md` — final submission requirements.
- `MEGA-RESOURCES/SUMMARY.md` — summaries of linked code repositories; some status notes are stale.
- `MEGA-RESOURCES/COMMENTS-FROM-XIANG.md` — advisor's organization and presentation-scope feedback.
- `MEGA-RESOURCES/so101-rl` and `MEGA-RESOURCES/python-opencv-messaround` — git submodules with project evidence.
- `build.sh` — builds PDF and HTML under `build/`.
- `SESSION-HANDOFF.md` — this continuity note.

## Git status at handoff

At the time this handoff was first created, `main.typ` was modified and no commit or push had been requested. The user has since asked to commit and push; check the live git status and branch before continuing.
