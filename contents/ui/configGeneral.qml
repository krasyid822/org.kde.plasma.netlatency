import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_useSystemFont: useSystemFontCheck.checked
    property alias cfg_customFontSize: fontSizeSpin.value
    property alias cfg_barHeight: barHeightSpin.value
    property alias cfg_targetHost: targetHostField.text
    property alias cfg_refreshInterval: refreshIntervalSpin.value

    Kirigami.FormLayout {
        QQC2.CheckBox {
            id: useSystemFontCheck
            Kirigami.FormData.label: "Ukuran Font:"
            text: "Gunakan ukuran font default tema sistem"
        }

        QQC2.SpinBox {
            id: fontSizeSpin
            Kirigami.FormData.label: "Ukuran Font Kustom (pt):"
            from: 6
            to: 24
            enabled: !useSystemFontCheck.checked
        }

        QQC2.SpinBox {
            id: barHeightSpin
            Kirigami.FormData.label: "Tinggi Batang Indikator (px):"
            from: 8
            to: 32
        }

        QQC2.TextField {
            id: targetHostField
            Kirigami.FormData.label: "Server Tujuan Ping:"
            placeholderText: "1.1.1.1"
        }

        QQC2.SpinBox {
            id: refreshIntervalSpin
            Kirigami.FormData.label: "Interval Refresh (ms):"
            from: 250
            to: 5000
            stepSize: 250
        }
    }
}
