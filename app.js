document.addEventListener("DOMContentLoaded", async () => {
  const container = document.querySelector("#container");
  const markenSelect = document.querySelector("#marken");
  const treibstoffSelect = document.querySelector("#treibstoff");

  // Daten aus JSON-Datei laden
  let autos = [];
  try {
    const response = await fetch("autos.json");
    autos = await response.json();
  } catch (e) {
    container.innerHTML = `<p>Fehler beim Laden: ${e.message}</p>`;
    return;
  }

  // Dropdowns füllen
  const marken = [...new Set(autos.map(a => a.marke))];
  markenSelect.innerHTML =
    '<option value="">Alle Marken</option>' +
    marken.map(m => `<option value="${m}">${m}</option>`).join("");

  const treibstoffe = [...new Set(autos.map(a => a.treibstoff))];
  treibstoffSelect.innerHTML =
    '<option value="">Alle Treibstoffe</option>' +
    treibstoffe.map(t => `<option value="${t}">${t}</option>`).join("");

  // Rendering-Funktion
  function render() {
    const markeFilter = markenSelect.value;
    const treibstoffFilter = treibstoffSelect.value;
    let gefiltert = autos;
    if (markeFilter) gefiltert = gefiltert.filter(a => a.marke === markeFilter);
    if (treibstoffFilter) gefiltert = gefiltert.filter(a => a.treibstoff === treibstoffFilter);

    container.innerHTML = gefiltert
      .map(a => `
        <div class="auto">
          <h3>${a.marke} ${a.modell}</h3>
          <p>Preis: CHF ${a.preis}</p>
          <p>Erstzulassung: ${a.erstzulassung}</p>
          <p>Kilometer: ${a.kilometer}</p>
          <p>Treibstoff: ${a.treibstoff}</p>
          <p>Getriebe: ${a.getriebe}</p>
        </div>
      `)
      .join("");
  }

  // Eventlistener setzen
  markenSelect.addEventListener("change", render);
  treibstoffSelect.addEventListener("change", render);

  // Initialrender
  render();
});
