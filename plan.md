# WhatPort — macOS 메뉴바 앱 구현 계획

## 개요
로컬에서 여러 서비스를 테스트할 때 어떤 포트에 무엇이 떠있는지  
맥 상단 메뉴바(노치 옆)에서 즉시 확인할 수 있는 네이티브 macOS 앱.

- **환경**: macOS 15.6 / Swift 6.2 / Xcode 설치됨
- **프로젝트 경로**: `/Users/start/Desktop/git/what-port`

## 기능
- 메뉴바 아이콘 상주 (Dock 아이콘 없음)
- localhost 리스닝 포트 목록 + 프로세스명 / 서비스 이름 자동 추론
- 5초 자동 새로고침
- 즐겨찾기(⭐) + 커스텀 이름 + 메모 (앱 재시작해도 유지)
- 포트 우클릭 → "브라우저에서 열기" (선택적 액션)

---

## 파일 구조
```
what-port/
├── plan.md                          ← 이 파일
├── WhatPort.xcodeproj/
│   └── project.pbxproj
└── WhatPort/
    ├── WhatPortApp.swift            ← @main, MenuBarExtra 진입점
    ├── Models.swift                 ← PortInfo, FavoriteEntry 데이터 모델
    ├── PortScanner.swift            ← lsof 실행 + 파싱
    ├── FavoritesStore.swift         ← UserDefaults JSON 저장
    ├── PortViewModel.swift          ← ObservableObject + Timer 자동갱신
    ├── PortListView.swift           ← 메뉴바 팝업 뷰
    ├── PortRowView.swift            ← 포트 행 UI
    ├── Assets.xcassets/
    └── Info.plist
```

---

## 데이터 모델 (Models.swift)

```swift
struct PortInfo: Identifiable, Hashable {
    let id = UUID()
    let port: Int
    let processName: String   // lsof COMMAND 컬럼
    let pid: Int
    var serviceName: String   // 추론된 서비스명 (예: "Node.js")
}

struct FavoriteEntry: Codable, Identifiable {
    let port: Int
    var customName: String    // 사용자 지정 이름
    var memo: String          // 메모
    var isFavorite: Bool
    var id: Int { port }
}
```

---

## 포트 스캐너 (PortScanner.swift)

`lsof -nP -iTCP -sTCP:LISTEN` 명령어로 리스닝 포트 수집

출력 파싱:
- 컬럼[0] = COMMAND (프로세스명)
- 컬럼[1] = PID
- 컬럼[8] = NAME (`*:3000` 또는 `127.0.0.1:8000` 형태)

서비스 이름 추론 테이블:
| 프로세스명 | 표시 이름 |
|---|---|
| node, node-* | Node.js |
| python, python3 | Python |
| ruby | Ruby |
| java | Java |
| go | Go |
| docker-proxy | Docker |
| nginx | Nginx |
| httpd, apache2 | Apache |
| php | PHP |
| postgres | PostgreSQL |
| mysqld | MySQL |
| redis-server | Redis |

알 수 없는 경우 → processName 그대로 표시

---

## 즐겨찾기 저장소 (FavoritesStore.swift)

- `ObservableObject`
- `[Int: FavoriteEntry]` 형태로 관리 (키 = 포트번호)
- `UserDefaults.standard`에 JSON 인코딩으로 영구 저장
- `save(entry:)`, `delete(port:)` 메서드 제공

---

## ViewModel (PortViewModel.swift)

- `ObservableObject`
- `@Published var mergedRows: [PortRowData]`  
  → 즐겨찾기 항목 먼저, 그 다음 일반 포트
- `Timer` 5초 간격 `refresh()`
- 백그라운드 스레드에서 lsof 실행 → 메인 스레드에서 UI 업데이트

---

## 앱 진입점 (WhatPortApp.swift)

```swift
@main
struct WhatPortApp: App {
    @StateObject private var vm = PortViewModel()

    var body: some Scene {
        MenuBarExtra {
            PortListView().environmentObject(vm)
        } label: {
            Image(systemName: "network")
        }
        .menuBarExtraStyle(.window)   // 팝업 윈도우 스타일
    }
}
```

macOS 13+ 의 `MenuBarExtra` 사용 → Deployment Target: **macOS 13.0**

---

## UI (PortListView / PortRowView)

**PortListView:**
- 상단 헤더: 앱 이름 + 새로고침 버튼 + 활성 포트 수
- 즐겨찾기 섹션 (있을 때만)
- 전체 포트 섹션
- 빈 상태 메시지: "실행 중인 localhost 서비스가 없습니다"
- 하단: 종료 버튼

**PortRowView:**
- 포트 번호 (굵게) + 서비스명 + PID
- ⭐ 즐겨찾기 토글
- 즐겨찾기이면 커스텀 이름·메모 표시
- 우클릭 컨텍스트 메뉴: 브라우저에서 열기 / 이름·메모 편집 / 즐겨찾기 해제

---

## Xcode 프로젝트 설정

**Info.plist:**
```xml
<key>LSUIElement</key><true/>   <!-- Dock 아이콘 완전히 숨김 -->
```

**Target:**
- macOS Deployment Target: 13.0
- Bundle ID: `com.whatport.app`
- Signing: Automatic

**project.pbxproj:** 수동 생성 (하드코딩 UUID로 모든 소스 파일 등록)

---

## 구현 순서

1. `WhatPort.xcodeproj/project.pbxproj` 생성
2. `Info.plist` + `Assets.xcassets` 생성
3. `Models.swift`
4. `PortScanner.swift`
5. `FavoritesStore.swift`
6. `PortViewModel.swift`
7. `WhatPortApp.swift` + `PortListView.swift` + `PortRowView.swift`
8. `xcodebuild` 빌드 검증

---

## 검증 방법

```bash
# 빌드
xcodebuild -project WhatPort.xcodeproj -scheme WhatPort build

# 테스트용 서버 띄우기
python3 -m http.server 8888

# 앱 실행
open build/Release/WhatPort.app
```

확인 항목:
- [ ] 메뉴바에 🌐 아이콘 등장
- [ ] 포트 8888 + "Python" 이름으로 목록에 표시
- [ ] 5초 후 새 포트 자동 감지
- [ ] 즐겨찾기 추가 → 앱 재시작 후 유지
- [ ] 우클릭 → 브라우저에서 열기 동작
