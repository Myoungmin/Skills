# Skills 저장소

Claude Code와 Codex가 함께 쓰는 개인 스킬 모음. 공개 GitHub 저장소로 관리한다. 구조와 규칙은 README.md를 따른다.
이 파일은 Codex가 읽고, CLAUDE.md가 `@AGENTS.md`로 불러와 Claude Code도 읽는다. 규칙은 여기에만 적는다.

- 새 스킬은 `templates/SKILL.md`를 복사해 `skills/<분류>/<스킬명>/`에 만든다. `name`은 폴더 이름과 같게, 전체 저장소에서 겹치지 않게.
- 분류는 스킬을 **언제 꺼내 쓰는지(목적)** 로 정한다. 결과물의 형식으로 정하지 않는다. 예: 코드를 이해하려고 쓰는 설명 스킬은 글을 쓰더라도 `learning`. 분류 폴더 이름은 소문자 영어 한 단어로 쓰고, 있는 분류에 맞는 게 없을 때만 새로 만든다. 새 분류를 만들면 README 스킬 표에도 반영한다.
- `description`이 트리거다: 무엇을 하는지 + 언제 쓰는지, 사용자가 실제로 쓸 표현을 넣는다.
- 스킬 추가·삭제·이름 변경 후 `scripts/Link-Skills.ps1`을 실행해 `~/.claude/skills`와 `~/.codex/skills` 연결을 맞춘다.
- 공개 저장소다. 개인 경로, 이메일, 사내 정보, 토큰을 스킬에 넣지 않는다.
- 저장소 라이선스는 MIT(`LICENSE`)다. 외부에서 가져온 스킬은 그 스킬 폴더에 원본 LICENSE와 출처(저장소 URL · 커밋)를 함께 넣고, 원본 라이선스가 재배포를 허락하는지 먼저 확인한다.
- 스킬이 쓰는 스크립트는 스킬 폴더 안에 두고 상대 경로로 부른다. `D:\scripts`(GitHub `Scripts`, 비공개)는 별도 도구 저장소이므로 참조하지 않는다.

## 두 도구 공통으로 쓰기

- frontmatter는 `name`, `description`만 기본으로 쓴다. 한쪽 전용 필드(Claude의 `allowed-tools` 등)는 다른 쪽에서 무시되므로, 없어도 동작하게 쓴다.
- 본문에서 특정 도구 이름(Claude의 Read/Edit/Agent 도구, Codex의 apply_patch 등)을 지시하지 말고 "파일을 읽는다", "스크립트를 실행한다"처럼 동작으로 적는다. 꼭 다르면 `Claude Code:` / `Codex:`로 나눠 적는다.
- 스크립트는 두 도구가 모두 실행할 수 있는 것(PowerShell, `py -3`)으로 쓴다.
- `SKILL.md`는 **BOM 없는 UTF-8**, LF로 저장한다. Codex는 BOM이 있으면 스킬을 경고 없이 무시한다. Windows PowerShell 5.1의 `Set-Content -Encoding utf8` / `Out-File`은 BOM을 붙이므로 쓰지 않는다. (`scripts/*.ps1`은 반대로 PowerShell 5.1이 한글을 읽도록 BOM을 붙인다.)
- Codex UI 표시용 `agents/openai.yaml`은 선택이다. 없어도 Codex는 SKILL.md만으로 스킬을 쓴다.
