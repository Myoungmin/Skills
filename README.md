# Skills

Claude Code와 Codex가 함께 쓰는 개인 스킬 모음. 두 도구 모두 같은 `SKILL.md` 형식(frontmatter `name`, `description` + 본문)을 읽는다.

작성 규칙은 [AGENTS.md](AGENTS.md)에 있다 (Codex가 읽고, [CLAUDE.md](CLAUDE.md)가 불러와 Claude Code도 읽는다).

## 스킬

| 분류 | 스킬 | 하는 일 |
|---|---|---|
| learning | [step-explain](skills/learning/step-explain/SKILL.md) | 코드 · 변경분을 배경부터 작은 범위로, 문제마다 전 · 후를 잇는 이야기로 설명한다. 핵심 줄에 링크를 달고 보내기 전에 링크와 문장을 검증한다 |
| workflow | [subagent-lead](skills/workflow/subagent-lead/SKILL.md) | 메인 에이전트가 리드가 되어 작업을 서브에이전트에 나눠 맡기고, 보고된 검증 근거로 판정하며 완료까지 조정한다. 인계 메모로 다른 세션에서도 잇는다 |

## 구조

```
skills/<분류>/<스킬명>/
  SKILL.md        필수: frontmatter(name, description) + 절차
  scripts/        선택: 스킬이 실행하는 스크립트
  references/     선택: 필요할 때만 읽는 참고 문서
  assets/         선택: 템플릿, 이미지 등
  agents/openai.yaml  선택: Codex UI 표시 정보
templates/SKILL.md   새 스킬을 만들 때 복사하는 틀
scripts/Link-Skills.ps1   스킬을 ~/.claude/skills, ~/.codex/skills에 연결
```

- 분류 폴더는 저장소 정리용이다. 각 도구에는 `<스킬명>`만 보이므로 **스킬명은 분류가 달라도 겹치면 안 된다.**
- `SKILL.md`의 `name`은 폴더 이름과 같아야 한다 (소문자, 숫자, `-`).
- 스킬이 쓰는 스크립트는 스킬 폴더 안에 둔다. 다른 저장소(`D:\scripts` 등)의 절대 경로를 참조하지 않는다.

## 새 스킬 추가

```powershell
Copy-Item -Recurse templates skills\workflow\my-skill   # 틀 복사 후 SKILL.md 수정
.\scripts\Link-Skills.ps1                               # 연결
```

## 연결 (Link-Skills.ps1)

`skills/` 아래 `SKILL.md`가 있는 폴더마다 junction을 만든다. 관리자 권한이 필요 없다.

| 도구 | 연결 위치 |
|---|---|
| Claude Code | `~/.claude/skills/<스킬명>` |
| Codex | `$CODEX_HOME/skills/<스킬명>` (`CODEX_HOME`이 없으면 `~/.codex/skills`) |

도구의 홈 폴더(`~/.claude`, `~/.codex`)가 없으면 그 도구는 건너뛴다. `-Destination`으로 대상을 직접 줄 수도 있다.

- 이미 같은 대상을 가리키는 링크는 그대로 둔다.
- 이 저장소를 가리키지만 원본이 사라진 링크는 지운다 (스킬 삭제·이름 변경 시).
- 같은 이름의 일반 폴더나 다른 곳을 가리키는 링크가 있으면 건드리지 않고 경고한다.
- 앱이 관리하는 폴더(Claude의 `synced/`, `.trash/`, Codex의 `.system/`)는 건드리지 않는다.
- `-WhatIf`로 실행하면 바꿀 내용만 보여 준다.

스킬 내용을 고치는 것은 링크를 다시 걸 필요가 없다. 추가·삭제·이름 변경 후에만 다시 실행한다.

## 라이선스

[MIT](LICENSE). 외부에서 가져온 스킬은 그 폴더의 LICENSE를 따른다.
