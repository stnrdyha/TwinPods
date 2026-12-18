import SwiftUI
import CoreAudio

struct AudioDevice: Identifiable {
    let id: AudioDeviceID
    let name: String
}

struct ContentView: View {
    @State private var devices: [AudioDevice] = []
    @State private var selectedIDs: Set<AudioDeviceID> = []
    @State private var aggregateDeviceID: AudioDeviceID?
    @State private var masterVolume: Float = 0.8
    @State private var statusMessage: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("TwinPods")
                    .font(.headline)
                Spacer()
                Button("Keluar") {
                    stopMultiOutput()
                    NSApplication.shared.terminate(nil)
                }
                .buttonStyle(.plain)
                .foregroundColor(.secondary)
                .font(.caption)
            }

            List(devices) { device in
                Toggle(device.name, isOn: Binding(
                    get: { selectedIDs.contains(device.id) },
                    set: { isSelected in
                        if isSelected {
                            selectedIDs.insert(device.id)
                        } else {
                            selectedIDs.remove(device.id)
                        }
                    }
                ))
            }
            .listStyle(.inset)

            VStack(alignment: .leading, spacing: 4) {
                Text("Volume")
                    .font(.caption)
                    .foregroundColor(.secondary)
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

            if !statusMessage.isEmpty {
                Text(statusMessage)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            HStack {
                Button("Muat Ulang") {
                    devices = getOutputDevices()
                }

                Spacer()

                if aggregateDeviceID != nil {
                    Button("Hentikan") {
                        stopMultiOutput()
                    }
                }

                Button("Putar Bersama") {
                    startMultiOutput()
                }
                .buttonStyle(.borderedProminent)
                .disabled(selectedIDs.count < 2)
            }
        }
        .padding()
        .frame(width: 340, height: 380)
        .onAppear {
            devices = getOutputDevices()
        }
    }

    func startMultiOutput() {
        if let oldID = aggregateDeviceID {
            AudioHardwareDestroyAggregateDevice(oldID)
            aggregateDeviceID = nil
        }

        let orderedIDs = devices
            .filter { selectedIDs.contains($0.id) }
            .map { $0.id }

        guard let newID = createMultiOutputDevice(from: orderedIDs),
              setDefaultOutputDevice(deviceID: newID) else {
            statusMessage = "Gagal menggabungkan perangkat."
            return
        }

        aggregateDeviceID = newID
        updateAllVolumes(to: masterVolume)
        statusMessage = "Aktif! Audio keluar ke \(orderedIDs.count) perangkat."
    }

    func stopMultiOutput() {
        if let oldID = aggregateDeviceID {
            AudioHardwareDestroyAggregateDevice(oldID)
            aggregateDeviceID = nil
            statusMessage = "Mode multi-output dihentikan."
        }
    }

    func updateAllVolumes(to volume: Float) {
        for id in selectedIDs {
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
        kAudioAggregateDeviceNameKey: "MultiAudio Output",
        kAudioAggregateDeviceUIDKey: "com.multiaudio.output.\(UUID().uuidString)",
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
              let name = getDeviceName(deviceID: id),
              name != "MultiAudio Output" else { return nil }
        return AudioDevice(id: id, name: name)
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
