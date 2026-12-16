#import "@preview/bamdone-ieeeconf:0.1.4": ieee

#let report-title = [Learning from Real Failures for SO-101 Vial Placement]
#let report-authors = [Yusuf Shaikh, Joshua Purushothaman, Nazia Shehnaz Joynab, and Hammad Omar · The University of Texas at Dallas]
#let report-abstract = [Low-cost robot arms often miss placements because their calibration and contact behavior differ from simulation. We study whether logged hardware failures can guide simulation training for a pick-and-place task: grasp a vial lying on a mat, lift and orient it upright, and place it into a rack. A scripted expert generates demonstrations for behavior cloning on a simulated SO-101 arm. We first measure how a camera-and-encoder observation model and a fixed in-hand vial model affect performance. We then compare matched additions of random scenes, simulated failure scenes, and variations of real failures. In one held-out comparison, training on real-failure variations raises simulated success from 57.5% to 73.0% on variations of all logged failures, while reducing success on 400 random scenes from 69.8% to 61.5%. A later mixed-data round provides a promising but variable result: one selected policy reaches 76.5% on the full failure set and 68.8% on random scenes. Physical trials established autonomous placements but also exposed centimetre-scale, position-dependent aim errors; retraining on failure scenes did not correct a measured calibration error. The evidence supports using failures to target policy weaknesses while retaining broad scene coverage, and shows that hardware calibration must be addressed separately from policy training.]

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
    title: [Learning from Real Failures for #linebreak() SO-101 Vial Placement],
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

#let report-figure(data, caption, width: 100%) = figure(
  image(data, width: width), caption: caption, placement: none,
)
#let report-table(caption, body) = figure(
  body, kind: table, supplement: [Table], caption: caption, placement: none,
)

= Introduction

Moving an object from a table into a narrow receptacle is a compact but demanding test of robot learning. The arm must approach a small target, close a compliant gripper, lift and rotate the object, and release it with enough clearance to avoid the rack. A policy can appear successful in simulation and still miss on hardware when the camera, arm geometry, servo response, or contact differs from the model.

We study this gap with a low-cost SO-101 arm and a 50 mL vial. Our question is whether real failures can improve a policy by turning them into new simulation scenes for training. We focus on a single task and report three kinds of evidence separately: simulated policy comparisons, real-arm trials, and replays that diagnose the remaining sim-to-real gap. The main result is a tradeoff. Failure variations improve simulated success near the logged failures, but a policy trained only on those variations loses performance on random scenes. A later experiment that mixes random and failure scenes suggests a way to retain coverage, although the result depends on the selected model and needs further replication.

This study follows the sim-to-real-to-sim idea of refining a simulator from real outcomes @chang2020sim2real2sim. Domain randomization varies scene appearance or dynamics to help policies generalize @tobin2017randomization @peng2018dynamics. Our approach instead uses observed failures to place additional training scenes where the current system struggles. Fail2Progress similarly uses real robot failures to generate related simulated experiences, though its sampling method targets mobile manipulation @huang2025fail2progress. Here we use a small, explicit scene perturbation procedure on a low-cost arm and examine both its benefits and its limits.

= Task and system

== Vial placement

The SO-101 arm must pick a vial lying on a mat and place it upright in a four-hole rack. The printed rack is approximately 12 × 12 × 7.9 cm; its holes are 45 mm wide. The task varies the vial's start position and heading. The camera estimates vial and rack poses, while joint encoders provide arm state. A trial counts as placed when the vial is released, upright, still, and within 1.5 cm of the target slot, with its lower end at least 3 cm inside; the rack must not move beyond the task tolerance.

The simulation is built in MuJoCo @todorov2012mujoco and includes the SO-101 geometry, gripper, mat, vial, and rack. For behavior cloning, a scripted pick-and-place expert generates joint-target demonstrations. The policy receives a compact state vector rather than raw images. In the real-arm view used for evaluation, joint readings are quantized, object pose comes from noisy camera detections, and the held vial is estimated with a fixed gripper-relative model. This abstraction makes policy comparisons tractable but cannot represent every physical effect, especially changes in calibration and object seating between grasps.

== From demonstration to autonomous hardware

The project first trained a behavior-cloned policy in simulation and tested it through the real-arm observation model. An early copy scored 67% on 200 validation scenes in this view, compared with 86.5% under true simulator state. Adding a 5 mm position and 3° orientation detection error reduced success further. These evaluations showed that sensing and the grasp itself were major sources of loss before failure-guided training began.

The real system evolved through camera calibration, wrist-camera and rack observations, automated trial logging, and a preview step that predicts whether a planned placement should work. The robot achieved autonomous placements, including its first camera-detected rack placement. Yet real outcomes varied with vial heading, mat position, and arm alignment. A successful pick did not guarantee an accurate release: later sessions showed the vial could land centimeters from the target even when the predicted pose was close.

  #report-figure("figures/pick-and-place.png", [An early fully automatic vial pick-and-place. The camera identifies the vial and rack and evaluates the final placement.], width: 78%) <fig-vial>

= Failure-guided simulation training

== Logging and triage

Each physical attempt records the initial scene, camera observations, policy inputs, joint trace, preview, and outcome label. The labels distinguish a missed grasp, a dropped vial, a placement outside the target, and a successful placement. A replay system reconstructs the logged scene in simulation and tests whether the current policy would fail under the modeled conditions. This triage separates likely policy weaknesses from a sim-to-real gap: a replay that succeeds while the real attempt fails suggests an unmodeled physical or calibration effect.

The first broad failure analysis replayed 49 logged scenes with the real arm's measured tip-position error. The original policy succeeded on 13; three retrained policies succeeded on only two or four scenes each. This is evidence that those failures were not simply missing policy examples. The known tip error was enough to defeat the behavior, so retraining the same nominal geometry could not repair it.

== Matched training conditions

For the first controlled comparison, all policies start from the same slow baseline and receive 1,500 additional attempted demonstration scenes. Condition A samples uniformly from the task distribution. Condition B samples variations of the policy's simulated failures. Condition C varies selected real failures that replay triage classified as policy weaknesses or borderline cases. Each condition trains three behavior-cloning copies; the best copy is selected on its own validation set. The comparison then evaluates all chosen policies on shared test sets in the real-arm view.

For each logged failure, the scene generator preserves the task structure and perturbs the vial and rack poses near the observed configuration. The scripted expert labels the resulting scenes, which become additional demonstrations. This keeps the learning method fixed and changes where its training examples come from. Because the expert itself has limits, scenes where it cannot complete the task may yield no useful demonstration; the different conditions consequently retain different numbers of examples.

== Modeling the real-arm gap

The replay experiments were also used to test whether adding a more realistic servo model was sufficient to explain hardware failures. Logs from 44 episodes across five sessions showed a loop operating at roughly 50–60 Hz. The policy call took less than a millisecond, and the camera frame was typically 17 ms old. The dominant timing difference came from the servos: real joints began responding one to three steps after a command and then closed only 14–32% of the remaining target gap per step. The simulated arm reached a new target in one step. A fitted model represented lag and gravity sag; later tests also added per-joint dead time.

These timing changes did not by themselves close the replay gap. With the measured tip-position error, the fitted servo model agreed with the real outcome on 33 of 49 scenes, and the refitted dead-time model on 35. Because 40 of the 49 real attempts failed, raw agreement overstates predictive quality; balanced across successes and failures, the models were near a coin flip. The replay also often failed at the rack even when the real robot had missed the grasp. This prompted direct measurement of the arm's error relative to the camera near the vial.

At the measured vial location, the arm's estimated tip was about 2.3 cm forward and 3.0 cm left of the camera's vial estimate. Adding this constant camera-relative offset changed which stage failed in replay, making more real missed grasps appear as simulated grasp failures. But the same fixed shift caused failures on many scenes that had succeeded on hardware. Measurements at mat corners showed sideways error varying by about 2.5 cm across the workspace. A single global correction could not represent that spatial variation. These diagnostics motivated per-location calibration and continuous visual checks, rather than treating every physical failure as a policy data problem.

== Later mixed-data round

The next round divided added scene generation between random scenes and failure variations. Its purpose was to prevent the loss of ordinary-scene performance seen in condition C while retaining focused practice. Comparisons included the original baseline, a uniform-only copy, simulated-failure training, and two real-failure runs. All were scored on the same random test, failure-derived sets, and tip-error replay set. The results are exploratory: the runs used selected checkpoints and the individual policy copies varied noticeably, so the most favorable cell should not be read as a stable estimate of expected performance.

= Results

== Simulation comparison

Table I reports the first matched comparison. Random test scenes were never used to generate or select the copies. The “selected failures” set contains new variations of the 15 real failures used by condition C; “all failures” contains variations of all 40 completed real failures. All evaluations use the same camera-and-encoder observation model.

#report-table([Placement success in the simulated real-arm view, first matched round], [
  #table(
    columns: (auto, 1fr, 1fr, 1fr), align: (left, center, center, center),
    stroke: none, inset: (x: 2pt, y: 1.5pt),
    table.hline(),
    table.header([Training data], [Random test\(400)], [Selected failures\(200)], [All failures\(200)]),
    table.hline(),
    [Baseline], [69.8], [38.5], [57.5],
    [A. Uniform scenes], [71.2], [34.0], [56.0],
    [B. Simulated failures], [71.8], [58.5], [66.5],
    [C. Real failures], [61.5], [69.0], [73.0],
    table.hline(),
  )
  Values are percentages. The selected-failure and all-failure sets are separate fresh variations, each evaluated on 200 scenes.
]) <table-vial-1>

Condition C exceeds the baseline by 15.5 percentage points on variations of the selected failures and by 15.5 points on variations of all completed failures. It also exceeds the uniform-only condition by 17 and 17 points on those sets, respectively. On random scenes, however, C falls to 61.5%, 8.3 points below the baseline and about 10 points below A and B. These results show specialization around failure neighborhoods, alongside a cost in general performance.

The checkpoint was selected using validation that included variations of the failures it had been trained around. This creates a modest selection advantage on the selected-failure set. The all-failure set is a broader check, although it includes the selected cases. Scene-level paired outcomes are available in the experiment record; percentages alone do not establish statistical significance between policies.

The second round supplies a useful check on the mixture idea. In its common comparison, the all-failure performance was 59.0% for the baseline, 57.0% for uniform-only, 61.5% for simulated-failure training, and 76.5% for the selected mixed real-failure policy. On the random test set, the same mixed policy scored 68.8%, near the 69.8% baseline. Its performance was 85.5% on the selected real-failure subset, compared with 53.0% for baseline. Another mixed real-failure run scored 51.5% on that subset and 61.5% on all failures, highlighting substantial copy-to-copy and run variation. Thus the round is encouraging, not conclusive evidence that a 50/50 mixture reliably solves the tradeoff.

#report-table([Second-round common comparison, selected policies (% success)], [
  #table(
    columns: (auto, 1fr, 1fr, 1fr, 1fr), align: (left, center, center, center, center),
    stroke: none, inset: (x: 2pt, y: 1.5pt),
    table.hline(),
    table.header([Policy], [Random\(400)], [Selected failures\(200)], [All failures\(200)], [Tip-error scenes\(71)]),
    table.hline(),
    [Baseline], [69.8], [53.0], [59.0], [19.7],
    [Uniform only], [71.2], [52.0], [57.0], [11.3],
    [Sim failures + random], [70.5], [51.5], [61.5], [31.0],
    [Real failures + random], [68.8], [85.5], [76.5], [28.2],
    table.hline(),
  )
  The last row is the selected copy from the second mixed real-failure run. A separate run scored 68.8%, 51.5%, 61.5%, and 30.9% on these respective sets.
]) <table-vial-2>

The mixed real-failure copy also improved on the modeled tip-error set compared with baseline (28.2% versus 19.7%). Yet all policies performed poorly there, and the sample contains only 71 scenes. It does not establish that failure training compensates for calibration drift. The comparison's largest gains occur on scenes near the observed failures, which is consistent with targeted practice.

== Physical-arm outcomes and calibration

The physical work established that the system could execute the full task autonomously. On October 20, a camera-detected rack and camera-based outcome check accompanied the first fully automatic placement. In a later six-attempt batch, four plain vials were placed and two marked vials were missed. After a power cycle shifted the arm's alignment, seven subsequent attempts failed. These small batches are demonstrations of capability and sensitivity, not a controlled estimate of success rate.

The later trial ledger identifies aim error as position-dependent: grasps could miss by 1–3 cm, with different offsets across regions of the mat. A fixed correction tuned on one side did not transfer to the other. Release placement also scattered by centimeters across grasps, far larger than the rack's approximately 7 mm radial tolerance. The arm's joint readings and camera estimates did not fully capture servo compliance, wrist pose, or the vial's seating in the jaws. A subsequent gripper-tip marker experiment and live correction work addressed parts of this sensing problem, but do not make the training comparison a physical-policy test.

Accordingly, the failure-guided policies in Tables I and II were evaluated in simulation. The evidence does not show that either learned policy outperforms the baseline on the real arm. Rather, hardware failures identify two distinct engineering targets: policy weakness that may benefit from targeted scenes, and calibration or contact mismatch that needs better measurement or a more faithful model.

== What the experiments establish

The results support three restrained conclusions. First, real failure scenes can identify under-covered configurations: the baseline's simulated success was lower on failure-derived scenes than on random scenes, and policies trained on failure variations improved on those neighborhoods. Second, focusing all additional data on failures risks reducing broad performance, so random scenes remain useful. Third, physical calibration errors can dominate the effect of additional policy training: retraining copies did not fix replayed scenes with the measured tip offset.

The scene-count denominator also matters. Each condition attempted 1,500 added expert demonstrations, but the number retained after the expert's success filter differed. In the first round, uniform training kept 1,041 scenes, simulated-failure training 538, and real-failure training 899. This means the experiment compares practical pipelines with matched attempts and compute, not identical final dataset sizes. The strong condition C result despite fewer retained examples is consistent with better targeting, but differences in scene difficulty and label availability remain potential explanations.

Another caution is checkpoint selection. Each condition trained three copies and kept its best validation checkpoint. This is a reasonable engineering choice for deploying one model, but it makes the selected-copy comparison optimistic about each condition and hides the distribution across seeds. The second round reinforces the concern: two policies from the same mixed real-failure approach differed by 34 percentage points on the selected-failure set. A follow-up should report every seed, select with a validation distribution separate from training failures, and reserve a final failure set for evaluation.

The failure examples themselves also change over time. The first round began with a policy and physical setup that had just been instrumented for systematic logs. Subsequent work changed camera checks, calibration procedures, and gripper-tip measurements. A failure set therefore describes both the learned behavior and the hardware configuration at the time of collection. Reusing these scenes can improve that particular operating regime, but continued deployment should refresh the failure set after major calibration or mechanical changes.

The mixture result is consistent with combining targeted and broad coverage, but it needs replication across more independent training seeds and checkpoint selection procedures. The task's own expert also limits the demonstrations available in hard scenes. Better approaches may improve the expert, use reinforcement-learning fine-tuning, or add visual correction near grasp and release. Each requires a new controlled comparison before attributing physical gains to failure-guided training.

= Limitations

This is a single arm, object, and rack configuration. The main comparison uses a small number of behavior-cloning copies and selects one checkpoint per condition. Training conditions retain different numbers of demonstrations because the expert does not succeed on every sampled scene. Reported scene-wise rates are useful for locating effects, but the experiment does not provide a replicated estimate across policies, hardware sessions, or users.

Failure scenes are not independent of the physical trials that motivated them. The selected failure test has a selection advantage, and the all-failure set overlaps with it. The random test is held out from training and model selection, but it represents the same task distribution and does not test a new object or workspace. The camera-and-encoder view is a modeled approximation. The tip-error replay set measures one known calibration effect but omits other possible sources such as changing vial pose in the gripper, compliance, and rack movement.

Finally, physical trial counts are small and settings changed between sessions as the team repaired calibration, mounts, and vision. The counts document the engineering trajectory; they should not be pooled into a single success rate. A stronger hardware study would freeze calibration and policy, randomize vial poses, preregister success criteria, and compare policies in paired trials on the same scenes.

== Implications for a stronger evaluation

A direct next experiment would use a factorial design with policy training condition and calibration state as separate factors. First, train several copies using uniform scenes, failure scenes, and a fixed mixture, keeping the total retained demonstration count equal. Evaluate all copies on shared random scenes and two disjoint failure sets: one sampled near training failures and one derived from later, unseen failures. This would distinguish local adaptation from a general increase in placement skill. Report per-seed rates and paired scene differences, not only the best checkpoint.

Second, measure the hardware's pose error over a grid spanning the mat and at multiple wrist orientations. The existing readings show that a single constant offset is inadequate. A spatial correction map or a camera observation of the gripper immediately before grasp and release can then reduce this error. The physical comparison should freeze this calibration, use the same vial poses across policies, randomize trial order, and log failures with the same labels as the simulation. This would test whether an improvement transfers to the real arm rather than merely making the simulation agree with a selected set of outcomes.

Third, evaluate physical outcomes at the scale needed to resolve the observed differences. Small batches of six or seven trials are useful for diagnosing a sudden offset but cannot reliably distinguish policy performance. A larger paired set, with confidence intervals and a predeclared placement criterion, would allow a meaningful comparison. If a run produces a calibration shift or a mechanical fault, it should be reported as a changed hardware condition instead of folded into the policy's score.

Finally, the demonstration expert should be strengthened where it fails to generate successful labels. The first failure loop retained only 538 of 1,500 attempted scenes for simulated failures, compared with 899 for real failures and 1,041 for uniform scenes. A teacher that can recover from partial grasps or correct the vial's pose near the rack could provide supervision for more difficult variations. Reinforcement learning or short-horizon visual correction may also help, but these should be tested as distinct changes so their effects are not conflated with where scenes were sampled.

= Conclusion

We studied failure-guided training for vial placement with a low-cost SO-101 arm. In simulation, variations of real failures substantially improved success near failure-derived scenes, while an all-failure training condition reduced random-scene performance. A later mixed-data round produced one promising policy that retained near-baseline random performance and improved on failure scenes, but run variation makes this evidence preliminary. Physical trials demonstrated autonomous placement and exposed calibration errors large enough to mask policy improvements. The practical lesson is to keep both broad and targeted training scenes, while measuring and correcting the physical arm's pose error independently. Future work should repeat the mixed comparison across seeds and evaluate frozen policies in paired hardware trials after calibration is stabilized.

#if sys.inputs.at("format", default: "paged") == "html" {
  bibliography("refs.bib", style: "ieee")
}
