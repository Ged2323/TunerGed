import SwiftUI

struct ContentView: View {
    @State private var vm = TunerViewModel()

    var body: some View {
        TunerView(vm: vm)
    }
}

#Preview {
    ContentView()
}
