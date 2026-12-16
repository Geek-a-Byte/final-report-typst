#import "@preview/bamdone-ieeeconf:0.1.4": ieee

#let report-title = [Failure-Guided Sim2Real2Sim on a Low-Cost Manipulator]
#let report-authors = [Yusuf Shaikh, Joshua Purushothaman, Hammad Omar, and Nazia Shehnaz Joynab · The University of Texas at Dallas]
#let report-abstract = [Policies trained in simulation often fail on low-cost physical arms, and real trials are too few to correct them by trial and error. This report tests whether logged hardware failures can choose the training scenes for an SO-101 arm that picks up a lying vial and places it upright in a rack. A scripted expert generates demonstrations in MuJoCo for three training conditions. Extra scenes are sampled at random, around simulated failures, or around hardware failures. In the first round, the selected policy trained on hardware failures placed 73.0% of vials on variants of logged failures, up from 57.5% for the baseline, while its random-scene score fell from 69.8% to 61.5%. After we corrected a replay error, a five-seed comparison found no consistent advantage for the hardware failure mixture. On variants of the failures selected by the corrected replay, it averaged 57.5% versus 59.2% for random scenes. The baseline and a retrained policy both placed vials on the physical arm. The trials varied in layout and calibration, leaving the effect of retraining on hardware unresolved.]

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
      (given: "Hammad", surname: "Omar", email: [Hammad.Omar], affiliation: 1,),
      (given: "Nazia Shehnaz", surname: "Joynab", email: [Nazia.Joynab], affiliation: 1,),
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

#let report-figure(data, caption, alt: "", width: 100%, placement: auto) = figure(
  image(data, width: width, alt: alt), caption: caption, placement: placement,
)
#let report-table(caption, body, placement: auto) = figure(
  body, kind: table, supplement: [Table], caption: caption, placement: placement,
)

= Introduction

Policies trained in simulation often fail when they run on a physical robot. A simulator cannot model every error in sensing, actuation, and calibration, and these errors are largest on low-cost arms. Physical trials are slow and each one must be reset by hand, so a small team can collect only a limited number of them. The main problem in this project is how to use these few real failures well. Some failures show scenes that the policy has not learned, and more training data can help. Others come from the hardware, and no amount of simulated training can fix them.

We study this problem on a vial placement task. The SO-101 must pick up a 50 mL vial lying on a mat, turn it upright, and release it into a rack. A 30 mm vial body centered in a 45 mm opening has 7.5 mm of clearance on each side. In our hardware trials, the gripper could miss its intended grasp by 10 to 36 mm, and the error changed across the mat. A policy that reliably completes a simulated placement can therefore miss the vial or strike the rack on the physical arm.

We tested whether logged failures could guide the choice of training scenes. We first trained a policy from scripted demonstrations in MuJoCo and deployed it on the SO-101. We then replayed failed trials, varied the layouts that also gave the simulator trouble, and generated new demonstrations. We compared this procedure with random scene sampling and with sampling around failures observed in simulation. The same logs let us examine which physical failures the simulator could reproduce and where the arm needed better calibration. Our code, data, and trial logs are available at #link("https://github.com/CS6341-Robotics-Group5/so101-rl")[`github.com/CS6341-Robotics-Group5/so101-rl`].

= Related Work

A common way to cross the gap between simulation and reality is to train on many versions of the simulator. Tobin et al. randomize textures, lighting, and camera placement so that an object detector trained only on rendered images works on real camera images @tobin2017randomization. Peng et al. randomize masses, friction, damping, and control latency, and a pushing policy trained this way transfers to a real arm without further training @peng2018dynamics. Uniform randomization can waste training on easy variations. Active domain randomization learns to sample the variations where the current policy differs most from its behavior in a reference environment @mehta2019active. Our sampling around failures has the same goal of focusing on difficult cases, but it uses failures observed on the physical robot to choose them.

Another approach adapts the simulator itself using real data. SimOpt runs a policy on the real robot and adjusts the distribution of simulator parameters so that simulated trajectories match the real ones. It was demonstrated on peg insertion with a swinging peg and on opening a drawer @chebotar2019simtoreal. Chang and Padir follow a similar Sim2Real2Sim cycle: they start from a rough model, test on hardware, and identify the physical parameters of a flexible cable for a plug insertion task @chang2020sim2real2sim. These methods change the physics of the simulator. We keep the physics fixed and change the distribution of starting layouts. We use replay to separate the errors that the simulator cannot reproduce, which we then examine as sensing or actuation problems.

Other work learns directly from real failures. Fail2Progress refines skill models for long-horizon mobile manipulation after real failures @huang2025fail2progress. A single failure gives too little data, so it uses Stein variational inference to generate many simulated environments that resemble the failure, and it trains on data collected in them. We apply the same general idea to vial placement with a fixed tabletop arm. Our scene is specified by two planar poses and a slot index, so simple Gaussian perturbations around a logged layout, with invalid layouts rejected, are enough to generate related scenes.

Our policy comes from imitation learning. Behavior cloning trains a policy to reproduce expert actions with supervised learning. Recent methods model expert behavior with several possible actions for one observation, through energy-based models @florence2021implicit or diffusion models @chi2023diffusion. We use a small network trained with mean squared error, because our scripted expert gives one action for each state and can label any sampled scene. This makes the choice of training scenes the main variable in our experiments.

= Method

== Task and simulator

We use an SO-101 with LeRobot @cadene2024lerobot and a fixed wall camera. A wrist camera stays mounted on the gripper from earlier setup work, but the policy does not use its images. The physical task uses a printed rack measuring 12 × 12 × 7.9 cm with four holes. The arm has five positioning joints and one moving jaw. In MuJoCo @todorov2012mujoco, we model the arm, the wrist camera mount, the mat, the vial, and the rack. The simulated rack uses octagonal openings in place of the round holes. For random layouts we vary the vial position and heading, rack position and yaw, and target hole. We keep the vial center within 26 cm of the base axis, limit rack yaw to ±5°, and place the target hole 22 to 31 cm from the axis. We reject layouts where the vial lies too close to the rack. @fig-placement shows the sequence on hardware.

#report-figure("figures/pick-and-place.png",
  [An autonomous placement on the SO-101. The arm approaches the lying vial, grasps it, carries it upright, and releases it into the target hole.],
  alt: "Four wall camera frames showing the approach, grasp, carry, and final upright vial in the rack.",
  width: 88%)
<fig-placement>

== Expert demonstrations and policy

We first trained with PPO @schulman2017ppo from a shaped reward. Across ten runs of up to 80 million steps, the best policy placed only 10–12% of 50 validation scenes. The policies learned to grip, lift, and align the vial over the slot, then hovered or parked instead of inserting it. PPO fine-tuning also reduced a cloned policy from 80% to 46%. We therefore train the policy by behavior cloning from a scripted expert.

The scripted expert uses inverse kinematics to approach the vial from above, grip it near the cap, raise it clear of the mat, then rotate and carry it to the slot. The expert lowers the vial before opening the jaw. Early trials in simulation showed the wrist camera mount pressing down on the rack during insertion. We chose the wrist orientation that puts the mount above the vial and set the release height to 3 cm above the slot floor. On separate validation sets, camera mount contact fell from 58% to 6% (100 scenes), while placement fell from 77% to 66% (400 scenes). We used the revised policy, called #raw("policy-slow"), as the baseline.

The baseline demonstrations use the simulator state. We add noise to the executed joint increments and record the expert's intended action so the clone sees small deviations from the planned trajectory. We keep only demonstrations that complete the placement. This left roughly 3,600 demonstrations out of 5,000 attempted for the baseline. Each episode runs for up to 840 steps, or 14 seconds at 60 Hz. The observation has 37 values: joint angles and velocities, estimates of the gripper tip and vial pose, the slot position, relative positions, the previous action, and elapsed episode fraction. The episode fraction tells the clone when to resume movement after a pause. The actor drops the six-value previous action, which led an earlier clone to repeat its last action instead of tracking the vial, so the network sees 31 inputs. Two hidden layers of 256 units produce six normalized joint target increments, capped at 0.05 rad per step. We fit the actor with mean squared error on the expert actions for 100 epochs using Adam, with batches of 512 and a learning rate of 0.001.

== Camera observations and gripper correction

On the real arm, camera detections provide the initial vial pose and rack location. Once the jaw readings indicate a grasp, a tracker estimates the held vial pose from a fixed position and orientation relative to the gripper. A vial that slips or sits differently in the jaws can therefore be several millimeters from its estimated position. The main simulation comparisons use a model of the hardware observations. Joint angles are quantized to 12 bits and velocities come from finite differences. We add initial vial position and heading errors with standard deviations of 5 mm and 3°, plus 3 mm slot position error, and use the same type of held-vial tracker.

#report-figure("figures/gripper-check.jpg",
  [Wall camera frame from a hardware trial. The board on the wrist lets the camera estimate the gripper tip above the vial.],
  alt: "SO-101 arm over a horizontal vial, with a square marker board on the wrist and a yellow rack below.",
  width: 90%)
<fig-check>

#report-figure("figures/sim-gripper-check.jpg",
  [The gripper check in MuJoCo. A board beside the base gives the wall camera its own pose, and the wrist board gives the gripper pose. B is the tip computed from the joint readings, S is the tip seen by the camera, and the target T moves to T′ = T + (B − S). The error is drawn at 1.6 times its real size.],
  alt: "Rendered SO-101 arm over a lying vial, with lines from the wall camera to a marker board on the wrist and a marker board beside the base, and points B, S, T, and T prime near the gripper.",
  width: 80%)
<fig-sim-check>

Before the grasp and the release, the runner checks the gripper position with the camera (@fig-check). A simulated preview of the placement can find these poses. The arm pauses with its jaws nearly closed 4.5 cm above the grasp and 2.5 cm above the release, as computed from the joint readings. At these stops, the real tip was typically about 1.7 cm lower than the joint readings indicated. The wall camera reads a marker board on the wrist, and a second board beside the base gives the camera its own pose. The camera solves PnP on the detected marker corners to find each board pose. The runner compares the tip inferred from the board with the tip computed from the joint readings, then shifts the target to compensate. If the estimated correction exceeds 4 cm, the reading is discarded. In the simulated version of this check (@fig-sim-check), we add 5 mm of Gaussian noise per axis to the camera's tip estimate. The checks at the two stops correct the pose only near those stops. The error can change as the arm descends, and the check does not observe how the vial sits in the jaws. We took the idea of attaching ArUco markers @garridojurado2014markers to the arm from Fiducial Exoskeletons, which mounts a marker on each link of a low-cost arm and estimates the arm state from a single camera image @smith2026fidex.

== Replaying failures and sampling layouts

We log the camera's scene estimate, target slot, joint readings, and outcome. We distinguish missed grasps, drops, and releases outside the slot. For failure sampling, we use completed trials with a recorded layout. We exclude preview skips, guard stops, interrupted runs, and trials reserved for hardware evaluation.

We reconstruct each layout from the logged vial and rack positions and headings. The policy runs on that scene with ten small perturbations to the *estimated* vial pose (5 mm and 3° standard deviations). If it places the vial in 0–2 runs, we flag a likely policy weakness. With 3–7 placements the case is borderline. With 8–10, we flag a gap between the simulation and the physical trial. These categories describe replay behavior and can change when the replay model changes. @fig-loop shows how the replay results guide the next round.

#report-figure("figures/vial-training-loop.svg",
  [Training from logged failures. Each failed hardware trial is replayed ten times in simulation. Likely policy weaknesses (0–2 placements) and borderline cases (3–7) seed new layouts for expert demonstrations. Simulation gaps (8–10) point to the hardware or the replay model.],
  alt: "Two lanes. Hardware: run on the SO-101, log the trial, inspect the gap. Simulation: failed trials are replayed ten times; zero to seven placements lead to sampling nearby layouts, expert demonstrations, and a retrained policy that is deployed again; eight to ten placements lead to inspecting the gap on hardware, followed by new trials.")
<fig-loop>

To make new training layouts, we perturb the *scene itself*. We add zero mean Gaussian offsets to the vial position and yaw (10 mm per horizontal axis and 10°) and the rack position and yaw (5 mm and 2°). We keep the same target hole and reject layouts outside the workspace or too close to the rack. The expert attempts each resulting scene, and successful trajectories join the original demonstration set. We train each new network from a fresh initialization on the pooled data.

= Experiments

== Evaluation

The metric is the fraction of attempts that end in placement. In simulation, a placement requires the vial to be released with its axis pointing upward (vertical component at least 0.9), its center within 15 mm of the target in the horizontal plane, and its bottom at least 30 mm below the rack top. The vial must move slower than 5 cm/s, and the target slot must move less than 10 mm. On hardware, the wall camera looks for a standing vial with its cap within 25 mm of the target center after the arm moves aside. The operator can confirm or override the camera's verdict.

All policies within a simulation comparison run on the same layouts. The main test uses 400 random layouts from seeds excluded from training and validation. Tests near failures use 200 new perturbations of logged layouts. These perturbations differ from the training draws, but some come from the same physical attempts. This measures performance near known failures. A separate replay test runs logged layouts in simulation with a fitted error in the arm's estimated tip position.

== First two training rounds

#report-table([Round 1 simulated placement success (%). Each condition shows its selected policy.],
  table(
    columns: (auto, 1fr, 1fr, 1fr), align: (left, center, center, center),
    stroke: none, inset: (x: 3pt, y: 3pt),
    table.hline(),
    table.header([Training data], [Random #linebreak() (400)], [Failures C #linebreak() trained on (200)], [All hardware #linebreak() failures (200)]),
    table.hline(),
    [Baseline], [69.8], [38.5], [57.5],
    [A Random], [71.2], [34.0], [56.0],
    [B Sim failures], [71.8], [58.5], [66.5],
    [C Real failures], [61.5], [69.0], [73.0],
    table.hline(),
  ),
) <tbl-r1>

Three conditions (@tbl-r1) add 1,500 attempted demonstrations to the baseline data and differ only in the extra scenes. *A Random* uses random scenes. *B Sim failures* uses variants of scenes where the baseline failed in simulation. *C Real failures*, the Sim2Real2Sim idea of this project, uses variants of scenes where a deployed policy failed on the physical arm. In round 1, B used 125 failures from 400 simulated baseline trials. Of 49 completed hardware attempts, 40 failed. Replay classified five as likely policy weaknesses, ten as borderline, and 25 as gaps. C used the 15 weaknesses and borderline cases. A, B, and C retained 1,041, 538, and 899 additional demonstrations, respectively. The budget matched the number of attempted scenes and training epochs. Dataset sizes and the number of optimizer updates differed.

Each condition trained three networks. A selected its policy using random validation layouts. B and C gave equal weight to random layouts and new variations of their own source failures. @tbl-r1 compares the selected networks. C improved by 15.5 percentage points over the baseline on variations of all 40 hardware failures and lost about eight points on random layouts. B also gained nine points on the hardware failure variants. On variants of its own simulated failures, B gained only 2.5 points over the baseline (40.5% versus 38.0%). Its low demonstration retention rate shows that the scripted expert also struggled in those layouts.

In round 2, B and C used equal numbers of random scenes and failure variants among the extra attempts. C trained on variants of 20 hardware failures that the replay at that time labeled as weaknesses or borderline cases. The next subsection shows that some of these labels were wrong. The selected C policy, called #box(raw("policy-C-r2")), placed 68.8% on the random test and 76.5% on variants of the expanded set of 57 hardware failures. On that same comparison the baseline placed 69.8% and 59.0%, respectively. The failure set and sampling mixture had both changed since round 1, so this comparison cannot isolate the effect of mixing.

== Corrected replays and five training seeds

The initial round 2 replays applied the physical gripper corrections to an ideal simulated arm. Without a tip error for the correction to cancel, this moved the simulated grasp or release away from its target. After we removed those shifts from the ideal-arm replays, all five completed failures from the most recent session at that time moved from likely weaknesses to simulation gaps. Across the expanded set of 85 completed attempts there were 23 placements, 40 gaps, 18 borderline cases, and four likely policy weaknesses.

We trained five policies per condition and kept every score. A used random scenes. B mixed random scenes with variants of its earlier simulated failures. C mixed random scenes with variants of the 22 weaknesses and borderline cases identified by the corrected replay. Each condition held its demonstrations fixed across the five seeds. On random layouts, A, B, and C averaged 68.1%, 66.7%, and 63.9%. On variants of the 22 hardware failures, A averaged 59.2% and C 57.5%, with standard deviations across seeds of 8.6 and 13.2 percentage points. C ranged from 44.5% to 79.0% on these variants (@fig-seeds).

#report-figure("figures/placement-by-seed.svg",
  [Five trained policies per condition. Each dot is one seed and the number at right is the mean. The dashed line is the baseline. B and C combine random scenes with variants of simulated and hardware failures, respectively. All panels show simulation results.],
  alt: "Three dot plots comparing five training seeds per condition. On variants of C's 22 source failures, condition A Random averages 59.2 percent and condition C Real failures averages 57.5 percent.")
<fig-seeds>

In the first round's replay with the fitted tip error, the baseline placed 13 of 49 logged scenes and the retrained policies placed two to four each. The five-seed comparison added the simulated gripper check and used 85 logged layouts. The baseline placed 50.6%, and the retrained conditions averaged 37.9% to 42.6%. Each comparison uses a single replay setup. Taken together, the replay tests give little reason to expect scene sampling alone to overcome the measured tip error.

We reran C with five seeds after session 2 in @tbl-hw. None of the new failures qualified for training under the replay rule, so the run used the same 22 source layouts. On 97 logged layouts with the fitted error and simulated check, the new policies reached 26.8–54.6% and the deployed round 2 policy reached 56.7%. The arm continued to use the round 2 policy.

== Physical trials

In an earlier session, before the trials in @tbl-hw, the baseline placed four of six plain vials and zero of two vials with a marker strip on the cap. After a servo bus fault and a power cycle, it placed none of the subsequent seven. The reported sideways correction at the grasp shifted from roughly 1 cm to as much as 3.6 cm. The parked arm also pointed in a different direction in the camera images. This made the arm's alignment a more plausible explanation than a change in the camera's pose.

@tbl-hw shows the later deployments. Session 1 was the only session in which both policies ran. Their vial poses and trial order were not matched. On one evaluation layout, the baseline missed the grasp and the round 2 policy placed, but the measured vial heading differed by 27° between attempts. On another, the baseline's preview rejected the layout and the round 2 policy missed on the arm. These cases illustrate why the completed trials alone cannot rank the policies.

#report-table([Later hardware trials with the gripper check enabled.],
  table(
    columns: (auto, 1fr, auto), align: (left, left, center),
    stroke: none, inset: (x: 4pt, y: 3pt),
    table.hline(),
    table.header([Session], [Policy and setup], [Placed / run]),
    table.hline(),
    [1], [Baseline], [5 / 10],
    [1], [Round 2 C], [5 / 9],
    [2], [Round 2 C, pan corrected by 6.4°], [2 / 4],
    [2], [Round 2 C, pan corrected by 12.2°], [6 / 8],
    [3], [Round 2 C, demo], [0 / 1],
    [4], [Round 2 C, demo], [4 / 11],
    table.hline(),
  ),
) <tbl-hw>

The denominators count completed first attempts. They exclude retries, preview skips, guard stops, and equipment interruptions. In session 2, the sideways correction at the grasp jumped to about 5 cm. Refitting the shoulder pan offset moved it by 12.2°, close to one 14.4° spline tooth, so the pan servo horn had most likely slipped. With about half of that correction (6.4°), the arm still sat 2.5–3 cm off and placed two of four. After the full correction, the same round 2 policy placed six of eight vials. All four failures from that session still placed in at least eight of ten nearby replays. One vial was grasped close to the cap, leaving its lower end too low to clear the rack on the planned path. The tracker assumed the nominal grip and did not account for that shift. The later demo sessions had successful previews for the completed runs, yet the arm still missed grasps.

== Diagnosing the remaining gap

An early simulation ablation used 200 common validation layouts to test an earlier policy's observation model. With true state it placed 85%. With 12-bit joint readings alone it placed 84.5%. Holding the vial estimate at the offset measured when the grasp first registered cut placement to 60.5%, because the vial moved as the jaw settled. Using a fixed in-hand model recovered 86.5% with perfect detections. Adding vial pose error reduced that score to 71%, and combining all modeled observation errors brought it to 67%. This led us to keep the fixed in-hand model and focus on the accuracy of the initial pose estimate.

The gripper check helped in a separate replay comparison on 79 logged layouts with the fitted tip error. Adding the check raised the baseline from 21.5% to 49.4% and the round 2 policy from 20.3% to 55.7%. On random layouts in the same comparison, the increases were smaller (15.5% to 17.5% and 23.0% to 29.0%). These replays suggest that local corrections can help in the workspace used for the physical trials. They also show how much the apparent benefit depends on the layouts under test.

The real control loop ran at about 50–60 Hz. Logs from 44 episodes showed that the joints took one to three steps to start responding and closed 14–32% of the remaining distance to the target per step. The ideal simulator reached the target in one step. Adding joint lag and dead time did little to identify which trials would fail. With a fitted tip error, the ideal servo replay agreed on 33 of 49 outcomes and the dead time model on 35. The latter reproduced only one of nine real successes. With failures making up 40 of 49 trials, overall agreement was a poor diagnostic.

Putting a measured camera bias into the replay made 17 of 26 real grasp failures fail at the grasp stage in simulation, up from three. It also caused eight of the nine real successes to fail. Touch measurements near opposite mat corners differed by about 2.5 cm sideways. A constant correction can shift the dominant failure from release to grasp without explaining which positions are difficult. Future replays need measurements across the workspace and at both wrist orientations used for grasp and release.

== Other directions

We also tried several other directions, none of which reached a controlled comparison. A SmolVLA model fine-tuned on 50 teleoperated demonstrations placed two of two vials. It maps pixels to raw joint readings, so it does not depend on our arm calibration. A language model controller shown one demonstration placed one of six vials. Reading the wrist board continuously during motion grasped once in five attempts, because the cloned policy could not follow a target that changed mid-run. Training with the fitted tip error and cloning a re-planning expert both failed to beat #raw("policy-slow") in simulation. Two further tasks stayed largely in simulation. A Push-T policy was trained with PPO under modeled errors but never ran on the arm. A sling puck policy shot pucks through the divider gap on the arm, but rarely: the simulated band held the puck more firmly than the real one, and the detector mistook the gripper for the puck.

= Discussion and Conclusion

We built a complete Sim2Real2Sim loop on a low-cost arm. A policy cloned from a scripted expert placed vials on the SO-101, each completed hardware trial was logged and replayed in MuJoCo, and the replays chose new training layouts. Three lessons follow from this work.

First, gains near failures must be measured across seeds. A single selected policy trained around hardware failures gained 15.5 points on nearby layouts. With five seeds per condition, the advantage over random scenes disappeared, and the spread between seeds was larger than the differences between conditions. The added scenes were also a small part of the training data, and the expert itself completed fewer demonstrations in difficult layouts. This limits what scene selection alone can change.

Second, replay proved most valuable as a diagnostic. After the replay correction, 40 of the 62 failed attempts placed in at least eight of ten replays. Most hardware failures therefore came from the arm and its sensing, not from the policy. This moved the effort toward arm accuracy: a fitted tip error, the gripper check, and a corrected pan calibration. On logged layouts, the gripper check more than doubled simulated placement, while retraining gave no consistent gain.

Finally, physical comparisons need controlled trials. Both the baseline and the retrained policy placed vials autonomously, but layouts, calibration, and trial selection changed between sessions. A fair test would repeat the same layouts with both policies in randomized order under one calibration, and record preview skips alongside placements and failures. The same trials could test whether measuring the gripper closer to the mat and the rack improves placement. A test of generalization would use failures collected after training and match the number of retained demonstrations across conditions. A map of the tip error across the workspace would let the simulator reproduce more of the hardware failures, so that the loop could train on them.

The project changed in several ways from our proposal. The proposal planned planar pushing of six objects, chosen to keep the gripper out of the critical path. We ran out of time to carry the pushing and sling puck tasks through the loop, so the study uses vial placement and its grasp-dependent failures. Placement is pass or fail at the slot, so we report placement rates instead of the proposed continuous pose error. With 15 to 22 source failures per round, we perturbed each logged layout instead of fitting a density model, and we adapted only vial pose, rack pose, and target hole rather than object identity, approach direction, and clutter. We ran two training rounds and a five-seed comparison, not three full cycles. The planned 60 interleaved hardware trials per condition did not happen: calibration repairs used much of the lab time, so the A, B, and C comparison is in simulation only. As proposed, we did not adapt dynamics from failures, and studied the measured tip error separately through replay.

The project repository contains the #link("https://github.com/CS6341-Robotics-Group5/so101-rl/tree/21cfab674cfeb9e6313e5510cfaa622583630903/lift_and_place/failure_loop/results")[first two rounds], the #link("https://github.com/CS6341-Robotics-Group5/so101-rl/blob/e68cb3fbf5bbdb0e1ba521db8af417257c31260a/lift_and_place/failure_loop/results/compare_20261204-000852.json")[five-seed results by scene], and the #link("https://github.com/CS6341-Robotics-Group5/so101-rl/blob/e68cb3fbf5bbdb0e1ba521db8af417257c31260a/docs/real-ledger.md")[hardware trial ledger].

#if sys.inputs.at("format", default: "paged") == "html" {
  bibliography("refs.bib", style: "ieee")
}
