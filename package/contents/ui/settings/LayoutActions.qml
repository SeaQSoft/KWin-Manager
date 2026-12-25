import QtQuick
import "../../code/layouts.js" as L
import "../../code/i18n.js" as I

// What the Layouts page does with its layouts: edit, new, save, duplicate,
// delete, restore the defaults. `popup`: the layout editor, `confirm`: the
// confirmation dialog.
QtObject {
    required property var vm
    required property Item popup
    required property Item confirm
    function edit(i) {
        const o = vm.layoutModel.get(i);
        popup.editIndex = i;
        popup.isNew = false;
        popup.originalName = o.name;
        popup.nameInput.text = I.layoutName(o.name);
        popup.layoutEditor.tree = L.parseTree(o.tree);
        popup.layoutEditor.selected = L.firstZonePath(popup.layoutEditor.tree);
        popup.open();
    }
    function create() {
        popup.editIndex = -1;
        popup.isNew = true;
        popup.originalName = "";
        popup.nameInput.text = I.tr("Custom layout %1", vm.layoutModel.count + 1);
        popup.layoutEditor.tree = L.split("v", 0.5, L.leaf(), L.leaf());
        popup.layoutEditor.selected = L.firstZonePath(popup.layoutEditor.tree);
        popup.open();
    }
    function save() {
        const t = JSON.stringify(popup.layoutEditor.tree);
        let n = popup.nameInput.text.trim() || "Layout";
        // an untouched built-in name stays translatable
        if (popup.originalName &&
                n === I.layoutName(popup.originalName)) n = popup.originalName;
        if (popup.editIndex < 0) {
            vm.layoutModel.append({ uid: vm.layouts.newUid(), name: n, shown: true, tree: t });
        } else {
            vm.layoutModel.setProperty(popup.editIndex, "name", n);
            vm.layoutModel.setProperty(popup.editIndex, "tree", t);
        }
        vm.layouts.saveLayouts();
        popup.close();
    }
    function duplicate(i) {
        const o = vm.layoutModel.get(i);
        vm.layoutModel.insert(i + 1,
                { uid: vm.layouts.newUid(), name: I.tr("%1 (copy)", I.layoutName(o.name)),
                  shown: o.shown, tree: o.tree });
        vm.layouts.saveLayouts();
    }
    function askDelete(i) {
        if (i < 0 || i >= vm.layoutModel.count || vm.layoutModel.count <= 1) return;
        confirm.ask(I.tr("Delete layout?"),
                I.tr("“%1” will be removed.", I.layoutName(vm.layoutModel.get(i).name)),
                function () {
            if (i < vm.layoutModel.count && vm.layoutModel.count > 1) {
                vm.layoutModel.remove(i);
                vm.layouts.saveLayouts();
            }
        });
    }
    function askReset() {
        confirm.ask(I.tr("Restore default layouts?"),
                I.tr("Your own layouts and their order will be lost."),
                    function () { vm.layouts.resetLayouts(); });
    }
}
