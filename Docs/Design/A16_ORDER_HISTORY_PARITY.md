# A-16 Order History Parity

- Figma frame: `350:3346` (390 × 1114 pt)
- Simulator capture: [`A16-order-history.png`](../Screenshots/A16-order-history.png)
- Entry point: My Page → 주문내역
- Implementation: SwiftUI view and `OrderHistoryViewModel`; the Home modal route owns presentation.

## Implemented

- Header with back navigation and the 취소·반품 action.
- Horizontally scrolling six status filters and a selectable order-period menu.
- Four mock order cards for 입금대기, 결제완료, 배송중, and 배송완료.
- Order detail, cancellation, delivery tracking, and reorder actions are wired to local mock notices.
- Existing `ProductPlaceholder` asset is used for product imagery.
- Empty filter results show a Korean message and product-browsing action.

## Empty state update · A-16e

- 피그마 프레임: `927:44328` (390 × 1114pt)
- 실제 주문 내역이 비어 있는 상태: [`A16e-order-history-empty.png`](../Screenshots/A16e-order-history-empty.png)
- 필터 결과가 비어 있는 상태: [`A16e-order-history-filter-empty.png`](../Screenshots/A16e-order-history-filter-empty.png)
- 실제 주문 내역이 비면 필터와 기간 선택기를 숨기고 `SearchEmpty` 아이콘, 안내 문구, `상품 둘러보기` 버튼을 화면 가운데에 배치합니다.
- 선택한 필터에 해당하는 주문만 없으면 필터와 기간 선택기를 유지하고 같은 빈 상태 안내와 버튼을 목록 아래에 표시합니다.
- `상품 둘러보기`는 기존 `전체 제품` 목록을 열고, 뒤로 돌아오면 주문 내역 화면으로 복귀합니다.
- UI 테스트는 두 빈 상태를 각각 캡처하고, 실제 빈 상태에서 필터와 기간 선택기가 숨겨지는지 확인합니다. 주문 목록 비어 있음은 단위 테스트에서도 확인합니다.

## Visual review

The iPhone 18 Pro capture was reviewed against the Figma frame. The header, filter row, period selector, card hierarchy, placeholder image, status badges, and action buttons follow the supplied layout. The screen uses the shared color, typography, spacing, radius, and button APIs. The captured screen continues vertically through the fourth order card as expected.

## Scope and limitations

Orders and dates are placeholders. Selecting a period changes its selected label; it does not filter the static sample data. The status set includes 배송준비 as a filter, while no sample order currently has that status. Cancellation, delivery tracking, reorder, order detail, and returns are not connected to backend services.
