# devXserve — Zero-Trust Multi-Tenant Cloud IDE & IP Security Platform

![Docker](https://img.shields.io/badge/Docker-Compose-2496ED?style=flat&logo=docker&logoColor=white)
![OS](https://img.shields.io/badge/Base%20OS-Debian%2012%20Slim-A81D33?style=flat&logo=debian&logoColor=white)
![Cloud](https://img.shields.io/badge/Cloud-Oracle%20Cloud%20ARM64-F80000?style=flat&logo=oracle&logoColor=white)
![Proxy](https://img.shields.io/badge/Reverse%20Proxy-Caddy-1F88C0?style=flat&logo=caddy&logoColor=white)
![Tunnel](https://img.shields.io/badge/Zero--Trust%20Access-Cloudflare%20Tunnel-F38020?style=flat&logo=cloudflare&logoColor=white)

A self-hosted, browser-accessible multi-developer cloud IDE platform engineered to eliminate source-code leaks, credential exposure, and unmanaged local laptops when collaborating with external contractors.

Instead of handing contractors full repository access or production API keys, **devXserve** isolates each developer inside a hardened, non-root Debian container backed by a **Zero-Presence Architecture**—restricted code, backend secrets, and Git history physically never exist inside contractor workspaces.

> **Demo Walkthrough:** _[Add your 60–90 second Loom / Unlisted YouTube demo link here]_

---

## The Problem Solved

When onboarding external or feature-scoped developers, traditional workflows create three major risks:
1. **IP & Source-Code Leakage:** Cloning a full repository onto personal laptops exposes unrelated modules, full Git history, and proprietary business logic.
2. **Secret & Key Exposure:** Giving contractors `.env` files, database URIs, or third-party AI/cloud API keys introduces direct billing and data-breach liability.
3. **Slow Onboarding & Offboarding:** Local environment setup wastes hours, and revoking access after a contract ends still leaves source code sitting on the contractor's machine.

**devXserve** eliminates these gaps by keeping 100% of code, runtimes, and secrets inside a company-controlled Linux VM with **zero open public firewall ports** and **1-second offboarding**.

---

## System Architecture

```text
                [External Developers — Browser Only, Zero Local Setup]
                                          │
                                          ▼  (HTTPS / Encrypted Outbound Tunnel)
                           [Cloudflare Tunnel (cloudflared)]
                             Zero Open Public Ports on VM
                                          │
                                          ▼
┌───────────────────── ORACLE CLOUD VM (ARM64 Linux + Docker) ─────────────────────┐
│                                                                                  │
│                       [Caddy Reverse Proxy (127.0.0.1:8000)]                     │
│                                         │                                        │
│         ┌───────────────┬───────────────┼───────────────┬───────────────┐        │
│         ▼               ▼               ▼               ▼               ▼        │
│     /fe-dev1/       /fe-dev2/     /fe-manager/      /be-dev/        /admin/      │
│  ┌─────────────┐ ┌─────────────┐ ┌─────────────┐ ┌─────────────┐ ┌─────────────┐ │
│  │  fe-dev1    │ │  fe-dev2    │ │ fe-manager  │ │   be-dev    │ │project-admin│ │
│  │ (Hardened)  │ │ (Hardened)  │ │ (Hardened)  │ │ (Hardened)  │ │(Unrestricted│ │
│  │ pages/index │ │ styles/     │ │ Full UI     │ │ pages/api/  │ │ Full Repo & │ │
│  │ + public/   │ │ _app/_doc   │ │ (No API/DB) │ │ + lib/      │ │ PR Merging) │ │
│  └──────┬──────┘ └──────┬──────┘ └──────┬──────┘ └─────────────┘ └─────────────┘ │
│         │               │               │                                        │
│         └───────────────┼───────────────┘  /api/* HTTP proxy (internal network)  │
│                         ▼                                                        │
│        ┌─────────────────────────────────┐     ┌──────────────────────────────┐  │
│        │   devxserve-internal-api        │     │ Host RBAC Controller         │  │
│        │   (Hidden Private Container)    │     │ (apply-roles.sh)             │  │
│        │   • Runs real pages/api/ + lib/ │     │ • Locks config/stub files RO │  │
│        │   • Holds real backend secrets  │     │ • Unlocks only role paths RW │  │
│        │   • Unreachable from browsers   │     │ • Preserves .git/ & .next/   │  │
│        └─────────────────────────────────┘     └──────────────────────────────┘  │
└──────────────────────────────────────────────────────────────────────────────────┘