# Agents and crews that run pipeline stages with a person at each checkpoint

An agent is a language model with a role. A crew is a team of agents
that runs the early stages of an assessment pipeline
([`mv_pipeline()`](https://www.okanbulut.com/mirtverse/reference/mv_pipeline.md))
for you and stops at checkpoints, where a person approves the work,
changes it, or stops the run. The agents propose; every check is the
same mirtverse code you would run by hand
([`set_blueprint()`](https://www.okanbulut.com/mirtverse/reference/set_blueprint.md),
[`generate_items()`](https://www.okanbulut.com/mirtverse/reference/generate_items.md),
[`verify_items()`](https://www.okanbulut.com/mirtverse/reference/generate_items.md),
[`review_packet()`](https://www.okanbulut.com/mirtverse/reference/review_packet.md));
and only a person can move the crew past a checkpoint, with
[`decide()`](https://www.okanbulut.com/mirtverse/reference/decide.md).

## Usage

``` r
mv_agent(
  role = crew_roles,
  provider = NULL,
  model = NULL,
  chat = NULL,
  instructions = NULL,
  name = NULL
)

mv_crew(
  ...,
  ask = c("review", "block", "always"),
  ask_stages = "blueprint",
  max_rounds = 2,
  budget_usd = NULL,
  n = NULL,
  dir = "."
)
```

## Arguments

- role:

  the agent's role: `"designer"`, `"writer"` or `"reviewer"`.

- provider, model:

  the language model: `"claude"`, `"openai"`, `"ollama"` or `"replay"`
  (recorded answers, see
  [`mv_llm_replay()`](https://www.okanbulut.com/mirtverse/reference/mv_llm_replay.md))
  and a model name. Defaults to the provider set with
  [`mv_ask_setup()`](https://www.okanbulut.com/mirtverse/reference/mv_ask_setup.md).

- chat:

  optional chat object from ellmer (for example
  `ellmer::chat_openai(model = "gpt-5.6")`), used instead of `provider`.
  The agent sends each request to a fresh copy of it with its own
  instructions. A function that takes a system prompt and returns an
  object with a `chat_structured()` method also works.

- instructions:

  optional extra instructions for this agent, added to every request it
  sends (for example a style guide for the writer).

- name:

  optional label for the agent in the crew log; defaults to the role.

- ...:

  agents from `mv_agent()`, at most one per role. A role left out gets
  an agent with the default provider; a missing reviewer falls back to
  the writer's model.

- ask:

  when the crew stops for a person: `"review"` (the default) stops after
  any stage that leaves open `review` or `block` flags, `"block"` only
  at open `block` flags, and `"always"` after every stage.

- ask_stages:

  stages where the crew always stops, whatever the flags say. By default
  a blueprint the designer drafted is always shown to a person. Human
  review (stage 2) always stops, because people fill in the review
  packet.

- max_rounds:

  the most times the writer revises flagged items (and the reviewer
  checks them again) before a person sees them.

- budget_usd:

  optional spending limit in US dollars for the whole crew. Before each
  request the crew adds up what its agents have spent (as reported by
  ellmer) and stops at the limit.

- n:

  items to write per blueprint cell and item type; defaults to enough to
  cover each cell's target (see
  [`generate_items()`](https://www.okanbulut.com/mirtverse/reference/generate_items.md)).

- dir:

  folder for the review packet; defaults to the working directory.

## Value

`mv_agent()` returns an object of class `mv_agent`.

`mv_crew()` returns an object of class `mv_crew`.

## Details

The roles:

- `designer`: Drafts the blueprint (construct, score use, content cells
  and their target counts) from a plain-language brief.

- `writer`: Writes items for the blueprint's cells and revises the items
  the checks flag
  ([`revise_items()`](https://www.okanbulut.com/mirtverse/reference/revise_items.md)).

- `reviewer`: Answers each multiple-choice item without the key to check
  it
  ([`verify_items()`](https://www.okanbulut.com/mirtverse/reference/generate_items.md))
  and screens items for bias and accessibility problems before human
  review
  ([`review_packet()`](https://www.okanbulut.com/mirtverse/reference/review_packet.md)
  with `ai_screen = TRUE`).

Each agent can use a different provider and model, so a local Ollama
model can write items while Claude or GPT reviews them. An agent can
also wrap any chat object from the ellmer package (`chat`), so providers
that
[`mv_ask_setup()`](https://www.okanbulut.com/mirtverse/reference/mv_ask_setup.md)
does not list work too.

## See also

[`run_crew()`](https://www.okanbulut.com/mirtverse/reference/run_crew.md),
[`decide()`](https://www.okanbulut.com/mirtverse/reference/decide.md),
[`crew_log()`](https://www.okanbulut.com/mirtverse/reference/crew_log.md)

## Examples

``` r
writer <- mv_agent("writer", provider = "ollama", model = "qwen3.5")
reviewer <- mv_agent("reviewer", provider = "claude")
crew <- mv_crew(mv_agent("designer", provider = "claude"), writer, reviewer,
                budget_usd = 5)
crew
#> <mv_crew>
#>   designer  Claude (claude-opus-5-5)
#>   writer    Ollama (qwen3.5)
#>   reviewer  Claude (claude-opus-5-5)
#> Stops: at open review or block flags; always at blueprint, review; up to 2 revision round(s); budget $5.00
```
