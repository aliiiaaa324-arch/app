import SwiftUI

struct ContentView: View {
    @AppStorage("count") private var count = 0

    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "iphone.gen3")
                .font(.system(size: 64))
                .foregroundStyle(.tint)

            Text("هلا! هذا أول تطبيق لك 👋")
                .font(.title.bold())

            Text("انبنى على GitHub Actions بدون ماك")
                .foregroundStyle(.secondary)

            Text("\(count)")
                .font(.system(size: 72, weight: .heavy, design: .rounded))
                .contentTransition(.numericText())

            HStack(spacing: 16) {
                Button("صفّر") { withAnimation { count = 0 } }
                    .buttonStyle(.bordered)
                Button("اضغط هنا") { withAnimation { count += 1 } }
                    .buttonStyle(.borderedProminent)
            }
            .controlSize(.large)
        }
        .padding()
    }
}

#Preview {
    ContentView()
}
