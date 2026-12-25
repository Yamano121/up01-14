import SwiftUI
import AVFoundation

struct ContentView: View {
    @State private var party = ""
    @State private var pallets = ""
    @State private var days = ""
    @State private var employee = ""
    @State private var message = ""
    @State private var isError = false
    @State private var history: [String] = []
    @State private var logLines: [String] = []
    @State private var showLog = false
    @State private var showScanner = false

    @State private var expectedPieces: Int? = nil
    @State private var receivedPieces: [Int: String] = [:]
    @State private var waitingFor: Int? = nil
    @State private var receiveStatus = ""

    let rate = 80
    let version = "0.2.4_release"

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {

                    // Иконка и описание
                    HStack(spacing: 12) {
                        Image("icon")
                            .resizable()
                            .frame(width: 44, height: 44)
                            .cornerRadius(8)
                        VStack(alignment: .leading) {
                            Text("Логистика «Контейнер»").font(.headline)
                            Text("Складу нужно начисление за хранение партии: сколько палет и сколько суток они стоят")
                                .font(.caption)
                                .foregroundColor(.gray)
                        }
                    }
                    .padding(.bottom, 8)

                    Text("Хранение начислено").font(.title2).bold()

                    Text("Партия").font(.subheadline).bold()
                    TextField("П-77", text: $party).textFieldStyle(RoundedBorderTextFieldStyle())

                    Text("Палеты").font(.subheadline).bold()
                    TextField("10", text: $pallets).keyboardType(.numberPad).textFieldStyle(RoundedBorderTextFieldStyle())

                    Text("Сутки").font(.subheadline).bold()
                    TextField("5", text: $days).keyboardType(.numberPad).textFieldStyle(RoundedBorderTextFieldStyle())

                    Text("Сотрудник").font(.subheadline).bold()
                    TextField("Введите имя", text: $employee).textFieldStyle(RoundedBorderTextFieldStyle())

                    HStack(spacing: 8) {
                        Button("Рассчитать") { calculate() }
                            .buttonStyle(.borderedProminent).tint(.green).font(.caption)
                        Button("Очистить") { clearHistory() }
                            .buttonStyle(.borderedProminent).tint(.red).font(.caption)
                        Button("Журнал") { showLog = true }
                            .buttonStyle(.bordered).font(.caption)
                    }.padding(.top, 8)

                    Button("Принять с компьютера") {
                        showScanner = true
                        expectedPieces = nil
                        receivedPieces = [:]
                        waitingFor = nil
                        receiveStatus = ""
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.blue)
                    .padding(.top, 4)

                    if !receiveStatus.isEmpty {
                        Text(receiveStatus).font(.caption).foregroundColor(.orange)
                    }

                    if !message.isEmpty {
                        Text(message).foregroundColor(isError ? .red : .green).padding(.top, 4)
                    }

                    Divider().padding(.top, 12)
                    Text("История расчётов").font(.headline)

                    if history.isEmpty {
                        Text("История пуста").foregroundColor(.gray)
                    } else {
                        ForEach(history, id: \.self) { record in
                            Text(record).font(.caption)
                        }
                    }

                    Text("Версия: \(version)").font(.caption).foregroundColor(.gray).padding(.top, 12)
                }
                .padding()
            }
            .sheet(isPresented: $showLog) {
                LogView(logText: logLines.joined(separator: "\n"))
            }
            .sheet(isPresented: $showScanner) {
                QRScannerView { code in
                    handleScannedCode(code)
                }
            }
            .onAppear { loadAll() }
        }
    }

    func handleScannedCode(_ code: String) {
        guard let data = Data(base64Encoded: code),
              let decoded = String(data: data, encoding: .utf8) else {
            receiveStatus = "Ошибка декодирования"
            return
        }

        if decoded.hasPrefix("START|") {
            let n = Int(decoded.replacingOccurrences(of: "START|", with: "")) ?? 0
            expectedPieces = n
            receivedPieces = [:]
            waitingFor = nil
            receiveStatus = "Начало: \(n) кусков"
            return
        }

        if decoded == "END" {
            if let expected = expectedPieces, receivedPieces.count >= expected {
                finishReceive()
                showScanner = false
            }
            return
        }

        if let pipeIndex = decoded.firstIndex(of: "|") {
            let numberStr = String(decoded[decoded.startIndex..<pipeIndex])
            let text = String(decoded[decoded.index(after: pipeIndex)...])
            if let number = Int(numberStr) {
                if receivedPieces[number] == nil {
                    receivedPieces[number] = text
                    receiveStatus = "Получен кусок \(number)"
                } else {
                    receiveStatus = "Кусок \(number) уже получен"
                }
                checkWaiting()
                return
            }
        }
    }

    func checkWaiting() {
        guard let expected = expectedPieces else { return }
        for i in 1...expected {
            if receivedPieces[i] == nil {
                waitingFor = i
                receiveStatus = "Ждём кусок \(i)"
                return
            }
        }
        waitingFor = nil
    }

    func finishReceive() {
        let sorted = receivedPieces.keys.sorted().compactMap { receivedPieces[$0] }
        var newHistory: [String] = []
        var newLog: [String] = []
        for item in sorted {
            if item.hasPrefix("[INFO]") || item.hasPrefix("[ERROR]") {
                newLog.append(item)
            } else {
                newHistory.append(item)
            }
        }
        history = newHistory
        logLines = newLog
        saveAll()
        receiveStatus = "Приём закончен"
    }

    func calculate() {
        message = ""
        isError = false

        let partyTrim = party.trimmingCharacters(in: .whitespaces)
        let palletsTrim = pallets.trimmingCharacters(in: .whitespaces)
        let daysTrim = days.trimmingCharacters(in: .whitespaces)
        let employeeTrim = employee.trimmingCharacters(in: .whitespaces)

        guard !partyTrim.isEmpty, !palletsTrim.isEmpty, !daysTrim.isEmpty,
              let p = Int(palletsTrim), let d = Int(daysTrim), p > 0, d > 0 else {
            message = "Ввод не принят"
            isError = true
            writeLog("[ERROR] \(currentTime()) \(partyTrim), \(palletsTrim), \(daysTrim) — Ввод не принят")
            return
        }

        let total = p * d * rate
        let phrase = "Хранение начислено: \(total)"
        let time = currentTime()

        var record = "\(time), "
        if !employeeTrim.isEmpty { record += "\(employeeTrim), " }
        record += "\(partyTrim), \(palletsTrim), \(daysTrim) — \(phrase)"

        history.append(record)
        saveAll()
        writeLog("[INFO] \(record)")

        message = phrase
        isError = false
    }

    func clearHistory() {
        history.removeAll()
        saveAll()
        writeLog("[INFO] \(currentTime()) История очищена")
        message = ""
        isError = false
    }

    func currentTime() -> String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f.string(from: Date())
    }

    func documentsDirectory() -> URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    func historyFile() -> URL {
        documentsDirectory().appendingPathComponent("history.txt")
    }

    func logFile() -> URL {
        documentsDirectory().appendingPathComponent("log.txt")
    }

    func loadAll() {
        if let data = try? String(contentsOf: historyFile(), encoding: .utf8) {
            history = data.split(separator: "\n").map { String($0) }.filter { !$0.isEmpty }
        }
        if let data = try? String(contentsOf: logFile(), encoding: .utf8) {
            logLines = data.split(separator: "\n").map { String($0) }.filter { !$0.isEmpty }
        }
    }

    func saveAll() {
        try? history.joined(separator: "\n").write(to: historyFile(), atomically: true, encoding: .utf8)
    }

    func writeLog(_ line: String) {
        logLines.append(line)
        try? logLines.joined(separator: "\n").write(to: logFile(), atomically: true, encoding: .utf8)
    }
}

struct LogView: View {
    let logText: String
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationView {
            ScrollView {
                Text(logText.isEmpty ? "Журнал пуст" : logText)
                    .font(.caption)
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .navigationTitle("Журнал")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Закрыть") { dismiss() }
                }
            }
        }
    }
}

struct QRScannerView: UIViewControllerRepresentable {
    var onCode: (String) -> Void

    func makeUIViewController(context: Context) -> ScannerVC {
        let vc = ScannerVC()
        vc.onCode = onCode
        return vc
    }

    func updateUIViewController(_ uiViewController: ScannerVC, context: Context) {}
}

class ScannerVC: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
    var onCode: ((String) -> Void)?
    var captureSession: AVCaptureSession!
    var previewLayer: AVCaptureVideoPreviewLayer!
    var lastScanned: String = ""
    var lastScannedTime: Date = Date.distantPast

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black

        captureSession = AVCaptureSession()

        guard let videoCaptureDevice = AVCaptureDevice.default(for: .video) else { return }
        let videoInput: AVCaptureDeviceInput
        do {
            videoInput = try AVCaptureDeviceInput(device: videoCaptureDevice)
        } catch { return }

        if captureSession.canAddInput(videoInput) {
            captureSession.addInput(videoInput)
        } else { return }

        let metadataOutput = AVCaptureMetadataOutput()
        if captureSession.canAddOutput(metadataOutput) {
            captureSession.addOutput(metadataOutput)
            metadataOutput.setMetadataObjectsDelegate(self, queue: DispatchQueue.main)
            metadataOutput.metadataObjectTypes = [.qr]
        } else { return }

        previewLayer = AVCaptureVideoPreviewLayer(session: captureSession)
        previewLayer.frame = view.layer.bounds
        previewLayer.videoGravity = .resizeAspectFill
        view.layer.addSublayer(previewLayer)

        DispatchQueue.global(qos: .userInitiated).async {
            self.captureSession.startRunning()
        }
    }

    func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput metadataObjects: [AVMetadataObject], from connection: AVCaptureConnection) {
        if let metadataObject = metadataObjects.first as? AVMetadataMachineReadableCodeObject,
           let stringValue = metadataObject.stringValue {
            let now = Date()
            if stringValue == lastScanned && now.timeIntervalSince(lastScannedTime) < 1.0 {
                return
            }
            lastScanned = stringValue
            lastScannedTime = now
            onCode?(stringValue)
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        if captureSession.isRunning {
            DispatchQueue.global(qos: .userInitiated).async {
                self.captureSession.stopRunning()
            }
        }
    }
}

#Preview {
    ContentView()
}
