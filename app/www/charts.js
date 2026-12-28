// Chart interactions stay local. Shiny only needs committed picks and selections.
window.bikeCharts = (() => {
  const pressed = (button, on) => button.setAttribute("aria-pressed", String(on));
  const touch = () => window.matchMedia("(pointer: coarse)").matches;
  const send = (id, value) => Shiny.setInputValue(id, value, {priority: "event"});

  // Plotly supplies dates without a time zone. Compare the daily observations
  // and the zoom limits on the same UTC scale, even near a local DST change.
  function dateValue(value) {
    if (typeof value === "number") return value;
    return Date.parse(value.length === 10 ? value : value.replace(" ", "T") + "Z");
  }

  function visibleRange(el, ref) {
    const axis = el.layout[ref[0] + "axis" + ref.slice(1)];
    if (axis.fixedrange || !axis.range) return () => true;
    const coordinate = axis.type === "date" ? dateValue : Number;
    const [low, high] = axis.range.map(coordinate);
    return value => {
      const position = coordinate(value);
      return position >= low && position <= high;
    };
  }

  // Match the weather panels by date. This only changes the SVG outline:
  // there is no Shiny round trip, new jitter or change to the plotted values.
  function pairWeather(el) {
    let pinned = null;
    function show(date) {
      el.querySelectorAll(".linked-day").forEach(dot => dot.classList.remove("linked-day"));
      if (!date) return;
      el.querySelectorAll(".scatterlayer .trace.scatter").forEach((group, i) => {
        const index = el.data[i].customdata.indexOf(date);
        group.querySelectorAll(".point")[index]?.classList.add("linked-day");
      });
    }
    function pin(date) {
      pinned = date;
      show(date);
    }
    el.on("plotly_hover", event => show(event.points[0]?.customdata));
    el.on("plotly_unhover", () => show(pinned));
    el.on("plotly_click", event => pin(event.points[0]?.customdata));
    el.on("plotly_afterplot", () => show(pinned));
    return pin;
  }

  function bind(el, widget) {
    const card = el.closest(".chart-card");
    const controls = card.querySelector(".chart-controls");
    const reading = controls.querySelector(".chart-reading");
    reading.textContent = "";
    el.setAttribute("aria-live", "off");
    const keys = [...controls.querySelectorAll("[data-series]")];
    const modes = [...controls.querySelectorAll("[data-mode]")];
    const axes = Object.keys(widget.layout).filter(name => /^[xy]axis\d*$/.test(name));
    const ranges = Object.fromEntries(axes.map(name => {
      const range = widget.layout[name].range;
      return range ? [name + ".range", range.slice()] : [name + ".autorange", true];
    }));
    const defaultMode = touch() ? false : widget.layout.dragmode;
    const adjustable = axes.some(name => !widget.layout[name].fixedrange);
    modes.forEach(button => { button.disabled = !adjustable; });
    const available = new Set(el.data.filter(t => t.x.length && t.legendgroup)
      .map(t => t.legendgroup));
    let mode = defaultMode;
    let cursor = -1;
    let focus = null;
    const pinDate = el.id === "by_weather" ? pairWeather(el) : null;

    // On touch screens a swipe scrolls the page until a tool is explicitly chosen.
    function showMode(value) {
      mode = value;
      modes.forEach(b => pressed(b, b.dataset.mode === mode));
      el.classList.toggle("chart-dragging", Boolean(mode));
    }
    function syncKeys() {
      for (const button of keys) {
        const name = button.dataset.series;
        const traces = el.data.filter(t => t.legendgroup === name);
        // A missing series has no marks. A manually hidden one can be restored.
        button.hidden = !available.has(name);
        button.disabled = button.hidden || (button.dataset.effect === "toggle" && available.size === 1);
        const active = button.dataset.effect === "focus" ? name === focus :
          traces.some(t => t.visible !== false);
        pressed(button, active);
        button.classList.toggle("is-muted", focus ? name !== focus :
          button.dataset.effect === "toggle" && !active);
      }
    }
    function reset() {
      if (!el.data || !el.querySelector(".main-svg")) return;
      focus = null;
      cursor = -1;
      reading.textContent = "";
      if (pinDate) pinDate(null);
      showMode(defaultMode);
      const update = {visible: true, opacity: 1};
      if (el.id === "day_scatter") update.selectedpoints = null;
      // Plotly mutates range arrays during zoom. Preserve the originals for later resets.
      Plotly.update(el, update, {...structuredClone(ranges), dragmode: mode, selections: []}).then(syncKeys);
      Plotly.Fx.unhover(el);
    }
    el.resetChart = reset;
    controls.onclick = event => {
      const button = event.target.closest("button");
      if (!button || !el.data || !el.querySelector(".main-svg")) return;
      const {series, effect, mode: tool} = button.dataset;
      if (tool) {
        showMode(tool === mode ? false : tool);
        Plotly.relayout(el, {dragmode: mode});
      } else if (series) {
        cursor = -1;
        if (effect === "focus") {
          focus = focus === series ? null : series;
          const opacity = el.data.map(t => !focus || t.legendgroup === focus ? 1 : .22);
          Plotly.restyle(el, {opacity}).then(syncKeys);
        } else {
          const indices = el.data.flatMap((t, i) => t.legendgroup === series ? [i] : []);
          const visible = el.data[indices[0]].visible !== false;
          // If this is the last series, bring the others back instead of going blank.
          if (visible && !el.data.some(t => t.legendgroup !== series && t.visible !== false && t.x.length)) {
            Plotly.restyle(el, {visible: true}).then(syncKeys);
          } else {
            Plotly.restyle(el, {visible: !visible}, indices).then(syncKeys);
          }
        }
      } else if (button.classList.contains("chart-reset")) {
        reset();
        send("chart_reset", el.id);
      }
    };

    // Arrow keys explore visible observations. Enter pins the same stable key as a click.
    el.on("plotly_relayout", () => {
      cursor = -1;
      reading.textContent = "";
    });
    el.onkeydown = event => {
      if (event.target !== el || !el.data) return;
      const key = event.key;
      if (!["ArrowLeft", "ArrowRight", "Home", "End", "Enter", "Escape"].includes(key)) return;
      event.preventDefault();
      if (key === "Escape") {
        Plotly.Fx.unhover(el);
        reading.textContent = "";
        cursor = -1;
        return;
      }
      const points = [];
      el.data.forEach((trace, curveNumber) => {
        if (trace.visible === false || !trace.key) return;
        const inX = visibleRange(el, trace.xaxis);
        const inY = visibleRange(el, trace.yaxis);
        trace.x.forEach((x, pointNumber) => {
          const y = trace.y[pointNumber];
          if (x != null && y != null && inX(x) && inY(y)) {
            points.push({curveNumber, pointNumber});
          }
        });
      });
      if (!points.length) {
        Plotly.Fx.unhover(el);
        reading.textContent = "No points in view. Use Reset view.";
        return;
      }
      if (key === "Home") cursor = 0;
      else if (key === "End") cursor = points.length - 1;
      else if (key === "ArrowRight") cursor++;
      else if (key === "ArrowLeft") cursor = cursor < 0 ? points.length - 1 : cursor - 1;
      cursor = Math.max(0, Math.min(points.length - 1, cursor));
      const point = points[cursor];
      const trace = el.data[point.curveNumber];
      // The default hover target is xy. Other panels have their own axes.
      Plotly.Fx.hover(el, [point], trace.xaxis + trace.yaxis);
      requestAnimationFrame(() => {
        const lines = el.querySelectorAll(".hoverlayer .hovertext .line");
        reading.textContent = Array.from(lines, line => line.textContent).join(", ");
      });
      if (key === "Enter") {
        if (pinDate) pinDate(trace.customdata[point.pointNumber]);
        send(el.id + "_inspect", trace.key[trace._isSimpleKey ? 0 : point.pointNumber]);
      }
    };
    el.onblur = () => {
      reading.textContent = "";
      Plotly.Fx.unhover(el);
    };
    showMode(defaultMode);
    syncKeys();
    if (touch() && widget.layout.dragmode) Plotly.relayout(el, {dragmode: false});
  }

  document.addEventListener("click", event => {
    if (event.target.closest("#reset")) {
      document.querySelectorAll(".chart-card .plotly").forEach(el => el.resetChart?.());
    }
  });
  return {bind};
})();
