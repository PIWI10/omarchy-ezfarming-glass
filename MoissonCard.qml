import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import qs.Commons
import qs.Commons as Commons

import "Icons.js" as Icons
import "Etat.js" as Etat

// Carte « verre dépoli » de la ferme auto : halo teinté selon l'état (vert au champ, ambre à
// l'arrêt, gris si le jeu est figé), compteur géant, anneau des semis (replantées sur récoltées),
// tuiles, activité des 30 dernières minutes et récolte. Tout le texte venant du fichier d'état est affiché
// en Text.PlainText (jamais interprété).
PopupWindow {
  id: root

  required property Item anchorItem
  required property QtObject bar
  property var owner: null
  property bool open: false
  property var etat: null
  property bool actif: false
  property bool fige: false
  property real maintenant: Date.now()
  property var activite: []
  property var strings: null

  readonly property string sans: "Adwaita Sans"
  readonly property color eau: "#8fd14f"
  readonly property color eau2: "#e8c547"
  readonly property color ambre: "#f0a35c"
  readonly property color corail: "#e0705c"
  readonly property color gris: Qt.rgba(1, 1, 1, 0.55)
  readonly property color teinte: actif ? eau : fige ? gris : ambre
  readonly property color teinte2: actif ? eau2 : fige ? Qt.rgba(1, 1, 1, 0.3) : corail
  // Couleurs du halo, en transition douce quand l'état change.
  property color halo1: teinte
  property color halo2: teinte2
  Behavior on halo1 { ColorAnimation { duration: Style.duration(400) } }
  Behavior on halo2 { ColorAnimation { duration: Style.duration(400) } }
  readonly property int cardW: 392
  readonly property int margin: Style.gapsOut
  readonly property var anchorWindow: anchorItem ? anchorItem.QsWindow.window : null

  // Anneau : la part des cases récoltées déjà resemées (et confirmées par le serveur).
  readonly property int aSemer: etat ? etat.replantees + etat.aResemer + etat.nonConfirmees : 0
  readonly property bool aCanne: aSemer > 0
  readonly property real usure: aCanne ? Math.max(0, Math.min(1, etat.replantees / aSemer)) : 0
  readonly property int maxActivite: Math.max(1, Etat.maximum(activite))
  readonly property int maxButin: etat && etat.butin.length > 0 ? Math.max(1, etat.butin[0].n) : 1

  function tr(key, fallback) { return strings ? strings.t(key, fallback) : fallback }
  function trn(key, n, fallback) { return strings ? strings.tn(key, n) : fallback }
  function nombre(n) { return Commons.I18n.formatNumber(n) }
  function close() { if (owner && "close" in owner) owner.close(); else root.open = false }

  onOpenChanged: {
    if (!bar) return
    if (open) bar.requestPopout(owner || root)
    else if (bar.activePopout === (owner || root)) bar.releasePopout(owner || root)
  }

  // ------------------------------------------------------------ fenêtre
  implicitWidth: cardW
  implicitHeight: card.implicitHeight
  color: "transparent"
  visible: open || card.opacity > 0
  mask: Region { item: root.open ? card : null }

  HyprlandFocusGrab {
    active: root.open
    windows: root.anchorWindow ? [root, root.anchorWindow] : [root]
    onCleared: root.close()
  }

  anchor {
    id: popupAnchor
    window: root.anchorWindow
    adjustment: PopupAdjustment.Slide
    edges: Edges.Top | Edges.Left
    gravity: Edges.Bottom | Edges.Right
    rect.width: 1
    rect.height: 1

    onAnchoring: {
      if (!root.anchorItem || !root.bar) return
      var target = root.anchorItem
      var w = root.implicitWidth, h = root.implicitHeight
      var localX = target.width / 2 - w / 2
      var localY = target.height + root.margin + 4
      var pos = root.bar.position
      if (pos === "bottom") localY = -h - root.margin - 4
      else if (pos === "left") { localX = target.width + root.margin; localY = target.height / 2 - h / 2 }
      else if (pos === "right") { localX = -w - root.margin; localY = target.height / 2 - h / 2 }
      var window = target.QsWindow.window
      if (!window) return
      var point = window.contentItem.mapFromItem(target, localX, localY)
      if (pos === "top" || pos === "bottom")
        point.x = Math.max(root.margin, Math.min(point.x, window.width - w - root.margin))
      else
        point.y = Math.max(root.margin, Math.min(point.y, window.height - h - root.margin))
      popupAnchor.rect.x = Math.round(point.x)
      popupAnchor.rect.y = Math.round(point.y)
    }
  }

  // ------------------------------------------------------------ carte
  Item {
    id: card
    width: root.cardW
    height: implicitHeight
    implicitHeight: content.implicitHeight + 40

    property real shown: root.open ? 1 : 0
    Behavior on shown {
      id: showing
      NumberAnimation {
        duration: Style.duration(showing.targetValue > 0 ? 200 : 120)
        easing.type: Easing.Bezier
        easing.bezierCurve: Style.easeOut
      }
    }
    opacity: shown
    scale: 0.96 + 0.04 * shown
    transformOrigin: root.bar && root.bar.position === "bottom" ? Item.Bottom : Item.Top

    // Fond du verre, hors du ClippingRectangle (dont le shader laisse passer le fond).
    Rectangle {
      anchors.fill: parent
      radius: 26
      color: Qt.rgba(0.04, 0.05, 0.07, 1.0)
    }

    ClippingRectangle {
      anchors.fill: parent
      radius: 26
      color: "transparent"

      // Halo teinté selon l'état : deux taches floutées (statique, rien n'anime en continu).
      // Halo teinté selon l'état : deux dégradés radiaux (doux par nature, aucun flou à calculer).
      Shape {
        id: haloForme
        anchors.fill: parent
        // Moteur par défaut : le moteur « courbes » ne sait pas remplir avec un dégradé radial ici.
        preferredRendererType: Shape.GeometryRenderer
        ShapePath {
          strokeWidth: -1
          strokeColor: "transparent"
          fillGradient: RadialGradient {
            centerX: root.cardW * 0.18; centerY: root.cardW * 0.05; centerRadius: root.cardW * 0.85
            focalX: root.cardW * 0.18; focalY: root.cardW * 0.05
            GradientStop { position: 0.0; color: Qt.rgba(root.halo1.r, root.halo1.g, root.halo1.b, 0.40) }
            GradientStop { position: 0.55; color: Qt.rgba(root.halo1.r, root.halo1.g, root.halo1.b, 0.11) }
            GradientStop { position: 1.0; color: Qt.rgba(root.halo1.r, root.halo1.g, root.halo1.b, 0.0) }
          }
          startX: 0; startY: 0
          PathLine { x: card.width; y: 0 }
          PathLine { x: card.width; y: card.height }
          PathLine { x: 0; y: card.height }
          PathLine { x: 0; y: 0 }
        }
        ShapePath {
          strokeWidth: -1
          strokeColor: "transparent"
          fillGradient: RadialGradient {
            centerX: root.cardW * 0.88; centerY: root.cardW * 0.42; centerRadius: root.cardW * 0.62
            focalX: root.cardW * 0.88; focalY: root.cardW * 0.42
            GradientStop { position: 0.0; color: Qt.rgba(root.halo2.r, root.halo2.g, root.halo2.b, 0.32) }
            GradientStop { position: 0.6; color: Qt.rgba(root.halo2.r, root.halo2.g, root.halo2.b, 0.08) }
            GradientStop { position: 1.0; color: Qt.rgba(root.halo2.r, root.halo2.g, root.halo2.b, 0.0) }
          }
          startX: 0; startY: 0
          PathLine { x: card.width; y: 0 }
          PathLine { x: card.width; y: card.height }
          PathLine { x: 0; y: card.height }
          PathLine { x: 0; y: 0 }
        }
      }

      // Voile et reflet du verre
      Rectangle {
        anchors.fill: parent
        gradient: Gradient {
          GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.12) }
          GradientStop { position: 0.28; color: Qt.rgba(1, 1, 1, 0.02) }
          GradientStop { position: 0.55; color: Qt.rgba(0, 0, 0, 0.16) }
          GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.40) }
        }
      }
    }

    // Bordure claire du verre
    Rectangle {
      anchors.fill: parent
      radius: 26
      color: "transparent"
      border.width: 1
      border.color: Qt.rgba(1, 1, 1, 0.12)
    }

    Column {
      id: content
      x: 20
      y: 20
      width: parent.width - 40
      spacing: 16

      // ---------------------------------------------------- en-tête
      Item {
        width: parent.width
        height: 24

        Row {
          anchors.verticalCenter: parent.verticalCenter
          spacing: 8
          Rectangle {
            width: 8; height: 8; radius: 4
            anchors.verticalCenter: parent.verticalCenter
            color: root.teinte
            Behavior on color { ColorAnimation { duration: Style.duration(240) } }
          }
          Text {
            text: "EZFARMING"
            textFormat: Text.PlainText
            font.family: root.sans
            font.pixelSize: 11
            font.weight: Font.DemiBold
            font.letterSpacing: 2.2
            color: Qt.rgba(1, 1, 1, 0.55)
          }
        }

        Rectangle {
          id: puceServeur
          visible: !!root.etat && root.etat.serveur !== ""
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          height: 24
          width: Math.min(iconeServeur.implicitWidth + nomServeur.implicitWidth + 26, parent.width * 0.6)
          radius: 12
          color: Qt.rgba(1, 1, 1, 0.07)
          border.width: 1
          border.color: Qt.rgba(1, 1, 1, 0.09)
          Text {
            id: iconeServeur
            x: 10
            anchors.verticalCenter: parent.verticalCenter
            text: Icons.server
            textFormat: Text.PlainText
            font.family: Icons.font
            font.pixelSize: 12
            color: Qt.rgba(1, 1, 1, 0.5)
          }
          Text {
            id: nomServeur
            anchors.left: iconeServeur.right
            anchors.leftMargin: 6
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: root.etat ? root.etat.serveur : ""
            textFormat: Text.PlainText
            font.family: root.sans
            font.pixelSize: 11
            color: Qt.rgba(1, 1, 1, 0.7)
            elide: Text.ElideRight
          }
        }
      }

      // ---------------------------------------------------- héros : compteur + anneau
      Item {
        width: parent.width
        height: 124

        Column {
          anchors.left: parent.left
          anchors.right: anneau.left
          anchors.rightMargin: 12
          anchors.verticalCenter: parent.verticalCenter
          spacing: 2

          Text {
            width: parent.width
            text: !root.etat ? ""
              : root.fige ? root.tr("etat.fige", "Plus de nouvelles depuis %1").arg(Etat.duree(root.maintenant - root.etat.maj))
              : root.etat.actif ? root.tr("etat.actif", "Au champ depuis %1").arg(Etat.duree(root.maintenant - root.etat.debut))
              : root.tr("etat.arret", "Arrêtée il y a %1").arg(Etat.duree(root.maintenant - root.etat.maj))
            textFormat: Text.PlainText
            font.family: root.sans
            font.pixelSize: 12
            font.weight: Font.DemiBold
            color: root.teinte
            elide: Text.ElideRight
            Behavior on color { ColorAnimation { duration: Style.duration(240) } }
          }
          Text {
            text: root.etat ? root.nombre(root.etat.recoltes) : "0"
            textFormat: Text.PlainText
            font.family: root.sans
            font.pixelSize: 58
            font.weight: Font.Bold
            font.features: ({ "tnum": 1 })
            color: "white"
          }
          Row {
            spacing: 10
            Text {
              text: root.etat ? root.trn("recoltes.mot", root.etat.recoltes, "récoltes") : ""
              textFormat: Text.PlainText
              font.family: root.sans
              font.pixelSize: 14
              color: Qt.rgba(1, 1, 1, 0.62)
            }
            Row {
              visible: !!root.etat && root.etat.parHeure > 0
              spacing: 4
              Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Icons.trend
                textFormat: Text.PlainText
                font.family: Icons.font
                font.pixelSize: 13
                color: root.teinte
              }
              Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.etat ? root.tr("rythme", "%1 / h").arg(root.nombre(root.etat.parHeure)) : ""
                textFormat: Text.PlainText
                font.family: root.sans
                font.pixelSize: 13
                font.weight: Font.DemiBold
                font.features: ({ "tnum": 1 })
                color: Qt.rgba(1, 1, 1, 0.85)
              }
            }
          }
        }

        // Anneau des semis
        Item {
          id: anneau
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          width: 112
          height: 112
          readonly property real epaisseur: 9
          readonly property real r: width / 2 - epaisseur / 2
          readonly property color couleur: root.usure < 0.5 ? root.ambre : root.eau
          property real valeur: root.usure
          Behavior on valeur { NumberAnimation { duration: Style.duration(420); easing.type: Easing.OutCubic } }

          Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
              strokeColor: Qt.rgba(1, 1, 1, 0.09)
              strokeWidth: anneau.epaisseur
              fillColor: "transparent"
              capStyle: ShapePath.RoundCap
              PathAngleArc {
                centerX: anneau.width / 2; centerY: anneau.height / 2
                radiusX: anneau.r; radiusY: anneau.r
                startAngle: -90; sweepAngle: 360
              }
            }
            ShapePath {
              strokeColor: root.aCanne ? anneau.couleur : "transparent"
              strokeWidth: anneau.epaisseur
              fillColor: "transparent"
              capStyle: ShapePath.RoundCap
              PathAngleArc {
                centerX: anneau.width / 2; centerY: anneau.height / 2
                radiusX: anneau.r; radiusY: anneau.r
                startAngle: -90; sweepAngle: 360 * Math.max(0.001, anneau.valeur)
              }
            }
          }

          Column {
            anchors.centerIn: parent
            spacing: 0
            Text {
              anchors.horizontalCenter: parent.horizontalCenter
              text: Icons.seed
              textFormat: Text.PlainText
              font.family: Icons.font
              font.pixelSize: 16
              color: Qt.rgba(1, 1, 1, 0.5)
            }
            Text {
              anchors.horizontalCenter: parent.horizontalCenter
              text: root.aCanne ? root.nombre(root.etat.replantees) : "—"
              textFormat: Text.PlainText
              font.family: root.sans
              font.pixelSize: 20
              font.weight: Font.DemiBold
              font.features: ({ "tnum": 1 })
              color: "white"
            }
            Text {
              anchors.horizontalCenter: parent.horizontalCenter
              text: root.tr("semis.mot", "SEMIS")
              textFormat: Text.PlainText
              font.family: root.sans
              font.pixelSize: 9
              font.weight: Font.DemiBold
              font.letterSpacing: 1.4
              color: Qt.rgba(1, 1, 1, 0.42)
            }
          }
        }
      }

      // ---------------------------------------------------- arrêt : la raison
      Rectangle {
        visible: !!root.etat && (!root.etat.actif || root.fige)
        width: parent.width
        height: visible ? raisonTexte.implicitHeight + 24 : 0
        radius: 16
        color: Qt.rgba(root.teinte.r, root.teinte.g, root.teinte.b, 0.12)
        border.width: 1
        border.color: Qt.rgba(root.teinte.r, root.teinte.g, root.teinte.b, 0.28)

        Text {
          id: raisonIcone
          x: 14
          anchors.verticalCenter: parent.verticalCenter
          text: root.fige ? Icons.sleep : Icons.alert
          textFormat: Text.PlainText
          font.family: Icons.font
          font.pixelSize: 18
          color: root.teinte
        }
        Text {
          id: raisonTexte
          anchors.left: raisonIcone.right
          anchors.leftMargin: 10
          anchors.right: parent.right
          anchors.rightMargin: 14
          anchors.verticalCenter: parent.verticalCenter
          text: !root.etat ? ""
            : root.fige ? root.tr("fige.aide", "Le jeu est figé, ou fermé sans arrêter la ferme.")
            : root.etat.message !== "" ? root.etat.message.replace(/^(EZfarming|Moisson) ?: ?/, "")
            : root.tr("arret.inconnu", "Ferme arrêtée.")
          textFormat: Text.PlainText
          wrapMode: Text.WordWrap
          font.family: root.sans
          font.pixelSize: 13
          color: Qt.rgba(1, 1, 1, 0.88)
        }
      }

      // ---------------------------------------------------- tuiles
      Grid {
        id: grille
        width: parent.width
        columns: 2
        columnSpacing: 10
        rowSpacing: 10
        readonly property real tuileW: (width - columnSpacing) / 2

        Tuile {
          width: grille.tuileW
          icon: Icons.seed
          value: root.etat ? root.nombre(root.etat.replantees) : "0"
          label: root.tr("tuile.replantees", "Replantées")
          accent: root.eau
        }
        Tuile {
          width: grille.tuileW
          icon: Icons.cherries
          value: root.etat ? root.nombre(root.etat.cueillies) : "0"
          label: root.tr("tuile.cueillies", "Buissons cueillis")
          accent: root.etat && root.etat.cueillies > 0 ? root.corail : Qt.rgba(1, 1, 1, 0.55)
        }
        Tuile {
          width: grille.tuileW
          icon: Icons.box
          value: root.etat ? root.nombre(root.etat.shulkers) : "0"
          label: root.tr("tuile.shulkers", "Shulkers remplies")
          accent: root.etat && root.etat.shulkers > 0 ? "#c79bff" : Qt.rgba(1, 1, 1, 0.55)
        }
        Tuile {
          width: grille.tuileW
          icon: Icons.refuse
          value: root.etat ? root.nombre(root.etat.nonConfirmees + root.etat.refusees) : "0"
          label: root.tr("tuile.refus", "Refus du serveur")
          accent: root.etat && root.etat.nonConfirmees + root.etat.refusees > 0 ? root.ambre : Qt.rgba(1, 1, 1, 0.55)
        }
      }

      // ---------------------------------------------------- activité
      Column {
        width: parent.width
        spacing: 8

        Item {
          width: parent.width
          height: 14
          Text {
            text: root.tr("activite", "ACTIVITÉ · 30 MIN")
            textFormat: Text.PlainText
            font.family: root.sans
            font.pixelSize: 10
            font.weight: Font.DemiBold
            font.letterSpacing: 1.4
            color: Qt.rgba(1, 1, 1, 0.46)
          }
          Text {
            anchors.right: parent.right
            text: root.tr("activite.max", "max %1 / 2 min").arg(root.nombre(Etat.maximum(root.activite)))
            textFormat: Text.PlainText
            font.family: root.sans
            font.pixelSize: 10
            font.features: ({ "tnum": 1 })
            color: Qt.rgba(1, 1, 1, 0.4)
          }
        }

        Row {
          id: barres
          width: parent.width
          height: 46
          spacing: 4
          readonly property int n: Math.max(1, root.activite.length)
          readonly property real barreW: (width - spacing * (n - 1)) / n

          Repeater {
            model: root.activite.length
            delegate: Item {
              id: colonne
              required property int index
              width: barres.barreW
              height: barres.height
              readonly property real part: (root.activite[index] || 0) / root.maxActivite
              Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: Math.max(3, colonne.part * parent.height)
                radius: 3
                color: colonne.part > 0
                  ? Qt.rgba(root.teinte.r, root.teinte.g, root.teinte.b, 0.35 + 0.6 * colonne.part)
                  : Qt.rgba(1, 1, 1, 0.07)
                Behavior on height { NumberAnimation { duration: Style.duration(300); easing.type: Easing.OutCubic } }
              }
            }
          }
        }
      }

      // ---------------------------------------------------- butin
      Column {
        id: butin
        visible: !!root.etat && root.etat.butin.length > 0
        width: parent.width
        spacing: 9

        Text {
          text: root.tr("butin", "RÉCOLTE")
          textFormat: Text.PlainText
          font.family: root.sans
          font.pixelSize: 10
          font.weight: Font.DemiBold
          font.letterSpacing: 1.4
          color: Qt.rgba(1, 1, 1, 0.46)
        }

        Repeater {
          model: root.etat ? root.etat.butin : []
          delegate: Item {
            id: ligne
            required property var modelData
            width: butin.width
            height: 26

            Text {
              anchors.left: parent.left
              anchors.right: compte.left
              anchors.rightMargin: 10
              anchors.top: parent.top
              text: ligne.modelData.nom
              textFormat: Text.PlainText
              font.family: root.sans
              font.pixelSize: 13
              color: Qt.rgba(1, 1, 1, 0.86)
              elide: Text.ElideRight
            }
            Text {
              id: compte
              anchors.right: parent.right
              anchors.top: parent.top
              text: root.nombre(ligne.modelData.n)
              textFormat: Text.PlainText
              font.family: root.sans
              font.pixelSize: 13
              font.weight: Font.DemiBold
              font.features: ({ "tnum": 1 })
              color: "white"
            }
            Rectangle {
              anchors.left: parent.left
              anchors.right: parent.right
              anchors.bottom: parent.bottom
              height: 3
              radius: 1.5
              color: Qt.rgba(1, 1, 1, 0.07)
              Rectangle {
                width: parent.width
                height: parent.height
                radius: 1.5
                color: Qt.rgba(root.teinte.r, root.teinte.g, root.teinte.b, 0.75)
                transform: Scale {
                  origin.x: 0
                  xScale: Math.max(0.02, Math.min(1, ligne.modelData.n / root.maxButin))
                  Behavior on xScale { NumberAnimation { duration: Style.duration(300); easing.type: Easing.OutCubic } }
                }
              }
            }
          }
        }
      }

      // ---------------------------------------------------- pied
      Text {
        width: parent.width
        horizontalAlignment: Text.AlignRight
        text: root.etat ? root.tr("maj", "mis à jour il y a %1 s").arg(root.nombre(Math.max(0, Math.round((root.maintenant - root.etat.maj) / 1000)))) : ""
        textFormat: Text.PlainText
        font.family: root.sans
        font.pixelSize: 10
        color: Qt.rgba(1, 1, 1, 0.32)
      }
    }
  }
}
