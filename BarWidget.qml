import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

import "Etat.js" as Etat
import "Icons.js" as Icons

// Pastille de verre « Moisson » : où en est la ferme auto du mod Minecraft, sans ouvrir le jeu.
// Disque teinté (vert : au champ ; ambre : arrêtée ; gris : jeu figé), nombre de récoltes, cadence.
// Chaque nouvelle récolte fait « pousser » la pastille (le disque rebondit, une onde s'étend) : rien
// n'anime au repos. Clic : carte de verre avec tout le détail.
// Données : le mod écrit son état chaque seconde dans $XDG_RUNTIME_DIR/moisson/etat.json (sinon
// ~/.minecraft/moisson/etat.json) ; on lit le plus récent des deux.
BarWidget {
  id: root

  moduleName: "piwi.moisson-glass"

  Commons.Translations {
    id: strings
    directory: Qt.resolvedUrl("i18n")
  }

  readonly property string cheminRuntime: Quickshell.env("XDG_RUNTIME_DIR") ? Quickshell.env("XDG_RUNTIME_DIR") + "/moisson/etat.json" : ""
  readonly property string cheminJeu: Quickshell.env("HOME") + "/.minecraft/moisson/etat.json"
  readonly property string sans: "Adwaita Sans"
  readonly property color fg: bar && bar.foreground !== undefined ? bar.foreground : (Color.foreground !== undefined ? Color.foreground : "#e0e0e0")
  readonly property color eau: "#8fd14f"
  readonly property color ambre: "#f0a35c"

  property var etatRuntime: null
  property var etatJeu: null
  readonly property var etat: Etat.plusRecent(etatRuntime, etatJeu)
  property real maintenant: Date.now()
  property bool popupOpen: false

  // Plus de mise à jour depuis 10 s alors que la ferme tournait : jeu figé ou fermé.
  readonly property bool fige: !!etat && etat.actif && maintenant - etat.maj > 10000
  readonly property bool actif: !!etat && etat.actif && !fige
  // Visible pendant la ferme, et 30 min après la dernière nouvelle du jeu.
  readonly property bool visibleDansBarre: !!etat && maintenant - etat.maj < 30 * 60 * 1000
  readonly property color teinte: actif ? eau : fige ? Qt.rgba(fg.r, fg.g, fg.b, 0.5) : ambre

  // Historique des récoltes vu par le widget, pour l'activité des 30 dernières minutes.
  property var historique: []
  property real debutSuivi: 0
  property int dernieresPrises: -1
  readonly property var activite: Etat.activite(historique, maintenant, 15, 2 * 60 * 1000)

  function open() { popupOpen = true }
  function close() { popupOpen = false }
  function toggle() { popupOpen = !popupOpen }

  onEtatChanged: {
    if (!etat) return
    if (etat.debut !== debutSuivi) {
      debutSuivi = etat.debut
      historique = [{ t: etat.maj, p: etat.recoltes }]
      dernieresPrises = etat.recoltes
      return
    }
    if (etat.recoltes !== dernieresPrises) {
      if (etat.recoltes > dernieresPrises && dernieresPrises >= 0) plouf.restart()
      dernieresPrises = etat.recoltes
      var h = historique.slice(-400)
      h.push({ t: etat.maj, p: etat.recoltes })
      historique = h
    }
  }

  IpcHandler {
    target: "piwi.moisson-glass"
    function toggle(): string { root.toggle(); return root.popupOpen ? "ouvert" : "fermé" }
  }

  FileView {
    id: fichierRuntime
    path: root.cheminRuntime
    watchChanges: false
    printErrors: false
    onLoaded: root.etatRuntime = Etat.lire(text())
    onLoadFailed: root.etatRuntime = null
  }
  FileView {
    id: fichierJeu
    path: root.cheminJeu
    watchChanges: false
    printErrors: false
    onLoaded: root.etatJeu = Etat.lire(text())
    onLoadFailed: root.etatJeu = null
  }

  // Le mod remplace le fichier d'un coup chaque seconde : relecture toutes les 2 s à la ferme
  // (1 s carte ouverte), toutes les 15 s sinon (pour voir une nouvelle session démarrer).
  Timer {
    interval: root.etat && root.etat.actif ? (root.popupOpen ? 1000 : 2000) : 15000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: {
      root.maintenant = Date.now()
      if (root.cheminRuntime !== "") fichierRuntime.reload()
      fichierJeu.reload()
    }
  }

  visible: visibleDansBarre
  implicitWidth: !visibleDansBarre ? 0 : vertical ? barSize : pill.width + 6
  implicitHeight: !visibleDansBarre ? 0 : vertical ? pill.height + 6 : barSize

  Rectangle {
    id: pill
    anchors.centerIn: parent

    readonly property real h: Math.max(20, Math.min(30, root.barSize - 8))
    height: h
    width: root.vertical ? h : contentRow.implicitWidth + 2 * Math.round(h * 0.22) + 4
    radius: h / 2

    // verre : teinte de la couleur de premier plan de la barre (suit le thème)
    color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, root.popupOpen ? 0.18 : hover.hovered ? 0.14 : 0.08)
    border.width: 1
    border.color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, root.popupOpen ? 0.34 : 0.18)
    Behavior on color { ColorAnimation { duration: Style.duration(160) } }
    Behavior on width { NumberAnimation { duration: Style.duration(200); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }

    // reflet supérieur
    Rectangle {
      anchors.fill: parent
      anchors.margins: 1
      radius: height / 2
      gradient: Gradient {
        GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.10) }
        GradientStop { position: 0.55; color: Qt.rgba(1, 1, 1, 0.0) }
      }
    }

    Row {
      id: contentRow
      anchors.verticalCenter: parent.verticalCenter
      x: root.vertical ? (pill.width - width) / 2 : Math.round(pill.h * 0.22) - 2
      spacing: 8

      // Disque teinté avec la pousse ; l'onde part de lui à chaque récolte.
      Item {
        id: discZone
        anchors.verticalCenter: parent.verticalCenter
        width: pill.h - 6
        height: width

        Rectangle {
          id: onde
          anchors.centerIn: parent
          width: parent.width
          height: width
          radius: width / 2
          color: "transparent"
          border.width: 1.5
          border.color: root.teinte
          opacity: 0
          scale: 1
        }

        Rectangle {
          id: disc
          anchors.fill: parent
          radius: width / 2
          color: Qt.rgba(root.teinte.r, root.teinte.g, root.teinte.b, 0.22)
          border.width: 1
          border.color: Qt.rgba(root.teinte.r, root.teinte.g, root.teinte.b, 0.45)
          Behavior on color { ColorAnimation { duration: Style.duration(300) } }

          Text {
            anchors.centerIn: parent
            text: Icons.barley
            textFormat: Text.PlainText
            font.family: Icons.font
            font.pixelSize: Math.round(disc.width * 0.6)
            color: root.fige ? Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.55) : root.teinte
            Behavior on color { ColorAnimation { duration: Style.duration(300) } }
          }
        }

        // Seulement quand une récolte arrive (aucune animation au repos).
        ParallelAnimation {
          id: plouf
          SequentialAnimation {
            NumberAnimation { target: disc; property: "scale"; to: 1.18; duration: Style.duration(110); easing.type: Easing.OutCubic }
            NumberAnimation { target: disc; property: "scale"; to: 1.0; duration: Style.duration(260); easing.type: Easing.OutCubic }
          }
          SequentialAnimation {
            PropertyAction { target: onde; property: "scale"; value: 1.0 }
            PropertyAction { target: onde; property: "opacity"; value: 0.9 }
            ParallelAnimation {
              NumberAnimation { target: onde; property: "scale"; to: 1.9; duration: Style.duration(520); easing.type: Easing.OutCubic }
              NumberAnimation { target: onde; property: "opacity"; to: 0; duration: Style.duration(520); easing.type: Easing.OutCubic }
            }
          }
        }
      }

      Text {
        visible: !root.vertical
        anchors.verticalCenter: parent.verticalCenter
        text: root.etat ? Commons.I18n.formatNumber(root.etat.recoltes) : ""
        textFormat: Text.PlainText
        font.family: root.sans
        font.pixelSize: Style.font.body
        font.weight: Font.DemiBold
        font.features: ({ "tnum": 1 })
        color: root.fige ? Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.55) : root.fg
      }

      Text {
        visible: !root.vertical && root.actif && !!root.etat && root.etat.parHeure > 0
        anchors.verticalCenter: parent.verticalCenter
        text: root.etat ? strings.t("pastille.rythme").arg(Commons.I18n.formatNumber(root.etat.parHeure)) : ""
        textFormat: Text.PlainText
        font.family: root.sans
        font.pixelSize: Style.font.body
        font.features: ({ "tnum": 1 })
        color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.55)
      }

      Text {
        visible: !root.vertical && !root.actif && !root.fige
        anchors.verticalCenter: parent.verticalCenter
        text: Icons.alert
        textFormat: Text.PlainText
        font.family: Icons.font
        font.pixelSize: Math.round(pill.h * 0.5)
        color: root.ambre
      }
    }

    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }

    // Comme Deezer Glass : une MouseArea (un TapHandler ne reçoit pas le clic dans la barre).
    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.LeftButton
      onClicked: root.toggle()
    }
  }

  MoissonCard {
    anchorItem: pill
    bar: root.bar
    owner: root
    open: root.popupOpen && root.visibleDansBarre
    etat: root.etat
    actif: root.actif
    fige: root.fige
    maintenant: root.maintenant
    activite: root.activite
    strings: strings
  }
}
