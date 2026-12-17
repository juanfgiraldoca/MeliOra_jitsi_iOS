/*
 * Copyright @ 2025-present 8x8, Inc.
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

import CoreSpotlight
import Intents
import MobileCoreServices
import UIKit

import JitsiMeetSDK

@objcMembers
class ViewController: UIViewController {
    private var syntheticVideoEnabled = false
    private var syntheticTransitionPending = false
    private var bflVideoEnabled = false
    private var bflTransitionPending = false
    private var conferenceActive = false
    private var conferenceGeneration: UInt = 0
    private let bflAdapter = BFLLabCameraAdapter.shared()
    private var bflStatusTimer: Timer?

    #if DEBUG
    private let networkDiagnostics = LabNetworkDiagnostics()
    private let networkDiagnosticsButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("Network diagnostics", for: .normal)
        button.backgroundColor = UIColor.black.withAlphaComponent(0.72)
        button.tintColor = .white
        button.layer.cornerRadius = 8
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()
    #endif

    private let bflStartButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("Start BFL", for: .normal)
        button.backgroundColor = UIColor.black.withAlphaComponent(0.72)
        button.tintColor = .white
        button.layer.cornerRadius = 8
        button.contentEdgeInsets = UIEdgeInsets(top: 10, left: 14, bottom: 10, right: 14)
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    private let bflStatusLabel: UILabel = {
        let label = UILabel()
        label.textColor = .white
        label.backgroundColor = UIColor.black.withAlphaComponent(0.72)
        label.font = .preferredFont(forTextStyle: .caption1)
        label.numberOfLines = 0
        label.textAlignment = .center
        label.layer.cornerRadius = 6
        label.clipsToBounds = true
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let syntheticVideoButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("Use synthetic video", for: .normal)
        button.backgroundColor = UIColor.black.withAlphaComponent(0.72)
        button.tintColor = .white
        button.layer.cornerRadius = 8
        button.contentEdgeInsets = UIEdgeInsets(top: 10, left: 14, bottom: 10, right: 14)
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    private let bflVideoButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("Use BFL video", for: .normal)
        button.backgroundColor = UIColor.black.withAlphaComponent(0.72)
        button.tintColor = .white
        button.layer.cornerRadius = 8
        button.contentEdgeInsets = UIEdgeInsets(top: 10, left: 14, bottom: 10, right: 14)
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    private let syntheticVideoStatusLabel: UILabel = {
        let label = UILabel()
        label.text = "Video source: no active conference"
        label.textColor = .white
        label.backgroundColor = UIColor.black.withAlphaComponent(0.72)
        label.font = .preferredFont(forTextStyle: .caption1)
        label.numberOfLines = 2
        label.textAlignment = .center
        label.layer.cornerRadius = 6
        label.clipsToBounds = true
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    override func loadView() {
        let jitsiView = JitsiMeetView(frame: UIScreen.main.bounds)
        self.view = jitsiView
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        guard let view = self.view as? JitsiMeetView else { return }
        #if DEBUG
        networkDiagnostics.contextProvider = { [weak self] in
            guard let self else { return "conference_active=false" }
            return "conference_active=\(self.conferenceActive) \(self.networkDiagnostics.bflFields(self.bflAdapter.frameMetricsSnapshot()))"
        }
        networkDiagnostics.start()
        NotificationCenter.default.addObserver(
            self, selector: #selector(cancelNetworkProbeForBackground),
            name: UIApplication.didEnterBackgroundNotification, object: nil)
        NotificationCenter.default.addObserver(
            self, selector: #selector(recordNetworkDiagnosticForeground),
            name: UIApplication.willEnterForegroundNotification, object: nil)
        #endif
        view.delegate = self
        view.join(JitsiMeet.sharedInstance().getInitialConferenceOptions())
        installSyntheticVideoControl(on: view)
        installBFLDiagnosticControl(on: view)
        #if DEBUG
        installNetworkDiagnosticsControl(on: view)
        #endif
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleBFLVideoFailure(_:)),
            name: Notification.Name("JitsiMeetExperimentalBFLVideoDidFailNotification"),
            object: view
        )
        updateVideoControlAvailability()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if bflAdapter.hasRequestedStart {
            startBFLStatusTimer()
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        bflStatusTimer?.invalidate()
        bflStatusTimer = nil
        super.viewWillDisappear(animated)
    }
    
    // MARK: - Helper Methods
    
    func terminate() {
        guard let view = self.view as? JitsiMeetView else { return }
        #if DEBUG
        networkDiagnostics.record("JITSI_LEAVE_REQUESTED")
        networkDiagnostics.stop()
        #endif
        endConferenceVideoControls()
        view.leave()
    }

    #if DEBUG
    private func installNetworkDiagnosticsControl(on jitsiView: JitsiMeetView) {
        networkDiagnosticsButton.addTarget(self, action: #selector(showNetworkDiagnostics), for: .touchUpInside)
        jitsiView.addSubview(networkDiagnosticsButton)
        NSLayoutConstraint.activate([
            networkDiagnosticsButton.topAnchor.constraint(equalTo: bflStatusLabel.bottomAnchor, constant: 6),
            networkDiagnosticsButton.trailingAnchor.constraint(equalTo: jitsiView.safeAreaLayoutGuide.trailingAnchor, constant: -12),
            networkDiagnosticsButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 36)
        ])
    }

    @objc private func showNetworkDiagnostics() {
        let panel = LabNetworkDiagnosticsViewController(diagnostics: networkDiagnostics)
        present(UINavigationController(rootViewController: panel), animated: true)
    }

    @objc private func cancelNetworkProbeForBackground() {
        networkDiagnostics.record("APP_ENTERED_BACKGROUND")
        networkDiagnostics.cancelForBackground()
    }

    @objc private func recordNetworkDiagnosticForeground() {
        networkDiagnostics.record("APP_ENTERING_FOREGROUND \(networkDiagnostics.bflFields(bflAdapter.frameMetricsSnapshot()))")
    }
    #endif

    private func updateVideoControlAvailability() {
        let canSwitch = conferenceActive && !syntheticTransitionPending && !bflTransitionPending
        syntheticVideoButton.isEnabled = canSwitch && !bflVideoEnabled
        bflVideoButton.isEnabled = canSwitch && !syntheticVideoEnabled
    }

    private func endConferenceVideoControls() {
        conferenceActive = false
        conferenceGeneration &+= 1
        bflAdapter.frameDelegate = nil
        syntheticVideoEnabled = false
        bflVideoEnabled = false
        syntheticTransitionPending = false
        bflTransitionPending = false
        syntheticVideoButton.setTitle("Use synthetic video", for: .normal)
        bflVideoButton.setTitle("Use BFL video", for: .normal)
        syntheticVideoStatusLabel.text = "Video source: no active conference"
        updateVideoControlAvailability()
    }

    private func installSyntheticVideoControl(on jitsiView: JitsiMeetView) {
        syntheticVideoButton.addTarget(self, action: #selector(toggleSyntheticVideo), for: .touchUpInside)
        jitsiView.addSubview(syntheticVideoButton)
        jitsiView.addSubview(syntheticVideoStatusLabel)

        NSLayoutConstraint.activate([
            syntheticVideoButton.topAnchor.constraint(equalTo: jitsiView.safeAreaLayoutGuide.topAnchor, constant: 12),
            syntheticVideoButton.trailingAnchor.constraint(equalTo: jitsiView.safeAreaLayoutGuide.trailingAnchor, constant: -12),
            syntheticVideoStatusLabel.topAnchor.constraint(equalTo: syntheticVideoButton.bottomAnchor, constant: 6),
            syntheticVideoStatusLabel.trailingAnchor.constraint(equalTo: syntheticVideoButton.trailingAnchor),
            syntheticVideoStatusLabel.widthAnchor.constraint(greaterThanOrEqualToConstant: 190),
            syntheticVideoStatusLabel.heightAnchor.constraint(greaterThanOrEqualToConstant: 28)
        ])
    }

    private func installBFLDiagnosticControl(on jitsiView: JitsiMeetView) {
        bflStartButton.addTarget(self, action: #selector(startBFL), for: .touchUpInside)
        bflVideoButton.addTarget(self, action: #selector(toggleBFLVideo), for: .touchUpInside)
        bflStartButton.isEnabled = !bflAdapter.hasRequestedStart
        bflStatusLabel.text = bflAdapter.diagnosticSnapshot()
        jitsiView.addSubview(bflStartButton)
        jitsiView.addSubview(bflVideoButton)
        jitsiView.addSubview(bflStatusLabel)

        NSLayoutConstraint.activate([
            bflStartButton.topAnchor.constraint(equalTo: jitsiView.safeAreaLayoutGuide.topAnchor, constant: 12),
            bflStartButton.leadingAnchor.constraint(equalTo: jitsiView.safeAreaLayoutGuide.leadingAnchor, constant: 12),
            bflVideoButton.topAnchor.constraint(equalTo: syntheticVideoStatusLabel.bottomAnchor, constant: 6),
            bflVideoButton.trailingAnchor.constraint(equalTo: jitsiView.safeAreaLayoutGuide.trailingAnchor, constant: -12),
            bflStatusLabel.topAnchor.constraint(equalTo: bflVideoButton.bottomAnchor, constant: 6),
            bflStatusLabel.leadingAnchor.constraint(equalTo: jitsiView.safeAreaLayoutGuide.leadingAnchor, constant: 12),
            bflStatusLabel.trailingAnchor.constraint(equalTo: jitsiView.safeAreaLayoutGuide.trailingAnchor, constant: -12)
        ])
    }

    @objc private func startBFL() {
        guard !bflAdapter.hasRequestedStart else { return }
        #if DEBUG
        networkDiagnostics.record("BFL_START_REQUESTED")
        #endif
        bflStartButton.isEnabled = false
        bflAdapter.start()
        refreshBFLStatus()
        startBFLStatusTimer()
    }

    private func startBFLStatusTimer() {
        guard bflStatusTimer == nil else { return }
        bflStatusTimer = Timer.scheduledTimer(
            timeInterval: 1,
            target: self,
            selector: #selector(refreshBFLStatus),
            userInfo: nil,
            repeats: true
        )
    }

    @objc private func refreshBFLStatus() {
        bflStatusLabel.text = bflAdapter.diagnosticSnapshot()
        #if DEBUG
        networkDiagnostics.observeBFL(bflAdapter.frameMetricsSnapshot())
        #endif
    }

    @objc private func toggleSyntheticVideo() {
        guard conferenceActive, !syntheticTransitionPending, !bflTransitionPending, !bflVideoEnabled,
              let jitsiView = view as? JitsiMeetView else { return }

        let requestedSyntheticState = !syntheticVideoEnabled
        let requestGeneration = conferenceGeneration
        syntheticTransitionPending = true
        updateVideoControlAvailability()
        syntheticVideoStatusLabel.text = requestedSyntheticState
            ? "Switching to synthetic video…"
            : "Switching to iPhone camera…"

        jitsiView.setSyntheticVideoEnabled(requestedSyntheticState) { [weak self] error in
            guard let self, self.conferenceActive,
                  self.conferenceGeneration == requestGeneration else { return }

            self.syntheticTransitionPending = false

            if let error {
                #if DEBUG
                self.networkDiagnostics.record("JITSI_SYNTHETIC_SWITCH_FAILED code=\((error as NSError).code)")
                #endif
                self.syntheticVideoStatusLabel.text = "Request failed; current source unknown: \(error.localizedDescription)"
                self.updateVideoControlAvailability()
                return
            }

            self.syntheticVideoEnabled = requestedSyntheticState
            #if DEBUG
            self.networkDiagnostics.record("JITSI_VIDEO_SOURCE source=\(requestedSyntheticState ? "synthetic" : "iphone")")
            #endif
            self.syntheticVideoButton.setTitle(
                requestedSyntheticState ? "Use iPhone camera" : "Use synthetic video",
                for: .normal)
            self.syntheticVideoStatusLabel.text = requestedSyntheticState
                ? "Video source: synthetic 640×480"
                : "Video source: iPhone camera"
            self.updateVideoControlAvailability()
        }
    }

    @objc private func toggleBFLVideo() {
        guard conferenceActive, !bflTransitionPending, !syntheticTransitionPending,
              !syntheticVideoEnabled, let jitsiView = view as? JitsiMeetView else { return }

        let requestedBFLState = !bflVideoEnabled
        let requestGeneration = conferenceGeneration
        bflTransitionPending = true
        updateVideoControlAvailability()
        syntheticVideoStatusLabel.text = requestedBFLState
            ? "Switching to BFL camera…"
            : "Switching to iPhone camera…"

        jitsiView.setBFLVideoEnabled(requestedBFLState) { [weak self] error in
            guard let self, self.conferenceActive,
                  self.conferenceGeneration == requestGeneration else { return }

            self.bflTransitionPending = false
            if let error {
                #if DEBUG
                self.networkDiagnostics.record("JITSI_BFL_SWITCH_FAILED code=\((error as NSError).code)")
                #endif
                self.syntheticVideoStatusLabel.text =
                    "Request failed; current source unknown: \(error.localizedDescription)"
                self.updateVideoControlAvailability()
                return
            }

            self.bflVideoEnabled = requestedBFLState
            #if DEBUG
            self.networkDiagnostics.record("JITSI_VIDEO_SOURCE source=\(requestedBFLState ? "bfl" : "iphone")")
            #endif
            self.bflVideoButton.setTitle(
                requestedBFLState ? "Use iPhone camera" : "Use BFL video", for: .normal)
            self.syntheticVideoStatusLabel.text = requestedBFLState
                ? "Video source: BFL camera"
                : "Video source: iPhone camera"
            self.updateVideoControlAvailability()
        }
    }

    @objc private func handleBFLVideoFailure(_ notification: Notification) {
        guard conferenceActive, bflVideoEnabled else { return }
        let error = notification.userInfo?["error"] as? NSError
        #if DEBUG
        networkDiagnostics.record("JITSI_BFL_VIDEO_FAILED code=\(error?.code ?? -1)")
        #endif
        syntheticVideoStatusLabel.text = "Video source: unknown (BFL stopped: \(error?.localizedDescription ?? "camera or track unavailable"))"
        updateVideoControlAvailability()
    }
}


// The Objective-C adapter dispatches this legacy delegate on the main queue.
extension ViewController: @preconcurrency BFLLabCameraFrameDelegate {
    func cameraAdapter(_ adapter: BFLLabCameraAdapter, didReceive image: UIImage) {
        assert(Thread.isMainThread, "BFL frames must be delivered on the main thread")
        guard conferenceActive, let jitsiView = view as? JitsiMeetView else { return }
        jitsiView.offerBFLImage(image)
    }
}


extension ViewController: @preconcurrency JitsiMeetViewDelegate {

    // MARK: - Private Helper Methods
    
    private func onJitsiMeetViewDelegateEvent(_ name: String, withData data: [AnyHashable: Any]?) {
        let errorPresent = data?["error"] != nil
        NSLog("JitsiMeetViewDelegate %@ error_present=%@", name, errorPresent ? "true" : "false")
        #if DEBUG
        networkDiagnostics.record("JITSI_EVENT name=\(name) error_present=\(errorPresent)")
        #endif
        
        #if DEBUG
        assert(Thread.isMainThread, "JitsiMeetViewDelegate \(name) method invoked on a non-main thread")
        #endif
    }

    // MARK: - JitsiMeetViewDelegate

    func conferenceWillJoin(_ data: [AnyHashable: Any]) {
        onJitsiMeetViewDelegateEvent("CONFERENCE_WILL_JOIN", withData: data)
        endConferenceVideoControls()
    }
    
    func conferenceJoined(_ data: [AnyHashable: Any]) {
        onJitsiMeetViewDelegateEvent("CONFERENCE_JOINED", withData: data)
        conferenceActive = true
        conferenceGeneration &+= 1
        bflAdapter.frameDelegate = self
        syntheticVideoStatusLabel.text = "Video source: not yet verified for this conference"
        updateVideoControlAvailability()
        
        // Register a NSUserActivity for this conference so it can be invoked as a Siri shortcut.
        // Must match the one defined in Info.plist
        let userActivity = NSUserActivity(activityType: "org.jitsi.JitsiMeet.ios.conference")
        
        if let urlStr = data["url"] as? String,
           let url = URL(string: urlStr),
           let conference = url.pathComponents.last {
            
            userActivity.title = "Join \(conference)"
            userActivity.suggestedInvocationPhrase = "Join my Jitsi meeting"
            userActivity.userInfo = ["url": urlStr]
            userActivity.isEligibleForSearch = true
            userActivity.isEligibleForPrediction = true
            userActivity.persistentIdentifier = urlStr
            
            // Subtitle
            let attributes = CSSearchableItemAttributeSet(contentType: UTType.item)
            attributes.contentDescription = urlStr
            userActivity.contentAttributeSet = attributes
            
            self.userActivity = userActivity
            userActivity.becomeCurrent()
        }
    }

    func conferenceTerminated(_ data: [AnyHashable: Any]) {
        onJitsiMeetViewDelegateEvent("CONFERENCE_TERMINATED", withData: data)
        endConferenceVideoControls()
    }

    func videoMutedChanged(_ data: [AnyHashable: Any]) {
        #if DEBUG
        networkDiagnostics.record("JITSI_VIDEO_MUTED muted=\(data["muted"] as? Bool == true)")
        #endif
        if bflVideoEnabled, data["muted"] as? Bool == true {
            syntheticVideoStatusLabel.text = "Video source: unknown (video was muted)"
        }
    }
    
    func ready(toClose data: [AnyHashable: Any]) {
        onJitsiMeetViewDelegateEvent("READY_TO_CLOSE", withData: data)
        endConferenceVideoControls()
    }
}
