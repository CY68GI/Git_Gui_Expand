# portable-data-boundary Specification

## Purpose

Keeps the application portable and repository-safe by defining a strict separation between software-owned state and user-owned Git worktrees, index data, metadata, remotes, and configuration.

## Requirements

### Requirement: Software-owned data has one portable root

The system SHALL place settings, logs, update downloads and staging, launcher state, current-version pointers, application-version directories, and managed Git runtime data beneath the resolved software installation root.

#### Scenario: Resolve runtime data paths

- **WHEN** the application starts in a versioned or clean-extracted installation
- **THEN** every software-owned path resolves beneath that installation rather than the current working directory or an opened repository

#### Scenario: Open an arbitrary repository

- **WHEN** the user opens a repository at any filesystem location
- **THEN** the application does not create settings, logs, update archives, launcher files, or version directories inside that repository

### Requirement: Repository data remains repository-owned

The software boundary SHALL NOT write application configuration, telemetry, update packages, launcher state, version pointers, managed runtimes, or maintenance metadata into a repository worktree or `.git` directory.

#### Scenario: Run Git work

- **WHEN** a planned Git operation executes in an opened repository
- **THEN** files changed outside the repository are limited to documented portable software-data paths

#### Scenario: Repository contains a similarly named folder

- **WHEN** a repository contains directories such as `userdata`, `versions`, `runtime`, or `updates`
- **THEN** those directories remain ordinary repository content and are never treated as application-owned storage

### Requirement: Maintenance cannot cross the repository boundary

Update installation, runtime activation, old-version cleanup, partial-download cleanup, and diagnostic maintenance SHALL operate only within their resolved portable software roots and MUST reject paths that escape those roots into user repositories.

#### Scenario: Clean an obsolete version

- **WHEN** maintenance removes an obsolete application version or update package
- **THEN** the resolved deletion target remains inside the software installation boundary and no repository path is affected

#### Scenario: Detect an unsafe maintenance target

- **WHEN** a maintenance path resolves outside the software boundary or inside an opened repository
- **THEN** the operation is rejected, logged, and leaves the target unchanged

### Requirement: Portable separation is visible and diagnosable

The system SHALL make the active software-data root and managed Git runtime location discoverable in settings or diagnostics, and SHALL report permission or path-resolution failures without falling back to repository-local storage.

#### Scenario: Software directory is not writable

- **WHEN** the resolved software-data root cannot be created or written
- **THEN** the application reports the failing portable path and does not relocate application data into the opened repository

#### Scenario: Inspect application locations

- **WHEN** the user opens the relevant settings or diagnostic surface
- **THEN** the interface shows the active software-data and managed Git runtime locations in addition to repository-specific information

### Requirement: Portable boundary is regression tested

The project SHALL include automated path and filesystem tests that verify software-owned paths resolve beneath the installation root, repository-relative lookalikes are ignored, and maintenance rejects paths outside the allowed boundary.

#### Scenario: Run boundary tests

- **WHEN** the portable-data regression suite executes
- **THEN** failures identify the software path, repository path, or maintenance target that violated the separation contract
