# mirtverse analysis tools for any ellmer chat

Returns the analysis tools of the mirtverse agent
([`mv_agent_server()`](https://www.okanbulut.com/mirtverse/reference/mv_agent_server.md))
as ellmer tools, so any chat from ellmer (Claude, OpenAI, Gemini, a
local Ollama model, and others) can fit IRT models, check items and DIF,
score people, draw plots and write reports on the data in a project
folder. The same tools serve the MCP server, so an analysis gives the
same results whichever client runs it. Register them with
`chat$register_tools()`.

## Usage

``` r
mv_tools(project = ".", allow_run = FALSE, tools = NULL)
```

## Arguments

- project:

  the project folder that holds the data; outputs go to its
  `mirtverse-output` subfolder.

- allow_run:

  logical; include `run_r`, which lets the model run any R code in this
  R session. Off by default.

- tools:

  optional names of the tools to return (default all).

## Value

A list of ellmer tool definitions. The R code of every step is kept; the
`save_script` tool writes it to a file.

## Details

The numbers come from mirtverse, not from the model: A tool runs the
analysis in R and returns its results as text. Plots are saved in the
project's `mirtverse-output` folder.

## See also

[`mv_agent_server()`](https://www.okanbulut.com/mirtverse/reference/mv_agent_server.md)
for the same tools over MCP.

## Examples

``` r
if (FALSE) { # \dontrun{
chat <- ellmer::chat_openai(model = "gpt-5.6")
chat$register_tools(mv_tools("~/projects/math-test"))
chat$chat("Fit a model to exam.csv and tell me which items need attention.")
} # }
```
