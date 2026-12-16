import SwiftUI

@main
struct TripShareTest: App {
    var body: some Scene {
        WindowGroup {
            NavigationStack {
                List {
                    Section("일차 사진을 확인하려면") {
                        Label("여행 앱의 PHOTOS 옆에서 공유를 누르세요.", systemImage: "1.circle")
                        Label("보낼 사진을 고르고 아래 공유 버튼을 누르세요.", systemImage: "2.circle")
                        Label("공유창에서 이 앱을 고르세요. 보이지 않으면 더 보기를 누르세요.", systemImage: "3.circle")
                    }
                    Section("공유창에서") {
                        Label("취소하면 iOS 공유창으로 돌아가요. 공유창도 닫으면 사진을 다시 고를 수 있어요.", systemImage: "arrow.uturn.backward")
                        Label("완료하면 여행 앱으로 돌아가요.", systemImage: "checkmark")
                    }
                    Section {
                        Label("이 앱은 전달받은 내용을 저장하거나 전송하지 않아요.", systemImage: "lock")
                    }
                }
                .navigationTitle("공유 테스트")
            }
        }
    }
}
