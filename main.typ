#import "@preview/bamdone-ieeeconf:0.1.4": ieee
// This is from before rewriting it to just talk about the vial task
#let report-abstract = [
  Can failed robot trials improve a policy trained in simulation? We studied three tasks on a low-cost SO-101 arm. For tube placement, we recreated hardware failures in MuJoCo and trained on variations of those scenes. On simulated variations of logged failures, this policy placed 73.0% of tubes, versus 66.5% for simulated-failure training and 56.0% for uniform sampling. On random test scenes, it scored 61.5%, below both alternatives. Physical trials also showed that calibration shifts changed where the gripper landed. In simulated sling puck, time away from the gate limited the value of predicting an opponent’s shot. In simulated push puzzles, three of four skills retained at least 82.6% success under modeled hardware errors. The results motivate testing whether combining random scenes and failure cases improves placement on the physical arm.
]

#show: if sys.inputs.at("format", default: "paged") == "html" {
  it => {
    html.elem("style")[body { font-family: system-ui, sans-serif; line-height: 1.6; max-width: 1100px; margin: 0 auto; padding: 1.5rem; } img { max-width: 100%; height: auto; } figure { margin: 2rem 0; } table { max-width: 100%; overflow-x: auto; display: block; border-collapse: collapse; } th, td { padding: 0.4rem 0.6rem; border-bottom: 1px solid lightgray; } h2, h3 { line-height: 1.25; margin-top: 2rem; }]
    html.elem("header", attrs: (style: "border-bottom: 1px solid lightgray; margin-bottom: 2rem; padding-bottom: 1rem;"))[
      #html.elem("h1")[Failure-Guided Sim2Real2Sim on a Low-Cost Manipulator]
      #html.elem("p")[Yusuf Shaikh, Joshua Purushothaman, Nazia Shehnaz Joynab, and Hammad Omar · The University of Texas at Dallas]
    ]
    html.elem("section")[*Abstract* #report-abstract]
    it
  }
} else {
  ieee.with(
    title: [Failure-Guided Sim2Real2Sim on a Low-Cost #linebreak() Manipulator],
    authors: (
      (given: "Yusuf", surname: "Shaikh", email: [Yusuf.Shaikh], affiliation: 1,),
      (given: "Joshua", surname: "Purushothaman", email: [Joshua.Purushothaman], affiliation: 1,),
      (given: "Nazia Shehnaz", surname: "Joynab", email: [Nazia.Joynab], affiliation: 1,),
      (given: "Hammad", surname: "Omar", email: [Hammad.Omar], affiliation: 1,),
    ),
    affiliations: ((name: [The University of Texas at Dallas], address: [Richardson, TX, USA], email-suffix: [utdallas.edu],),),
    disclaimer: [CS 6341: *Group 5*.],
    abstract: report-abstract,

    bibliography: bibliography("refs.bib"),
    paper-size: "us-letter",
    draft: false,
  )
}

#show link: set text(fill: black)

// Some utility functions
#let report-figure(data, caption, width: 100%) = figure(
  image(data, width: width),
  caption: caption,
  placement: none,
)
#let report-table(caption, body) = figure(
  body,
  kind: table,
  supplement: [Table],
  caption: caption,
  placement: none,
)

= Introduction

Policies trained in simulation can fail on a robot when calibration, sensing, or contact differs from the model. Sim2Real2Sim uses real outcomes to improve later simulations and training @chang2020sim2real2sim. We study this approach on three SO-101 tasks at different stages: tube placement includes physical trials and failure-guided retraining, while sling puck and push puzzles currently have simulation results only.

= Related Work

_Sim-to-real transfer._ Domain randomization varies how scenes look @tobin2017randomization or how objects move @peng2018dynamics during training, so a robot can handle conditions it has not seen before. An asymmetric actor-critic @pinto2018asymmetric gives the training critic the full simulation state, even when the policy sees only camera data. Task 3 uses this approach; Task 2 proposes it. We study how physical trials can guide which scenes to add to training.

_Adapting simulation with real data._ SimOpt @chebotar2019simtoreal adjusts simulation settings until simulated and real robot behavior match. Active domain randomization @mehta2019active selects useful training conditions from differences between simulated runs, but does not use hardware results. Sim2Real2Sim @chang2020sim2real2sim improves a coarse simulation using differences between real and simulated outcomes. Task 1 does not estimate physical properties such as friction: without force sensing, failures cannot be reliably traced to those properties, so we adjust only scene details visible to the camera.

_Learning from real failures._ Fail2Progress @huang2025fail2progress records robot failures and uses a statistical sampling method to generate many similar simulation scenes for mobile manipulation. We use a simpler sampler and ask whether this idea helps with a low-cost arm and fewer trials, where it can be unclear whether a failure came from the policy or the hardware.

_Low-cost manipulators._ LeRobot @cadene2024lerobot provides the SO-101 arm and software for learning from human demonstrations. Methods such as Push-T commonly use imitation learning @florence2021implicit, @chi2023diffusion. Here, we train in simulation and use the arm to evaluate policies and collect failures.

= Method: Shared Sim2Real2Sim Framework

We train policies in simulation, test them on the SO-101, and record the outcomes. We recreate selected failures in simulation and use variations of those scenes for further training. We then test whether this helps on similar failures and how it affects performance on ordinary test scenes (Figure 1).

#report-figure("figures/sim2real2sim-loop.png", [Shared Sim2Real2Sim loop. Hardware outcomes guide later simulation training. Each task uses a different policy and failure signal.], width: 75%) <fig-1>

== Shared comparison

Each condition adds the same amount of simulation training: A uses randomly chosen scenes, B uses variations of simulated failures, and C uses variations of physical failures. Comparing B and C helps show whether hardware failures provide useful training examples. We test on both random scenes and scenes based on failures.

== Task-specific setups

=== Tube placement

The arm lifts a 50 mL tube from a mat and places it upright in a four-hole rack (12×12×7.9 cm; 45 mm holes). We vary the tube's starting position and angle. A camera estimates the tube and rack positions; joint encoders track the arm.

A scripted expert provides examples for behavior-cloning training (learning from demonstrations). In simulation, the “real-arm view” mimics camera estimates and the arm's rounded joint readings. We compare random scenes with variations of simulated and selected hardware failures.

=== Sling puck

_Board and task._ The arm plays on a moopok Fast Sling Puck board (size M; 33.5×18.5 cm play area) with a 34 mm gate. Each side starts with five 25.4 mm pucks. The band launches pucks almost straight, so a shot passes through the gate only when launched within 4.3 mm of its center. A shot's threat is therefore known at launch.

_Opponent model._ A scripted opponent reloads, places, pulls, holds, then releases, taking about 1.2 s per shot. Reload takes 0.6 ± 0.2 s; the hold lasts 0.05–0.3 s; puck speed is 1–3 m/s. Half of its shots are threats aimed within the gate; misses are at least 6 mm off center. While aiming, hand position $h_x$ is

$ h_x = tau x_"launch" + (1 - tau) x_"decoy" #text(",") $

where $x_"decoy"$ is drawn from the same distribution as the launch position. The tell strength $tau in [0, 1]$ controls how much the hand reveals: $tau = 0$ hides the target, while $tau = 1$ points directly to it. Camera measurements have 5 mm noise.

_Inputs and actions._ Every 0.1 s, the controller chooses to block, sling, or hold. Its 20 inputs include the incoming puck's position and speed (available after a 50 ms camera delay), hand position and speed, arm state and time remaining, whether the gate is covered, puck counts, whether its own puck is moving, and match time. The score is +1 for each puck sent, −1 for each received, and +5/−5 for a win/loss. Matches last at most 60 s.

The simulation tests whether timing and hand position can help the SO-101 choose when to block, sling, or hold against the scripted opponent. Puck detection has only been tried on still images. TODO: track moving pucks and the opponent's hand, measure the real arm's timing, and test whether match results improve the simulation.

=== Push puzzles

The arm pushes a T-shaped block through harder layouts, then places a second object inside it. It uses delayed, noisy camera estimates to move a rod held in its gripper. We measure final position and angle error. TODO: define how to recreate physical puzzle failures in simulation.

#report-figure("figures/push-puzzles.png", [Top: the four puzzles, L1 seen from above (blue: T; yellow: box; outlines: goals). Bottom: system overview; in training, simulation (dashed) replaces robot and camera.], width: 100%) <fig-5>

Policies are trained with PPO, a reinforcement-learning method, while varying object pose, contact, calibration, and camera errors. TODO: record and recreate hardware failures, then compare training on those failures with random scenes and simulated failures. Current results are from simulation only.

= Experiments

== Tube placement

_Simulation._ In an early test, training on simulated failures increased success from 155/200 with place-v2 to 157/200 with place-v3. For the three-way comparison, we used a separate, slower baseline (policy-slow) and tested all four policies on the same scenes in each column of #link(<table-i>)[Table I].

#report-table([Placement success (%) in simulation with the real-arm view], [
  #table(
    columns: (auto, 1fr, 1fr, 1fr),
    align: (left, center, center, center),
    stroke: none, inset: (x: 2pt, y: 1.5pt),
    table.hline(),
    table.header([Training data], [Random #linebreak() test], [Selected #linebreak() failures], [All #linebreak() failures]),
    table.hline(),
    [Base only], [69.8], [38.5], [57.5],
    [A. Uniform], [71.2], [34.0], [56.0],
    [B. Sim failures], [71.8], [58.5], [66.5],
    [C. Real failures], [61.5], [69.0], [73.0],
    table.hline(),
  )
  The random test uses 400 unseen scenes. The other columns each use 200 new variations of the 15 selected or all 40 hardware failures.
]) <table-i>

C scored 6.5 percentage points above B on variations of all hardware failures, but 10.3 points below B on random scenes. Some test scenes were related to failures used to train C, so these results show performance near familiar failures. The policies also used different numbers of retained demonstrations, which complicates attributing the change to scene selection alone.

_Exploratory follow-up._ We split additional scenes between random samples and variations of 20 hardware failures. In one run, this policy scored 76.5% versus 59.0% for its baseline on failure variations, and 68.75% versus 69.75% on random scenes. The failure set changed between runs, so each policy is compared only with its own baseline.

_Physical trials._ #link(<fig-2>)[Fig. 2] shows an early autonomous placement. Later, policy-slow used camera measurements of wrist markers before grasping and releasing to correct gripper position. On November 25, it placed 4 of 6 plain tubes and missed both marked tubes. After a power cycle shifted the arm's alignment, all 7 attempts failed. These trials show sensitivity to calibration and predate the A/B/C comparison.

_Calibration error._ We replayed 49 logged scenes in simulation with the measured gripper-position error. The base policy succeeded 13 times; A succeeded twice, and B and C four times each. None of the retrained policies matched the base policy under this error.

#report-figure("figures/pick-and-place.png", [First fully automatic real pick-and-place (place-v3). The webcam located the rack and the tube and judged the outcome (cap 0.6 cm from the slot center).], width: 85%) <fig-2>

== Sling puck

_Setup._ Each policy plays 400 matches against the same scripted opponent, using paired random seeds. We report win/loss rates with 95% confidence intervals, average puck difference with a 95% confidence interval, and threats conceded while the arm is away from the gate. The five rules are: _always block_; _greedy sling_ whenever possible; _reload_, which slings only while the opponent reloads (hand more than 1 cm toward center from its band line); _tell_, which also slings during aiming when $abs(h_x)$ \> 6 mm, suggesting a miss; and _oracle reload_, which uses the opponent's true phase. We vary how much the hand reveals the launch position ($tau$), remove hand inputs, and change robot timings. Each run records its settings, version, seed, and git hash.

_Results._ #link(<table-ii>)[Table II] shows why the reload rule struggles: a sling leaves the gate open for 3.1 s, while the opponent reloads in about 0.6 s. Even with the true opponent phase, this rule loses 61% of matches. The tell rule raises wins from 4% to 12%, but covers only one of the roughly 2.5 shots arriving during a sling. Because the first player to run out of pucks loses, matches favor firing quickly: greedy slinging wins most often, and halving the robot's timing makes every rule that slings win all matches. Always block draws at the 60 s limit. In simulation, a hand-based detector labels more than 98% of pull and hold frames as aiming. MuJoCo runs keep all pucks on the board, with speeds below 6 m/s. Forty-nine unit tests cover the board, scoring, timing, and scene.

#report-table([Scripted selectors against the scripted opponent (400 paired matches, τ = 0.8, placeholder timings†)], [
  #table(
    columns: (auto, auto, auto, 1fr, auto),
    align: (left, center, center, center, center),
    stroke: none, inset: (x: 2pt, y: 1.5pt),
    table.hline(),
    table.header([Selector], [Win (%) #linebreak() \[95% CI\]], [Loss #linebreak() (%)], [Sent − received #linebreak() \[95% CI\]], [Conceded #linebreak() while away],),
    table.hline(),
    [always block], [0 \[0, 1\]], [0], [+0.0], [0],
    [greedy sling], [34 \[29, 38\]], [18], [+1.1 \[+0.8, +1.5\]], [20],
    [tell rule], [12 \[9, 16\]], [44], [−1.7 \[−2.1, −1.4\]], [19],
    [reload rule], [4 \[3, 6\]], [64], [−3.3 \[−3.6, −3.0\]], [17],
    [oracle reload∗], [4 \[2, 6\]], [61], [−3.3 \[−3.6, −3.0\]], [17],
    table.hline(),
)
  † Timings of Sec. IV-C; first empty side wins. ∗ Reload rule given the opponent’s true phase (privileged). Win: Wilson interval; puck difference: Student-t interval. “Conceded while away”: threats per match that passed while the arm was away from the gate.
]) <table-ii>

These results use placeholder timings. The tell, reload, and greedy rules won 12%, 4%, and 34% of matches, respectively. Time away from the gate limits the slower strategies. TODO: measure the physical arm's timing and compare these predictions with real matches.

== Push puzzles

Across 1,000 test simulations with combined modeled errors, success was 98.1% for Push-T, 69.8% for the gate puzzle, 91.1% for two-object pushing, and 82.6% for docking. Blocking the side camera view alone reduced Push-T success to 76.4%. TODO: test the error model and policies on the physical arm.

#report-table([Success rate (%) on 1,000 unseen scenes], [
  #table(
    columns: (auto, 1fr, 1fr),
    align: (left, center, center),
    stroke: none, inset: (x: 2pt, y: 1.5pt),
    table.hline(),
    table.header([Puzzle], [No added errors], [All errors†],),
    table.hline(),
    [L0: Push-T], [99.0], [98.1],
    [L1: gate∗], [90.6], [69.8],
    [L2: two objects], [95.5], [91.1],
    [L3: assembly], [90.0], [82.6],
    table.hline(),
    [One error at a time], [L0], [L3 dock],
    table.hline(),
    [Mat height not modeled], [72.1], [75.8],
    [Calibration ≤2° / latency 200–300 ms], [95.1 / 92.2], [78.7 / 83.1],
    [Arm occlusion, side / back-wall camera], [76.4 / 99.1], [65.0 / 96.8],
    table.hline(),
)
  † Calibration ≤1°, backlash ±0.5°, friction 0.2–0.9, latency 0–150 ms. ∗ Trained without hardware errors. L3 dock is the docking skill (97.0% without added errors).
]) <table-iii>

= Conclusion

Training on variations of hardware failures improved simulated placement near those failures, but reduced success on random scenes. A later run that mixed random scenes with failure examples narrowed this gap, though the result is preliminary. Whether either change helps on the physical SO-101 remains unknown. The other simulations point to practical limits: the sling-puck arm leaves the gate open while firing, and camera occlusion harms pushing. Hardware tests can show whether these failures need more training, recalibration, or a change to the setup.

#if sys.inputs.at("format", default: "paged") == "html" {
  bibliography("refs.bib", style: "ieee")
}
