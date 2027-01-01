# A-06b 검색 결과 대조

- Figma 화면: [A-06b 검색 결과 · HF](https://www.figma.com/design/N3Ic9TfSnUBVMgAuayBVly?node-id=180-1511), 390 × 844pt
- 확인 기기: iPhone 18 Pro 시뮬레이터, iOS 27.0
- 캡처: [A06b-search-results.png](../Screenshots/A06b-search-results.png)
- 진입: `-debug-screen A-06b`

## Figma 확인 화면

- A-06b 디버그 화면은 `전체 00`, 각 카테고리 `00`, 검색 결과 `00개`와 자리표시 상품명·가격을 표시합니다.
- 첫 상품의 할인 전 가격 `₩22,000`, 할인율 `18%`, 판매가 `₩18,000`과 네 번째 견적 상품도 Figma 표시값에 맞춥니다.
- 가격 영역을 두 줄로 유지해 일반 가격·할인 가격·견적 문의 카드 높이를 Figma에 맞춥니다.
- 검색창은 Figma와 같이 흰색 채움만 사용하고 검은 외곽선을 표시하지 않습니다.
- 이 표시값은 A-06b Figma 확인 화면에만 적용합니다. 일반 검색 결과와 서버 검색 값은 그대로 사용합니다.
- 상품 카드, 탭 바, 검색·정렬·필터·찜 아이콘은 기존 디자인 시스템과 에셋을 재사용합니다.
- 기기 화면은 402 × 874pt이고 Figma 프레임은 390 × 844pt입니다. iOS 상태 영역 높이 차이로 검색 결과가 시작되는 세로 위치와 가로 칩 노출 폭은 달라집니다.

## 검증

- `tuist install` 및 `tuist generate --no-open` 성공
- iPhone 18 Pro / iOS 27.0 시뮬레이터에서 A-06b 화면 확인 UI 테스트 통과
- 검색 결과 모델 단위 테스트 6개 통과
- SwiftLint strict: 292개 Swift 파일, 위반 0건
