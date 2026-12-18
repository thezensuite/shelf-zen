import Foundation
import ZenModule
import ZenSystem

@MainActor
public struct ShelfZenModule: ZenModule {
    public let id = "com.thezensuite.ShelfZen"
    public let name = "ShelfZen"

    public init() {}

    public func makeSession(in context: ZenModuleContext) -> any ZenSession {
        Controller(context: context)
    }
}
