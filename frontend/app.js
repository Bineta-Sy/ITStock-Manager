"use strict";
const $ = id => document.getElementById(id);
let equipment = [];
let editingId = null;
let deletingId = null;
let busy = false;
let deleteBusy = false;
let loadSequence = 0;
const form = $("equipment-form");
const dialog = $("equipment-dialog");
const deleteDialog = $("delete-dialog");
const number = new Intl.NumberFormat("fr-FR");
let hasLoaded = false;

async function api(path, options = {}) {
    const response = await fetch("/api" + path, {
        ...options,
        headers: {Accept: "application/json", ...(options.body ? {"Content-Type": "application/json"} : {}), ...options.headers},
        cache: "no-store"
    });
    const pod = response.headers.get("X-Backend-Pod");
    if (pod) $("pod").textContent = pod;
    if (!response.ok) {
        let detail = {};
        try { detail = await response.json(); } catch (_) {}
        throw new Error(detail.error || "Erreur de communication (HTTP " + response.status + ").");
    }
    return response.status === 204 ? null : response.json();
}
function notify(message, error = false) {
    $("notice").textContent = message;
    $("notice").classList.toggle("error", error);
    $("notice").hidden = !message;
}
function status(item) {
    if (item.quantity === 0) return ["Rupture", "empty-stock"];
    if (item.quantity <= item.minStock) return ["Stock faible", "low"];
    return ["Disponible", "ok"];
}
function render() {
    if (!hasLoaded) return;
    const q = $("search").value.trim().toLocaleLowerCase("fr");
    const cat = $("category-filter").value;
    const stock = $("stock-filter").value;
    const filtered = equipment.filter(e => {
        const matches = !q || [e.name,e.category,e.location,e.description].some(v => (v || "").toLocaleLowerCase("fr").includes(q));
        const stockMatches = !stock || (stock === "empty" ? e.quantity === 0 : stock === "low" ? e.quantity > 0 && e.quantity <= e.minStock : e.quantity > e.minStock);
        return matches && (!cat || cat === e.category) && stockMatches;
    });
    $("metric-count").textContent = number.format(equipment.length);
    $("metric-total").textContent = number.format(equipment.reduce((sum,e) => sum + e.quantity,0));
    $("metric-low").textContent = number.format(equipment.filter(e => e.quantity > 0 && e.quantity <= e.minStock).length);
    $("metric-empty").textContent = number.format(equipment.filter(e => e.quantity === 0).length);
    $("results-count").textContent = filtered.length + " référence(s) affichée(s) sur " + equipment.length;
    $("rows").replaceChildren();
    for (const e of filtered) {
        const tr = document.createElement("tr");
        const cell = (value, css) => {
            const td = document.createElement("td");
            if (css) td.className = css;
            if (value !== undefined) td.textContent = value;
            tr.append(td); return td;
        };
        const first = cell();
        const name = document.createElement("span"); name.className = "item-name"; name.textContent = e.name; first.append(name);
        if (e.description) {
            const desc = document.createElement("span"); desc.className = "item-desc"; desc.textContent = e.description; desc.title = e.description; first.append(desc);
        }
        cell(e.category); cell(e.location); cell(number.format(e.quantity),"num"); cell(number.format(e.minStock),"num");
        const [label,css] = status(e); const badge = document.createElement("span"); badge.textContent = label; badge.className = "badge " + css; cell().append(badge);
        const actions = document.createElement("div"); actions.className = "actions";
        const edit = document.createElement("button"); edit.type = "button"; edit.className = "action"; edit.textContent = "Modifier"; edit.setAttribute("aria-label","Modifier " + e.name); edit.addEventListener("click", () => openEditor(e));
        const remove = document.createElement("button"); remove.type = "button"; remove.className = "action delete"; remove.textContent = "Supprimer"; remove.setAttribute("aria-label","Supprimer " + e.name); remove.addEventListener("click", () => openDelete(e));
        actions.append(edit,remove); cell().append(actions);
        $("rows").append(tr);
    }
    $("empty").hidden = filtered.length !== 0;
    $("empty-title").textContent = equipment.length ? "Aucun résultat" : "Aucun équipement";
    $("empty-message").textContent = equipment.length ? "Essayez une autre recherche ou modifiez les filtres." : "Ajoutez votre premier équipement.";
}
function syncCategories() {
    const select = $("category-filter"), previous = select.value;
    select.replaceChildren(new Option("Toutes",""));
    for (const c of [...new Set(equipment.map(e=>e.category))].sort((a,b)=>a.localeCompare(b,"fr"))) select.add(new Option(c,c));
    if ([...select.options].some(o=>o.value===previous)) select.value = previous;
}
async function load(message = "") {
    const token = ++loadSequence;
    $("refresh").disabled = true;
    try {
        const result = await api("/equipments");
        if (token !== loadSequence) return;
        equipment = result;
        hasLoaded = true;
        syncCategories(); render();
        $("connection").className = "connection online";
        $("connection-text").textContent = "API connectée";
        notify(message);
    } catch (e) {
        if (token !== loadSequence) return;
        $("connection").className = "connection offline";
        $("connection-text").textContent = "API indisponible";
        if (!hasLoaded) $("results-count").textContent = "Inventaire indisponible";
        notify("Impossible d'actualiser l'inventaire. " + e.message + " Réessayez.",true);
    } finally { if (token === loadSequence) $("refresh").disabled = false; }
}
function openEditor(item = null) {
    editingId = item ? item.id : null;
    form.reset();
    $("dialog-title").textContent = item ? "Modifier un équipement" : "Ajouter un équipement";
    $("form-error").hidden = true;
    if (item) for (const key of ["name","category","location","quantity","minStock","description"]) form.elements[key].value = item[key] ?? "";
    dialog.showModal();
    form.elements.name.focus();
}
form.addEventListener("submit", async event => {
    event.preventDefault();
    if (busy) return;
    busy = true;
    $("save").disabled = true; $("form-error").hidden = true;
    const data = Object.fromEntries(new FormData(form));
    data.quantity = Number(data.quantity); data.minStock = Number(data.minStock);
    const isEdit = editingId !== null;
    try {
        await api("/equipments" + (isEdit ? "/" + editingId : ""), {method:isEdit ? "PUT" : "POST",body:JSON.stringify(data)});
        dialog.close();
        await load(isEdit ? "Équipement modifié." : "Équipement ajouté.");
    } catch (e) {
        $("form-error").textContent = e.message; $("form-error").hidden = false;
    } finally { busy = false; $("save").disabled = false; }
});
function openDelete(item) {
    deletingId = item.id;
    $("delete-message").textContent = "La référence « " + item.name + " » sera supprimée définitivement.";
    $("delete-error").hidden = true; deleteDialog.showModal();
}
$("delete-confirm").addEventListener("click", async () => {
    if (deleteBusy) return;
    deleteBusy = true; $("delete-confirm").disabled = true;
    try {
        await api("/equipments/" + deletingId,{method:"DELETE"});
        deleteDialog.close(); await load("Équipement supprimé.");
    } catch (e) { $("delete-error").textContent = e.message; $("delete-error").hidden = false; }
    finally { deleteBusy = false; $("delete-confirm").disabled = false; }
});
$("delete-cancel").addEventListener("click", () => { if (!deleteBusy) deleteDialog.close(); });
deleteDialog.addEventListener("cancel", e => { if (deleteBusy) e.preventDefault(); });
for (const id of ["cancel","close"]) $(id).addEventListener("click", () => { if(!busy) dialog.close(); });
dialog.addEventListener("cancel",e=>{ if(busy)e.preventDefault(); });
$("add").addEventListener("click", () => openEditor());
$("refresh").addEventListener("click", () => load());
$("search").addEventListener("input", render);
$("category-filter").addEventListener("change", render);
$("stock-filter").addEventListener("change", render);
load();
