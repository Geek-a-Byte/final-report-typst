# Mega Resources Summary

This file summarizes the two linked project repositories and how their work relates to the current report in `../main.typ`. The eLearning submission requirements are in `../INSTRUCTIONS-from-elearning.md`.

## `so101-rl`

Repository: [CS6341-Robotics-Group5/so101-rl](https://github.com/CS6341-Robotics-Group5/so101-rl)

This repository contains the SO-101 robotics work, especially the tube pick-and-place project in report Task 1. It includes MuJoCo scenes and environments, the scripted pick-and-place expert and behavior-cloning pipeline, real-arm perception and control, calibration files, and dated real-run logs. The `lift_and_place/failure_loop/` directory contains the real-failure-to-simulation workflow and evaluation results.

### Evidence relevant to the report

- The report's earlier simulation comparison is supported by `docs/1-real2sim2real/place-ledger.md`: with 1,500 additional scenes, condition B (simulation failures) beat condition A (random scenes) on the listed validation sets. The reported place-v3 real-arm-view test result was 78.5% versus 77.5% for place-v2.
- The repository also contains a later matched A/B/C evaluation in `lift_and_place/failure_loop/results/round1_20261126/README.md`. In that simulation-only round, the ordinary test scores were 71.2/71.8/61.5% for A/B/C, while C did better on the real-failure-derived evaluations (`real_C`: 69% versus 34% for A; `real_all`: 73% versus 56% for A). This is evidence of a tradeoff in simulated real-arm-view scenes, not a physical-robot result; it is one round and the report should preserve the evaluation caveats.
- Follow-up mixture comparisons are in `lift_and_place/failure_loop/results/compare_20261202-193948.json` and `compare_20261202-203509.json`. They are exploratory, single-copy simulation results and should not be presented as confirmed hardware gains.
- `docs/real-ledger.md`, the root `README.md`, and `lift_and_place/HANDOFF.md` contain later hardware runs than the report's current totals. Counts vary by policy, arm, calibration, camera setup, and trial protocol, so avoid combining them into one success rate. The report's 52 lift attempts / 19 lifted and 22 place attempts / 3 placed, and its statement that the real-failure C round is still future work, are stale relative to these later records.

The repository is strong source material for Task 1's method and experiments. The task's real-failure condition and later simulation results should be described with clear labels for simulated versus physical evidence. The inspected files did not show the push-puzzle implementation for Task 3; it may live elsewhere.

## `python-opencv-messaround`

Repository: [CS6341-Robotics-Group5/python-opencv-messaround](https://github.com/CS6341-Robotics-Group5/python-opencv-messaround)

This is an early puck-vision experiment relevant to report Task 2. Its active `main.py` loads `inputs/slingpuck2.jpg`, converts it to grayscale, applies a median blur, and runs OpenCV's Hough Circle Transform with a 30–40 pixel radius range. It displays the detected circles. Notes in `inputs/notes.md` estimate puck radii for two image sizes. A webcam processing loop is present only as commented-out code.

This supports describing preliminary puck-detection exploration. It does not demonstrate an integrated tracker, hand tracking, camera-latency evaluation, or real-match results. The repository includes sample images and an MP4, but no saved detection results or documented evaluation.

## Report and submission checklist

The current report already has a title, team members, abstract, introduction, related work, methods, experiments with figures and tables, and references. Typst is an accepted project choice. An overall conclusion with the take-home messages is still missing. The current PDF is six pages including references; the body runs into page six before the references begin, so it is close to the under-six-page content limit.

The eLearning instructions separately require a final-report PDF, presentation slides in PDF (without UNet IDs), project source code, and a demo video in MP4. These submodules provide source-code material. The MP4s in the repositories are inputs or policy/demo clips, and the annotated proposal PDF is not identified as final presentation slides; verify the final slides and project demo separately before submitting.
