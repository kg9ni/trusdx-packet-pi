# LinBPQ Telnet driver ports — what this station needs

Sources (G8BPQ official, not third-party blogs as authority):

- https://www.cantab.net/users/john.wiseman/Documents/TelnetServer.htm  
- https://www.cantab.net/users/john.wiseman/Documents/BPQWebServer.html  
- https://www.cantab.net/users/john.wiseman/Documents/InstallingLINBPQ.html  
- https://www.cantab.net/users/john.wiseman/Documents/QtTermTCP.html  

## Feature → port map

| Feature Ernie cares about | What official docs say | Needs `TCPPORT`? |
|---------------------------|------------------------|------------------|
| **Web home / node pages** | Web server is part of Telnet **driver**; enable with **`HTTPPORT=`** | **No** |
| **WebMail** (read/enter messages) | Same web server / `HTTPPORT` | **No** |
| **Web Terminal** + **SYSOP Signin** / Edit Config / View Logs | Auth uses **`USER=`** lines on the Telnet port; access via browser on **`HTTPPORT`**. InstallingLINBPQ: management needs Telnet port with **HTTPPORT** + USER/SYSOP; TCPPORT/FBBPORT are “also” for telnet / bpqtermtcp | **No** (per docs) |
| **QtTermTCP** Host mode | “Connects … in **FBB mode**” → must define **`FBBPORT`** | **No** (needs **FBBPORT**) |
| **Classic interactive telnet** (client logs into node/BBS over TCP) | **`TCPPORT`** = “port users connect to for TELNET Sessions” | **Yes** — but Ernie does not need this if web + QtTermTCP cover him |
| **CMS / Winlink telnet gateway** | `CMS=` / `C port CMS` on the Telnet driver | Out of scope; not used |
| **RF users to BBS** | Radio KISS/VARA ports + `APPLICATION`/`LINMAIL` | N/A (not Telnet TCP) |

## Explicit doc quotes (paraphrase-safe)

- TelnetServer.htm: *If you only want FBB, **leave out TCPPORT**.*  
- InstallingLINBPQ.html: Management is web-based → Telnet port with **HTTPPORT** + USER; *You may **also** need TCPPORT and FBBPORT for access using telnet or bpqtermtcp.*  
- BPQWebServer.html: Terminal / SYSOP Signin use **USER** definitions; enable web with **HTTPPORT**.  
- QtTermTCP.html: Host access uses TelnetServer **FBB mode** → **FBBPORT**.

## Uncertain (not proven from docs/source in this review)

- Whether any **internal** Web Terminal implementation ever opens a loopback connection to `TCPPORT`. Official web docs never require enabling `TCPPORT` for Web Terminal. **Not verified** against LinBPQ C source on this machine.  
- Whether LinBPQ can **bind** `TCPPORT`/`HTTPPORT`/`FBBPORT` to 127.0.0.1 only (no bind-address knob found in TelnetServer.htm). Assume **listen on all interfaces**, restrict with **firewall**.

## Resulting station policy

1. **`DRIVER=Telnet`** port kept (required for HTTP).  
2. **`HTTPPORT=8080`** — reachable from **hotspot + home** (and localhost) so the iPhone admin/LinBPQ web work.  
3. **`FBBPORT=8011`** — reachable from **hotspot + home** + localhost for QtTermTCP on the Pi (and optional LAN).  
4. **`TCPPORT` omitted** — classic telnet sessions not offered. No evidence it is required for web Terminal/WebMail.  
5. If Ernie later wants a local telnet debug client: add e.g. `TCPPORT=8010` and firewall allow **127.0.0.1 only** (not hotspot/home/WAN).  

Firewall script matches: open **8080, 8011, 9090, 6080, 22** to hotspot/home; **do not** open a classic telnet `TCPPORT` to those nets.
