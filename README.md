# Ludo Royale - Premium Multiplayer Ludo

![Language](https://img.shields.io/badge/TypeScript-3178C6?logo=typescript&logoColor=white) ![Platform](https://img.shields.io/badge/platform-Web_·_PWA-24292F?logo=project&logoColor=white) ![Stars](https://img.shields.io/github/stars/shoaibarshad80/Ludo-browser?style=social) ![Last%20Commit](https://img.shields.io/github/last-commit/shoaibarshad80/Ludo-browser/main?label=last%20commit)

> Premium Ludo for the browser: play vs the Computer, Pass & Play offline, or Online in rooms - with bets and emotes. Installable as a PWA.

## Overview

Ludo Royale is a complete Ludo game built with Next.js, TypeScript and Tailwind CSS. It ships a full Ludo rules engine, an AI bot simulation, local pass-and-play, and online rooms powered by a small WebSocket game server. The board uses premium 3D-style assets (dice, pawns, chest, trophy, crown) with sound effects and emotes.

## Game Modes

- **vs Computer** - AI bot opponents (bot simulation engine included)
- **Pass & Play** - offline local multiplayer on one device
- **Online** - join rooms over WebSocket (`mini-services/ludo-server`)

## Features

- Classic Ludo rules engine with dedicated test scripts (`scripts/test-engine.ts`, `scripts/engine-rules-test.ts`)
- Bets, emotes and rewards (chests, coins, gems, gifts, trophies)
- Installable PWA - manifest, service worker, offline-capable static export
- Light/dark theming, responsive portrait layout

## Getting Started

```bash
npm install
npm run dev
```

Open http://localhost:3000.

## Static Export (GitHub Pages)

```bash
STATIC_EXPORT=1 BASE_PATH=/Ludo-browser bun x next build
```

## Tech Stack

Next.js 16 - React 19 - TypeScript - Tailwind CSS 4 - shadcn/ui - Zustand - Prisma (optional) - WebSocket mini-service

## Author

**Shoaib Arshad** - [GitHub](https://github.com/shoaibarshad80) - [Portfolio](https://shoaibarshad-seven.vercel.app)

---

⭐ **Found this project useful? Give it a star — it really helps!**

Connect: [GitHub](https://github.com/shoaibarshad80) · [Portfolio](https://shoaibarshad-seven.vercel.app) · [LinkedIn](https://linkedin.com/in/shoaib-arshad-24200339b)
