---
name: setup
description: Set up or troubleshoot the mirtverse agent - check that R and the mirtverse package are in place and that the mirtverse MCP server is connected to Claude Code. Use when the mirtverse tools are missing, the server fails to start, or the user asks how to get started with the mirtverse agent.
---

# Set up the mirtverse agent

The skills of this plugin use the tools of the `mirtverse` MCP server. The
server is part of the mirtverse R package and runs on the user's computer,
so the user connects it once, separately from the plugin. It needs R (4.1
or later) and the mirtverse package.

Do not install software or connect the server yourself. Point the user to
the official instructions and help them follow along:

- R: The R Project's own download page, https://cran.r-project.org.
- The mirtverse package and the server connection: The "Install" section of
  the mirtverse agent guide,
  https://www.okanbulut.com/mirtverse/articles/mirtverse-agent.html#install.
  It covers Windows, where R is often not on the PATH, and a one-folder
  setup without the user-wide connection.

When the tools are missing:

1. Ask whether R and the mirtverse package are installed. If not, send the
   user to the pages above.
2. Ask the user to look at the connected servers with `/mcp`. If
   `mirtverse` is listed but not connected, ask them to reconnect it there
   or restart Claude Code. If it is not listed, send them to the "Install"
   section of the guide.
3. Once the server is connected, check that the tools (`project_overview`,
   `fit_model`, ...) are available and start with `project_overview`.

Data and results: The data files go in the folder the user opened in
Claude; the server works on the files there. Results are written to
`mirtverse-output/` in that folder. If a tool says a file is outside the
project folder, ask the user to open the folder that holds the data and
start a new session.
