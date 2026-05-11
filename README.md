# WhatPort

맥 상단 메뉴바에서 localhost 포트별 실행 중인 서비스를 한눈에 확인하는 macOS 앱.

![alt text](image.png)

## 로컬 실행 방법

### 방법 1: Xcode에서 실행 (권장)

1. `WhatPort.xcodeproj` 파일을 Xcode로 열기
2. 상단 팀 선택란에서 본인 Apple 계정 선택 (무료 계정도 가능)
3. `Cmd+R` 또는 ▶ 버튼으로 실행
4. 메뉴바에 아이콘이 뜨면 완료

> 별도 배포나 App Store 등록 없이 바로 사용 가능합니다.

### 방법 2: 터미널에서 빌드 후 실행

```bash
cd /Users/start/Desktop/git/what-port

xcodebuild -project WhatPort.xcodeproj -scheme WhatPort build

# 빌드된 앱 실행
open ~/Library/Developer/Xcode/DerivedData/WhatPort-*/Build/Products/Debug/WhatPort.app
```



## 주의사항

### Gatekeeper 경고
Xcode 외부에서 실행 시 "개발자를 확인할 수 없음" 경고가 뜰 수 있습니다.

**해결:** 시스템 환경설정 → 개인 정보 보호 및 보안 → "확인 없이 열기" 클릭

### lsof 권한
처음 실행 시 macOS가 네트워크 접근 권한을 물어봅니다. **허용**을 눌러야 포트 목록이 표시됩니다.

## 요구사항

- macOS 13.0 이상
- Xcode 14 이상
