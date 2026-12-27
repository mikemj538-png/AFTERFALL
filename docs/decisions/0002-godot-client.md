# ADR 0002: Godot client for the first playable MVP

- Status: Proposed for MVP implementation; not a permanent engine lock-in.
- Date: 2026-12-27.

## Decision

Use Godot 4.8 with GDScript for the first native playable client. Keep the existing TypeScript + PostgreSQL backend engine-neutral. Use GLB/glTF as the preferred interchange format for the sourced visual asset pipeline.

## Why

- Open-source engine and no engine royalty.
- Native glTF/GLB import suits the current asset sourcing plan.
- Fast iteration for a small third-person 3D field-test client.
- Existing backend remains independently testable and is not rewritten for the engine choice.

## Consequences

- The first Godot client is a local prototype, not proof of production multiplayer capacity.
- Multiplayer authority remains a dedicated server responsibility; the client cannot be trusted to validate movement, combat or inventory grants.
- Asset files must be sourced under clear licenses and validated in-engine. The client repository must not contain invented or fake 3D asset files.
- The old Unreal scaffold and browser prototypes are retained for historical reference until a separate cleanup decision is approved.
- Re-evaluate the engine before production-scale world streaming, high-fidelity animation and console certification work.
