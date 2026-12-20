import SwiftUI

/// Short user guide shown by the container app.
struct HelpView: View {
    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .firstTextBaseline) {
                Text("EPR QuickLook")
                    .font(.largeTitle.weight(.semibold))
                Text("версія \(version)")
                    .foregroundStyle(.secondary)
            }
            Text("Швидкий перегляд спектрів ЕПР у Finder.")
                .font(.title3)

            section(
                "Як користуватися",
                "Виділіть у Finder файл спектра .DTA або .DSC і натисніть пробіл. "
                    + "Стрілками вгору і вниз переходьте до інших файлів. "
                    + "У режимі «Значки» Finder показує мініатюри спектрів."
            )
            section(
                "Що показується",
                "Файл .DTA: графік спектра з віссю поля і параметри вимірювання. "
                    + "Файл .DSC: ті самі параметри і графік. "
                    + "Якщо другий файл пари прочитати не вдалося, .DTA показує лише форму лінії, "
                    + "а .DSC лише таблицю параметрів."
            )
            section(
                "Підтримувані файли",
                "Bruker BES3T (Xenon): одновимірні спектри з дійсними даними, "
                    + "пара файлів з однаковою назвою в одній папці."
            )
            section(
                "Якщо перегляд не з’являється",
                "Перевірте в Системних параметрах, у розділі розширень Quick Look, "
                    + "що розширення EPR QuickLook увімкнені. "
                    + "Потім виконайте в Терміналі команду qlmanage -r і перезапустіть Finder."
            )

            Text("Цей застосунок достатньо запустити один раз після встановлення; далі його можна закрити.")
                .font(.callout)
                .foregroundStyle(.secondary)
        }
        .padding(28)
        .frame(width: 520, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func section(_ title: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.headline)
            Text(text).fixedSize(horizontal: false, vertical: true)
        }
    }
}
