---
name: decomposing-deliveries
description: Use after a spec/design is approved and before writing-plans, when the implementation would be too large to review and merge as a single pull request. Splits one approved spec into a sequence of independently mergeable PR-sized delivery units. Not for splitting a spec into sub-projects (that happens during brainstorming).
---

# Decomposing Deliveries

## Overview

Decompose an approved specification into a sequence of small, coherent delivery units before creating implementation plans.

**Core principle:** One delivery unit should correspond to one reviewable, independently mergeable pull request.

Do not optimize for the fewest PRs. Optimize for changes a reviewer can understand, validate, and merge independently.

## When to Use

Use this skill after a design/specification has been approved and before `writing-plans` when:

* the implementation is likely to produce a large pull request
* the specification spans several meaningful implementation concerns
* a reviewer would need to hold too much context to review the whole change at once
* parts of the change can be safely introduced before the complete feature exists

Do not use this skill merely because the implementation plan contains many Tasks. Tasks are implementation units; delivery units are review and merge units.

### Not the same as brainstorming's sub-project split

`brainstorming` may split an oversized idea into **sub-projects**, where each
sub-project gets its own independent spec -> plan -> implementation cycle. That
operates on a *single idea that is really several projects*.

This skill operates one level down: it takes **one already-approved spec** and
splits its implementation into **PR-sized delivery units** that share that one
spec. If brainstorming already produced separate sub-project specs, apply this
skill within each sub-project's spec as needed. Having gone through
brainstorming's split does not mean this skill is unnecessary.

## Delivery Unit Requirements

Each delivery unit MUST:

1. Have one clear purpose that can be stated in one sentence.
2. Leave the repository in a working state.
3. Be independently testable.
4. Be independently reviewable.
5. Be safe to merge without requiring later delivery units.
6. Avoid unrelated refactoring or cleanup.
7. Contain all changes required for its own correctness.

A delivery unit MAY depend on earlier units.

A delivery unit MUST NOT depend on a later unit for correctness.

## Decomposition Process

### 1. Identify coherent changes

Read the approved specification and identify changes that have distinct responsibilities or can be introduced independently.

Typical boundaries include:

* preparatory refactoring
* schema or domain-model changes
* infrastructure or internal APIs
* backend behavior
* public API changes
* user-facing behavior

These are examples, not mandatory layers. Prefer domain boundaries over architectural layers when that produces more coherent PRs.

### 2. Find dependency order

For each candidate unit, ask:

* What must exist before this can be implemented?
* Can this be merged while later units do not yet exist?
* Would reverting this unit independently make sense?

Arrange units so dependencies point only backward.

### 3. Minimize reviewer context

Split a candidate unit further when a reviewer would need to reason about multiple independent concerns at once.

Prefer:

> Add the internal query abstraction used by the new search behavior.

over:

> Add the query abstraction, change the REST API, update the UI, and migrate existing callers.

Split on reviewer concerns, not on size (see Common Mistakes).

### 4. Check for artificial splits

Do not create a separate delivery unit for scaffolding, configuration, tests, documentation, or mechanical changes when those changes exist only to support another unit.

Fold them into the delivery unit whose behavior requires them.

A split is useful only when a reviewer could reasonably approve one side and reject the other.

### 5. Validate every boundary

For every boundary between Delivery N and Delivery N+1, verify:

* Delivery N builds and tests successfully.
* Delivery N is valid if Delivery N+1 is never implemented.
* No dormant broken code or incomplete migration is left behind.
* The reason for the boundary is architectural or review-related, not arbitrary size reduction.

If these conditions cannot be met, combine the units.

## Output

Write a delivery decomposition document. Include a progress tracker so the
next delivery can be identified later, even from a separate session:

```markdown
# <Feature> Delivery Plan

**Source spec:** `<spec path>`

## Progress

- [ ] Delivery 1: <name>
- [ ] Delivery 2: <name>
- [ ] Delivery 3: <name>

## Delivery 1: <name>

**Purpose:** <one sentence>

**Depends on:** None

**Includes:**
- <coherent change>
- <coherent change>

**Excludes:**
- <explicitly deferred work>

**Merge state:** <what is working after this PR is merged>

## Delivery 2: <name>

**Purpose:** <one sentence>

**Depends on:** Delivery 1

...
```

Check a delivery off in the Progress section only after its PR is merged. This
tracker is the record of where to resume; a later session reads it to find the
next unstarted delivery.

Keep this document at the level of delivery boundaries.

Do NOT write implementation Tasks, exact code changes, or TDD steps here. Those belong in `writing-plans`.

## Scope Check

Before finalizing, review the decomposition:

**Single purpose:** Can every delivery be summarized without using "and" to join unrelated changes?

**Independent mergeability:** Could development stop permanently after any delivery while leaving the repository valid?

**Reviewability:** Can a reviewer evaluate each delivery without understanding implementation details belonging only to later deliveries?

**Dependencies:** Does every dependency point to an earlier delivery?

**Completeness:** Taken together, do the deliveries satisfy the approved specification?

If a delivery remains too large, decompose it again.

If a delivery cannot be split without creating an invalid intermediate state, keep it intact and explicitly record why.

## User Approval Gate

After the self-review passes, present the delivery boundaries to the user and
get approval before creating any implementation plan:

> "Delivery decomposition written to `<path>`: <N> deliveries. Please review
> the boundaries. Once you approve, I'll create the implementation plan for
> Delivery 1 only."

Wait for the user's response. If they request changes, revise the
decomposition and re-run the Scope Check. Only proceed once the user approves.

## Handoff

After the decomposition is approved, invoke `writing-plans` for **Delivery 1 only**.

Do not create detailed implementation plans for all deliveries upfront.

### Resuming the next delivery

After a delivery's PR is implemented and merged:

1. Check that delivery off in the decomposition document's Progress section.
2. Reopen the decomposition document and find the next unstarted delivery.
3. Invoke `writing-plans` for that delivery only, using the current repository
   state and that delivery's Includes/Excludes as the scope. Pass only that
   delivery's scope — never hand `writing-plans` the whole spec, or it will try
   to plan every delivery at once.

This loop is how remaining deliveries get done: nothing else drives the return
to the next delivery. It works across sessions and worktrees because the
Progress section records where to resume.

The delivery decomposition may be revised when implementation reveals that a later boundary is no longer appropriate.

## Relationship to Tasks

Delivery units and implementation Tasks solve different problems:

```text
Specification
  ├─ Delivery 1 / PR 1
  │    ├─ Task 1
  │    └─ Task 2
  ├─ Delivery 2 / PR 2
  │    ├─ Task 1
  │    ├─ Task 2
  │    └─ Task 3
  └─ Delivery 3 / PR 3
       └─ Task 1
```

A **Delivery** is a review and merge boundary.

A **Task** is the smallest implementation unit worth its own test and reviewer gate.

Never assume one Task equals one PR.

## Common Mistakes

### Splitting by technical layer

Bad:

```text
PR 1: database
PR 2: backend
PR 3: frontend
```

Use this only when each layer is independently useful and mergeable.

Prefer vertical or capability-oriented slices when they produce meaningful intermediate states.

### Splitting by size alone

Do not use arbitrary limits such as file count, changed lines, or number of Tasks as hard boundaries.

Size is a warning signal, not a decomposition rule.

### Planning every delivery in detail upfront

Later deliveries depend on the repository produced by earlier ones.

Define their purpose and boundaries now; create their detailed implementation plans only when they become the next delivery.

### Producing incomplete intermediate states

Never split a change merely to make the PR smaller if doing so leaves broken builds, unusable migrations, incomplete contracts, or code that only becomes correct in a later PR.

Bad:

```text
PR 1: add a caller that invokes a function PR 2 will introduce
PR 2: add the function
```

PR 1 does not build on its own. Fold the caller into the PR that adds the function, or reorder so the function lands first.

