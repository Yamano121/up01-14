import SwiftUI

struct ContentView: View {
    @State private var party = ""
    @State private var pallets = ""
    @State private var days = ""
    @State private var employee = ""
    @State private var message = ""
    @State private var isError = false
    @State private var history: [String] = []

    let rate = 80
    let version = "v0.2.0_dev"

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                Text("Хранение начислено")
                    .font(.title2)
                    .bold()

                Text("Партия")
                    .font(.subheadline).bold()
                TextField("П-77", text: $party)
                    .textFieldStyle(RoundedBorderTextFieldStyle())

                Text("Палеты")
                    .font(.subheadline).bold()
                TextField("10", text: $pallets)
                    .keyboardType(.numberPad)
                    .textFieldStyle(RoundedBorderTextFieldStyle())

                Text("Сутки")
                    .font(.subheadline).bold()
                TextField("5", text: $days)
                    .keyboardType(.numberPad)
                    .textFieldStyle(RoundedBorderTextFieldStyle())

                Text("Сотрудник")
                    .font(.subheadline).bold()
                TextField("Введите имя", text: $employee)
                    .textFieldStyle(RoundedBorderTextFieldStyle())

                HStack {
                    Button("Рассчитать") {
                        calculate()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.green)

                    Button("Очистить") {
                        clearHistory()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.red)
                }
                .padding(.top, 8)

                if !message.isEmpty {
                    Text(message)
                        .foregroundColor(isError ? .red : .green)
                        .padding(.top, 4)
                }

                Divider().padding(.top, 12)

                Text("История расчётов")
                    .font(.headline)

                if history.isEmpty {
                    Text("История пуста")
                        .foregroundColor(.gray)
                } else {
                    ForEach(history, id: \.self) { record in
                        Text(record)
                            .font(.caption)
                    }
                }

                Text("Версия: \(version)")
                    .font(.caption)
                    .foregroundColor(.gray)
                    .padding(.top, 12)
            }
            .padding()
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
            return
        }

        let total = p * d * rate
        let phrase = "Хранение начислено: \(total)"

        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        let time = formatter.string(from: Date())

        var record = time + ", "
        if !employeeTrim.isEmpty {
            record += employeeTrim + ", "
        }
        record += "\(partyTrim), \(palletsTrim), \(daysTrim) — \(phrase)"

        history.append(record)
        message = phrase
        isError = false
    }

    func clearHistory() {
        history.removeAll()
        message = ""
        isError = false
    }
}

#Preview {
    ContentView()
}
