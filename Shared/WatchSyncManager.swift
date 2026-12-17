import Foundation
#if canImport(WatchConnectivity)
import WatchConnectivity
#endif

final class WatchSyncManager: NSObject {
    static let shared = WatchSyncManager()

    private let payloadKey = "hydration_day_record_data"
    private var pendingRecordData: Data?

    private override init() {
        super.init()
    }

    func activate() {
        #if canImport(WatchConnectivity)
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        session.delegate = self
        session.activate()
        #endif
    }

    func pushRecordData(_ data: Data) {
        #if canImport(WatchConnectivity)
        guard WCSession.isSupported() else { return }
        let session = WCSession.default

        // Queue data if WCSession is still activating (e.g., background wake from a notification tap)
        guard session.activationState == .activated else {
            pendingRecordData = data
            if session.delegate == nil {
                session.delegate = self
            }
            session.activate()
            return
        }

        #if os(iOS)
        guard session.isPaired, session.isWatchAppInstalled else { return }
        #endif

        pendingRecordData = nil
        let payload: [String: Any] = [payloadKey: data]

        // Always update application context for reliable background delivery
        try? session.updateApplicationContext(payload)

        // Also send live message if the companion device is currently reachable
        if session.isReachable {
            session.sendMessage(payload, replyHandler: nil, errorHandler: nil)
        }
        #endif
    }

    private func handleIncomingPayload(_ payload: [String: Any]) {
        guard let data = payload[payloadKey] as? Data,
              let record = try? JSONDecoder().decode(HydrationDayRecord.self, from: data) else {
            return
        }
        Task { @MainActor in
            HydrationStore.shared.applyRemoteRecord(record)
        }
    }
}

#if canImport(WatchConnectivity)
extension WatchSyncManager: WCSessionDelegate {
    func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        guard activationState == .activated else { return }

        if !session.receivedApplicationContext.isEmpty {
            handleIncomingPayload(session.receivedApplicationContext)
        }

        if let pending = pendingRecordData {
            pushRecordData(pending)
        }
    }

    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        handleIncomingPayload(applicationContext)
    }

    func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        handleIncomingPayload(message)
    }

    #if os(iOS)
    func sessionDidBecomeInactive(_ session: WCSession) {}

    func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }
    #endif
}
#endif
