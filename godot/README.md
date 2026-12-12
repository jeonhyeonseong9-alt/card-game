# 엘리멘탈 팩 — Godot 4 버전

웹판(저장소 루트의 `index.html` + `js/`)을 Godot 4.8로 옮긴 프로젝트입니다.
게임 규칙·확률·카드 48종·화면 구성은 웹판과 같습니다.

## 실행
- **에디터로 열기:** Godot 4.8에서 이 `godot` 폴더의 `project.godot`를 열고 F5
- **명령줄:** `godot --path godot`
- 처음 한 번은 에셋 가져오기가 필요합니다: `godot --headless --path godot --import`

저장 위치: `%APPDATA%\Godot\app_userdata\엘리멘탈 팩\save.json`
테스트 모드(골드 50,000 · 마지막 카드 등급 선택)는 `scripts/game.gd`의 `TEST_GOLD`를 `0`으로 바꾸면 꺼집니다.

## 조작
| 동작 | PC | 모바일 |
|---|---|---|
| 팩 뜯기 | 팩 윗부분을 옆으로 드래그 (클릭하면 자동) | 밀기 / 탭 |
| 카드 넘기기 | 클릭 또는 옆으로 드래그 | 탭 / 밀기 |
| 카드 3D로 보기 | 우클릭한 채 마우스 이동 | 길게 누른 채 움직이기 |
| 대전 카드 내기 | 카드 클릭 → 지역 클릭, 또는 끌어다 놓기 | 같음 |

## 구조
```
project.godot          설정 (390×844 세로 화면, Compatibility 렌더러 — 웹·모바일 내보내기 가능)
scenes/main.tscn       시작 장면
scripts/data.gd        카드 · 지형 · 확률 데이터 (자동 로드: Data)
scripts/game.gd        저장 · 재화 · 미션 · 팩 확률/천장/중복 방지 · 덱 (자동 로드: Game)
scripts/tilt.gd        3D 카드 틸트 (자동 로드: Tilt)
scripts/main.gd        앱 뼈대: 상태바 · 탭바 · 토스트 · 모달 · 시트 · 카드 상세
scripts/ui.gd          공통 UI 부품 (색 · 글꼴 · 패널 · 게이지 · 리본)
scripts/gbutton.gd     광택 입체 버튼
scripts/card_view.gd   카드 그리기 (등급별 테두리 · 홀로 · 전설 레이어)
scripts/fx.gd          연출 (입자 · 섬광 · 충격파 · 금가루)
scripts/battle.gd      대전 규칙 · 상대 AI
scripts/screens/       홈 · 팩 개봉 무대 · 도감 · 덱 · 대전 · 미션
shaders/               둥근 그라데이션 · 원근 틸트 · 홀로 · 회전 광선 · 줄무늬
assets/art             카드 일러스트 SVG (웹판 js/art.js에서 뽑아냄)
assets/ui              아이콘 · 테두리 장식 SVG
assets/fonts           Black Han Sans, Pretendard (둘 다 OFL 라이선스)
tests/driver.gd        화면 점검: godot --path godot -- --test screens pack battle input
                       → tests/out/*.png 스크린샷 (저장 데이터는 건드리지 않음)
tools/unpack_art.gd    웹판 그림을 다시 뽑을 때 쓰는 도구
```
