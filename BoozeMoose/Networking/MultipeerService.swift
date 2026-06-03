import Foundation
import MultipeerConnectivity

// Protocol so GameViewModel can receive incoming data
protocol MultipeerServiceDelegate: AnyObject {
    func receivedData(_ data: Data, from peerID: MCPeerID)
    func peerDidConnect(_ peerID: MCPeerID)
    func peerDidDisconnect(_ peerID: MCPeerID)
}

class MultipeerService: NSObject {
    private let serviceType: String

    let myPeerID: MCPeerID
    var session: MCSession
    private var advertiser: MCNearbyServiceAdvertiser?
    private var browser: MCNearbyServiceBrowser?

    /// Peers that have reached .connected at least once (used to avoid
    /// firing peerDidDisconnect for peers that only reached .connecting).
    private var confirmedPeers: Set<MCPeerID> = []

    weak var delegate: MultipeerServiceDelegate?

    init(displayName: String, serviceType: String = "booze-moose") {
        self.serviceType = serviceType
        myPeerID = MCPeerID(displayName: displayName)
        session = MCSession(peer: myPeerID, securityIdentity: nil, encryptionPreference: .none)
        super.init()
        session.delegate = self
    }

    // MARK: - Host

    func startHosting() {
        advertiser = MCNearbyServiceAdvertiser(peer: myPeerID, discoveryInfo: nil, serviceType: serviceType)
        advertiser?.delegate = self
        advertiser?.startAdvertisingPeer()
    }

    func stopHosting() {
        advertiser?.stopAdvertisingPeer()
        advertiser = nil
    }

    // MARK: - Client

    func startBrowsing() {
        browser = MCNearbyServiceBrowser(peer: myPeerID, serviceType: serviceType)
        browser?.delegate = self
        browser?.startBrowsingForPeers()
    }

    func stopBrowsing() {
        browser?.stopBrowsingForPeers()
        browser = nil
    }

    // MARK: - Send

    /// Send data to all connected peers
    func send(data: Data) {
        guard !session.connectedPeers.isEmpty else { return }
        do {
            try session.send(data, toPeers: session.connectedPeers, with: .reliable)
        } catch {
            print("[Multipeer] Send error: \(error.localizedDescription)")
        }
    }

    var connectedPeerCount: Int { session.connectedPeers.count }

    func disconnect() {
        session.disconnect()
        stopHosting()
        stopBrowsing()
        confirmedPeers.removeAll()
    }
}

// MARK: - MCSessionDelegate

extension MultipeerService: MCSessionDelegate {
    func session(_ session: MCSession, peer peerID: MCPeerID, didChange state: MCSessionState) {
        DispatchQueue.main.async {
            switch state {
            case .connected:
                print("[Multipeer] Connected: \(peerID.displayName)")
                self.confirmedPeers.insert(peerID)
                self.delegate?.peerDidConnect(peerID)
            case .notConnected:
                // Only report disconnect for peers that actually reached .connected;
                // a .connecting → .notConnected transition is just a failed handshake.
                if self.confirmedPeers.remove(peerID) != nil {
                    print("[Multipeer] Disconnected: \(peerID.displayName)")
                    self.delegate?.peerDidDisconnect(peerID)
                } else {
                    print("[Multipeer] Connection failed (never connected): \(peerID.displayName)")
                }
            case .connecting:
                print("[Multipeer] Connecting: \(peerID.displayName)")
            @unknown default:
                break
            }
        }
    }

    func session(_ session: MCSession, didReceive data: Data, fromPeer peerID: MCPeerID) {
        DispatchQueue.main.async {
            self.delegate?.receivedData(data, from: peerID)
        }
    }

    func session(_ session: MCSession, didReceive stream: InputStream,
                 withName streamName: String, fromPeer peerID: MCPeerID) {}
    func session(_ session: MCSession, didStartReceivingResourceWithName resourceName: String,
                 fromPeer peerID: MCPeerID, with progress: Progress) {}
    func session(_ session: MCSession, didFinishReceivingResourceWithName resourceName: String,
                 fromPeer peerID: MCPeerID, at localURL: URL?, withError error: Error?) {}
}

// MARK: - MCNearbyServiceAdvertiserDelegate

extension MultipeerService: MCNearbyServiceAdvertiserDelegate {
    func advertiser(_ advertiser: MCNearbyServiceAdvertiser,
                    didReceiveInvitationFromPeer peerID: MCPeerID,
                    withContext context: Data?,
                    invitationHandler: @escaping (Bool, MCSession?) -> Void) {
        // Auto-accept all invitations (host controls game start)
        invitationHandler(true, self.session)
    }

    func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didNotStartAdvertisingPeer error: Error) {
        print("[Multipeer] Advertising error: \(error.localizedDescription)")
    }
}

// MARK: - MCNearbyServiceBrowserDelegate

extension MultipeerService: MCNearbyServiceBrowserDelegate {
    func browser(_ browser: MCNearbyServiceBrowser, foundPeer peerID: MCPeerID,
                 withDiscoveryInfo info: [String: String]?) {
        print("[Multipeer] Found peer: \(peerID.displayName). Inviting...")
        browser.invitePeer(peerID, to: session, withContext: nil, timeout: 15)
    }

    func browser(_ browser: MCNearbyServiceBrowser, lostPeer peerID: MCPeerID) {
        print("[Multipeer] Lost peer: \(peerID.displayName)")
    }

    func browser(_ browser: MCNearbyServiceBrowser, didNotStartBrowsingForPeers error: Error) {
        print("[Multipeer] Browsing error: \(error.localizedDescription)")
    }
}
