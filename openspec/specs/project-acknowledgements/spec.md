# project-acknowledgements Specification

## Purpose

Provides accurate, consistent acknowledgement of the AI development
collaboration and OpenSpec's structured workflow contribution across the
application and its user-facing documentation.

## Requirements

### Requirement: Every acknowledgement surface names the contributors

The Settings → About page, each supported README, and each bundled user guide
SHALL identify DeepSeek, ChatGPT Codex, and OpenSpec by those names.

#### Scenario: Open the About page

- **WHEN** a user opens Settings → About in any supported language
- **THEN** the acknowledgement identifies DeepSeek, ChatGPT Codex, and OpenSpec

#### Scenario: Read the English documentation

- **WHEN** a user reads the English README or English user guide
- **THEN** the acknowledgement identifies DeepSeek, ChatGPT Codex, and OpenSpec

#### Scenario: Read the Simplified Chinese documentation

- **WHEN** a user reads the Simplified Chinese README or user guide
- **THEN** the acknowledgement identifies DeepSeek, ChatGPT Codex, and OpenSpec

#### Scenario: Read the Traditional Chinese documentation

- **WHEN** a user reads the Traditional Chinese README or user guide
- **THEN** the acknowledgement identifies DeepSeek, ChatGPT Codex, and OpenSpec

### Requirement: Contributor roles are represented accurately

The acknowledgement SHALL distinguish DeepSeek and ChatGPT Codex as AI
collaborators in project ideation, implementation, testing, documentation, and
iteration from OpenSpec as structured process support. OpenSpec MUST NOT be
described as an author of the project's code.

#### Scenario: Describe the AI contribution

- **WHEN** the acknowledgement describes DeepSeek and ChatGPT Codex
- **THEN** it credits their collaboration across ideation, implementation,
  testing, documentation, and ongoing iteration

#### Scenario: Describe the OpenSpec contribution

- **WHEN** the acknowledgement describes OpenSpec
- **THEN** it credits structured support for requirement exploration, change
  planning, specification synchronization, task review, and archival

#### Scenario: Read the acknowledgement as a whole

- **WHEN** a reader reviews the complete acknowledgement
- **THEN** it does not state or imply that OpenSpec authored the application code

### Requirement: Full documentation acknowledgement is consistent

Each README and bundled guide SHALL use the approved full acknowledgement for
its language, preserving meaning and contributor roles across both document
types.

#### Scenario: Use the English full acknowledgement

- **WHEN** the English README or user guide displays its acknowledgement
- **THEN** it says: “Thanks to DeepSeek and ChatGPT Codex for their
  collaboration across ideation, implementation, testing, documentation, and
  ongoing iteration. Thanks to OpenSpec for providing a structured workflow for
  requirement exploration, change planning, specification synchronization,
  task review, and archival.”

#### Scenario: Use the Simplified Chinese full acknowledgement

- **WHEN** the Simplified Chinese README or user guide displays its
  acknowledgement
- **THEN** it says: “感谢 DeepSeek 与 ChatGPT Codex 在项目构思、代码实现、测试验证、文档编写与持续迭代中的协作。感谢 OpenSpec 为需求探索、变更规划、规范同步、任务审查与归档提供的结构化支持。”

#### Scenario: Use the Traditional Chinese full acknowledgement

- **WHEN** the Traditional Chinese README or user guide displays its
  acknowledgement
- **THEN** it says: “感謝 DeepSeek 與 ChatGPT Codex 在專案構思、程式實作、測試驗證、文件編寫與持續迭代中的協作。感謝 OpenSpec 為需求探索、變更規劃、規範同步、任務審查與歸檔提供的結構化支援。”

### Requirement: About page uses concise localized acknowledgement

The About page SHALL use a concise acknowledgement that fits the existing layout
while retaining all contributor names and their distinct roles, with explicit
text for every supported language.

#### Scenario: Render the English About acknowledgement

- **WHEN** the active language is English
- **THEN** the About page says: “Thanks to DeepSeek and ChatGPT Codex for
  collaborating on this project, and to OpenSpec for supporting requirement
  exploration, change planning, and specification management.”

#### Scenario: Render the Simplified Chinese About acknowledgement

- **WHEN** the active language is Simplified Chinese
- **THEN** the About page says: “感谢 DeepSeek 与 ChatGPT Codex 协作开发本项目，并感谢 OpenSpec 提供需求探索、变更规划与规范管理支持。”

#### Scenario: Render the Traditional Chinese About acknowledgement

- **WHEN** the active language is Traditional Chinese
- **THEN** the About page says: “感謝 DeepSeek 與 ChatGPT Codex 協作開發本專案，並感謝 OpenSpec 提供需求探索、變更規劃與規範管理支援。”

#### Scenario: Switch language while About is open

- **WHEN** the user changes the active supported language
- **THEN** the About acknowledgement changes to the independently authored text
  for that language without retaining text from the previous locale
