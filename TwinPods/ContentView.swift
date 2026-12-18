import SwiftUI
import CoreAudio

struct AudioDevice: Identifiable {
    let id: AudioDeviceID
    let name: String
    let sampleRateKHz: String?
}

struct ContentView: View {
    @State private var devices: [AudioDevice] = []
    @State private var selectedIDs: Set<AudioDeviceID> = []
    @State private var aggregateDeviceID: AudioDeviceID?
    @State private var individualVolumeMode: Bool = true
    @State private var masterVolume: Float = 0.8
    @State private var deviceVolumes: [AudioDeviceID: Float] = [:]
    @State private var statusMessage: String = ""
    @Binding var isActive: Bool
    

    private var selectedDevices: [AudioDevice] {
        devices.filter { selectedIDs.contains($0.id) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("TwinPods")
                    .font(.headline)
                Spacer()
                Button("Quit") {
                    stopMultiOutput()
                    NSApplication.shared.terminate(nil)
                }
                .buttonStyle(.plain)
                .foregroundColor(.secondary)
                .font(.caption)
            }

            if devices.isEmpty {
                VStack(spacing: 6) {
                    Image(systemName: "headphones")
                        .font(.title2)
                        .foregroundColor(.secondary)
                    Text("No external audio devices connected.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, minHeight: 110)
            } else {
                let deviceList = VStack(spacing: 8) {
                    ForEach(devices) { device in
                        deviceRow(for: device)
                    }
                }
                .padding(.vertical, 2)

                if devices.count > 3 {
                    ScrollView(.vertical, showsIndicators: true) {
                        deviceList
                    }
                    .frame(height: individualVolumeMode ? 256 : 130)
                } else {
                    deviceList
                }
            }

            Divider()

            Toggle("Adjust volume per device", isOn: $individualVolumeMode)
                .toggleStyle(.checkbox)
                .font(.caption)

            if !individualVolumeMode {
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text("Master Volume")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Spacer()
                        Text("\(Int(masterVolume * 100))%")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    HStack(spacing: 8) {
                        Image(systemName: "speaker.fill")
                            .foregroundColor(.secondary)
                        Slider(value: Binding(
                            get: { masterVolume },
                            set: { newValue in
                                masterVolume = newValue
                                updateAllVolumes(to: newValue)
                            }
                        ), in: 0...1)
                        Image(systemName: "speaker.wave.3.fill")
                            .foregroundColor(.secondary)
                    }
                }
            }

            if !statusMessage.isEmpty {
                Text(statusMessage)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            HStack {
                Button("Refresh") {
                    refreshDevices()
                }

                Spacer()

                Button("Stop") {
                    stopMultiOutput()
                }
                .disabled(aggregateDeviceID == nil)

                Button("Play Together") {
                    startMultiOutput()
                }
                .buttonStyle(.borderedProminent)
                .disabled(selectedIDs.count < 2)
            }
        }
        .padding()
        .frame(width: 340)
        .fixedSize(horizontal: false, vertical: true)
        .onAppear {
            refreshDevices()
        }
    }

    @ViewBuilder
    private func deviceRow(for device: AudioDevice) -> some View {
        let isSelected = selectedIDs.contains(device.id)
        let currentVolume = deviceVolumes[device.id] ?? masterVolume

        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Toggle("", isOn: Binding(
                    get: { isSelected },
                    set: { checked in
                        if checked {
                            selectedIDs.insert(device.id)
                            if deviceVolumes[device.id] == nil {
                                deviceVolumes[device.id] = getDeviceVolume(deviceID: device.id) ?? masterVolume
                            }
                        } else {
                            selectedIDs.remove(device.id)
                        }
                    }
                ))
                .toggleStyle(.checkbox)
                .labelsHidden()

                Text(device.name)
                    .font(.system(size: 13, weight: .semibold))
                    .lineLimit(1)

                Spacer()
            }

            if individualVolumeMode {
                HStack(spacing: 6) {
                    if let rate = device.sampleRateKHz {
                        Text(rate)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.secondary.opacity(0.18))
                            .cornerRadius(4)
                    }

                    Spacer()

                    Image(systemName: "speaker.wave.2")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                    Text("\(Int(currentVolume * 100))%")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                        .monospacedDigit()
                }

                HStack(spacing: 8) {
                    Image(systemName: "speaker.fill")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    Slider(value: Binding(
                        get: { currentVolume },
                        set: { newValue in
                            deviceVolumes[device.id] = newValue
                            setDeviceVolume(deviceID: device.id, volume: newValue)
                        }
                    ), in: 0...1)
                    Image(systemName: "speaker.wave.3.fill")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(10)
        .background(Color.primary.opacity(isSelected ? 0.08 : 0.04))
        .cornerRadius(8)
    }

    func refreshDevices() {
        devices = getOutputDevices()
        let validIDs = Set(devices.map { $0.id })
        selectedIDs = selectedIDs.intersection(validIDs)
        for device in devices {
            if let currentVol = getDeviceVolume(deviceID: device.id) {
                deviceVolumes[device.id] = currentVol
            }
        }
    }

    func startMultiOutput() {
        if let oldID = aggregateDeviceID {
            AudioHardwareDestroyAggregateDevice(oldID)
            aggregateDeviceID = nil
        }

        let orderedIDs = selectedDevices.map { $0.id }

        guard let newID = createMultiOutputDevice(from: orderedIDs),
              setDefaultOutputDevice(deviceID: newID) else {
            statusMessage = "Failed to combine devices."
            return
        }

        aggregateDeviceID = newID
        isActive = true
        if individualVolumeMode {
            for id in orderedIDs {
                let vol = deviceVolumes[id] ?? masterVolume
                setDeviceVolume(deviceID: id, volume: vol)
            }
        } else {
            updateAllVolumes(to: masterVolume)
        }
        statusMessage = "Active! Audio is playing on \(orderedIDs.count) devices."
    }

    func stopMultiOutput() {
        if let oldID = aggregateDeviceID {
            AudioHardwareDestroyAggregateDevice(oldID)
            aggregateDeviceID = nil
            isActive = false
            statusMessage = "Multi-output stopped."
        }
    }

    func updateAllVolumes(to volume: Float) {
        for id in selectedIDs {
            deviceVolumes[id] = volume
            setDeviceVolume(deviceID: id, volume: volume)
        }
    }
}

// MARK: - CoreAudio Helpers

func createMultiOutputDevice(from deviceIDs: [AudioDeviceID]) -> AudioDeviceID? {
    let uids = deviceIDs.compactMap { getDeviceUID(deviceID: $0) }
    guard uids.count >= 2 else { return nil }

    let subDevices: [[String: Any]] = uids.enumerated().map { index, uid in
        [
            kAudioSubDeviceUIDKey: uid,
            kAudioSubDeviceDriftCompensationKey: index > 0 ? 1 : 0
        ]
    }

    let description: [String: Any] = [
        kAudioAggregateDeviceNameKey: "TwinPods",
        kAudioAggregateDeviceUIDKey: "com.twinpods.output.\(UUID().uuidString)",
        kAudioAggregateDeviceSubDeviceListKey: subDevices,
        kAudioAggregateDeviceMainSubDeviceKey: uids[0],
        kAudioAggregateDeviceIsStackedKey: true
    ]

    var newDeviceID: AudioDeviceID = 0
    let status = AudioHardwareCreateAggregateDevice(description as CFDictionary, &newDeviceID)
    return status == noErr ? newDeviceID : nil
}

func setDefaultOutputDevice(deviceID: AudioDeviceID) -> Bool {
    var address = AudioObjectPropertyAddress(
        mSelector: kAudioHardwarePropertyDefaultOutputDevice,
        mScope: kAudioObjectPropertyScopeGlobal,
        mElement: kAudioObjectPropertyElementMain
    )
    var id = deviceID
    let dataSize = UInt32(MemoryLayout<AudioDeviceID>.size)
    let status = AudioObjectSetPropertyData(
        AudioObjectID(kAudioObjectSystemObject),
        &address, 0, nil, dataSize, &id
    )
    return status == noErr
}

func getDeviceVolume(deviceID: AudioDeviceID) -> Float32? {
    for element: UInt32 in [0, 1] {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyVolumeScalar,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: element
        )
        if AudioObjectHasProperty(deviceID, &address) {
            var volume: Float32 = 0
            var dataSize = UInt32(MemoryLayout<Float32>.size)
            if AudioObjectGetPropertyData(deviceID, &address, 0, nil, &dataSize, &volume) == noErr {
                return volume
            }
        }
    }
    return nil
}

func setDeviceVolume(deviceID: AudioDeviceID, volume: Float32) {
    let clamped = max(0.0, min(1.0, volume))
    for element: UInt32 in [0, 1, 2] {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyVolumeScalar,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: element
        )
        var isSettable: DarwinBoolean = false
        if AudioObjectHasProperty(deviceID, &address),
           AudioObjectIsPropertySettable(deviceID, &address, &isSettable) == noErr,
           isSettable.boolValue {
            var value = clamped
            AudioObjectSetPropertyData(
                deviceID, &address, 0, nil,
                UInt32(MemoryLayout<Float32>.size), &value
            )
        }
    }
}

func getDeviceSampleRate(deviceID: AudioDeviceID) -> String? {
    var address = AudioObjectPropertyAddress(
        mSelector: kAudioDevicePropertyNominalSampleRate,
        mScope: kAudioObjectPropertyScopeGlobal,
        mElement: kAudioObjectPropertyElementMain
    )
    var rate: Float64 = 0
    var dataSize = UInt32(MemoryLayout<Float64>.size)
    guard AudioObjectGetPropertyData(deviceID, &address, 0, nil, &dataSize, &rate) == noErr,
          rate > 0 else { return nil }
    return String(format: "%.1f kHz", rate / 1000.0)
}

func getDeviceUID(deviceID: AudioDeviceID) -> String? {
    var address = AudioObjectPropertyAddress(
        mSelector: kAudioDevicePropertyDeviceUID,
        mScope: kAudioObjectPropertyScopeGlobal,
        mElement: kAudioObjectPropertyElementMain
    )
    var uid: Unmanaged<CFString>?
    var dataSize = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
    guard AudioObjectGetPropertyData(deviceID, &address, 0, nil, &dataSize, &uid) == noErr else {
        return nil
    }
    return uid?.takeRetainedValue() as String?
}

func getTransportType(deviceID: AudioDeviceID) -> UInt32? {
    var address = AudioObjectPropertyAddress(
        mSelector: kAudioDevicePropertyTransportType,
        mScope: kAudioObjectPropertyScopeGlobal,
        mElement: kAudioObjectPropertyElementMain
    )
    var transportType: UInt32 = 0
    var dataSize = UInt32(MemoryLayout<UInt32>.size)
    guard AudioObjectGetPropertyData(deviceID, &address, 0, nil, &dataSize, &transportType) == noErr else {
        return nil
    }
    return transportType
}

func getOutputDevices() -> [AudioDevice] {
    var address = AudioObjectPropertyAddress(
        mSelector: kAudioHardwarePropertyDevices,
        mScope: kAudioObjectPropertyScopeGlobal,
        mElement: kAudioObjectPropertyElementMain
    )

    var dataSize: UInt32 = 0
    guard AudioObjectGetPropertyDataSize(
        AudioObjectID(kAudioObjectSystemObject),
        &address, 0, nil, &dataSize
    ) == noErr else { return [] }

    let count = Int(dataSize) / MemoryLayout<AudioDeviceID>.size
    var deviceIDs = [AudioDeviceID](repeating: 0, count: count)
    guard AudioObjectGetPropertyData(
        AudioObjectID(kAudioObjectSystemObject),
        &address, 0, nil, &dataSize, &deviceIDs
    ) == noErr else { return [] }

    return deviceIDs.compactMap { id in
        guard hasOutputChannels(deviceID: id),
              let transport = getTransportType(deviceID: id),
              transport != kAudioDeviceTransportTypeAggregate,
              let name = getDeviceName(deviceID: id) else { return nil }

        let lower = name.lowercased()
        let isBuiltInSpeaker = (transport == kAudioDeviceTransportTypeBuiltIn) &&
            (lower.contains("speaker") || lower.contains("macbook") || lower.contains("imac") || lower.contains("mac mini") || lower.contains("mac studio"))
        guard !isBuiltInSpeaker else { return nil }

        return AudioDevice(
            id: id,
            name: name,
            sampleRateKHz: getDeviceSampleRate(deviceID: id)
        )
    }
}

func hasOutputChannels(deviceID: AudioDeviceID) -> Bool {
    var address = AudioObjectPropertyAddress(
        mSelector: kAudioDevicePropertyStreamConfiguration,
        mScope: kAudioDevicePropertyScopeOutput,
        mElement: kAudioObjectPropertyElementMain
    )

    var dataSize: UInt32 = 0
    guard AudioObjectGetPropertyDataSize(deviceID, &address, 0, nil, &dataSize) == noErr,
          dataSize > 0 else { return false }

    let rawPointer = UnsafeMutableRawPointer.allocate(
        byteCount: Int(dataSize),
        alignment: MemoryLayout<AudioBufferList>.alignment
    )
    defer { rawPointer.deallocate() }

    guard AudioObjectGetPropertyData(deviceID, &address, 0, nil, &dataSize, rawPointer) == noErr else {
        return false
    }

    let bufferList = rawPointer.assumingMemoryBound(to: AudioBufferList.self).pointee
    return bufferList.mNumberBuffers > 0
}

func getDeviceName(deviceID: AudioDeviceID) -> String? {
    var address = AudioObjectPropertyAddress(
        mSelector: kAudioObjectPropertyName,
        mScope: kAudioObjectPropertyScopeGlobal,
        mElement: kAudioObjectPropertyElementMain
    )

    var name: Unmanaged<CFString>?
    var dataSize = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
    guard AudioObjectGetPropertyData(deviceID, &address, 0, nil, &dataSize, &name) == noErr else {
        return nil
    }
    return name?.takeRetainedValue() as String?
}
