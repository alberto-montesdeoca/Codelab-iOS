import Testing
@testable import Cookbook_ios

struct Cookbook_iosTests {

    @Test func contentViewCanBeCreated() {
        let view = ContentView()
        #expect(type(of: view) == ContentView.self)
    }

}
