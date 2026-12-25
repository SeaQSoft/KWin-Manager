import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ".."
import "../../code/i18n.js" as I

// Card on the tiling page: which layout for how many windows.
// Needs `win` (the SettingsPage) in its context.
Card {
    id: rulesCard
    title: I.tr("Layout by number of windows")
    property var rules: { try {
        return JSON.parse(win.cfg.tileRules || "[]");
    } catch (e) { return []; } }
    function save(list) {
        list.sort(function (a, b) { return a.n - b.n; });
        win.cfg.tileRules = JSON.stringify(list);
    }
    function setRule(i, field, v) {
        const list = JSON.parse(JSON.stringify(rules));
        list[i][field] = v;
        save(list);
    }
    SwitchRow {
        text: I.tr("Switch the layout by itself")
        desc: I.tr("Example: two windows side by side, from three on main and stack, from five a grid. Without a matching rule the layout chosen above is used.")
        checked: win.cfg.tileRulesOn
        onToggled: (v) => win.cfg.tileRulesOn = v
    }
    Repeater {
        model: win.cfg.tileRulesOn ? rulesCard.rules : []
        delegate: RowLayout {
            id: rr
            required property var modelData
            required property int index
            Layout.fillWidth: true
            spacing: 10
            Label { text: I.tr("From") }
            SpinBox {
                from: 1; to: 12
                value: rr.modelData.n
                onValueModified: rulesCard.setRule(rr.index, "n", value)
            }
            Label { text: I.tr("windows:") }
            SafeCombo {
                id: ruleBox
                Layout.fillWidth: true
                textRole: "t"
                readonly property var all: win.vm.tiling.layoutChoices
                model: all.map(function (l) { return { t: l.own ? I.layoutName(l.text) :
                        I.tr(l.text), id: l.id }; })
                currentIndex: Math.max(0,
                        all.findIndex(function (l) { return l.id === rr.modelData.l; }))
                onActivated: (i) => rulesCard.setRule(rr.index, "l", all[i].id)
            }
            ToolButton {
                icon.name: "list-remove"
                enabled: rulesCard.rules.length > 1
                onClicked: { const list = rulesCard.rules.slice(); list.splice(rr.index, 1);
                        rulesCard.save(list); }
                ToolTip.visible: hovered; ToolTip.text: I.tr("Remove rule")
            }
        }
    }
    RowLayout {
        visible: win.cfg.tileRulesOn
        Item { Layout.fillWidth: true }
        AccentButton {
            text: I.tr("Add rule")
            icon.name: "list-add"
            enabled: rulesCard.rules.length < 6
            onClicked: {
                const list = rulesCard.rules.slice();
                const last = list.length ? list[list.length - 1].n : 1;
                list.push({ n: Math.min(12, last + 1), l: "grid" });
                rulesCard.save(list);
            }
        }
    }
}
