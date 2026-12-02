# Agent crews: Language models that work together, with a person at every checkpoint

An **agent crew** is a small team of language models, each with its own
job, that works through the early stages of the [assessment
pipeline](https://www.okanbulut.com/mirtverse/articles/assessment-pipeline.md)
for you. One agent drafts the blueprint, one writes items, and one
checks them. They pass work to each other, and they stop whenever a
person should look: You approve the work, change it, or stop the crew.

The crew follows one rule: **Agents propose, R computes, people
decide.**

- Agents propose: Blueprints, items, revisions, bias screens.
- R computes: Every check is the same mirtverse function you would run
  by hand, so a key check or a coverage count is never the model’s
  opinion.
- People decide: Only
  [`decide()`](https://www.okanbulut.com/mirtverse/reference/decide.md)
  moves the crew past a checkpoint, and every decision is logged next to
  what the crew recommended.

Crews work with any model the ellmer package supports. Each agent can
use a different one, so a local Ollama model can write items while
Claude or GPT checks them, and no response data has to leave your
computer.

A two-minute demo shows a live run, from the brief to the crew log:

# An error occurred.

Unable to execute JavaScript.

## The roles

| Agent | Stage | What it does |
|----|----|----|
| `designer` | 0\. Blueprint | Drafts the construct, score use, content cells and target counts from your brief |
| `writer` | 1\. Item generation | Writes items for each cell, then revises items the checks flag |
| `reviewer` | 1 and 2 | Answers each multiple-choice item without the key; screens items for bias and accessibility before human review |

## A first run

``` r

library(mirtverse)

crew <- mv_crew(
  mv_agent("designer", provider = "claude"),
  mv_agent("writer",   provider = "ollama", model = "qwen3.5"),
  mv_agent("reviewer", provider = "openai"),
  budget_usd = 5)

p <- run_crew(mv_pipeline("Grade 6 fractions"), crew,
              brief = "A 20-item multiple-choice quiz on adding and subtracting
                       fractions for grade 6 students, used to plan instruction.")
```

The designer drafts a blueprint, and the crew stops, because a blueprint
a model wrote always needs a person’s approval:

    == Crew checkpoint: Blueprint ==
    Blueprint always needs a person's approval.
    Recommended: Approve: no review or block flags are open.

    The designer's blueprint cells:
      Like denominators / application          6 items
      Unlike denominators / application        8 items
      Mixed numbers / application              6 items

    Next: decide(p, "approve"), decide(p, "edit", drop = ...) or decide(p, "stop").

If the blueprint needs changes, change it with
[`set_blueprint()`](https://www.okanbulut.com/mirtverse/reference/set_blueprint.md)
and tell the crew with `decide(p, "edit")`. Otherwise approve it:

``` r

p <- decide(p, "approve", note = "Matches the grade 6 curriculum")
```

The crew moves on. The writer writes items; the reviewer answers each
one without the key; the writer revises every item whose key the
reviewer disputed or whose distractor it found weak, and the reviewer
checks again, up to `max_rounds` times. Then the crew stops if any flags
are still open:

    == Crew checkpoint: Item generation ==
    Item generation left open flags: 1 block, 2 review.
    Recommended: Edit: 1 block flag(s) remain; fix or reject those items, or override with a reason.

    Open flags (1 block, 2 review):
      #6 [block] key_check: G011 (key C, verifier chose B)
      #7 [review] near_duplicate: G003 & G014 (similarity = 0.91)
      #8 [review] distractor: G017 (D (implausible))

Reject items you do not want; the crew writes replacements for cells
that are now short and stops again:

``` r

p <- decide(p, "edit", drop = c("G011", "G014"), note = "Disputed key; duplicate")
p <- decide(p, "approve", note = "G017's distractor is fine for this grade")
```

## Human review

Generated items always need human content and sensitivity review. The
reviewer agent screens every item first, and the crew writes a review
packet with its notes in the `ai_screen` column. Then it waits for
people:

    == Crew checkpoint: Item review ==
    Items need human content and sensitivity review before field testing.
    Next: Have reviewers fill in ./review-packet.csv, then
    decide(p, "approve", reviews = "./review-packet.csv").

Send the packet to at least two reviewers, then read it back:

``` r

p <- decide(p, "approve", reviews = "review-packet.csv")
```

The reviewers’ decisions set each item’s status, and the crew stops once
more if they raised flags (for example a sensitivity concern).

## What the crew did

[`crew_log()`](https://www.okanbulut.com/mirtverse/reference/crew_log.md)
lists every step: Which agent did what, how many requests it made and
what they cost (as reported by ellmer), each checkpoint, and each
decision with what the crew recommended.

``` r

crew_log(p)
```

Everything ran through ordinary pipeline functions, so the pipeline’s
code reads like a script you could have written yourself, and
[`pipeline_report()`](https://www.okanbulut.com/mirtverse/reference/pipeline_report.md)
lists every flag and decision:

``` r

cat(p$code, sep = "\n")
#> library(mirtverse)
#> p <- mv_pipeline("Grade 6 fractions")
#> # Agent crew (run_crew()):
#> #   designer: Claude (claude-opus-5-5)
#> #   writer: Ollama (qwen3.5)
#> #   reviewer: OpenAI GPT
#> p <- set_blueprint(p, cells = data.frame(content = c(...), n = c(...)), ...)
#> p <- acknowledge(p, id = 2L, note = "Approved at crew checkpoint: Matches ...")
#> p <- generate_items(p, provider = crew$writer, verify = FALSE)
#> p <- verify_items(p, ids = c("G001", ...), provider = crew$reviewer)
#> p <- revise_items(p, ids = c("G004", "G011"), provider = crew$writer, verifier = crew$reviewer)
#> ...
```

## Choosing when the crew stops

`mv_crew(ask = )` sets how cautious the crew is:

- `"review"` (the default): Stop after any stage that leaves open
  `review` or `block` flags.
- `"block"`: Stop only at `block` flags.
- `"always"`: Stop after every stage.

Some stops do not depend on `ask`: A blueprint the designer drafted
(change this with `ask_stages`), and human review, which always needs
people.

## In the workbench

[`launch_workbench()`](https://www.okanbulut.com/mirtverse/reference/launch_workbench.md)
has an **Agents** tab. Write a brief, pick a provider and model for each
agent, and press *Start the crew*. At each checkpoint the tab shows why
the crew stopped, what it recommends, the open flags and what the agents
proposed. Approve, select items to reject, or stop the crew; at human
review, download the packet and upload it when it is filled in. To open
a pipeline that is waiting in R:

``` r

launch_workbench(pipeline = p)
```

## Any model, any provider

`provider` takes `"claude"`, `"openai"`, `"ollama"` or `"replay"`. For
anything else ellmer supports, pass a chat object:

``` r

writer <- mv_agent("writer", chat = ellmer::chat_google_gemini(),
                   instructions = "Use Canadian spelling and metric units.")
```

`instructions` adds your own guidance to every request the agent sends,
such as a style guide or a list of topics to avoid.

## The same analysis tools for any chat

The analysis tools behind the [mirtverse agent for
Claude](https://www.okanbulut.com/mirtverse/articles/mirtverse-agent.md)
are also available to any ellmer chat with
[`mv_tools()`](https://www.okanbulut.com/mirtverse/reference/mv_tools.md).
The model then fits models, checks items and DIF, scores people and
writes reports by calling mirtverse, so the numbers come from R, not
from the model:

``` r

chat <- ellmer::chat_openai(model = "gpt-5.6")
chat$register_tools(mv_tools("~/projects/math-test"))
chat$chat("Fit a model to exam.csv and tell me which items need attention.")
```

## Limits

A crew speeds up drafting; it does not replace judgment. Generated items
are drafts until people review them, and their statistics come from a
field test, not from the models. Read the items, not only the flags.
Model answers can change from run to run;
[`mv_llm_record()`](https://www.okanbulut.com/mirtverse/reference/mv_llm_replay.md)
keeps a run so it can be replayed exactly.
