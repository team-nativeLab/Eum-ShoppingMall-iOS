import Foundation

struct UsageGuideStep: Identifiable, Equatable {
    let number: Int
    let title: String
    let description: String

    var id: Int { number }
}

struct UsageGuideSection: Identifiable, Equatable {
    let title: String
    let body: String
    let items: [String]
    let steps: [UsageGuideStep]
    let showsCustomerCenterButton: Bool

    var id: String { title }
    var includesSampleItems: Bool { !items.isEmpty }
}

enum UsageGuideDocument {
    static let lastUpdatedDate = "2026.12.04"

    static let sections = [
        UsageGuideSection(
            title: "1. 회원가입 안내",
            body: "이메일로 가입한 뒤 주문, 견적 문의, 1:1 문의를 이용할 수 있습니다.",
            items: [
                "① 개인 회원은 이메일 인증과 휴대폰 번호 입력 후 바로 이용할 수 있습니다.",
                "② 사업자 회원은 사업자 정보를 함께 입력하면 세금계산서 발행 등을 요청할 수 있습니다."
            ],
            steps: [],
            showsCustomerCenterButton: false
        ),
        UsageGuideSection(
            title: "2. 주문·결제 안내",
            body: "가격이 표시된 상품은 장바구니에 담아 바로 주문하고 결제할 수 있습니다.",
            items: [],
            steps: [
                UsageGuideStep(number: 1, title: "상품 선택", description: "상품과 옵션을 골라 장바구니에 담습니다."),
                UsageGuideStep(number: 2, title: "주문서 작성", description: "배송지와 결제수단을 입력합니다."),
                UsageGuideStep(number: 3, title: "결제 완료", description: "결제하면 주문이 접수됩니다.")
            ],
            showsCustomerCenterButton: false
        ),
        UsageGuideSection(
            title: "3. 가격 문의 상품과 견적 문의",
            body: "가격 대신 '가격 문의'로 표시된 상품은 견적 문의를 남기면 담당자가 확인한 뒤 견적을 안내해 드립니다.",
            items: [],
            steps: [
                UsageGuideStep(number: 1, title: "견적 문의", description: "가격 문의 상품을 담아 견적을 요청합니다."),
                UsageGuideStep(number: 2, title: "견적서 발송", description: "담당자가 확인한 뒤 견적서를 보내 드립니다."),
                UsageGuideStep(number: 3, title: "주문 진행", description: "견적을 확인한 뒤 주문을 진행합니다.")
            ],
            showsCustomerCenterButton: false
        ),
        UsageGuideSection(
            title: "4. 배송 안내",
            body: "결제가 확인된 주문은 순서대로 출고되며, 출고 후 주문 상세에서 배송 상태를 확인할 수 있습니다. "
                + "주문 제작 상품이나 대량 주문은 출고까지 시간이 더 걸릴 수 있습니다.",
            items: [],
            steps: [],
            showsCustomerCenterButton: false
        ),
        UsageGuideSection(
            title: "5. 교환·반품 안내",
            body: "상품을 받은 날부터 7일 이내에 교환·반품을 요청할 수 있습니다.",
            items: [
                "① 단순 변심으로 인한 교환·반품은 왕복 배송비가 부과될 수 있습니다.",
                "② 주문 제작 상품, 사용하거나 훼손된 상품은 교환·반품이 제한될 수 있습니다."
            ],
            steps: [],
            showsCustomerCenterButton: false
        ),
        UsageGuideSection(
            title: "6. 고객센터 안내",
            body: "이용 중 궁금한 점은 자주 묻는 질문을 먼저 확인하시고, 해결되지 않으면 1:1 문의를 남겨 주세요.",
            items: [],
            steps: [],
            showsCustomerCenterButton: true
        )
    ]
}
