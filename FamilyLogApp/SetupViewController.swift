import UIKit
import NetworkExtension

class SetupViewController: UIViewController {
    
    @IBOutlet weak var privateKeyField: UITextField!
    @IBOutlet weak var statusLabel: UILabel!
    
    let serverPublicKey = "PASTE_SERVER_PUBLIC_KEY_HERE"
    let endpointAddress = "PASTE_YOUR_VM_IP_HERE"
    let endpointPort = 51820
    
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "FamilyLog Setup"
        
        if let existingKey = UserDefaults.standard.string(forKey: "client_private_key") {
            connectVPN(withKey: existingKey)
        }
    }
    
    @IBAction func setupTapped(_ sender: UIButton) {
        guard let privateKey = privateKeyField.text, !privateKey.isEmpty else {
            statusLabel.text = "Please enter the private key"
            return
        }
        
        UserDefaults.standard.set(privateKey, forKey: "client_private_key")
        connectVPN(withKey: privateKey)
    }
    
    private func connectVPN(withKey key: String) {
        statusLabel.text = "Connecting to secure tunnel..."
        
        let manager = NETunnelProviderManager()
        manager.localizedDescription = "FamilyLog VPN"  // Changed name
        
        let protocolConfig = NETunnelProviderProtocol()
        protocolConfig.providerBundleIdentifier = "com.familylog.FamilyLogApp.VPNExtension"
        protocolConfig.serverAddress = endpointAddress
        
        var options: [String: Any] = [:]
        options["privateKey"] = key
        options["serverPublicKey"] = serverPublicKey
        options["endpoint"] = "\(endpointAddress):\(endpointPort)"
        protocolConfig.providerConfiguration = options
        
        manager.protocolConfiguration = protocolConfig
        manager.saveToPreferences { error in
            if let error = error {
                DispatchQueue.main.async {
                    self.statusLabel.text = "Error: \(error.localizedDescription)"
                }
                return
            }
            
            manager.loadFromPreferences { error in
                if let error = error {
                    DispatchQueue.main.async {
                        self.statusLabel.text = "Error loading: \(error.localizedDescription)"
                    }
                    return
                }
                
                do {
                    try manager.connect()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                        if self.isVPNConnected() {
                            self.statusLabel.text = "✅ Connected! Logging active."
                            self.statusLabel.textColor = .green
                        } else {
                            self.statusLabel.text = "⚠️ Connection attempt made."
                            self.statusLabel.textColor = .orange
                        }
                    }
                } catch {
                    DispatchQueue.main.async {
                        self.statusLabel.text = "Error: \(error.localizedDescription)"
                    }
                }
            }
        }
    }
    
    private func isVPNConnected() -> Bool {
        let managers = NETunnelProviderManager.loadAllFromPreferences { _ in }
        for manager in managers {
            if manager.localizedDescription == "FamilyLog VPN" && manager.connection.status == .connected {
                return true
            }
        }
        return false
    }
}
