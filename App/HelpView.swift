import EPRKit
import SwiftUI

/// Short user guide shown by the container app, in the interface language.
struct HelpView: View {
    private let language = Language.preferred

    /// The localized copyright notice from InfoPlist.strings, so the text lives in one place.
    var copyright: String? = Bundle.main.object(forInfoDictionaryKey: "NSHumanReadableCopyright") as? String

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }

    var body: some View {
        let t = language.text
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .firstTextBaseline) {
                Text(verbatim: "EPR QuickLook")
                    .font(.largeTitle.weight(.semibold))
                Text(verbatim: t("версія \(version)", "version \(version)"))
                    .foregroundStyle(.secondary)
            }
            Text(verbatim: t("Швидкий перегляд спектрів ЕПР у Finder.", "Quick preview of EPR spectra in Finder."))
                .font(.title3)

            section(
                t("Як користуватися", "How to use"),
                t(
                    "Виділіть у Finder файл спектра .DTA або .DSC і натисніть пробіл. "
                        + "Стрілками вгору і вниз переходьте до інших файлів. "
                        + "У режимі «Значки» Finder показує мініатюри спектрів.",
                    "Select a .DTA or .DSC spectrum file in Finder and press Space. "
                        + "Use the up and down arrow keys to move to other files. "
                        + "In the Icons view, Finder shows spectrum thumbnails."
                )
            )
            section(
                t("Що показується", "What is shown"),
                t(
                    "Файл .DTA: графік спектра з віссю поля і параметри вимірювання. "
                        + "Файл .DSC: ті самі параметри і графік. "
                        + "Якщо другий файл пари прочитати не вдалося, .DTA показує лише форму лінії, "
                        + "а .DSC лише таблицю параметрів.",
                    "A .DTA file: the spectrum plot with the field axis and the acquisition parameters. "
                        + "A .DSC file: the same parameters and plot. "
                        + "If the other file of the pair cannot be read, a .DTA shows only the line shape "
                        + "and a .DSC only the parameter table."
                )
            )
            section(
                t("Підтримувані файли", "Supported files"),
                t(
                    "Bruker BES3T (Xenon): одновимірні спектри з дійсними даними, "
                        + "пара файлів з однаковою назвою в одній папці.",
                    "Bruker BES3T (Xenon): one-dimensional spectra with real-valued data, "
                        + "a pair of files with the same name in one folder."
                )
            )
            section(
                t("Мова", "Language"),
                t(
                    "Українська, якщо в списку мов системи вона стоїть вище за англійську; інакше англійська.",
                    "Ukrainian if it comes before English in the system language list; otherwise English."
                )
            )
            section(
                t("Якщо перегляд не з’являється", "If the preview does not appear"),
                t(
                    "Перевірте в Системних параметрах, у розділі розширень Quick Look, "
                        + "що розширення EPR QuickLook увімкнені. "
                        + "Потім виконайте в Терміналі команду qlmanage -r і перезапустіть Finder.",
                    "In System Settings, check in the Quick Look extensions list "
                        + "that the EPR QuickLook extensions are turned on. "
                        + "Then run qlmanage -r in Terminal and relaunch Finder."
                )
            )

            section(
                t("Обмеження", "Limitations"),
                t(
                    "У папках Документи, Робочий стіл і Завантаження macOS не дає розширенню мініатюр "
                        + "прочитати другий файл пари, тому мініатюра .DSC там показує звичайну іконку. "
                        + "Мініатюри .DTA і вікно перегляду працюють. В інших папках домашньої папки, "
                        + "зокрема в iCloud Drive, цього обмеження немає. На зовнішніх дисках другий файл пари "
                        + "недоступний ні мініатюрам, ні перегляду.",
                    "In Documents, Desktop and Downloads, macOS does not let the thumbnail extension "
                        + "read the other file of a pair, so a .DSC there shows a generic icon. "
                        + ".DTA thumbnails and the preview window work. Elsewhere in the home folder, "
                        + "including iCloud Drive, there is no such limitation. On external drives the other "
                        + "file of a pair is available neither to thumbnails nor to the preview."
                )
            )

            Text(verbatim: t(
                "Цей застосунок достатньо запустити один раз після встановлення; далі його можна закрити.",
                "It is enough to open this app once after installation; you can close it afterwards."
            ))
            .font(.callout)
            .foregroundStyle(.secondary)

            if let copyright, !copyright.isEmpty {
                Divider()
                Text(verbatim: copyright)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(28)
        .frame(width: 520, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func section(_ title: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(verbatim: title).font(.headline)
            Text(verbatim: text).fixedSize(horizontal: false, vertical: true)
        }
    }
}
