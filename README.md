<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/Yaayex/yaayex/main/assets/hero/precision-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="https://raw.githubusercontent.com/Yaayex/yaayex/main/assets/hero/precision-light.svg">
  <img src="https://raw.githubusercontent.com/Yaayex/yaayex/main/assets/hero/precision-light.svg" width="100%" alt="Precision Interface">
</picture>

# Yaayex

**Backend Engineer · Go Developer**

**Go systems. Products with intent.**  
Building backend systems, developer tools, and real-time P2P experiences — with a bias for standard libraries, clear boundaries, and calm interfaces.

<br>

<p><a href="#selected-work"><kbd>01&nbsp;&nbsp;Work</kbd></a> &nbsp; <a href="#engineering-principles"><kbd>02&nbsp;&nbsp;Principles</kbd></a> &nbsp; <a href="#toolbox"><kbd>03&nbsp;&nbsp;Stack</kbd></a> &nbsp; <a href="#github-telemetry"><kbd>04&nbsp;&nbsp;Telemetry</kbd></a> &nbsp; <a href="#contact"><kbd>05&nbsp;&nbsp;Contact</kbd></a></p>

</div>

<p align="center"><sub>Programmer-Technik (3rd–4th year) &nbsp;&middot;&nbsp; Backend systems, developer tools &amp; P2P</sub></p>

## Selected work

Three flagship systems spanning graph execution, peer-to-peer transport, and data-driven backend design.

### 01 · [goflow-engine](https://github.com/Yaayex/goflow-engine)

A zero-dependency visual node-based programming engine: compose backend logic on a browser canvas, execute it on a Go server, and watch step-by-step logs stream into a live terminal.

`Go stdlib` · `net/http` · `Vanilla JS (ES6+)` · `Zero frameworks`

- **Graph execution on Go** — compiles and runs node graphs on the backend (HTTP requests, math operations) with real-time execution logs.
- **Zero-framework build** — standard-library Go backend paired with a Vanilla JS IDE featuring computed Bezier SVG edges and EN/RU i18n.
- **Built-in RBAC &amp; persistence** — Guest / Client / Admin roles enforced by middleware, with sessions and graph topologies persisted as JSON.

<details>
<summary><strong>Architecture, trade-offs &amp; interface preview</strong></summary>

<br>

**Problem.** Heavy orchestrators and low-code platforms add deployment and framework overhead before an idea can be tested.

**Design.** A single Go server serves the frosted-glass IDE and executes graphs over `net/http`. Connections are routed with mathematical Bezier curves in SVG, and state lives in automatically generated `.json` files under `/data` — no SQL database or external packages required.

**Trade-offs.** JSON file persistence makes startup a single command (`go run main.go` → `http://localhost:8080`), trading multi-node horizontal scaling for simplicity and portability.

**Quick start**

```bash
git clone https://github.com/yaayex/goflow-engine.git
cd goflow-engine && go run main.go
# Open http://localhost:8080
```

**Interface**

<img src="https://raw.githubusercontent.com/Yaayex/goflow-engine/main/screenshots/1.png" alt="goflow-engine browser IDE with connected nodes and live execution terminal" width="100%">

</details>

### 02 · [WarpRoom](https://github.com/Yaayex/WarpRoom)

An ephemeral peer-to-peer space for instant text and file exchange — no accounts, no installations, and no permanent history.

`Go` · `WebRTC DataChannels` · `gorilla/websocket` · `Vanilla JS`

- **True P2P file transfer** — files travel directly between browsers over WebRTC DataChannels while WebSockets handle signaling.
- **Large-file resilience** — 64 KB chunking with backpressure keeps multi-gigabyte transfers flowing without exhausting memory.
- **Ephemeral by design** — room state lives only in server RAM; when the host closes the lobby, its contents are gone with no database or logs left behind.

<details>
<summary><strong>Architecture, trade-offs &amp; interface preview</strong></summary>

<br>

**Problem.** AirDrop is ecosystem-locked, and messaging workarounds leave files permanently stored on third-party servers.

**Design.** A compact Go backend using `gorilla/websocket` coordinates lobbies joined by a 5-character code or direct link. Once peers connect, WebRTC DataChannels carry files directly between browsers in 64 KB chunks with backpressure; message state stays in volatile memory only.

**Trade-offs.** Closing the creator's lobby destroys the room for everyone. That is intentional: zero offline history in exchange for genuine ephemerality and minimal server load.

**Interface**

<img src="https://raw.githubusercontent.com/Yaayex/WarpRoom/main/screenshots/2.png" alt="WarpRoom ephemeral P2P room with live text messages and file transfers" width="100%">

</details>

### 03 · [IronForge](https://github.com/Yaayex/IronForge)

An analytics backend for strength training and powerlifting — designed beyond CRUD around asynchronous computation, layered architecture, and fast cached reads.

`Go 1.22+` · `chi` · `PostgreSQL (pgx/v5)` · `Redis` · `Docker`

- **Domain-driven analytics** — Brzycki one-rep-max projections (`1RM = W * 36 / (37 - R)`) plus training tonnage calculations.
- **Non-blocking writes** — background workers recalculate heavy workout aggregates asynchronously so HTTP responses stay immediate.
- **Clean Architecture &amp; caching** — Domain / Repository / Service / Transport layers backed by PostgreSQL, `golang-migrate` migrations, and Redis-cached leaderboards, with graceful shutdown and Docker Compose setup.

<details>
<summary><strong>Data flow &amp; design trade-offs</strong></summary>

<br>

**Data flow**

```text
Client -> Transport (chi) -> Service -> Repository -> PostgreSQL (pgx/v5)
                                |
                                +-> Async tonnage workers
                                +-> Redis cache (leaderboards, hot stats)
```

**Trade-offs.** Moving tonnage recalculation to background workers keeps write latency predictable, accepting brief eventual consistency between a logged set and its refreshed aggregates. Redis absorbs repeated analytical reads before they hit PostgreSQL.

</details>

<br>

**More builds**

| Project | Focus | Stack |
| :--- | :--- | :--- |
| [**FlowMoney**](https://github.com/Yaayex/FlowMoney) | Personal finance web app with `sync.RWMutex`-guarded JSON storage, single-port REST + static serving, and live budget charts | Go · Chart.js · Vanilla JS |
| [**Resonance**](https://github.com/Yaayex/Resonance) | Music streaming and live radio platform with artist studio, role-based access, and SMTP email verification | Go net/http · SMTP · Vanilla JS |
| [**Synchro**](https://github.com/Yaayex/Synchro) | Lobby-first shared viewing with synchronized virtual browser tabs and transferable room control | Go · WebSockets · Vanilla JS |
| [**sha256plus1**](https://github.com/Yaayex/sha256plus1) | Playful hashing experiment: goroutine-safe API, parallel batch hashing, metadata helpers, and benchmarks | Go · Unit tests &amp; benchmarks |
| [**TorqueCore**](https://github.com/Yaayex/TorqueCore) | Mathematical and physics formula experiments | C · Makefile |

[Explore all repositories &rarr;](https://github.com/Yaayex?tab=repositories)

## Engineering principles

| 01 — Clarity over cleverness | 02 — Zero-bloat by default | 03 — Own the whole system |
| :--- | :--- | :--- |
| Keep complexity inside the system and expose small, predictable interfaces. | Reach for the Go standard library and lean Vanilla JS before adding frameworks. | Understand protocols, data flow, storage, and interface feel as one product. |

## Toolbox

| Area | Tools &amp; practice |
| :--- | :--- |
| **Languages** | **Go** (primary), JavaScript / TypeScript, HTML &amp; CSS, Python, C |
| **Go backend** | net/http, chi, gorilla/websocket, pgx/v5, goroutines &amp; concurrency (sync.RWMutex), graceful shutdown |
| **Data &amp; infrastructure** | PostgreSQL, Redis, Docker &amp; Docker Compose, `golang-migrate`, file-backed JSON stores, Git, Linux, Makefile |
| **Real-time &amp; networks** | WebRTC DataChannels, WebSockets, signaling, chunked transfer &amp; backpressure, P2P room lifecycles |
| **Product interfaces** | Vanilla JS (ES6+), Chart.js, Electron, dark glassmorphism UI systems, EN/RU localization |

## GitHub telemetry

<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/Yaayex/yaayex/main/assets/metrics/telemetry-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="https://raw.githubusercontent.com/Yaayex/yaayex/main/assets/metrics/telemetry-light.svg">
  <img src="https://raw.githubusercontent.com/Yaayex/yaayex/main/assets/metrics/telemetry-light.svg" width="100%" alt="GitHub engineering telemetry: contribution calendar and summary metrics">
</picture>

<sub>Generated from public GitHub GraphQL data &middot; refreshed weekly via GitHub Actions &middot; zero third-party badge servers</sub>

</div>

## Contact

<div align="center">

<img src="https://raw.githubusercontent.com/Yaayex/yaayex/main/assets/brand/yx-mark.svg" width="48" height="48" alt="YX mark">

Open to conversations about **Go, backend architecture, P2P systems, and developer tools** — or an interesting product idea worth building.

<p><a href="mailto:0def1x.yt@gmail.com"><kbd>&nbsp;&nbsp;Email&nbsp;&nbsp;</kbd></a> &nbsp;&nbsp; <a href="https://t.me/hooolyw00d"><kbd>&nbsp;&nbsp;Telegram · @hooolyw00d&nbsp;&nbsp;</kbd></a></p>
<p><sub>Somewhere between code and another side project.</sub></p>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/Yaayex/yaayex/main/assets/footer/closing-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="https://raw.githubusercontent.com/Yaayex/yaayex/main/assets/footer/closing-light.svg">
  <img src="https://raw.githubusercontent.com/Yaayex/yaayex/main/assets/footer/closing-light.svg" width="100%" alt="">
</picture>

<sub>Precision in systems. Clarity in products.</sub>

</div>
