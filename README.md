# ABAP AI Bridge: Older Releases

The [ABAP AI Bridge](https://github.com/abap-ai-bridge/ai-bridge) for on-premise systems from 7.50 on that cannot use [ai-bridge-fiori](https://github.com/abap-ai-bridge/ai-bridge-fiori): the HTTP entry point as an SICF service and the maintenance in SAP GUI. Everything is Standard ABAP, without RAP, CDS, Fiori and HTTP services.

**Status: nothing here has ever run on an old release.** We have no such system. Do not use it in production, and start in a sandbox. See [What was checked](#what-was-checked). If you try it on a real system, please open an issue with your release and the result.

| Package | Content | Needs |
| --- | --- | --- |
| `ZAIB_LEGACY_HTTP` | `ZCL_AIB_HTTP_SICF`, handler of the SICF service `/sap/zaib_mcp` | base, mcp |
| `ZAIB_LEGACY_ADMIN` | report `ZAIB_MAINTAIN` for toolsets, tools, access points and locks | base |
| `ZAIB_LEGACY_AGENT` | report `ZAIB_MAINTAIN_AGENT` for connections, models and limits of processes | base, agent |

On S/4HANA from 2023 on use ai-bridge-fiori instead. Both work on the same tables with the same rules.

## Installation

From `SAP_BASIS` 7.55 on you can try [ai-bridge-legacy-install](https://github.com/abap-ai-bridge/ai-bridge-legacy-install) with the [abapgit-installation-kit](https://github.com/brandeis-consulting/abapgit-installation-kit). The kit cannot run on older releases. There, and if classes cannot be activated, use the zip files described here.

You need a current [abapGit](https://docs.abapgit.org/user-guide/getting-started/install.html) in the system, and Git and Node.js 24 on your computer.

The shared repositories are made for ABAP Cloud too. Their files name a language version that an old release does not know, and their unit tests use test classes that came later. So do not pull them directly. This writes files without both into the folder `dist`:

```
git clone https://github.com/abap-ai-bridge/ai-bridge-legacy
cd ai-bridge-legacy
npm ci
npm run export
```

Create a package for each zip file and an offline repository for it in abapGit, then import and activate in this order:

| Zip file | Package, for example | Needed |
| --- | --- | --- |
| `ai-bridge-base.zip` | `ZAIB_BASE` | always |
| `ai-bridge-mcp.zip` | `ZAIB_MCP` | always |
| `ai-bridge-agent.zip` | `ZAIB_AGENT` | always |
| `ai-bridge-onprem.zip` | `ZAIB_ONPREM` | only if ABAP itself shall ask a language model |
| `ai-bridge-legacy.zip` | `ZAIB_LEGACY` | always |

Not in the files: unit tests and the class `ZCL_AIB_AGENT_SETUP`, which needs a newer interface. Create connection and model with `ZAIB_MAINTAIN_AGENT` instead. The remaining setup for a model is in [ai-bridge-onprem](https://github.com/abap-ai-bridge/ai-bridge-onprem#setup).

Never connect these packages to the online repositories and commit from there: the language version would get lost for everybody.

## HTTP entry point

Check in transaction `SICF` that the service `/sap/zaib_mcp` exists and is active. If it is missing, create `zaib_mcp` below `/default_host/sap` with the handler class `ZCL_AIB_HTTP_SICF` and activate it.

The address is `https://<host>:<port>/sap/zaib_mcp/<access point>`. It differs from the address on 2023, which is `/sap/bc/http/sap/zaib_mcp/`. The user signs in as at every other SICF service, every call runs with the authorizations of this user. Only offer it over HTTPS. Calls and clients are described in [ai-bridge-mcp](https://github.com/abap-ai-bridge/ai-bridge-mcp).

Tools on RAP business objects work here only if the package `ZAIB_RAP_TOOLS` of [ai-bridge-fiori](https://github.com/abap-ai-bridge/ai-bridge-fiori) is installed too. Their superclass and the transaction control that the entry point then uses are in there. Without it, do not write such tools for this entry point: a tool that needs `CONVERT KEY` would break off after the data was saved.

## Maintenance

Start the reports with `SA38` or give them a transaction of your own. The lists show what you may maintain, colored words are links.

1. `ZAIB_MAINTAIN`, *Toolsets*: create a toolset and release it. *Log in SAP* sets [how much is logged](https://github.com/abap-ai-bridge/ai-bridge-base#how-much-is-logged), here and at the access point. *Data protection* gives the AI [placeholders instead of real values](https://github.com/abap-ai-bridge/ai-bridge-base#data-protection). Maintain it at the fields of all released tools first.
2. *Tools*: create a tool with toolset, CDS view and description. Choose *Add fields of the view*, then click one field and make it a *Mandatory filter*. Release the tool. *Ask before a change* decides for a tool that changes data whether [a person must agree first](https://github.com/abap-ai-bridge/ai-bridge-base#confirmation-before-a-change). *How the call runs* lets long calls run [in the background](https://github.com/abap-ai-bridge/ai-bridge-base#long-calls-in-the-background), as a job of the person, who needs `S_BTCH_JOB` with `JOBACTION` = `RELE` for it. Without that the client waits. *Show the result* also shows it as a [table in the chat](https://github.com/abap-ai-bridge/ai-bridge-base#results-as-a-table-in-the-chat), if the client can do that.
3. *Access points*: create one. *Add* assigns toolsets to a server and single tools to a process. Release it. The kind cannot be changed later.
4. *Skills*: create one with a toolset and a description, choose *Change the text*, then release it. A [skill](https://github.com/abap-ai-bridge/ai-bridge-base#skills) tells the model how to do one kind of work with the tools.
5. *Locks* close an access point, a toolset or a tool at once.

**Source of a tool:** for a CDS view it is the name of the view. For a tool with [its own code](https://github.com/abap-ai-bridge/ai-bridge-base#tools-with-their-own-code) it is the name of the local class without `LCL_`: `INVOICE_CHECK` is `lcl_invoice_check`. The line *Kind* shows which of the two a tool is, it follows from the handler class.

**Access control of views:** a view without access control (DCL) shows all rows to everybody who may use the tool. On a new release `@AccessControl.authorizationCheck: #MANDATORY` makes the system refuse to read such a view, an old release does not know this value. Without it the report asks you to confirm that the view has an access control. It cannot check your answer. So look at the view first and test the tool with a user who has few authorizations.

| Who may change what | Authorization with activity 02 |
| --- | --- |
| toolsets, their tools and skills | `ZAIB_TOOL` for the toolset |
| access points | `ZAIB_ACC` for the access point, and `ZAIB_TOOL` for the toolset when you add something |
| connections and models | `ZAIB_CONN` for the connection |
| model and limits of a process | `ZAIB_ACC` for the process |

Locks need `ZAIB_LOCK`: activity 03 shows, 05 locks, 95 unlocks. The reports themselves have no authorization object.

**Transports:** toolsets, tools, skills, access points and the settings of processes are customizing. If the client records changes automatically (`SCC4`), the report asks for a customizing request and records the entries. If the client is closed, nothing is changed. With *Changes without automatic recording* nothing is recorded. Locks, connections and models belong to one system and are never recorded.

Descriptions of tools per language (`ZAIB_TOOL_TEXT`) have no screen yet.

## What was checked

| Checked | How |
| --- | --- |
| Syntax of all five exported repositories against 7.50 | [abaplint](https://abaplint.org), on every push. It does not know which classes, function modules and tables of SAP exist in which release |
| Rules of the maintenance, splitting of texts, parts of the address | unit tests on Node.js, on every push |
| ABAP Platform 2023 (7.58) | all objects can be activated and the 34 unit tests are green in the system. The keys for recording in requests match the dictionary for all eight tables |
| **Not checked** | import with abapGit, SICF service, both reports with their screens, recording in requests and real calls, on any release. On releases below 2023 nothing at all was run |

## Development

Needs Node.js 24, no SAP system: `npm ci`, then `npm run lint`, `npm run unit` and `npm run export-check`. GitHub Actions runs all three. `AIB_BASE=<folder>` uses a local copy of ai-bridge-base, in the same way `AIB_MCP`, `AIB_AGENT` and, for the export, `AIB_ONPREM`.

The code stays in ABAP 7.50 syntax. The reports contain only screens and lists, all rules are in `ZCL_AIB_MAINTAIN` and `ZCL_AIB_MAINTAIN_AGENT`. A rule that changes in ai-bridge-fiori must change here too.

## License

Apache License 2.0
