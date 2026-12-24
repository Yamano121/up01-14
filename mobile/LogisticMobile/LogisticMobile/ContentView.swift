import SwiftUI

struct ContentView: View {
    @State private var party = ""
    @State private var pallets = ""
    @State private var days = ""
    @State private var employee = ""
    @State private var message = ""
    @State private var isError = false
    @State private var history: [String] = []
    @State private var showLog = false

    let rate = 80
    let version = "v0.2.1_dev"

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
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
                            .buttonStyle(.borderedProminent)
                            .tint(.green)
                            .font(.caption)

                        Button("Очистить") { clearHistory() }
                            .buttonStyle(.borderedProminent)
                            .tint(.red)
                            .font(.caption)

                        Button("Журнал") { showLog = true }
                            .buttonStyle(.bordered)
                            .font(.caption)
                    }
                    .padding(.top, 8)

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
                LogView()
            }
            .onAppear {
                loadHistory()
            }
        }
    }

    func calculate() {
        message = ""
        isError = false

        let partyTrim = party.trimmingCharacters(in: .whitespaces)
        let palletsTrim = pallets.trimmingCharacters(in: .whitespaces)
        let daysTrim = days.trimmingCharacters(in: .whitespaces)
        let employeeTrim = employee.trimmingCharacters(in: .whitespaces)

        guard !partyTrim.isEmpty, !palletsTrim.isEmpty, !daysTrim.isEmpty,
              let p = Int(palletsTrim), let d = Int(daysTrim),
              p > 0, d > 0 else {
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
        saveHistory()
        writeLog("[INFO] \(record)")

        message = phrase
        isError = false
    }

    func clearHistory() {
        history.removeAll()
        saveHistory()
        writeLog("[INFO] \(currentTime()) История очищена")
        message = ""
        isError = false
    }

    func currentTime() -> String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f.string(from: Date())
    }

    // MARK: - Файлы

    func documentsDirectory() -> URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    func historyFile() -> URL {
        documentsDirectory().appendingPathComponent("history.txt")
    }

    func logFile() -> URL {
        documentsDirectory().appendingPathComponent("log.txt")
    }

    func loadHistory() {
        guard let data = try? String(contentsOf: historyFile(), encoding: .utf8) else { return }
        history = data.split(separator: "\n").map { String($0) }.filter { !$0.isEmpty }
    }

    func saveHistory() {
        let text = history.joined(separator: "\n")
        try? text.write(to: historyFile(), atomically: true, encoding: .utf8)
    }

    func writeLog(_ line: String) {
        let url = logFile()
        var existing = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
        existing += line + "\n"
        try? existing.write(to: url, atomically: true, encoding: .utf8)
    }
}

struct LogView: View {
    @State private var logText = ""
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
            .onAppear {
                let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                    .appendingPathComponent("log.txt")
                logText = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
            }
        }
    }
}

#Preview {
    ContentView()
}
