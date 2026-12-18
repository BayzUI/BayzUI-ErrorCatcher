<!--
CurseForge Project ID: 1785737
CurseForge title: BayzUI Error Catcher - Lua Error & Taint Log Viewer
CurseForge slug: bayzui-error-catcher
CurseForge categories: Development Tools, Miscellaneous
CurseForge summary (EN): Lightweight Lua error, taint & blocked-action catcher with clean stack traces and one-click copy for WoW Forever.
CurseForge summary (KO): Lua 오류·애드온 차단·경고를 깔끔한 창에 모아 원클릭으로 복사할 수 있는 경량 오류 수집기.
-->
# BayzUI - Error Catcher

**English** · [한국어](#한국어)

An error window for WoW Forever. Lua errors, blocked addon actions and warnings are collected in one place, repeated errors are grouped, and the full text (message, stack and locals) is ready to copy into a bug report. It also hides the game's floating issue reporter and the "F6" line on tooltips.

![Error window](https://raw.githubusercontent.com/BayzUI/BayzUI-ErrorCatcher/main/docs/images/ui_en.png)

*In-game screenshots with the addon set to English. The game client is Korean, so game text such as zone, item and spell names stays Korean. Character and player names and chat text are blurred.*

## Features

### Error window
- Lua errors (coral), blocked addon actions and warnings (gold) in one list.
- Repeated errors are grouped into one row with a count (x12) and the last time; errors from older sessions show the date too.
- The detail pane shows the addon, kind, count, first and last time, then the message, the stack and the local values.
- **Select all (copy)**, then Ctrl + C to copy everything; **Remove** deletes one entry, **Clear all** deletes them all.
- Filters: BayzUI addons only, include older sessions. The latest 300 errors are kept.
- **Make a test error** to check that capturing works.
- While the gamepad UI is on, errors go only to this window instead of the game's error popup, so pad control never gets stuck.

### Notices
- A one-line chat notice when something breaks (at most every 5 seconds, with the number held back meanwhile).
- Errors in combat are announced once combat ends, so the chat is left alone while fighting.
- A small screen icon with a badge for new errors (dimmed while there are none). Click to open the window, drag to move it.
- The window can also be opened from the game's Settings > AddOns.

### Hide F6 bug report (on by default)
- Hides the game's floating issue reporter frame and the "Press F6 to submit a bug" line at the bottom of tooltips.
- Turn it off in the error window to bring them back right away.

### Safe by design
- The game's own error handling keeps running; errors are only recorded on the way.
- Very long messages, stacks and locals are cut when saved so the saved data stays small.

## Working with other BayzUI addons
- The issue reporter option moved here from **BayzUI - Tooltip**. The choice made there is carried over once on the first start.

## Gamepad
- With the gamepad UI on, BayzUI windows work with a gamepad: D-pad to move, A (✕) to press, X (□) for right-click, LB/RB to scroll, B (○) to close. A key guide in your pad's button style shows under the window.
- With no game window open, press **View (Back) / Create** to move to the BayzUI frames on screen. Press it again or B to go back.
- To use another button: Key Bindings > AddOns > BayzUI > "Gamepad: move to / leave the BayzUI frames" (with BayzUI-MapFinder installed).

## Record sharing
- Shared by all BayzUI addons and **on by default**: quest NPCs, rare monster sightings, item drops and gathering spots you have seen yourself are shared with other BayzUI users.
- `/bzshare on` / `off`, `/bzshare channel on` / `off`, `/bzshare status`

## Commands
- `/bzerr`, `/오류` or `/bayzuierrors` — open the error window
- `/bzerr test` — make a test error
- `/bzerr clear` — clear all saved errors
- `/bzerr icon` — show the icon again at its default spot

Languages: English, 한국어, Deutsch, Français, Español, Русский, 简体中文, 繁體中文.

---

## 한국어

WoW Forever용 오류 창입니다. Lua 오류·애드온 동작 차단·경고를 한곳에 모으고, 같은 오류는 한 줄로 묶으며, 오류 내용·호출 순서·변수 값을 그대로 복사해 제보할 수 있습니다. 화면에 떠 있는 게임의 이슈 리포터 창과 툴팁의 'F6' 문구도 숨깁니다.

![오류 창](https://raw.githubusercontent.com/BayzUI/BayzUI-ErrorCatcher/main/docs/images/ui_ko.png)

*실제 게임 화면입니다(WoW Forever, 한국어 클라이언트). 캐릭터 · 다른 플레이어 이름과 채팅 내용은 가렸습니다.*

## 기능

### 오류 창
- Lua 오류(코랄)와 애드온 동작 차단·경고(노랑)를 한 목록에 모읍니다.
- 같은 오류는 한 줄로 묶어 횟수(x12)와 마지막 시각을 보여 주고, 이전 접속 오류는 날짜까지 표시합니다.
- 상세 칸에 애드온·종류·횟수·처음~마지막 시각과 오류 내용·호출 순서·변수 값이 나옵니다.
- **전체 선택 (복사)** 후 Ctrl + C로 복사합니다. **이 오류 지우기**로 하나, **모두 지우기**로 전부 지웁니다.
- 필터: BayzUI 애드온만, 이전 접속 포함. 최근 오류 300개까지 저장합니다.
- **시험 오류 만들기**로 수집이 되는지 확인할 수 있습니다.
- 게임패드 UI를 쓰는 중에는 게임 기본 오류 창 대신 이 창에만 모읍니다. 오류 창 때문에 패드 조작이 멈추지 않습니다.

### 알림
- 오류가 나면 채팅창에 한 줄 알림(5초에 한 번까지, 그 사이 생긴 수를 덧붙임).
- 전투 중에 난 오류는 채팅창을 건드리지 않도록 전투가 끝난 뒤 알립니다.
- 새 오류 수 배지가 붙은 화면 아이콘(오류가 없으면 흐리게). 클릭하면 오류 창, 끌면 이동.
- 게임 설정 > 애드온에서도 오류 창을 열 수 있습니다.

### 이슈 리포터·F6 문구 숨김 (기본 켬)
- 화면에 떠 있는 게임의 이슈 리포터 창과 툴팁 아래의 'F6 버그 제보' 안내 문구를 숨깁니다.
- 오류 창에서 끄면 바로 다시 보입니다.

### 안전한 동작
- 게임의 기본 오류 처리는 그대로 두고 그 앞에서 기록만 합니다.
- 아주 긴 오류 내용·호출 순서·변수 값은 잘라서 저장해 저장 데이터를 작게 유지합니다.

## 다른 BayzUI 애드온과 함께 쓰기
- 이슈 리포터 숨김 설정은 **BayzUI - Tooltip**에서 이 애드온으로 옮겨 왔습니다. 처음 실행할 때 Tooltip에서 고른 값을 한 번 가져옵니다.

## 게임패드
- 게임패드 UI를 켜면 BayzUI 창을 패드로 다룰 수 있습니다. 방향키로 이동, A(✕)로 누르기, X(□)로 오른쪽 클릭, LB/RB로 스크롤, B(○)로 닫기입니다. 창 아래에 연결된 패드 모양으로 키 안내가 나옵니다.
- 블리자드 창이 열려 있지 않을 때 **보기(Back) / Create 버튼**을 누르면 화면의 BayzUI 프레임으로 이동합니다. 다시 누르거나 B를 누르면 돌아갑니다.
- 다른 버튼을 쓰려면: 설정 > 단축키 > 애드온 > BayzUI > "게임패드: BayzUI 창으로 이동/돌아가기" (BayzUI-MapFinder 설치 시)

## 기록 공유
- 모든 BayzUI 애드온이 함께 쓰며 **기본으로 켜져 있습니다**. 직접 확인한 퀘스트 NPC, 희귀 몬스터 목격, 아이템 드롭, 채집 위치를 다른 BayzUI 사용자와 나눕니다.
- `/bzshare on` / `off` (또는 `/공유`), `/bzshare channel on` / `off`, `/bzshare status`

## 명령어
- `/bzerr`, `/오류` 또는 `/bayzuierrors` — 오류 창 열기
- `/bzerr test` — 시험 오류 만들기
- `/bzerr clear` — 저장된 오류 모두 지우기
- `/bzerr icon` — 아이콘을 다시 켜고 처음 위치로
- 하위 명령은 한국어로도 됩니다: `/오류 테스트`, `/오류 지우기`, `/오류 아이콘`

지원 언어: English, 한국어, Deutsch, Français, Español, Русский, 简体中文, 繁體中文.

---

**Support:** If you find this addon useful, you can support its development. [Buy Me a Coffee ☕](https://buymeacoffee.com/qqhrqqhr2)

**후원:** 애드온이 도움이 되셨다면 개발 후원으로 응원해 주세요. [Buy Me a Coffee ☕](https://buymeacoffee.com/qqhrqqhr2)

---

## Part of the BayzUI Suite (19 Modular Addons)

All **BayzUI** addons share a unified look, combat-safe architecture, gamepad navigation, and optional cross-addon integrations:

| Addon | Focus | Slash |
|---|---|---|
| [BayzUI - Bags](https://www.curseforge.com/wow/addons/bayzui-bags) | Categorized bags & empty bag groups, alt bank viewer, AH price history, gold ledger & quick junk bar for WoW Forever. | `/bzbags, /bzb` |
| [BayzUI - Best Gear](https://www.curseforge.com/wow/addons/bayzui-best-gear) | Find BiS & instant gear upgrades for DPS/Tank/Heal with drop sources, crafting, quests, wishlist & 3-color bag arrows. | `/bzgear, /bzbis, /내템` |
| [BayzUI - Buff & Dispel](https://www.curseforge.com/wow/addons/bayzui-buff-dispel) | Compact party & raid grid for one-click class buffs and instant poison/disease/curse/magic dispels, combat-safe. | `/bzbd, /버프해제` |
| [BayzUI - Data](https://www.curseforge.com/wow/addons/bayzui-data) | Shared offline database for the BayzUI suite: items, Forever drops, raids, dungeons, quests, recipes & NPC spots. | `/bzdata` |
| [BayzUI - Druid Forms](https://www.curseforge.com/wow/addons/bayzui-druid-forms) | Smart one-button druid shapeshift automatically choosing aquatic, travel, cat, bear or indoor form with zero taint. | `/bzdf, /드루이드` |
| [BayzUI - Dungeon Guide](https://www.curseforge.com/wow/addons/bayzui-dungeon-guide) | WoW Forever 2D/3D dungeon & raid routes with live in-dungeon position tracking, shortest-path nav, loot & LFG search. | `/bzdg, /bzdrg, /던전` |
| [BayzUI - Error Catcher](https://www.curseforge.com/wow/addons/bayzui-error-catcher) **(this addon)** | Lightweight Lua error, taint & blocked-action catcher with clean stack traces and one-click copy for WoW Forever. | `/bzerr, /오류` |
| [BayzUI - Fishing](https://www.curseforge.com/wow/addons/bayzui-fishing) | One-key fishing with automatic lure & rod swap, catch journal, session stats and guild-shared fish pool map markers. | `/bzfish, /낚시` |
| [BayzUI - Flight Map](https://www.curseforge.com/wow/addons/bayzui-flight-map) | Clean dedicated flight master map displaying taxi points, travel times and flight costs without world map icon clutter. | `/bzfl, /bzflight` |
| [BayzUI - Font Changer](https://www.curseforge.com/wow/addons/bayzui-font-changer) | Customize fonts and scaling independently for game UI, chat frames, floating combat numbers and nameplates (CJK ready). | `/bzfont, /글꼴` |
| [BayzUI - Frame Mover](https://www.curseforge.com/wow/addons/bayzui-frame-mover) | Drag, Ctrl+Wheel resize and permanently save positions for default WoW UI frames with combat-safe layout restoration. | `/bzmv, /bzmove, /창이동` |
| [BayzUI - Group Finder](https://www.curseforge.com/wow/addons/bayzui-group-finder) | Auto-sorted LFG dungeon chat board, easy recruitment poster, watch/ignore player notes & 100% silent addon layer swap. | `/bzgf, /파티찾기` |
| [BayzUI - Map Finder](https://www.curseforge.com/wow/addons/bayzui-map-finder) | Offline world map database for NPCs, mobs, quests, hunter pets, herb/ore heatmaps, road routing & 3D waypoint arrow. | `/bzmf, /bzmap` |
| [BayzUI - Professions](https://www.curseforge.com/wow/addons/bayzui-professions) | Browse learned & unlearned profession recipes in one tabbed window, track alt crafters and inspect reagent usage tooltips. | `/bzpr, /전문기술, /제조법` |
| [BayzUI - Quest](https://www.curseforge.com/wow/addons/bayzui-quest) | All-in-one Forever quest tracker, map pins, auto accept/turn-in, Tier 0.5/1 & Undermine tracker, PvP Hub & XP summary. | `/bzq, /bzquest` |
| [BayzUI - Tooltip](https://www.curseforge.com/wow/addons/bayzui-tooltip) | Modern unified tooltips with live auction prices, 7-day trends, gear score, unit inspect, guild info & alt bag counts. | `/bzt, /bztip, /툴팁` |
| [BayzUI - Translator](https://www.curseforge.com/wow/addons/bayzui-chat-translator) | Real-time 9-language chat translator (EN/KO/ZH/JA/RU/DE/FR/ES) with WoW terms, gamer slang dictionary & spam filter. | `/bztr, /번역` |
| [BayzUI - Unit Frames](https://www.curseforge.com/wow/addons/bayzui-unit-frames) | Sleek player, target, focus, pet, party & raid unit frames with threat glow, castbars, heal prediction & raid readiness. | `/bzuf, /유닛프레임` |
| [BayzUI - Utility Bar](https://www.curseforge.com/wow/addons/bayzui-utility-bar) | Auto-grouped utility action bar for potions, food, hearthstone, class buffs, professions & cooldowns with clean styling. | `/bzub, /bzbar` |

## BayzUI 통합 애드온 시리즈 (19종)

모든 **BayzUI** 애드온은 통일된 디자인·전투 안전 구조·게임패드 조작 및 상호 연동을 지원합니다:

| 애드온 | 주요 기능 | 명령어 |
|---|---|---|
| [BayzUI - Bags](https://www.curseforge.com/wow/addons/bayzui-bags) | 분류별 통합 가방·가방 종류별 빈 칸 분류, 부캐 가방·은행, 경매장 시세 그래프·장바구니, 골드 원장, 잡템 빠른 삭제. | `/bzbags, /bzb` |
| [BayzUI - Best Gear](https://www.curseforge.com/wow/addons/bayzui-best-gear) | 직업·레벨별 BiS 및 즉시 업그레이드 장비 탐색, 던전·제작·퀘스트 출처 안내, 위시리스트, 가방 3색 업그레이드 화살표. | `/bzgear, /bzbis, /내템` |
| [BayzUI - Buff & Dispel](https://www.curseforge.com/wow/addons/bayzui-buff-dispel) | 파티·공격대 직업 버프와 독·질병·저주·마법 디버프 해제를 클릭 한 번으로 시전하는 전투 안전 보조 그리드. | `/bzbd, /버프해제` |
| [BayzUI - Data](https://www.curseforge.com/wow/addons/bayzui-data) | BayzUI 애드온들이 함께 쓰는 오프라인 게임 자료 (아이템, Forever 드롭, 던전·레이드, 제조법, 퀘스트, NPC 위치). | `/bzdata` |
| [BayzUI - Druid Forms](https://www.curseforge.com/wow/addons/bayzui-druid-forms) | 단축키 하나로 물속·야외·실내·전투 상황에 맞는 드루이드 변신을 자동 선택하는 전투 안전 원버튼 변신 애드온. | `/bzdf, /드루이드` |
| [BayzUI - Dungeon Guide](https://www.curseforge.com/wow/addons/bayzui-dungeon-guide) | WoW Forever 2D/3D 던전·레이드 공략 경로, 던전 내 실시간 위치 추정·최단 경로 내비게이션, 드롭 필터, LFG 바로가기. | `/bzdg, /bzdrg, /던전` |
| [BayzUI - Error Catcher](https://www.curseforge.com/wow/addons/bayzui-error-catcher) **(현재 애드온)** | Lua 오류·애드온 차단·경고를 깔끔한 창에 모아 원클릭으로 복사할 수 있는 경량 오류 수집기. | `/bzerr, /오류` |
| [BayzUI - Fishing](https://www.curseforge.com/wow/addons/bayzui-fishing) | 원버튼 낚시, 자동 미끼·낚싯대 착용, 세션 통계, 어종 도감, 세계지도 낚시 포인트·물고기 떼 공유. | `/bzfish, /낚시` |
| [BayzUI - Flight Map](https://www.curseforge.com/wow/addons/bayzui-flight-map) | 비행 조련사 대화 시 다른 애드온 아이콘 없이 목적지·요금·예상 비행 시간만 깔끔하게 보여주는 전용 비행 지도. | `/bzfl, /bzflight` |
| [BayzUI - Font Changer](https://www.curseforge.com/wow/addons/bayzui-font-changer) | 게임 UI·채팅창·전투 숫자·이름표의 글꼴과 크기를 각각 자유롭게 바꾸는 다국어(한글/CJK 완벽 대응) 글꼴 변경기. | `/bzfont, /글꼴` |
| [BayzUI - Frame Mover](https://www.curseforge.com/wow/addons/bayzui-frame-mover) | 기본 게임 UI 창을 드래그로 자유롭게 이동·저장하고 Ctrl+마우스 휠로 크기를 조절하는 전투 안전 창 이동기. | `/bzmv, /bzmove, /창이동` |
| [BayzUI - Group Finder](https://www.curseforge.com/wow/addons/bayzui-group-finder) | 채팅 파티 모집 글 던전별 자동 정리, 모집 글 작성기, 관심·차단 플레이어 메모, 채팅 도배 없는 100% 무음 위상 이동. | `/bzgf, /파티찾기` |
| [BayzUI - Map Finder](https://www.curseforge.com/wow/addons/bayzui-map-finder) | 오프라인 월드맵 몬스터·NPC·퀘스트·사냥꾼 야수 검색, 서식지 히트맵, 도로 경로 안내, 시체 웨이포인트 화살표. | `/bzmf, /bzmap` |
| [BayzUI - Professions](https://www.curseforge.com/wow/addons/bayzui-professions) | 전문 기술 창 옆에 배우지 않은 전문 기술 탭을 추가해 전체 제조법·획득처·재료 용도·부캐 보유 기술을 한눈에 확인. | `/bzpr, /전문기술, /제조법` |
| [BayzUI - Quest](https://www.curseforge.com/wow/addons/bayzui-quest) | 퀘스트 추적기·지도 핀·자동 수락/완료(호위 보호), Forever Tier 0.5/1·언더마인 일일·PvP 허브·레벨업 성장 요약. | `/bzq, /bzquest` |
| [BayzUI - Tooltip](https://www.curseforge.com/wow/addons/bayzui-tooltip) | 캐릭터·NPC·아이템·주문·퀘스트 통합 스타일 툴팁, 경매장 시세·7일 추세, 장비 점수·살펴보기, 부캐 보유 수량. | `/bzt, /bztip, /툴팁` |
| [BayzUI - Translator](https://www.curseforge.com/wow/addons/bayzui-chat-translator) | 9개 언어(한·영·중·일·러·독·불·스) 실시간 채팅 번역, 와우 용어·게임 은어 사전 내장, 스팸 필터 지원. | `/bztr, /번역` |
| [BayzUI - Unit Frames](https://www.curseforge.com/wow/addons/bayzui-unit-frames) | 내 캐릭터·대상·대상의 대상·주시·소환수·파티·공격대 통합 유닛프레임, 시전바, 위협 강조, 공격대 준비 점검 창. | `/bzuf, /유닛프레임` |
| [BayzUI - Utility Bar](https://www.curseforge.com/wow/addons/bayzui-utility-bar) | 물약·음식·귀환석·전문기술·직업 보조 스킬을 자동 분류해 보여주는 깔끔한 전투 안전 유틸리티 단축바. | `/bzub, /bzbar` |
