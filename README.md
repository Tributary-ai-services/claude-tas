# claude-tas

Run [Claude Code](https://docs.claude.com/en/docs/claude-code) through the **TAS AIQG gateway**. One command starts a normal Claude Code session whose requests go to `https://gateway.air-ops.net` instead of straight to Anthropic, so they are scanned, attributed, cost-accounted and grouped into reports in the AIQG dashboard.

It is **opt-in and local to one process**. Plain `claude` is never modified and keeps talking to Anthropic directly. If anything is wrong with the gateway, run `claude`; there is nothing to undo.

**Three ways to use it, all with the same account, key and token:**

1. [**Claude Code**](#quick-start): the `claude-tas` launcher.
2. [**curl**](#with-curl): call the API directly.
3. [**Your own code**](#from-code): point the Anthropic or OpenAI SDK at the gateway, or [redirect an existing program](#from-code) with two environment variables.

> **Read this before you switch:** a gateway session uses API-key authentication, not your claude.ai login. A few Claude Code features depend on that login and will not be there. See [What is different](#what-is-different-when-you-use-the-api-version-of-claude).

## Quick start

You need an AIQG account (ask John for access), Claude Code installed, and macOS, Linux or WSL. Windows without WSL is not supported.

**1. Sign in** at <https://aiqg.air-ops.net>.

**2. Store your own Anthropic API key:** **Settings ▸ Provider Keys** ▸ Anthropic ▸ paste your `sk-ant-…` key ▸ accept the one-time consent ▸ click **Test**. Your Anthropic account needs a purchased API balance; promotional credit and subscription plans do not pay for API calls.

**3. Issue a gateway token:** **Settings ▸ API tokens**. Label it `claude-code-<yourname>`, set **Source app** to `claude-code`, issue it in your **home org**, and **copy it immediately**. It starts with `tas_qg_live_` and is shown once.

**4. Install:**

```bash
curl -fsSL https://raw.githubusercontent.com/Tributary-ai-services/claude-tas/main/install.sh | bash
```

The installer downloads `claude-tas` to `~/.local/bin`, asks for your token (hidden input) and stores it in `~/.config/aiqg/tokens.env` with mode 600. It does not edit your shell config and does not use `sudo`.

**5. Check and run:**

```bash
claude-tas --check    # a real 8-token completion through the gateway
claude-tas            # Claude Code, through the gateway
```

### Prefer to read it first?

```bash
curl -fsSLO https://raw.githubusercontent.com/Tributary-ai-services/claude-tas/main/install.sh
less install.sh
bash install.sh
```

Or skip the installer entirely: download [`claude-tas`](https://raw.githubusercontent.com/Tributary-ai-services/claude-tas/main/claude-tas) from your browser (save it without a `.txt` extension), then:

```bash
mkdir -p ~/.local/bin ~/.config/aiqg
mv ~/Downloads/claude-tas ~/.local/bin/claude-tas && chmod +x ~/.local/bin/claude-tas
printf 'TAS_GATEWAY_TOKEN=tas_qg_live_PASTE_HERE\n' > ~/.config/aiqg/tokens.env
chmod 600 ~/.config/aiqg/tokens.env
```

If `claude-tas: command not found`, add `export PATH="$HOME/.local/bin:$PATH"` to `~/.bashrc` or `~/.zshrc` and open a new terminal.

## Commands

| Command | What it does |
|---|---|
| `claude-tas` | Starts Claude Code through the gateway. Extra arguments go to `claude`, e.g. `claude-tas -p "explain this repo"`. |
| `claude-tas --check` | Resolves your token and runs a real completion on each pinned model. Spends a few tokens. |
| `claude-tas --env` | Prints the environment it would set (token truncated) and exits. Nothing is sent. |
| `claude-tas --version` | Prints the launcher version. |
| `claude` | Plain Claude Code, direct to Anthropic. Unaffected. |

## Configuration

Everything has a default. Set these in your shell, or on one line (`TAS_MODEL=claude-sonnet-5-5 claude-tas`).

| Variable | Default | Meaning |
|---|---|---|
| `TAS_GATEWAY_TOKEN` | read from the token file | Your `tas_qg_live_…` token. The older names `AIQG_DOGFOOD_TAS_AUTH_TOKEN` and `AIQG_TEST_TAS_AUTH_TOKEN` are still read from the file. |
| `TAS_TOKEN_ENV` | `~/.config/aiqg/tokens.env` | Env file that holds the token. |
| `TAS_GATEWAY` | `https://gateway.air-ops.net` | Gateway base URL. |
| `TAS_MODEL` | `claude-opus-5-5` | Pins the main model **and every model tier** (see below). |
| `TAS_OPUS_MODEL` | same as `TAS_MODEL` | Let the Opus tier differ from the main model. |
| `TAS_HAIKU_MODEL` | `claude-haiku-4-5` | The small/fast model, used for background work. |
| `TAS_FLOW_ID` | `claude-tas-<user>-<opus\|sonnet\|haiku>` | Grouping key for reports. Reuse one id across launches to count them as one task. |
| `TAS_MAX_OUTPUT_TOKENS` | 16000 (Sonnet: 12000) | Per-response output cap. |

Each request carries these headers, set for you: `TAS-Workflow: code_generation`, `TAS-Source-App: claude-code`, `TAS-Prompt-Cache: passthrough`, `TAS-Flow-Id` and `X-Request-ID` (both the flow id).

## Use the gateway as a proxy (any client, any language)

`claude-tas` is only a convenience wrapper. The gateway itself is an HTTPS endpoint that speaks the Anthropic Messages API and an OpenAI-compatible API, so anything that lets you change a base URL can use it. Steps 1 to 3 of the quick start (account, stored Anthropic key, token) are the same.

**Base URL:** `https://gateway.air-ops.net`
**Credential:** your `tas_qg_live_…` token, in the slot your client already uses for an API key. Either `x-api-key: <token>` or `Authorization: Bearer <token>` works. The token must keep its `tas_qg_live_` prefix, because the gateway recognises it by that prefix. Your Anthropic key is never sent from your machine; the gateway injects the one you stored.

### Endpoints

Only these paths are published. Anything else returns 404.

| Path | API |
|---|---|
| `POST /v1/messages` | Anthropic Messages (streaming supported) |
| `POST /v1/messages/count_tokens` | Anthropic token counting |
| `POST /v1/chat/completions` | OpenAI Chat Completions |
| `POST /v1/completions` | OpenAI Completions |
| `POST /v1/responses` | OpenAI Responses |
| `POST /v1/embeddings` | OpenAI embeddings |

`GET /v1/models` is not published. Use model ids directly, for example `claude-opus-5-5`, `claude-sonnet-5-5` or `claude-haiku-4-5`. The chat-completions path routes Claude model ids to Anthropic and adds a `router_metadata` object to the response.

### With curl

```bash
export TAS_GATEWAY_TOKEN=tas_qg_live_PASTE_HERE

curl -sS https://gateway.air-ops.net/v1/messages \
  -H "x-api-key: $TAS_GATEWAY_TOKEN" \
  -H 'anthropic-version: 2023-06-01' \
  -H 'content-type: application/json' \
  -d '{
    "model": "claude-haiku-4-5",
    "max_tokens": 100,
    "messages": [{"role": "user", "content": "Say hello in 3 words."}]
  }'
```

Add `"stream": true` to the body and `-N` to curl to see the server-sent events (`message_start`, `content_block_delta`, … `message_stop`).

The same request in OpenAI format, with the token as a Bearer credential:

```bash
curl -sS https://gateway.air-ops.net/v1/chat/completions \
  -H "Authorization: Bearer $TAS_GATEWAY_TOKEN" \
  -H 'content-type: application/json' \
  -d '{
    "model": "claude-haiku-4-5",
    "max_tokens": 100,
    "messages": [{"role": "user", "content": "Say hello in 3 words."}]
  }'
```

Count tokens before sending:

```bash
curl -sS https://gateway.air-ops.net/v1/messages/count_tokens \
  -H "x-api-key: $TAS_GATEWAY_TOKEN" \
  -H 'anthropic-version: 2023-06-01' \
  -H 'content-type: application/json' \
  -d '{"model": "claude-haiku-4-5", "messages": [{"role": "user", "content": "Hello"}]}'
```

### From code

Point the SDK's base URL at the gateway and use your token as the API key.

**Python** (`pip install anthropic openai`):

```python
import os
import anthropic
import openai

token = os.environ["TAS_GATEWAY_TOKEN"]

# Anthropic SDK: base_url has NO /v1; the SDK adds /v1/messages itself.
client = anthropic.Anthropic(
    base_url="https://gateway.air-ops.net",
    api_key=token,
    default_headers={"TAS-Source-App": "my-app", "TAS-Workflow": "single_turn_qa"},
)
msg = client.messages.create(
    model="claude-haiku-4-5",
    max_tokens=100,
    messages=[{"role": "user", "content": "Say hello in 3 words."}],
)
print(msg.content[0].text)

# Streaming
with client.messages.stream(
    model="claude-haiku-4-5",
    max_tokens=100,
    messages=[{"role": "user", "content": "Count 1 to 3."}],
) as stream:
    print("".join(stream.text_stream))

# OpenAI SDK: base_url DOES end in /v1.
oc = openai.OpenAI(base_url="https://gateway.air-ops.net/v1", api_key=token)
r = oc.chat.completions.create(
    model="claude-haiku-4-5",
    max_tokens=100,
    messages=[{"role": "user", "content": "Say hello in 3 words."}],
)
print(r.choices[0].message.content)
```

**TypeScript / Node** (`npm install @anthropic-ai/sdk`): the options are named differently but work the same way.

```ts
import Anthropic from "@anthropic-ai/sdk";

const client = new Anthropic({
  baseURL: "https://gateway.air-ops.net", // no /v1
  apiKey: process.env.TAS_GATEWAY_TOKEN,
  defaultHeaders: { "TAS-Source-App": "my-app" },
});

const msg = await client.messages.create({
  model: "claude-haiku-4-5",
  max_tokens: 100,
  messages: [{ role: "user", content: "Say hello in 3 words." }],
});
console.log(msg.content);
```

**No code changes at all.** The Anthropic SDKs read two environment variables, so an existing program can be redirected without editing it:

```bash
export ANTHROPIC_BASE_URL=https://gateway.air-ops.net
export ANTHROPIC_API_KEY=$TAS_GATEWAY_TOKEN
python my_script.py
```

The Python examples above were run against the live gateway with the current Anthropic and OpenAI SDKs. The TypeScript example uses the same wire format but has not been run.

### Claude Code without the launcher

`claude-tas` sets a handful of environment variables for you. To do it by hand, for a different launcher or a CI job:

```bash
ANTHROPIC_BASE_URL=https://gateway.air-ops.net \
ANTHROPIC_AUTH_TOKEN=$TAS_GATEWAY_TOKEN \
ANTHROPIC_MODEL=claude-opus-5-5 \
claude
```

Use `claude-tas --env` to see the full set it would apply, including the model pins and headers.

### Optional request headers

None of these are required. They label your traffic so it can be grouped in AIQG reports. Send them on any endpoint.

| Header | Meaning |
|---|---|
| `TAS-Source-App` | Name of the calling app, up to 128 characters. `claude-tas` sends `claude-code`. |
| `TAS-Workflow` | What the request is for. One of `single_turn_qa`, `rag`, `agentic`, `summarization`, `code_generation`, `classification_extraction`. Any other value is ignored, and the gateway classifies the request itself. |
| `TAS-Flow-Id` | Groups related requests into one unit of work, so a multi-step task is counted as one. |
| `TAS-Conversation-Id` | Identifies the conversation a request belongs to. |
| `TAS-Prompt-Cache` | `passthrough` (default) leaves your own `cache_control` breakpoints alone. `auto` lets the gateway place them for you. |

These `TAS-*` headers are removed before the request is forwarded to Anthropic.

## What is different when you use the API version of Claude

A gateway session authenticates with an API-key-style token, not with your claude.ai login. Claude Code treats those as different accounts. The items marked **observed** are things this tooling prints or measures. The items marked **expected** follow from the login difference and have not been tested here; verify before you depend on them.

### Not available, or different

| Area | What changes |
|---|---|
| **claude.ai connectors** (Gmail, Drive, Calendar, etc.) | **Observed.** Disabled. Claude Code prints "claude.ai connectors are disabled because an auth source is set" on every launch. That warning is expected and cannot be switched off while a token is in the auth slot. Connectors you configured locally (`.mcp.json`, `claude mcp add`) are a different mechanism and still work. |
| **Your subscription** (Pro/Max usage limits and plan benefits) | **Observed (billing).** Not used. Requests are billed per token to the Anthropic key you stored under Provider Keys. A subscription never pays for API calls. |
| **Auto mode's server-side safety checks** | **Observed.** The gateway re-serialises each request, so fields it does not model, such as `safeguards`, are dropped. The launcher therefore sets `CLAUDE_CODE_AUTO_MODE_SERVER=0`. Auto mode's classifier requests are then billed to you as ordinary token usage instead of being free. A gateway session can cost more than the same work sent directly. |
| **Model choice** | **Observed.** The launcher pins the main model and all tiers (Opus, Sonnet, Haiku, Fable, small-fast) to the one model in `TAS_MODEL`, so a session stays on one model. Tier switching inside Claude Code will not leave it. Use `TAS_MODEL=… claude-tas` to pick a different one. |
| **Output length on Sonnet** | **Observed.** Capped at 12,000 tokens per response, because longer Sonnet responses were measured not to deliver through the gateway. Opus uses Claude Code's own default. Override with `TAS_MAX_OUTPUT_TOKENS`. |
| **Models the gateway does not serve** | **Observed.** A model pin only works if the gateway has it in its catalog. Otherwise `--check` fails with "could not estimate costs". |
| **Subscription-account features**: Remote Control, Claude Code on the web / cloud sessions, `/login`-based account and usage screens | **Expected, untested.** These depend on being signed in to claude.ai, so expect them to be missing or to show nothing useful in a gateway session. Use plain `claude` for them. |
| **Anything outside the gateway's allowlist** | **Observed.** Only the messages endpoints are published: `POST /v1/messages` and `POST /v1/messages/count_tokens`. Other endpoints Claude Code may call (for example `HEAD /api/hello`) are not served. |
| **Gateway as a proxy** | **Observed.** It is not a pass-through. It parses, scans, routes and re-serialises each request, so body fields it does not model are discarded. |

### Known accounting gaps (measured October 2026, may have changed)

- `count_tokens` under-reported by about a third when tools were present, so Claude Code's idea of its remaining context window can be too generous.
- Streamed responses reported `usage.input_tokens: 0` to the client, so Claude Code's own cost display is unreliable. The gateway's records are correct.

### Works

Streaming, tool use, extended thinking and Anthropic's beta headers go through. Prompt caching works: Claude Code's own three cache breakpoints are carried as sent (hence `TAS-Prompt-Cache: passthrough`), and cache creation and read tokens are reported. Scanning detects and records sensitive content, and the policy is log-only, so nothing in your prompt is rewritten.

## Privacy: what the gateway sees

Traffic passes through TAS infrastructure on its way to Anthropic. Requests are scanned for sensitive content, and the gateway records per-request metadata: model, token counts and cost, the workflow and source-app labels, your flow id, and policy findings. Your stored Anthropic key is encrypted at rest and used only to call Anthropic on your behalf. Use plain `claude` for anything you do not want to pass through TAS.

## Troubleshooting

| Symptom | Likely cause |
|---|---|
| `no token. Set TAS_GATEWAY_TOKEN, or create …` | No token file and no environment variable. Re-run the installer, or follow the manual steps above. |
| `token does not start with tas_qg_live_` | You pasted something else, most often your Anthropic key. Use the token from **Settings ▸ API tokens**. |
| `gateway rejected the token (401/403)` | The token was revoked or has a stray space or quote. Issue a new one. |
| `401 authentication_error: AIQG ingress requires a recognized TAS-Auth token` (curl or SDK) | The token is missing, wrong, or does not start with `tas_qg_live_`. Check the `x-api-key` or `Authorization: Bearer` value. |
| `404` on a path you expected to work | Only the six paths in [Endpoints](#endpoints) are published. `/v1/models` is not one of them. |
| `cannot reach https://gateway.air-ops.net` | Network or DNS problem on your side. |
| `could not estimate costs` | The pinned model is not in the gateway catalog. Set `TAS_MODEL` / `TAS_HAIKU_MODEL` to one it serves. |
| `--check` passes but replies come back as errors | The stored Anthropic key is a placeholder or truncated. Re-save it under Provider Keys and click **Test**. |
| `claude-tas: command not found` | `~/.local/bin` is not on your `PATH`, or the file is not executable (`chmod +x`). |
| `Claude Code ('claude') is not installed` | Install [Claude Code](https://docs.claude.com/en/docs/claude-code/setup) first. |

## Uninstall

```bash
curl -fsSL https://raw.githubusercontent.com/Tributary-ai-services/claude-tas/main/uninstall.sh | bash
```

This removes the launcher and asks before deleting your token file. Also revoke the token under **Settings ▸ API tokens**. Plain `claude` is untouched, so there is nothing to restore.

## Security notes

- The token is a bearer credential. Keep `~/.config/aiqg/tokens.env` at mode 600 and never commit it, paste it into chat, or put it in a repo.
- `curl | bash` runs whatever the URL serves. The installer is short and does exactly what is described above; read it first if you prefer (see [Prefer to read it first?](#prefer-to-read-it-first)).
- If a token leaks, revoke it in **Settings ▸ API tokens** and issue a new one.

## Repository layout

| File | Purpose |
|---|---|
| `claude-tas` | The launcher (a single bash script). |
| `install.sh` | Downloads the launcher and stores your token. Honors `--no-token`, `--dir DIR`, `CLAUDE_TAS_REF`. |
| `uninstall.sh` | Removes the launcher; asks before removing the token file. |
