#import "@preview/bamdone-ieeeconf:0.1.4": ieee

#let report-title = [Failure-Guided Sim2Real2Sim on a Low-Cost Manipulator]
#let report-authors = [Yusuf Shaikh, Joshua Purushothaman, Nazia Shehnaz Joynab, and Hammad Omar · The University of Texas at Dallas]
#let report-abstract = [We use real failures to choose training scenes for an SO-101 arm that picks up a lying vial and places it upright in a rack. A scripted expert generates demonstrations in MuJoCo for three training conditions. Scenes are sampled uniformly, around simulated failures, or around hardware failures. In the first round, the selected policy trained on hardware failures placed 73.0% of vials on variants of logged failures, up from 57.5% for the baseline, while its random-scene score fell from 69.8% to 61.5%. After we corrected a replay error, a five-seed comparison found no consistent advantage for the hardware failure mixture. On failure variants it averaged 57.5% versus 59.2% for uniform sampling. The baseline and a retrained policy both placed vials on the physical arm. The trials varied in layout and calibration, leaving the effect of retraining on hardware unresolved.]

#show: if sys.inputs.at("format", default: "paged") == "html" {
  it => {
    html.elem("style")[body { font-family: system-ui, sans-serif; line-height: 1.6; max-width: 1100px; margin: 0 auto; padding: 1.5rem; } img { max-width: 100%; height: auto; } figure { margin: 2rem 0; } table { max-width: 100%; overflow-x: auto; display: block; border-collapse: collapse; } th, td { padding: 0.4rem 0.6rem; border-bottom: 1px solid lightgray; } h2, h3 { line-height: 1.25; margin-top: 2rem; }]
    html.elem("header", attrs: (style: "border-bottom: 1px solid lightgray; margin-bottom: 2rem; padding-bottom: 1rem;"))[
      #html.elem("h1")[#report-title]
      #html.elem("p")[#report-authors]
    ]
    html.elem("section")[*Abstract* #report-abstract]
    it
  }
} else {
  ieee.with(
    title: report-title,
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

#let report-figure(data, caption, alt: "", width: 100%) = figure(
  image(data, width: width, alt: alt), caption: caption, placement: none,
)
#let report-table(caption, body) = figure(
  body, kind: table, supplement: [Table], caption: caption, placement: none,
)

= Introduction

The SO-101 must pick up a 50 mL vial lying on a mat, turn it upright, and release it into a rack. A 30 mm vial body centered in a 45 mm opening has 7.5 mm of clearance on each side. In our hardware trials, the gripper could miss its intended grasp by 10 to 30 mm, and the error changed across the mat. A policy that reliably completes a simulated placement can therefore miss the vial or strike the rack on the physical arm.

We tested whether logged failures could guide the choice of training scenes. We first trained a policy from scripted demonstrations in MuJoCo and deployed it on the SO-101. We then replayed failed trials, varied the layouts that also gave the simulator trouble, and generated new demonstrations. We compared this procedure with uniform scene sampling and with sampling around failures observed in simulation. The same logs let us examine which physical failures the simulator could reproduce and where the arm needed better calibration.

= Related Work

Domain randomization varies visual properties @tobin2017randomization or dynamics @peng2018dynamics during training to improve transfer. SimOpt uses real trajectories to adjust the simulator's parameter distribution @chebotar2019simtoreal. Chang and Padir use measurements from a physical system to refine a model for flexible object manipulation @chang2020sim2real2sim. Our training loop adjusts the distribution of starting layouts. We examine errors in sensing and actuation separately through replay.

Fail2Progress uses real failure logs and Stein variational inference to generate related simulated scenes for mobile manipulation @huang2025fail2progress. We apply the same general idea to vial placement with a fixed tabletop arm. The scene is specified by two planar poses and a slot index, so we can sample around logged layouts using Gaussian perturbations and reject invalid layouts. The training signal comes from successful demonstrations in those scenes.

= Method

== Task and simulator

We use an SO-101 with LeRobot @cadene2024lerobot and a fixed wall camera. A wrist camera stays mounted on the gripper from earlier setup work, but the policy does not use its images. The physical task uses a printed rack measuring 12 × 12 × 7.9 cm with four holes. The arm has five positioning joints and one moving jaw. In MuJoCo @todorov2012mujoco, we model the arm, the camera mount, the mat, the vial, and the rack. The simulated rack uses octagonal openings in place of the round holes. For random layouts we vary the vial position and heading, rack position and yaw, and target hole. We keep the vial center within 26 cm of the base axis, limit rack yaw to ±5°, and place the target hole 22 to 31 cm from the axis. We reject layouts where the vial lies too close to the rack. @fig-placement shows the sequence on hardware.

#report-figure("figures/pick-and-place.png",
  [An autonomous placement on the SO-101. The arm approaches the lying vial, grasps it, carries it upright, and releases it into the target hole.],
  alt: "Four wall camera frames showing the approach, grasp, carry, and final upright vial in the rack.")
<fig-placement>

== Expert demonstrations and policy

We first trained with PPO from a shaped reward. Across ten runs of up to 80 million steps, the best policy placed only 10–12% of 50 validation scenes. The policies learned to grip, lift, and align the vial over the slot, then hovered or parked instead of inserting it. PPO fine-tuning also eroded a cloned policy, from 80% to 46%. We therefore train by behavior cloning alone.

The scripted expert uses inverse kinematics to approach the vial from above, grip it near the cap, raise it clear of the mat, then rotate and carry it to the slot. The expert lowers the vial before opening the jaw. Early trials in simulation showed the wrist camera mount pressing down on the rack during insertion. We chose the wrist orientation that puts the mount above the vial and set the release height to 3 cm above the slot floor. On separate validation sets, camera mount contact fell from 58% to 6% (100 scenes), while placement fell from 77% to 66% (400 scenes). We used the revised policy, called #raw("policy-slow"), as the baseline.

The baseline demonstrations use the simulator state. We add noise to the executed joint increments and record the expert's intended action so the clone sees small deviations from the planned trajectory. We keep only demonstrations that complete the placement. This left roughly 3,600 demonstrations out of 5,000 attempted for the baseline. Each episode runs for up to 840 steps, or 14 seconds at 60 Hz. The observation has 37 values: joint angles and velocities, estimates of the gripper tip and vial pose, the slot position, relative positions, the previous action, and elapsed episode fraction. The episode fraction tells the clone when to resume movement after a pause. The actor drops the six-value previous action, which led an earlier clone to repeat its last action instead of tracking the vial, so the network sees 31 inputs. Two hidden layers of 256 units produce six normalized joint target increments, capped at 0.05 rad per step. We fit the actor with mean squared error on the expert actions for 100 epochs using Adam, with batches of 512 and a learning rate of 0.001.

== Camera observations and gripper correction

On the real arm, camera detections provide the initial vial pose and rack location. Once the jaw readings indicate a grasp, a tracker estimates the held vial pose from a fixed position and orientation relative to the gripper. A vial that slips or sits differently in the jaws can therefore be several millimeters from its estimated position. The main simulation comparisons use a model of the hardware observations. Joint angles are quantized to 12 bits and velocities come from finite differences. We add initial vial position and heading errors with standard deviations of 5 mm and 3°, plus 3 mm slot position error, and use the same type of held-vial tracker.

The hardware runner can preview the placement in simulation to find poses above the grasp and release. At those poses the arm pauses and the wall camera reads a marker board on the wrist (@fig-check). The runner compares the tip inferred from the board with the tip computed from the encoders, then shifts the target to compensate. If the estimated correction exceeds 4 cm, the reading is discarded. In the simulated version of this check, we add 5 mm of Gaussian noise per axis to the camera's tip estimate. The two measurements correct the pose locally. The error can change as the arm descends, and the check does not observe how the vial sits in the jaws.

#report-figure("figures/gripper-check.jpg",
  [Wall camera frame from a December 2 trial. The board on the wrist lets the camera estimate the gripper tip above the vial.],
  alt: "SO-101 arm over a horizontal vial, with a square marker board on the wrist and a yellow rack below.",
  width: 80%)
<fig-check>

== Replaying failures and sampling layouts

We log the camera's scene estimate, target slot, joint readings, and outcome. We distinguish missed grasps, drops, and releases outside the slot. For failure sampling, we use completed trials with a recorded layout. We exclude preview skips, guard stops, interrupted runs, and trials reserved for hardware evaluation.

We reconstruct each layout from the logged vial and rack positions and headings. The policy runs on that scene with ten small perturbations to the *estimated* vial pose (5 mm and 3° standard deviations). If it places the vial in 0–2 runs, we flag a likely policy weakness. With 3–7 placements the case is borderline. With 8–10, we flag a gap between the simulation and the physical trial. These categories describe replay behavior and can change when the replay model changes. @fig-loop shows how the replay results guide the next round.

#report-figure("figures/vial-training-loop.svg",
  [Training from logged failures. We retain both likely policy weaknesses and borderline cases for additional demonstrations.],
  alt: "Train in MuJoCo, test on hardware, and replay each failure ten times. Up to seven placements leads to sampling nearby layouts. Eight or more leads to inspecting the gap.")
<fig-loop>

To make new training layouts, we perturb the *scene itself*. We add zero mean Gaussian offsets to the vial position and yaw (10 mm per horizontal axis and 10°) and the rack position and yaw (5 mm and 2°). We keep the same target hole and reject layouts outside the workspace or too close to the rack. The expert attempts each resulting scene, and successful trajectories join the original demonstration set. We train each new network from a fresh initialization on the pooled data.

= Experiments

== Evaluation

The metric is the fraction of attempts that end in placement. In simulation, a placement requires the vial to be released with its axis pointing upward (vertical component at least 0.9), its center within 15 mm of the target in the horizontal plane, and its bottom at least 30 mm below the rack top. The vial must move slower than 5 cm/s, and the target slot must move less than 10 mm. On hardware, the wall camera looks for a standing vial with its cap within 25 mm of the target center after the arm moves aside. The operator can confirm or override the camera's verdict.

All policies within a simulation comparison run on the same layouts. The main test uses 400 random layouts from seeds excluded from training and validation. Tests near failures use 200 new perturbations of logged layouts. These perturbations differ from the training draws, but some come from the same physical attempts. This measures performance near known failures. A separate replay test runs logged layouts in simulation with a fitted error in the arm's estimated tip position.

== First two training rounds

Each training condition attempted 1,500 extra demonstrations. In round 1, A sampled random scenes, B sampled around 125 failures from 400 simulated baseline trials, and C sampled around hardware failures. Of 49 completed hardware attempts, 40 failed. Replay classified five as likely policy weaknesses, ten as borderline, and 25 as gaps. C used the 15 weaknesses and borderline cases. A, B, and C retained 1,041, 538, and 899 additional demonstrations, respectively. The budget matched the number of attempted scenes and training epochs. Dataset sizes and the number of optimizer updates differed.

Each condition trained three networks. A selected its policy using random validation layouts. B and C gave equal weight to random layouts and new variations of their own source failures. @tbl-r1 compares the selected networks. C improved by 15.5 percentage points over the baseline on variations of all 40 hardware failures and lost about eight points on random layouts. B also gained nine points on the hardware failure variants. On variants of its own simulated failures, B gained only 2.5 points over the baseline (40.5% versus 38.0%). Its low demonstration retention rate shows that the scripted expert also struggled in those layouts.

#report-table([Round 1 simulated placement success (%). Each condition shows its selected policy.],
  table(
    columns: (auto, 1fr, 1fr, 1fr), align: (left, center, center, center),
    stroke: none, inset: (x: 3pt, y: 3pt),
    table.hline(),
    table.header([Training data], [Random #linebreak() (400)], [Selected #linebreak() failures (200)], [All hardware #linebreak() failures (200)]),
    table.hline(),
    [Baseline], [69.8], [38.5], [57.5],
    [A. Uniform], [71.2], [34.0], [56.0],
    [B. Simulated failures], [71.8], [58.5], [66.5],
    [C. Hardware failures], [61.5], [69.0], [73.0],
    table.hline(),
  ),
) <tbl-r1>

In round 2, B and C used equal numbers of random scenes and failure variants among the extra attempts. The selected C policy, called #raw("policy-C-r2"), placed 68.8% on the random test and 76.5% on variants of the expanded set of 57 hardware failures. On that same comparison the baseline placed 69.8% and 59.0%, respectively. The failure set and sampling mixture had both changed since round 1, so this comparison cannot isolate the effect of mixing.

== Corrected replays and five training seeds

The initial round 2 replays applied the physical gripper corrections to an ideal simulated arm. Without a tip error for the correction to cancel, this moved the simulated grasp or release away from its target. After we removed those shifts from the ideal-arm replays, all five completed December 2 failures moved from likely weaknesses to simulation gaps. Across the expanded set of 85 completed attempts there were 23 placements, 40 gaps, 18 borderline cases, and four likely policy weaknesses.

We trained five policies per condition and kept every score. A used uniform scenes. B mixed random scenes with variants of its earlier simulated failures. C mixed random scenes with variants of the 22 weaknesses and borderline cases identified by the corrected replay. Each condition held its demonstrations fixed across the five seeds. On random layouts, A, B, and C averaged 68.1%, 66.7%, and 63.9%. On variants of the 22 hardware failures, A averaged 59.2% and C 57.5%, with standard deviations across seeds of 8.6 and 13.2 percentage points. C ranged from 44.5% to 79.0% on these variants (@fig-seeds).

#report-figure("figures/placement-by-seed.svg",
  [Five trained policies per condition. Each dot is one seed and the number at right is the mean. The dashed line is the baseline. Sim. mix and Real mix combine uniform scenes with simulated and hardware failure variants, respectively. All panels show simulation results.],
  alt: "Three dot plots comparing five training seeds per condition. The uniform condition averages 59.2 percent on variants of hardware failures and the hardware failure mixture averages 57.5 percent.")
<fig-seeds>

In the first round's replay with the fitted tip error, the baseline placed 13 of 49 logged scenes and the retrained policies placed two to four each. The five-seed comparison added the simulated gripper check and used 85 logged layouts. The baseline placed 50.6%, and the retrained conditions averaged 37.9% to 42.6%. Each comparison uses a single replay setup. Taken together, the replay tests give little reason to expect scene sampling alone to overcome the measured tip error.

The team reran C with five seeds after the December 7 session. None of the new failures qualified for training under the replay rule, so the run used the same 22 source layouts. On 97 logged layouts with the fitted error and simulated check, the new policies reached 26.8–54.6% and the deployed round 2 policy reached 56.7%. The arm continued to use the round 2 policy.

== Physical trials

On November 25, the baseline placed four of six plain vials and zero of two marked vials. After a servo bus fault and a power cycle, it placed none of the subsequent seven. The reported sideways correction at the grasp shifted from roughly 1 cm to as much as 3.6 cm. The parked arm also pointed in a different direction in the camera images. This made the arm's alignment a more plausible explanation than a change in the camera's pose.

@tbl-hw shows the later deployments. December 3 was the only day both policies ran. Their vial poses and trial order were not matched. On one evaluation layout, the baseline missed the grasp and the round 2 policy placed, but the measured vial heading differed by 27° between attempts. On another, the baseline's preview rejected the layout and the round 2 policy missed on the arm. These cases illustrate why the completed trials alone cannot rank the policies.

#report-table([December hardware trials with the gripper check enabled.],
  table(
    columns: (auto, 1fr, auto), align: (left, left, center),
    stroke: none, inset: (x: 4pt, y: 3pt),
    table.hline(),
    table.header([Date], [Policy and setup], [Placed / run]),
    table.hline(),
    [Dec. 3], [Baseline], [5 / 10],
    [Dec. 3], [Round 2 C], [5 / 9],
    [Dec. 7], [Round 2 C, pan offset −6.4°], [2 / 4],
    [Dec. 7], [Round 2 C, pan offset −12.2°], [6 / 8],
    [Dec. 8], [Round 2 C, demo], [0 / 1],
    [Dec. 10], [Round 2 C, demo], [4 / 11],
    table.hline(),
  ),
) <tbl-hw>

The denominators count completed first attempts. They exclude retries, preview skips, guard stops, and equipment interruptions. On December 7 the sideways correction at the grasp jumped to about 5 cm. Refitting the shoulder pan offset moved it by 12.2°, close to one 14.4° spline tooth, so the pan servo horn had most likely slipped. With half of that correction (−6.4°) the arm still sat 2.5–3 cm off and placed two of four. After the full correction, the same round 2 policy placed six of eight vials. All four failures from that day still placed in at least eight of ten nearby replays. One vial was grasped close to the cap, leaving its lower end too low to clear the rack on the planned path. The tracker assumed the nominal grip and did not account for that shift. The later demo sessions had successful previews for the completed runs, yet the arm still missed grasps.

== Diagnosing the remaining gap

An early simulation ablation used 200 common validation layouts to test an earlier policy's observation model. With true state it placed 85%. With 12-bit joint readings alone it placed 84.5%. Holding the vial estimate at the offset measured when the grasp first registered cut placement to 60.5%, because the vial moved as the jaw settled. Using a fixed in-hand model recovered 86.5% with perfect detections. Adding vial pose error reduced that score to 71%, and combining all modeled observation errors brought it to 67%. This led us to keep the fixed in-hand model and focus on the accuracy of the initial pose estimate.

The gripper check helped in a separate replay comparison on 79 logged layouts with the fitted tip error. Adding the check raised the baseline from 21.5% to 49.4% and the round 2 policy from 20.3% to 55.7%. On random layouts in the same comparison, the increases were smaller (15.5% to 17.5% and 23.0% to 29.0%). These replays suggest that local corrections can help in the workspace used for the physical trials. They also show how much the apparent benefit depends on the layouts under test.

The real control loop ran at about 50–60 Hz. Logs from 44 episodes showed that the joints took one to three steps to start responding and closed 14–32% of the remaining target gap per step. The ideal simulator reached the target in one step. Adding joint lag and dead time did little to identify which trials would fail. With a fitted tip error, the ideal servo replay agreed on 33 of 49 outcomes and the dead time model on 35. The latter reproduced only one of nine real successes. With failures making up 40 of 49 trials, overall agreement was a poor diagnostic.

Putting a measured camera bias into the replay made 17 of 26 real grasp failures fail at the grasp stage in simulation, up from three. It also caused eight of the nine real successes to fail. Touch measurements near opposite mat corners differed by about 2.5 cm sideways. A constant correction can shift the dominant failure from release to grasp without explaining which positions are difficult. Future replays need measurements across the workspace and at both wrist orientations used for grasp and release.

== Other directions

We also tried several other directions, none of which reached a controlled comparison. A SmolVLA model fine-tuned on 50 teleoperated demonstrations placed two of two vials on November 19. It maps pixels to raw joint readings, so it does not depend on our arm calibration. A language model controller shown one demonstration placed one of six vials. Reading the wrist board continuously during motion grasped once in five attempts, because the cloned policy could not follow a target that changed mid-run. Training with the fitted tip error and cloning a re-planning expert both failed to beat #raw("policy-slow") in simulation. Two further tasks stayed largely in simulation. A Push-T policy was trained with PPO under modeled errors but never ran on the arm. A sling puck policy shot pucks through the divider gap on the arm, but rarely: the simulated band held the puck more firmly than the real one, and the detector mistook the gripper for the puck.

= Discussion and Conclusion

In this task, a selected policy trained around real failures improved on nearby layouts in simulation. The advantage did not hold across five training seeds after the replay was corrected. The source of the additional scenes was only one factor. The expert completed fewer demonstrations on some layouts, the original dataset remained the bulk of the training data, and the failure tests included variations of the same logged cases used to guide training. To measure generalization to new failures, we would collect a later set of failures for testing and match the number of retained demonstrations across conditions.

The replay was most useful as a diagnostic. Most real failures placed in simulation, which pointed to the arm rather than the policy: the tip error measured by the gripper check and the slipped pan horn. Correcting them, not retraining, preceded our best hardware session.

The SO-101 placed vials autonomously with both the baseline and the round 2 policy. The hardware trials leave their relative performance open because layouts, calibration, and trial selection changed. A direct comparison would repeat marked layouts with both policies in randomized order under one calibration, and record preview skips alongside placements and failures. The same trials could test whether measuring the gripper closer to the mat and the rack improves placement with either policy.

The project changed in several ways from our proposal. The proposal planned planar pushing of six objects, chosen to keep the gripper out of the critical path. Our pick-and-place pipeline reached the arm first, while the pushing work did not reach hardware in time, so the study uses vial placement and its grasp-dependent failures. Placement is pass or fail at the slot, so we report placement rates instead of the proposed continuous pose error. With 15 to 22 source failures per round, we perturbed each logged layout instead of fitting a density model, and we adapted only vial pose, rack pose, and target hole rather than object identity, approach direction, and clutter. We ran two training rounds and a five-seed comparison, not three full cycles. The planned 60 interleaved hardware trials per condition did not happen: calibration repairs used much of the lab time, so the A, B, and C comparison is in simulation only. As proposed, we did not adapt dynamics from failures, and studied the measured tip error separately through replay.

The project repository contains the #link("https://github.com/CS6341-Robotics-Group5/so101-rl/tree/21cfab674cfeb9e6313e5510cfaa622583630903/lift_and_place/failure_loop/results")[first two rounds], the #link("https://github.com/CS6341-Robotics-Group5/so101-rl/blob/e68cb3fbf5bbdb0e1ba521db8af417257c31260a/lift_and_place/failure_loop/results/compare_20261204-000852.json")[five-seed results by scene], and the #link("https://github.com/CS6341-Robotics-Group5/so101-rl/blob/e68cb3fbf5bbdb0e1ba521db8af417257c31260a/docs/real-ledger.md")[hardware trial ledger].

#if sys.inputs.at("format", default: "paged") == "html" {
  bibliography("refs.bib", style: "ieee")
}
