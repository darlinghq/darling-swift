// Copyright (C) 2026 Lubos Dolezel
//
// AppState.framework: the data sources that tell App Store and Games which state a store app is in. Darling has no
// App Store: nothing is installed by it and nothing updates.
//
// Stub: the types follow the names that those applications bind. They bind no requirement of any of the protocols,
// so the protocols are empty and the data sources report no state. Whether a protocol is class-bound is not known.

public protocol AppStateDataSource {}
public protocol DeviceAppFetcher {}
public protocol UpdateRegistry {}
public protocol RegulatoryLogger {}

public enum DeviceAppQuery {
    case allStoreApps
    case betaApps
}

public enum AppStoreType {
    case mac
    case `default`
}

public struct App {
    public enum Kind {
        case store
    }
}

public class DefaultAppStateDataSource: AppStateDataSource {
    public init() {}
}

public class WaitingAppStateDataSource: AppStateDataSource {
    public init() {}
}

public class DeviceUpdateRegistry: UpdateRegistry {
    public init() {}
}

public struct ASDDeviceAppFetcher: DeviceAppFetcher {
    private let regulatoryLogger: (any RegulatoryLogger)?

    public init(regulatoryLogger: (any RegulatoryLogger)?) {
        self.regulatoryLogger = regulatoryLogger
    }
}

public class DeviceAppStateDataSource: AppStateDataSource {
    // Held for the lifetime of the data source: a caller may keep no reference of its own.
    private let fetcher: any DeviceAppFetcher
    private let updateRegistry: (any UpdateRegistry)?

    public init(query: DeviceAppQuery, fetcher: any DeviceAppFetcher, updateRegistry: (any UpdateRegistry)?,
                store: AppStoreType) {
        self.fetcher = fetcher
        self.updateRegistry = updateRegistry
    }
}
