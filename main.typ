#import "@preview/bamdone-ieeeconf:0.1.4": ieee

#show: if sys.inputs.at("format", default: "paged") == "html" {
  it => {
    html.elem("style")[body { font-family: system-ui, sans-serif; line-height: 1.6; max-width: 1100px; margin: 0 auto; padding: 1.5rem; } img { max-width: 100%; height: auto; } figure { margin: 2rem 0; } table { max-width: 100%; overflow-x: auto; display: block; border-collapse: collapse; } th, td { padding: 0.4rem 0.6rem; border-bottom: 1px solid lightgray; } h2, h3 { line-height: 1.25; margin-top: 2rem; }]
    html.elem("header", attrs: (style: "border-bottom: 1px solid lightgray; margin-bottom: 2rem; padding-bottom: 1rem;"))[
      #html.elem("h1")[Failure-Guided Sim2Real2Sim on a Low-Cost Manipulator]
      #html.elem("p")[Yusuf Shaikh, Joshua Purushothaman, Nazia Shehnaz Joynab, and Hammad Omar · The University of Texas at Dallas]
    ]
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
    abstract: [
      Policies trained in simulation often fail on hardware in ways the simulator never reveals. We study whether Sim2Real2Sim, which feeds real-world outcomes back into the simulator, still pays off on a hobby-grade arm: the SO-101, which has backlash, no force sensing and a single camera, and allows only about 150 real trials per semester. We train policies in MuJoCo, deploy them on the arm, log the scene and outcome of every trial, and draw the next round of training scenes from a mixture of uniformly sampled scenes and scenes rebuilt from failures. At matched compute, we compare three sources of additional scenes: uniform randomization, failures in simulation, and failures on hardware. We evaluate the loop on three tasks. For placing a tube in a rack, one round of retraining on simulation failures raises held-out placement success in the real-arm view from 77.5% to 78.5%, and the arm completed its first fully automatic real pick-and-place. In robot sling puck, scripted baselines show that the decision of when to leave the gate and shoot depends strongly on the robot’s sling time. In push puzzles ranging from Push-T to a two-object assembly, policies trained with an explicit model of hardware imperfections retain 83–98% success on three of four puzzles when all imperfections are applied jointly. Next, we will run the real-failure condition and the real trials of the other two tasks.
    ],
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

Policies trained in simulation often fail on hardware in ways the simulator never reveals. Uniform domain randomization @tobin2017randomization, @peng2018dynamics spends most of its sampling budget on scenarios the policy already handles, while the configurations that break it on the real robot remain rare. Sim2Real2Sim addresses this by feeding real-world outcomes back into the simulator @chang2020sim2real2sim. Existing work, however, assumes that real trials are cheap and is demonstrated on research-grade platforms with force sensing. We ask whether the loop still pays off in the opposite regime: a hobby-grade arm, the SO-101 @cadene2024lerobot, with significant backlash, no force feedback, only servo encoders and one camera as sensors, and roughly 150 real trials available over a semester.

_Framework._ This is an application-oriented project: we apply the Sim2Real2Sim strategy @chang2020sim2real2sim to a new platform and data regime, following its closest recent instance, Fail2Progress @huang2025fail2progress, which records real failure states and generates matching simulation scenes for retraining. #link(<fig-1>)[Fig. 1] shows the loop. (1) We train a policy in MuJoCo @todorov2012mujoco under domain randomization. (2) We deploy it on the physical SO-101. (3) We log the scene parameters and outcome of each trial. (4) We rebuild the failed scenes in simulation and draw the next round of training scenes from a fixed mixture of the uniform sampler and these failure scenes. The scene update is automatic; resetting the scene on the real robot remains manual. To test whether the real data matters, we compare three sources of additional training scenes at matched simulation compute: (A) uniform randomization, (B) failures the policy exhibits in simulation, and (C) failures observed on hardware. Condition B is essential: without it, a gain of C over A could stem from training on a harder distribution rather than from real-world evidence.

#report-figure("figures/sim2real2sim-loop.png", [The project’s Sim2Real2Sim loop. Task 1 has built steps 1–3 and rebuilds real failure scenes in simulation; the round with real failures (step 4) is next. Tasks 2 and 3 are at step 1; their real-to-sim steps are future work and update different parts of the simulation (Sec. I).], width: 82%) <fig-1>

_Tasks._ We study the loop on three SO-101 tasks that involve different types of contact and are at different stages of progress. Task 1 (Sec. III) picks a 50 mL tube up from the mat and stands it in a rack; it runs the loop through step 3, with automatic detection of real failures and a first round of condition B. Task 2 (Sec. IV) plays sling puck against a human, where the arm must decide when it is safe to leave its gate to shoot; it is at the simulation stage and studies this decision with a learned high-level selector. Task 3 (Sec. V) solves push puzzles of increasing difficulty, from Push-T to a two-object assembly, with a rod held in the closed gripper; it is also at the simulation stage and models the imperfections of the inexpensive hardware explicitly. The real-to-sim step (4) differs across the three tasks. Task 1 adapts only observable scene factors (object poses), because without force sensing a real failure cannot be traced to dynamics parameters such as friction. Task 2 will fit its opponent and primitive models (timings, accuracy, success rates) to logged real matches. Task 3 will replay real failures in simulation to refine its distribution of hardware errors. So far only Task 1 has real data; for Tasks 2 and 3, step 4 is future work. Each task section describes its method, experimental setup, results so far and next steps.

_Why three tasks._ The team has four members. Three of them each develop and test one task in simulation. The fourth owns model deployment and the hardware (the SO-101, the camera and the robot interface) across all three tasks, and identifies the risks that emerge only on real hardware and that a simulator cannot reveal, such as calibration drift, servo wear, lighting changes and timing delays. The three tasks deliberately take different training approaches: behavior cloning of a script combined with PPO (Task 1), a learned high-level selector over pre-programmed primitives (Task 2), and PPO skills trained with explicitly modeled hardware errors (Task 3). At the end of the project, we will compare these approaches on the real arm and adopt the most efficient one for the final system.

= Related Work

_Sim-to-real transfer._ Domain randomization trains a policy over a wide range of simulated appearances @tobin2017randomization or dynamics @peng2018dynamics, so that the real world appears as just another sample. An asymmetric actor-critic @pinto2018asymmetric gives the critic the true simulation state, which eases training under partial observability; Tasks 2 and 3 use it. These methods fix the randomization distribution before training and never use real outcomes.

_Adapting the simulation with real data._ SimOpt @chebotar2019simtoreal closes the sim-to-real loop by fitting the distribution of simulation parameters so that simulated rollouts match real ones. Active domain randomization @mehta2019active learns which parameter values are informative from the discrepancy between randomized and reference rollouts, but it uses only simulation. Sim2Real2Sim @chang2020sim2real2sim refines a coarse simulation from the differences between simulated and real outcomes in flexible-object manipulation. Unlike SimOpt and Sim2Real2Sim, Task 1 does not fit dynamics parameters: without force sensing, a real failure cannot be traced to friction or damping, so it adapts only scene factors that the camera observes.

_Learning from real failures._ Fail2Progress @huang2025fail2progress records real failure states and uses Stein variational inference to generate many matching simulation environments at once for mobile manipulation. We follow the same idea with a simpler sampler and ask whether it still helps with a low-cost arm, far fewer real trials, and noisy failure labels derived from the jaw readings and a single camera.

_Low-cost manipulators._ LeRobot @cadene2024lerobot provides the SO-101 arm and a software stack focused on learning from teleoperated demonstrations; Push-T, for example, is mostly solved by imitation learning @florence2021implicit, @chi2023diffusion. We instead learn in simulation and use the real arm mainly for evaluation and for collecting failure data. Related work specific to each task is discussed in its own section.

= Task 1: Sim-to-Real Pick-and-Place on the SO-101



== Motivation and Related Work

This task builds the Sim2Real2Sim loop of #link(<fig-1>)[Fig. 1]: real attempts are labeled automatically, and their failures are rebuilt in simulation for retraining; the round with real failures is next. It follows Fail2Progress @huang2025fail2progress, which generates simulation scenes that match real failures, but runs on a low-cost arm without force or tactile sensing, where the failure scenes come from a single webcam.

== Problem Formulation

The SO-101 arm picks up a 50 ml tube lying on the mat at an arbitrary position and heading and stands it upright in a slot of a four-hole rack (12×12×7.9 cm, 45 mm holes). The only sensors are the servo encoders and one fixed overhead webcam; there is no force or tactile sensing.

== Method

1) _Simulation and policies._ We built a MuJoCo @todorov2012mujoco model of the arm, the mat, the tube and the real rack. The gripper’s force limit matches the 50 % torque cap that LeRobot @cadene2024lerobot sets on the real servo, which also makes the simulated jaw close at the real speed. A lift policy is trained with PPO @schulman2017ppo. The place policy imitates a hand-written pick-and-place script by behavior cloning from 2,732 successful demonstrations; its 37 inputs are the joint angles and velocities, the tip pose, the tube pose, the target slot and the episode progress.

2) _What the real arm knows._ In simulation the policy sees the true tube pose; the real arm does not. Before each attempt, the webcam locates the tube and the rack with classical vision: an ArUco marker @garridojurado2014markers fixes the camera pose, the image is warped to a top-down view, and color masks give the tube (4–5 mm position and \<3° heading error) and the rack. While the tube is held, a tracker moves its estimate along with the tip, whose pose is computed from the 12-bit encoders. Every policy is scored in simulation through this same pipeline (the “real-arm view”). On the arm, the policy is wrapped by a self-collision guard, a joint lead limit and a one-try stop.

3) _Automatic failure detection._ After each real attempt, the arm swings aside and the webcam checks for an upright blue cap within 2.5 cm of the slot. The type of failure (missed grasp, dropped, not in slot, never released) is labeled from the jaw readings alone. The scene as seen by the camera and the outcome are logged.

4) _Failure-guided loop._ Each logged failure is rebuilt as a simulation scene and jittered (tube ±1 cm and ±10°, rack ±5 mm and ±2°). The script then records new demonstrations in these scenes, the policy is retrained, and the best of three copies is selected on validation scenes. Following Fail2Progress @huang2025fail2progress, we compare three sources of additional scenes at matched compute (1,500 scenes): (A) uniform random scenes, (B) the policy’s own failures in simulation, and (C) real failures.

== Experiments

_Results so far._ In simulation, one round of condition B outperformed condition A on both validation sets (#link(<table-i>)[Table I]); its best copy, place-v3, places 78.5 % of held-out scenes in the real-arm view. The lift policy lifts the tube in 61 of 100 held-out scenes in the real-arm view. On the real arm, we have logged 52 lift attempts (19 lifted) and 22 place attempts (3 placed), including the first fully automatic success (#link(<fig-2>)[Fig. 2]). The two main real failure modes are: (1) when the cap faces the robot, the jaws land on the cap’s edge and push the tube away; and (2) calibration drift after hardware changes, where a 1.5–2 cm offset between where the camera sees the tube and where the arm believes its tip is causes grasps to miss.

#report-table([Place policy: placement success (%) in simulation, in the real-arm view unless noted. The copy is selected on validation scenes; test scenes are held out.], [
  #table(
    columns: (auto, 1fr, 1fr, 1fr, 1fr),
    align: (left, center, center, center, center),
    stroke: none, inset: (x: 2pt, y: 1.5pt),
    table.hline(),
    table.header([], [Random #linebreak() val.], [Near #linebreak() failures], [Test #linebreak() (true)], [Test #linebreak() (real view)],),
    table.hline(),
    [place-v2 (base)], [75.0], [58.0], [89.0], [77.5],
    [A: + random scenes∗], [67.7], [52.7], [–], [–],
    [B: + sim failures∗], [73.1], [58.8], [–], [–],
    [place-v3 (best of B)], [76.5], [62.5], [89.5], [78.5],
    table.hline(),
)
  ∗ mean of three copies
]) <table-i>



#report-figure("figures/pick-and-place.png", [First fully automatic real pick-and-place (place-v3). The webcam located the rack and the tube and judged the outcome (cap 0.6 cm from the slot center).], width: 85%) <fig-2>



== Next Steps

(1) At the start of every session, verify that the camera and the arm agree by touching a detected tube with the arm, and recalibrate if they differ by more than 1 cm. (2) Collect a batch of real attempts with mixed tube headings and run round C; then compare A, B and C on the same real scenes, which is the project’s main experiment. (3) Fix the failure labeler for the slow real jaw, which currently labels some missed grasps as drops. (4) Improve the grip with higher-friction jaw tips and a grasp point less sensitive to camera error, and extend the task to rack positions anywhere on the mat.

= Task 2: When to Commit to a Sling in Robot Sling Puck



== Motivation and Related Work

Fast competitive games test robot learning under tight timing, partial observability and an adaptive opponent. In sling puck, two players use an elastic band to fire wooden pucks through a narrow gate in a center divider; the first player with no pucks left on their side wins. Our arm can also block the gate with its closed gripper, but a single arm cannot block and shoot at the same time: every sling takes the arm away from the gate, which stays open until the arm returns (#link(<fig-3>)[Fig. 3]). The arm must therefore decide when it is safe to commit to a sling. A human player hides the loaded puck under the hand, but the hand motion reveals when the player reloads and, partly, where the next shot will go. We ask whether a low-cost SO-101 arm @cadene2024lerobot can learn this decision in simulation from the visible hand motion, and how much the answer depends on the robot’s speed.

_Robot games._ Air hockey @liu2021airhockey and table tennis @buchler2022tabletennis are established testbeds for fast robot play; they focus on fast low-level control of the striking motion. Sling puck adds a resource conflict: one arm must both attack and defend, so the main decision is a high-level one. _Intention from human motion._ In robot table tennis, the target of a human’s stroke is inferred from the observed arm motion before the ball is hit @wang2013intention. We use the same cue, the opponent’s hand, but as an input to a learned policy rather than to an explicit intention model. _Opponent modeling and hierarchy._ Deep RL agents can learn a model of an opponent’s behavior jointly with their own policy @he2016opponent. We treat block and sling as frozen temporally extended actions (options @sutton1999options) and learn only the selection between them. _Privileged training._ An asymmetric actor-critic gives the critic the true state during simulation training @pinto2018asymmetric; our critic additionally receives the opponent’s hidden plan (Sec. IV-C).

#report-figure("figures/sling-timing.png", [One SLING from the gate with the placeholder mean timings. The gate is open (red) from the command until the arm is back and the gripper covers the gate; the puck leaves the band at the end of “sling”. A human who shoots about every 1.2 s gets 2–3 shots in this window. Shot times are random in the simulation; the arrows show only the mean spacing.], width: 100%) <fig-3>



== Problem Formulation

_Board and task._ The arm plays on a moopok Fast Sling Puck board (size M; play area 33.5×18.5 cm) with a 34 mm gate. Each side starts with five pucks of 25.4 mm diameter. The band launches pucks almost straight, so a shot passes through the gate only if its launch x is within ±(17 − 12.7) = ±4.3 mm of the center; whether a shot is a threat is therefore decided at launch.

_Opponent model._ The scripted human repeats a reload, place, pull, hold and release cycle (about 1.2 s per shot; reload 0.6 ± 0.2 s, hold 0.05–0.3 s; speed 1–3 m/s). Half of the shots are threats launched inside the gate band; misses launch at least 6 mm off center. During the aim, the hand position $h_x$ is

$ h_x = tau x_"launch" + (1 - tau) x_"decoy" #text(",") $

with $x_"decoy"$ drawn from the same distribution. The tell $tau in [0, 1]$ sets how much the hand reveals: $tau = 0$ hides the target and $tau = 1$ shows it exactly. The camera observes the hand with 5 mm noise.

_Observations, actions and reward._ Every 0.1 s, the selector maps an observation $o_t$ to an action $a_t in {"BLOCK", "SLING", "HOLD"}$. The 20 entries of $o_t$ are the tracked incoming puck (position, velocity and a validity flag, available only after the 50 ms camera latency), the hand position and velocity, the arm state (one-hot) and the time remaining in it, a gate-covered flag, the puck counts, an own-puck-in-flight flag and the time remaining in the match. The reward is +1 per puck sent, −1 per puck received, and +5 or −5 for a win or a loss; a match lasts at most 60 s.

== Method



#report-figure("figures/sling-puck-system.png", [Top: MuJoCo match on the size-M board, with the SO-101 (black pucks) playing a scripted human hand (white pucks); red lines: bands. Bottom: system overview. Dotted parts are not built yet; in training, simulation (dashed) replaces the robot and the camera.], width: 100%) <fig-4>

_System overview_ (#link(<fig-4>)[Fig. 4]). An overhead camera tracks the opponent’s hand and the incoming pucks. A high-level selector running at 10 Hz chooses one of three actions: BLOCK, SLING or HOLD. Each action starts or continues a pre-programmed arm skill (a primitive) that sends joint targets to the arm. Only the selector is learned. For training, an event-level simulation of the match replaces the robot, the camera and the primitives; a full MuJoCo match verifies that the primitives are physically feasible with the SO-101 and the real board.

1) _Primitives and match environment._ BLOCK keeps the closed gripper in the gate or returns the arm there (0.6 s). SLING moves the arm to the band (0.6 s), fetches the next puck (1.0 s), and then pulls and releases it (0.9 s); if the arm is already at the band, it fetches and slings immediately. HOLD keeps the arm where it is. The arm cycles through the states gate, to-band, slinging, at-band and to-gate. A threat that arrives $Delta t$ after the arm is back at the gate is saved with probability

$ p_"save" = p_b Phi((Delta t - t_c) / sigma_c) #text(",") $

where $Phi$ is the standard normal CDF, $t_c plus.minus sigma_c$ is the time for the gripper to cover the gate (0.05±0.02 s), and $p_b$ is the save rate of a settled block. An arm away from the gate saves nothing, and a robot sling goes through with probability 0.95. Because the selector needs millions of decisions, the environment does not simulate contacts: it advances in 10 ms steps and moves opponent shots in a straight line under Coulomb friction to an analytically computed gate arrival time. It runs at about 70,000 decisions/s on a single CPU process and is exactly reproducible from its seed. All timings and probabilities above are placeholders until we measure them.

2) _Selector learning._ We train the selector with PPO @schulman2017ppo and an asymmetric actor-critic @pinto2018asymmetric: the actor sees only $o_t$, whereas the critic also receives the opponent’s phase, the time until its release, the next shot (threat, x, speed) and the time an incoming threat needs to reach the gate. Unit tests confirm that the actor’s output is unaffected by the privileged input. The network sizes and PPO settings are not yet fixed.

3) _Physical check in MuJoCo._ A full MuJoCo @todorov2012mujoco match places the SO-101 model, the measured board, both bands and all 10 pucks on one table (0.5 ms time step). Each band is pre-stretched, its tension follows a closed hysteresis loop, and a puck held behind the band line is subject to the band force. A scripted robot (#link(<fig-4>)[Fig. 4]) guards the gate with the closed gripper (a), grasps a resting puck from the sides while the human reloads (b), drags it to the band and pulls it back by 2.5 cm (c), and releases it (d) before returning to the gate. This match is not used to train the selector; it shows that the plan fits within the arm’s reach and the real board dimensions.

== Experiments

_Setup._ Every policy plays the same 400 matches (paired seeds) against the scripted opponent. We report win and loss rates with Wilson 95% intervals, the mean puck difference (sent − received) with a Student-t interval, and the number of threats conceded while the arm is away. Five scripted selectors serve as baselines: _always block_ never slings; _greedy sling_ slings whenever it can and never returns; the _reload rule_, our planned baseline, slings only while the opponent is reloading (the hand is more than 1 cm in front of the opponent’s band line, toward the center) and blocks otherwise; the _tell rule_ additionally slings during the aim when $abs(h_x)$ \> 6 mm in (1), i.e., when a miss is likely; and the _oracle reload_ applies the reload rule to the true opponent phase. We vary the tell ($tau in {0, 0.5, 1}$), remove the hand features (ablation), and scale the robot timings to measure how the result depends on the robot’s speed. Each run saves the merged configuration, the parameter version, the seed and the git hash.

_Results so far._ #link(<table-ii>)[Table II] shows that the planned reload rule performs poorly: a single sling leaves the gate open for 3.1 s (#link(<fig-3>)[Fig. 3]), whereas a reload lasts only about 0.6 s, so even with the true phase the rule loses 61% of matches. The tell helps (12% vs. 4% wins), but it covers only one of the ≈2.5 shots that arrive during a sling. Under the “first empty side wins” rule, the match becomes a throughput race: greedy slinging wins most often, and with the robot timings halved every selector that slings wins all matches (always block, which never slings, draws every match at the time limit). The choice of strategy therefore matters only when the robot’s sling rate is close to the opponent’s threat rate. The hand-based reload detector classifies the opponent as aiming in more than 98% of pull and hold frames. In MuJoCo, both players shoot, all pucks stay on the board and puck speeds remain below 6 m/s. A suite of 49 unit tests covers the band model, puck conservation, reward sums, timings and the scene.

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



== Next Steps

All results so far come from simulation with placeholder values. Our next steps are:

1) _Rules and measurements._ Settle the real scoring rules. Time the robot’s move, fetch, sling and cover motions on the SO-101 and measure its block and sling success rates. Measure the human cycle time, shot speed and accuracy from videos of human play, as well as the camera latency. 

2) _Selector training._ Train the PPO selector with the measured values and over a sweep around them, and compare it with the baselines of #link(<table-ii>)[Table II], with and without the hand features, across $tau$. 

3) _Vulnerability window._ Measure how long the gate is open per sling and how many threats pass in that time, for the learned selector and the baselines. 

4) _Deployment and real matches._ Build the hand and puck tracker and the robot interface, export the actor to ONNX for the Jetson Orin Nano and measure its latency, and then compare real matches with the simulation’s predictions and refine the simulation (Sim2Real2Sim).

= Task 3: Sim-to-Real Learning of Push Puzzles



== Motivation and Related Work

Pushing lets a simple end effector rearrange objects without grasping them, but the outcome depends on frictional contact that is difficult to model and observe @mason1986pushing, @lynch1996stable, @yu2016pushing. Push-T has mostly been solved by imitation learning from human demonstrations @florence2021implicit, @chi2023diffusion, whereas sim-to-real reinforcement learning typically relies on domain randomization @tobin2017randomization, @peng2018dynamics and privileged critics @pinto2018asymmetric. We ask whether a low-cost SO-101 arm @cadene2024lerobot with one RGB camera can solve increasingly difficult push puzzles with policies learned only in simulation, by explicitly modeling the imperfections of inexpensive hardware.

== Problem Formulation

A 12 mm rod held in the closed gripper pushes objects with planar poses $q = (x, y, theta) in "SE"(2)$ on a 45.7×30.5 cm mat, 9.8 mm above the robot base. Each puzzle is a partially observable MDP in which, at 20 Hz, the policy maps an observation $o_t$ (joint angles, rod position, delayed and noisy pose estimates $hat(q)_t$, goal keypoints, previous action) to $a_t in [-1, 1]^2$, a rod velocity of at most 8 cm/s. A placement succeeds if its final position and orientation errors are below 10 mm and 10°. We study four puzzles (#link(<fig-5>)[Fig. 5], top). In L0 (Push-T @florence2021implicit), a half-scale T (60 mm, 30 g) must reach a goal up to 12 cm away and rotated by up to 180°. In L1, the T must first pass through a 64–70 mm gap, which it clears only when aligned with the wall to within about ±25°. In L2, the T and a 40 mm box must reach separate goals without disturbing each other. In L3, the box must then be docked into an inner corner of the T to within 3 mm and 5°.

#report-figure("figures/push-puzzles.png", [Top: the four puzzles, L1 seen from above (blue: T; yellow: box; outlines: goals). Bottom: system overview; in training, simulation (dashed) replaces robot and camera.], width: 100%) <fig-5>



== Method

The MuJoCo @todorov2012mujoco Menagerie SO-101 model @zakka2022menagerie, with its servo models, the rod and the measured workspace, runs in 4,096 parallel environments (#link(<fig-5>)[Fig. 5], bottom). We train an asymmetric actor-critic @pinto2018asymmetric with PPO @schulman2017ppo: the actor (MLP, 512-256-128) observes only $o_t$, whereas the critic also receives the true state and physical parameters. With $D_t$ the mean keypoint distance to the goal (coupling position and orientation) and $g_t$ the rod-object gap, the reward is

$ r_t = kappa(D_t) + beta Delta D_t + 0.2 e^(-g_t / sigma) - c_t - 10 dot 1_"fail" #text(",") $

where $kappa(D) = e^(-D/(5 "cm")) + e^(-D/(1 "cm"))$, $Delta D_t = D_(t-1) - D_t$, $beta = 0.5 "cm"^(-1)$, $sigma = 2 "cm"$, and $c_t$ penalizes action magnitude and rate; a curriculum expands goal displacements to the full range. A shared controller integrates actions into rod positions, applies damped least-squares IK, and interpolates joint targets at 100 Hz. In each episode, domain randomization samples $xi tilde.op p(xi)$ over mass (21–45 g), mat friction (0.2–0.9), servo response, calibration offsets (≤1°), backlash (±0.5°), and camera noise, latency (0–150 ms), frame drops and ray-cast arm occlusion. For L2 and L3, a planner selects a push order (or a parking push) that maintains 15 mm of clearance and executes each push with a learned skill (push T, push box, dock box) that is penalized for displacing the other object; a rod guard in the controller keeps the rod at least 3 mm from that object.

== Experiments

#link(<table-iii>)[Table III] reports success over 1,000 held-out scenes at full difficulty (standard error ≤1.5 points), both with the measured geometry and training sensor model (nominal) and with all modeled hardware imperfections applied jointly. Under all errors, L0, L2 and L3 retain 98.1%, 91.1% and 82.6% success. The L1 skill, which was trained before the workspace model existed, drops to 69.8%, underscoring the need for error-aware training. On a flat table, L0 outperforms a scripted pusher that is given the true pose (96.6% vs. 88.8%; 96% vs. 58% for 150–180° turns). The perturbations yield hardware acceptance criteria: model the mat height, keep calibration error within 1° and latency below 150 ms, and mount the camera on the back wall, since side-wall occlusion alone reduces L0 to 76.4%. Interpolating targets at 100 Hz cut rod jitter from 1.0 to 0.11 mm RMS, and the full hardware stack, run against a simulated arm, reproduces the simulation results (L0: 20/20 trials; L3: 91.0% vs. 91.0%).

#report-table([Success rate (%) on 1,000 held-out scenes], [
  #table(
    columns: (auto, 1fr, 1fr),
    align: (left, center, center),
    stroke: none, inset: (x: 2pt, y: 1.5pt),
    table.hline(),
    table.header([Puzzle], [Nominal], [All errors†],),
    table.hline(),
    [L0: Push-T], [99.0], [98.1],
    [L1: gate∗], [90.6], [69.8],
    [L2: two objects], [95.5], [91.1],
    [L3: assembly], [90.0], [82.6],
    table.hline(),
    [Single-factor perturbation], [L0], [L3 dock],
    table.hline(),
    [Mat height not modeled], [72.1], [75.8],
    [Calibration ≤2° / latency 200–300 ms], [95.1 / 92.2], [78.7 / 83.1],
    [Arm occlusion, side / back-wall camera], [76.4 / 99.1], [65.0 / 96.8],
    table.hline(),
)
  † Calibration ≤1°, backlash ±0.5°, friction 0.2–0.9, latency 0–150 ms. ∗ Trained without hardware errors. L3 dock: docking skill (nominal 97.0).
]) <table-iii>



== Next Steps

All results so far come from simulation. We will (i) commission the arm and camera against these criteria, (ii) compare 20–30 real trials per level with the simulator’s predictions, (iii) retrain L1 with hardware errors, and (iv) replay real failures in simulation to refine $p(xi)$ (Sim2Real2Sim).

#if sys.inputs.at("format", default: "paged") == "html" {
  bibliography("refs.bib", style: "ieee")
}
