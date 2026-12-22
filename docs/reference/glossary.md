<!-- Agents must ask before editing this file, and every edit must be reviewed by a human before reaching trunk. -->

# Glossary

![Pym, the red rabbit, stands on a pile of books to turn a page of an enormous dictionary, with drawings of a rope, a shield, a balance, and a gear beside its lines.](../images/open-dictionary.webp)

This page defines each term that [`pym`](pym-command.md) prints and that the documentation of **Poka-Yoke Mutation** uses, as the term means in Poka-Yoke Mutation, for readers who know neither Lean manufacturing nor mutation testing. Each entry defines its term and links the page that documents the thing itself. Most terms come from Lean manufacturing and from quality practice in factories, and each of those entries ends with where the term comes from, with a public source. The terms are in alphabetical order.

## Andon

The andon is the signal that [`pym`](pym-command.md) gives by pulling the andon cord when a [verification](#verification)'s [miss rate](#miss-rate) is over [`andon`](pym-config-kdl.md#andon). As this signal, `pym` exits with [status 1](pym-command.md#exit-statuses-of-pym-verify), so that your [CI build can fail](../how-to/fail-the-ci-build.md). See [Pulling the andon cord](statuses-counts-and-miss-rates.md#pulling-the-andon-cord) for details.

**Where it comes from.** In Lean manufacturing, an operator who finds a problem "pulls a cord or pushes a button" ([Lean Enterprise Institute](https://www.lean.org/lexicon-terms/andon/)), and the pull "isn't an immediate kill switch. It's a call for help with a built-in response time" ([Lean Blog](https://www.leanblog.org/2026/06/andon-cord-stop-the-line-myth/)).

## `CompileError`

The status of a [red rabbit](#red-rabbit) whose code doesn't parse as Ruby. A red rabbit with `CompileError` is in neither [miss rate](#miss-rate). [`CompileError`](statuses-counts-and-miss-rates.md#compileerror) has the rule.

## Controls

A [red rabbit](#red-rabbit)'s controls are the [poka-yokes](#poka-yoke) that, in the [green rabbit test](#green-rabbit-test), accepted your unchanged code and ran the part of it that the red rabbit changes. A red rabbit without controls has the status [`NoControls`](#nocontrols). See [Statuses](statuses-counts-and-miss-rates.md#statuses) for details.

**Where it comes from.** A process failure mode and effects analysis (PFMEA) looks at "how the process can fail to produce the intended output" and at "what process controls prevent or detect" each such failure: for a brake pad installed backwards, the current controls are "Visual inspection by operator. Functional brake test at end of assembly line." ([Reliamag](https://reliamag.com/topics/guides/how-to-perform-fmea)).

## Countermeasure

A countermeasure is what you do about a [miss](#miss). Implement another [poka-yoke](#poka-yoke), strengthen a poka-yoke, or remove dead code. [How to choose a countermeasure for a miss](../how-to/answer-a-miss.md) has the steps.

**Where it comes from.** Toyota writes countermeasure (対策, *taisaku*) rather than "solution", because the measure may need to change as the team learns more about the problem ([Art of Lean](https://artoflean.com/reference/tbp/)).

## Defect

An imperfection in your code where it doesn't meet its requirements, such as a `<=` where `==` was meant. An [error](#error) results in a defect, and a defect can cause a [failure](#failure) when the code runs. A [red rabbit](#red-rabbit) is your code with one known defect.

**Where it comes from.** The ISTQB glossary defines a defect as "An imperfection or deficiency in a work product where it does not meet its requirements or specifications or impairs its intended use" ([ISTQB](https://glossary.istqb.org/en_US/term/defect)).

## Detected

A [red rabbit](#red-rabbit) is detected when it is [`Rejected`](#rejected) or has the status [`Timeout`](#timeout). A timeout counts, because with that [defect](#defect) in your code, your [poka-yokes](#poka-yoke) would never finish in CI. [Counts](statuses-counts-and-miss-rates.md#counts) has the arithmetic.

**Where it comes from.** In Lean manufacturing, a poka-yoke is a device that prevents a human error or "detects it immediately after it happens" ([Art of Lean](https://artoflean.com/reference/poka-yoke/)).

## Deviation permit

Your permission, for a stated reason, for [`pym`](pym-command.md) not to run some [red rabbits](#red-rabbit) through your [poka-yokes](#poka-yoke). `pym` still makes each red rabbit that a permit covers, and lists it with the status [`Ignored`](#ignored). See [How to grant a deviation permit for red rabbits](../how-to/grant-a-permit.md) for details.

**Where it comes from.** ISO 9000:2015 (3.12.6) defines a deviation permit as "permission to depart from the originally specified requirements of a product or service prior to its realization" ([ISO/TC 176, Terms in TC 176 standards](https://committee.iso.org/files/live/sites/tc176/files/Terms%20in%20TC%20176%20Standards%20Alphabetical%20Listing%20V1%202022%2009%2029.pdf)).

## Error

An error is a person's or an agent's action that results in a [defect](#defect), such as typing `<=` where `==` was meant. It is the inadvertent mistake, *poka* in Japanese, that a [poka-yoke](#poka-yoke) guards against. [`pym`](pym-command.md) simulates errors by putting defects into your code on purpose, and the result is a [red rabbit](#red-rabbit).

**Where it comes from.** The ISTQB glossary defines an error as "A human action that results in a defect" ([ISTQB](https://glossary.istqb.org/en_US/term/error)), and in Japanese, *poka* means "an inadvertent or careless mistake" ([Art of Lean](https://artoflean.com/reference/poka-yoke/)). In Poka-Yoke Mutation, an agent's action counts too.

## Error-proofing verification

Running [red rabbits](#red-rabbit) through your [poka-yokes](#poka-yoke), to learn which [defects](#defect) your poka-yokes [detect](#detected). It verifies the poka-yokes, not your code. A poka-yoke that fails shows a defect in your code, and the [miss rate](#miss-rate) shows how many defects your poka-yokes miss. Each time [`pym`](pym-command.md) does it is one [verification](#verification).

**Where it comes from.** In automotive manufacturing, error-proofing verification is checking each error-proofing device "for function (failure or simulated failure)", at the beginning of the shift when feasible ([Elsmar](https://elsmar.com/elsmarqualityforum/threads/iatf-16949-clause-10-2-4-error-proofing.69146/)).

## Error-proofing verification log

An error-proofing verification log is the record of a [verification](#verification). It contains each [red rabbit](#red-rabbit), with its [language construct](#language-construct), its status, its [controls](#controls), and the [poka-yoke](#poka-yoke) that [rejected](#rejected) it. [Reporters and their logs](reporters-and-logs.md) documents each form of the log.

**Where it comes from.** In a factory, an error-proofing verification log is "the record that each poka-yoke device was proved to work by trying to make the error it is meant to stop" ([The Lean Suite](https://www.theleansuite.com/templates/error-proofing-verification-log)).

## Failure

An event in which your code doesn't meet its requirements while it runs, such as saving the wrong person's data. A [defect](#defect) causes a failure when the code that has it runs with an input on which it goes wrong. A [poka-yoke](#poka-yoke) [detects](#detected) a defect when, with the defect in the code, the poka-yoke fails.

**Where it comes from.** The ISTQB glossary defines a failure as "An event in which a component or system does not meet its requirements within specified limits during its execution" ([ISTQB](https://glossary.istqb.org/en_US/term/failure)).

## False alarm

A [poka-yoke](#poka-yoke) that rejects your unchanged code, in the [green rabbit test](#green-rabbit-test). A poka-yoke that rejects code with no [defect](#defect) can't show whether it [rejects](#rejected) code with one, so [`pym`](pym-command.md) ends the [verification](#verification) with [exit status 2](pym-command.md#exit-statuses-of-pym-verify). [The green rabbit test](../how-to/fix-a-verification-that-cant-finish.md#the-green-rabbit-test) lists each case.

**Where it comes from.** In attribute measurement system analysis, the study of how well an inspector tells good parts from bad, a false alarm is an inspector rating a part that is good as bad ([Qprovement](https://www.qprovement.com/app/latest/docs/en/glossar/false-alarm-rate.html)).

## `FalselyAccepted`

A [red rabbit](#red-rabbit) is falsely accepted when every one of its [poka-yokes](#poka-yoke) ran to a result with the red rabbit in your code, and none failed. A red rabbit falsely accepted is a [miss](#miss). [`FalselyAccepted`](statuses-counts-and-miss-rates.md#falselyaccepted) has the rule.

**Where it comes from.** In attribute measurement system analysis, an appraiser who rates a truly bad part as good makes a miss, which is also called a false acceptance or an escape, the counterpart of a [false alarm](#false-alarm) ([Qprovement](https://www.qprovement.com/app/latest/docs/en/glossar/miss-rate.html)).

## Green rabbit test

Running your unchanged code, the green rabbit, through your [poka-yokes](#poka-yoke), once in each [verification](#verification), before any [red rabbit](#red-rabbit). Every poka-yoke should accept it. From it, [`pym`](pym-command.md) learns which poka-yokes you have, how long each takes, and each red rabbit's [controls](#controls). A poka-yoke that rejects it is a [false alarm](#false-alarm).

**Where it comes from.** In error-proofing verification, running a known defective part through a machine to see whether it rejects the part is a red rabbit test ([ease.io](https://www.ease.io/blog/poka-yoke-verification/)), and a green rabbit is the known-good master part, the counterpart of a red rabbit ([Elsmar](https://elsmar.com/elsmarqualityforum/threads/iatf-16949-clause-10-2-4-error-proofing.69146/page-2)).

## `Ignored`

A [red rabbit](#red-rabbit) is ignored when you exempt it with a [deviation permit](#deviation-permit), or when `pym` can't build it into your code. [`pym`](pym-command.md) makes the red rabbit, lists it in the [log](#error-proofing-verification-log), and doesn't run it through your [poka-yokes](#poka-yoke). See [`Ignored`](statuses-counts-and-miss-rates.md#ignored) for details.

## Language construct

A part of your code that Ruby's syntax allows, such as an array literal or a `&&`. In each [red rabbit](#red-rabbit), the change from one simulated [error](#error) is in one language construct, at one place in your code. See [Language constructs](language-constructs.md) for details.

**Where it comes from.** In programming, a language construct is "a syntactically allowable part of a program that may be formed from one or more lexical tokens in accordance with the rules of the programming language" ([Wikipedia](https://en.wikipedia.org/wiki/Language_construct), after ISO/IEC 2382).

## Miss

A [red rabbit](#red-rabbit) that your [poka-yokes](#poka-yoke) missed is one [falsely accepted](#falselyaccepted), or one with [no controls](#nocontrols). A miss calls for a [countermeasure](#countermeasure).

**Where it comes from.** In attribute measurement system analysis, a miss is an inspector passing a part that should fail ([SPC for Excel](https://www.spcforexcel.com/knowledge/measurement-systems-analysis-gage-rr/attribute-gage-rr-studies-part-2/)).

## Miss rate

The share of the [red rabbits](#red-rabbit) that could be missed that your [poka-yokes](#poka-yoke) [missed](#miss), as a percentage. Lower is better. [`pym`](pym-command.md) shows a miss rate in a [zone](#zone), and pulls the [andon](#andon) cord for the whole [verification](#verification)'s miss rate alone. See [Miss rate](statuses-counts-and-miss-rates.md#miss-rate) for details.

**Where it comes from.** In attribute measurement system analysis, the miss rate is "the percentage of time that an appraiser did not reject a failing part": the misses over the opportunities for a miss ([SPC for Excel](https://www.spcforexcel.com/knowledge/measurement-systems-analysis-gage-rr/attribute-gage-rr-studies-part-2/)).

## Miss rate based on controlled red rabbits

The share of the [red rabbits](#red-rabbit) with [controls](#controls) that your [poka-yokes](#poka-yoke) [falsely accepted](#falselyaccepted), as a percentage. It leaves out the red rabbits with [no controls](#nocontrols), so it shows how well the poka-yokes that run your code detect defects, where the [miss rate](#miss-rate) also counts the code that no poka-yoke runs. See [Miss rate based on controlled red rabbits](statuses-counts-and-miss-rates.md#miss-rate-based-on-controlled-red-rabbits) for details.

## `NoControls`

A [red rabbit](#red-rabbit) has no [controls](#controls) if no [poka-yoke](#poka-yoke) ran the code it changes, or only poka-yokes that your test runner skipped ran it, so none can [reject](#rejected) it. [`pym`](pym-command.md) can't run a red rabbit through a poka-yoke that doesn't exist. A red rabbit with no controls is a [miss](#miss). See [`NoControls`](statuses-counts-and-miss-rates.md#nocontrols) for details.

**Where it comes from.** In a process failure mode and effects analysis (PFMEA), a team rates how likely the current controls of a step are to catch a defective part before it reaches the customer, and the worst rating, 10, is "No detection capability, no controls" ([Reliamag](https://reliamag.com/topics/guides/how-to-perform-fmea)).

## `Pending`

The status of a [red rabbit](#red-rabbit) that [`pym`](pym-command.md) hasn't run through your [poka-yokes](#poka-yoke) yet, which the [live HTML log](reporters-and-logs.md#the-live-html-log) shows while a [verification](#verification) goes on.

## Poka-yoke

A poka-yoke, or an error-proofing device, is one of your automated tests, such as a unit test, an integration test, or a system test. It is a check that should reject code with a [defect](#defect). Your test runner runs your poka-yokes, [`pym`](pym-command.md) runs [red rabbits](#red-rabbit) through them, and a poka-yoke should [reject](#rejected) a red rabbit but may [falsely accept](#falselyaccepted) it instead.

**Where it comes from.** In Lean manufacturing, a poka-yoke is "a device or mechanism that either prevents a human error from occurring or detects it immediately after it happens" ([Art of Lean](https://artoflean.com/reference/poka-yoke/)); in software, the error may also be an agent's. In English, "the concept now goes by mistake-proofing, error-proofing, and foolproofing" ([Art of Lean](https://artoflean.com/reference/poka-yoke/)), and Mary and Tom Poppendieck write of software's "mistake-proofing tests that do not let defects into the code, both at the unit and acceptance test level" ([*Implementing Lean Software Development*](https://www.informit.com/store/implementing-lean-software-development-from-concept-9780321437389)).

## Red rabbit

Your code with one known [defect](#defect), from one simulated [error](#error) in one [language construct](#language-construct), at one place in your code. [`pym`](pym-command.md) runs each red rabbit through your [poka-yokes](#poka-yoke), to learn whether one [rejects](#rejected) it.

**Where it comes from.** In a factory, a red rabbit is a known defective part, which a worker runs through a machine "to see if it rejects the part" ([ease.io](https://www.ease.io/blog/poka-yoke-verification/)).

## `Rejected`

A [red rabbit](#red-rabbit) is rejected if a [poka-yoke](#poka-yoke) failed while the red rabbit was in your code. A rejected red rabbit counts as [detected](#detected).

**Where it comes from.** In a factory, a poka-yoke or an inspector rejects a defective part, and running a red rabbit through it checks that it does ([ease.io](https://www.ease.io/blog/poka-yoke-verification/)).

## `RuntimeError`

The status of a [red rabbit](#red-rabbit) whose [poka-yokes](#poka-yoke) didn't each end in a result. A red rabbit with `RuntimeError` is in neither [miss rate](#miss-rate). See [`RuntimeError`](statuses-counts-and-miss-rates.md#runtimeerror) for details.

## Scope

The set of files that [`pym`](pym-command.md) makes [red rabbits](#red-rabbit) from is a [verification](#verification)'s scope. See [How to choose the files `pym` makes red rabbits from](../how-to/choose-the-files.md) and [`scope`](pym-config-kdl.md#scope) for details.

**Where it comes from.** In a failure mode and effects analysis (FMEA), the scope defines the focus and purpose of the analysis, and its boundaries "define what is included and excluded" ([Quality Assist](https://quasist.com/fmea/defining-scope-boundaries-assumptions-in-fmea/)).

## Static red rabbit

A [red rabbit](#red-rabbit) in code that runs once, when its file loads, rather than while a [poka-yoke](#poka-yoke) runs. [`pym`](pym-command.md) runs a static red rabbit through every poka-yoke that accepted your unchanged code in the [green rabbit test](#green-rabbit-test).

## `Timeout`

The status of a [red rabbit](#red-rabbit) whose [poka-yokes](#poka-yoke) ran past its time limit, with no poka-yoke failing first, or, with [`max-test-runner-reuse`](pym-config-kdl.md#max-test-runner-reuse) other than 1, whose code ran more than 100 times as often as it did in the green rabbit test. A red rabbit with `Timeout` is [detected](#detected). [`timeout-ms`](pym-config-kdl.md#timeout-ms) has the time limit's formula.

## Verification

One [error-proofing verification](#error-proofing-verification), which [`pym verify`](pym-command.md#pym-verify) starts, or an editor through [`pym serve`](pym-command.md#pym-serve).

**Where it comes from.** An error-proofing verification log is "the record of the regular checks that prove each error-proofing device still works" ([The Lean Suite](https://www.theleansuite.com/templates/error-proofing-verification-log)): each such check is one verification.

## Zone

One of the three colors in which [`pym`](pym-command.md) shows a [miss rate](#miss-rate), green, yellow, or red, as a gauge's zones show at a glance whether its reading is in the normal range. You set the miss rates over which the yellow and the red zones start, with [`zone.yellow`](pym-config-kdl.md#zoneyellow) and [`zone.red`](pym-config-kdl.md#zonered). See [Zones](statuses-counts-and-miss-rates.md#zones) for details.

**Where it comes from.** In Lean manufacturing's visual management, "Gauges have green/yellow/red zones painted on them so that a reading outside normal range is visible without knowing the specific setpoint", and "Every visual indicator must be connected to a defined response" ([Art of Lean](https://artoflean.com/reference/visual-management/)).
