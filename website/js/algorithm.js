// Figures of solver/algorithm.qmd, from algorithm/data.json. Colours: classes of styles/algorithm.css.
(function () {
  "use strict";

  const SVGNS = "http://www.w3.org/2000/svg";

  function svgEl(tag, attrs, parent) {
    const e = document.createElementNS(SVGNS, tag);
    for (const [k, v] of Object.entries(attrs || {})) e.setAttribute(k, String(v));
    if (parent) parent.appendChild(e);
    return e;
  }

  function svgText(parent, x, y, str, cls, anchor) {
    const t = svgEl("text", { x: x, y: y, class: cls || "", "text-anchor": anchor || "middle" }, parent);
    t.textContent = str;
    return t;
  }

  function htmlEl(tag, cls, parent, text) {
    const e = document.createElement(tag);
    if (cls) e.className = cls;
    if (text !== undefined) e.textContent = text;
    if (parent) parent.appendChild(e);
    return e;
  }

  const sub = (k) => String(k).replace(/\d/g, (c) => "₀₁₂₃₄₅₆₇₈₉"[c]);
  const show = (v) =>(v === null || v === undefined ? "∞" : String(v));
  const groups = (gs) => (gs ? gs.map((g) => "{" + g.join(", ") + "}").join(" | ") : "none");
  const linear = (d0, d1, r0, r1) => (v) => r0 + ((v - d0) * (r1 - r0)) / (d1 - d0);
  const niceMax = (v) => {
    const step = v > 60 ? 20 : 10;
    return Math.max(step, Math.ceil(v / step) * step);
  };

  // A fixed readout works with touch, keyboard and mouse, and stays visible
  // while the reader compares an assignment with the surrounding text.
  function readout(host) {
    const pane = htmlEl("div", "alg-reading", host);
    pane.setAttribute("role", "status");
    pane.setAttribute("aria-atomic", "true");
    return (lines) => {
      pane.replaceChildren();
      lines.forEach((value, i) => htmlEl(i ? "div" : "strong", "", pane, value));
    };
  }

  function selectable(target, select) {
    target.addEventListener("click", select);
    target.addEventListener("focus", select);
    target.addEventListener("pointerenter", (event) => {
      if (event.pointerType === "mouse") select();
    });
  }

  function selectLevel(host, hit, row, choose) {
    hit.setAttribute("tabindex", "0");
    hit.setAttribute("role", "button");
    hit.setAttribute("aria-label", `Level ` + row.T + ", deadline " + row.makespan +
      (row.E === null ? ", infeasible" : ", minimum cost " + row.E));
    const select = () => {
      host.dataset.level = row.T;
      host.querySelectorAll(".alg-hit").forEach((el) =>
        el.setAttribute("aria-pressed", String(el === hit)));
      choose();
    };
    selectable(hit, select);
    hit.addEventListener("keydown", (event) => {
      if (event.key === "Enter" || event.key === " ") {
        event.preventDefault();
        select();
      }
    });
    if (Number(host.dataset.level) === row.T) select();
    else hit.setAttribute("aria-pressed", "false");
  }

  // shared axes

  function levelFrame(host, opts) {
    const W = Math.max(300, Math.floor(host.clientWidth));
    const narrow = W < 560;
    const H = opts.height || (narrow ? 300 : 330);
    const m = { l: 38, r: 12, t: 30, b: 62 };
    const svg = svgEl("svg", {
      viewBox: `0 0 ${W} ${H}`, width: W, height: H, role: "group", "aria-label": opts.label,
    }, host);
    const y = linear(0, opts.yMax, H - m.b, m.t);
    const grid = svgEl("g", {}, svg);
    for (let v = 0; v <= opts.yMax; v += opts.yMax > 60 ? 20 : 10) {
      svgEl("line", { x1: m.l, x2: W - m.r, y1: y(v), y2: y(v), class: v === 0 ? "alg-axis" : "alg-gridline" }, grid);
      svgText(grid, m.l - 6, y(v) + 4, String(v), "alg-tick", "end");
    }
    svgText(svg, m.l - 6, m.t - 14, "cost", "alg-tick", "start");
    svgText(svg, m.l - 6, H - m.b + 19, "T", "alg-tick-muted", "end");
    svgText(svg, m.l - 6, H - m.b + 36, "M", "alg-tick-muted", "end");
    svgText(svg, (m.l + W - m.r) / 2, H - 6, "Level T and deadline M = 2gT", "alg-tick-muted");
    return { svg, W, H, m, y, narrow };
  }

  function xTicks(f, levels, xOf) {
    for (const r of levels) {
      svgText(f.svg, xOf(r.T), f.H - f.m.b + 19, String(r.T), "alg-tick");
      svgText(f.svg, xOf(r.T), f.H - f.m.b + 36, String(r.makespan), "alg-tick-muted");
    }
  }

  // Figure 3. E(T) and its breakpoints

  function drawStaircase(host, ex) {
    host.replaceChildren();
    host.dataset.level ||= "9";
    const T0 = ex.Tlo - 2, T1 = ex.Thi + 2;
    const levels = ex.levels.filter((r) => r.T >= T0 && r.T < T1);
    const finite = levels.filter((r) => r.E !== null);
    const f = levelFrame(host, {
      yMax: niceMax(Math.max(...finite.map((r) => r.E)) * 1.08),
      label: "E(T) as a staircase over the levels T; its drops are the front points.",
    });
    const { svg, W, H, m, y } = f;
    const x = linear(T0, T1, m.l + 16, W - m.r);
    const top = m.t, bottom = H - m.b;

    // No plan below T_lo; E is constant from T_hi on (Proposition 3.6).
    svgEl("rect", { x: x(T0), y: top, width: x(ex.Tlo) - x(T0), height: bottom - top, class: "alg-band" }, svg);
    svgText(svg, (x(T0) + x(ex.Tlo)) / 2, top + 16, "E = ∞", "alg-tick-muted");
    for (const [T, name] of [[ex.Tlo, "T_lo"], [ex.Thi, "T_hi"]]) {
      svgEl("line", { x1: x(T), x2: x(T), y1: top - 4, y2: bottom, class: "alg-marker" }, svg);
      svgText(svg, x(T), top - 8, name, "alg-tick-muted");
    }

    let d = "";
    finite.forEach((r, i) => {
      d += (i === 0 ? `M ${x(r.T)} ${y(r.E)}` : ` V ${y(r.E)}`) + ` H ${x(r.T + 1)}`;
    });
    svgEl("path", { d: d, class: "alg-step" }, svg);

    const cursor = svgEl("rect", { x: 0, y: top, width: 0, height: bottom - top, class: "alg-cursor" }, svg);
    for (const r of finite) {
      if (r.T > ex.Thi) continue;
      if (r.breakpoint) {
        svgEl("circle", { cx: x(r.T), cy: y(r.E), r: 5, class: "alg-dot" }, svg);
        if (!f.narrow) svgText(svg, x(r.T) + 7, y(r.E) - 9, `(${r.E}, ${r.makespan})`, "alg-pointlabel", "start");
      } else {
        svgEl("circle", { cx: x(r.T), cy: y(r.E), r: 4, class: "alg-dot-hollow" }, svg);
      }
    }
    xTicks(f, levels, x);
    const describe = readout(host);

    for (const r of levels) {
      const hit = svgEl("rect", { x: x(r.T), y: top, width: x(r.T + 1) - x(r.T), height: bottom - top + 40, class: "alg-hit" }, svg);
      selectLevel(host, hit, r, () => {
        cursor.setAttribute("x", x(r.T));
        cursor.setAttribute("width", x(r.T + 1) - x(r.T));
        const title = `Deadline ${r.makespan}  ·  T = ${r.T}`;
        if (r.E === null) return describe([title, "No plan finishes this early."]);
        const reason = r.breakpoint ? `A new Pareto point (${r.E}, ${r.makespan}).`
          : "The extra time gives no cheaper plan.";
        describe([title + `  ·  Minimum cost ${r.E}`, groups(r.partition) + ". " + reason]);
      });
    }
  }

  // The two bounds by deadline.

  function drawBracket(host, inst) {
    host.replaceChildren();
    const levels = inst.levels.filter((r) => r.T >= inst.Tlo && r.T <= inst.Thi);
    const f = levelFrame(host, {
      yMax: niceMax(Math.max(...levels.map((r) => r.U)) * 1.08),
      label: "Per level T, the relaxation L, the pairs bound U and E; shaded levels are open, L < U.",
    });
    const { svg, W, H, m, y } = f;
    const bw = (W - m.r - m.l - 4) / levels.length;
    const cx = (i) => m.l + 4 + bw * (i + 0.5);
    const top = m.t, bottom = H - m.b;
    const tw = Math.max(4, Math.min(11, bw * 0.3));

    levels.forEach((r, i) => {
      if (r.L < r.U) {
        svgEl("rect", { x: cx(i) - bw / 2, y: top, width: bw, height: bottom - top, class: "alg-band" }, svg);
        if (!f.narrow) svgText(svg, cx(i), top + 14, "open", "alg-tick-muted");
      }
    });
    const cursor = svgEl("rect", { x: 0, y: top, width: 0, height: bottom - top, class: "alg-cursor" }, svg);
    levels.forEach((r, i) => {
      const c = cx(i);
      if (r.L < r.U) svgEl("line", { x1: c, x2: c, y1: y(r.L), y2: y(r.U), class: "alg-gapline" }, svg);
      svgEl("line", { x1: c - tw, x2: c - 1.5, y1: y(r.L), y2: y(r.L), class: "alg-L" }, svg);
      svgEl("line", { x1: c + 1.5, x2: c + tw, y1: y(r.U), y2: y(r.U), class: "alg-U" }, svg);
      svgEl("circle", { cx: c, cy: y(r.E), r: 4.5, class: "alg-dot" }, svg);
    });
    xTicks(f, levels, (T) => cx(levels.findIndex((r) => r.T === T)));
    const describe = readout(host);

    levels.forEach((r, i) => {
      const hit = svgEl("rect", { x: cx(i) - bw / 2, y: top, width: bw, height: bottom - top + 40, class: "alg-hit" }, svg);
      selectLevel(host, hit, r, () => {
        cursor.setAttribute("x", cx(i) - bw / 2);
        cursor.setAttribute("width", bw);
        const title = `Deadline ${r.makespan}  ·  T = ${r.T}  ·  Minimum cost ${r.E}`;
        const why = r.L === r.U
          ? "The two bounds agree."
          : "Both groups have even size and share no city. The cheaper split cannot support a transfer.";
        describe([title, `Lower bound ${r.L} with ${groups(r.relaxed)}. ${why}`,
          `Feasible cost ${r.U} with ${groups(r.partition)}.`]);
      });
    });
  }

  function setupBracket(host, data) {
    const fig = host.closest("[data-figure]") || host.parentElement;
    const buttons = fig.querySelectorAll("[data-instance]");
    host.dataset.level = "8";
    const note = fig.querySelector("[data-note]");
    let current = "example";
    const render = () => {
      const inst = data[current];
      drawBracket(host, inst);

      if (note) {
        const open = inst.levels.filter((r) => r.T >= inst.Tlo && r.T <= inst.Thi && r.L < r.U).length;
        const total = inst.Thi - inst.Tlo + 1;
        note.textContent = open === 0
          ? `All ${total} levels have matching bounds. Select “Show a gap” to see where the bounds differ.`
          : `${total - open} of ${total} levels have matching bounds. The other ${open} need a transfer check. With two planes, testing single planes and pairs covers every forest.`;
      }
      buttons.forEach((b) => b.setAttribute("aria-pressed", String(b.dataset.instance === current)));
    };
    buttons.forEach((b) => b.addEventListener("click", () => {
      current = b.dataset.instance;
      host.dataset.level = current === "example" ? "8" : "12";
      render();
    }));
    render();
    return render;
  }

  // Figure 5. the one-plane table G

  function drawTable(host, ex, controls) {
    host.replaceChildren();
    const G = ex.G;
    const rows = G.values.length, cols = G.values[0].length;
    const grid = htmlEl("div", "alg-grid", host);
    grid.style.gridTemplateColumns = `minmax(2.4em, auto) repeat(${cols}, minmax(0, 1fr))`;
    grid.setAttribute("role", "group");
    grid.setAttribute("aria-label", "The one-plane table G[m][τ] of the worked example; the table view below lists the same values.");
    htmlEl("div", "alg-gh alg-corner", grid, "m \\ τ");
    for (let t = 0; t < cols; t++) htmlEl("div", "alg-gh", grid, String(t));
    const cells = [];
    for (let mm = 0; mm < rows; mm++) {
      htmlEl("div", "alg-gh", grid, String(mm));
      cells.push([]);
      for (let t = 0; t < cols; t++) {
        const v = G.values[mm][t];
        const cell = htmlEl("button", "alg-cell" + (v === null ? " alg-inf" : "") + (G.stair[mm][t] ? " alg-stair" : ""), grid, show(v));
        cells[mm].push(cell);
      }
    }
    const predOf = (mm, t) => {
      const i = G.pred[mm][t];
      return i === null ? null : [mm - 1, t - ex.d[i - 1]];
    };
    // Visit cells in recurrence order. The example at row 2, column 8 starts
    // selected and its predecessor is visible even with reduced motion.
    const describe = readout(host);
    const previous = controls.querySelector('[data-step="-1"]');
    const next = controls.querySelector('[data-step="1"]');
    const all = controls.querySelector('[data-step="all"]');
    const flat = cells.flat();
    let current = 2 * cols + 8;
    let showAll = false;
    const choose = (index, revealAll = false) => {
      current = index;
      showAll = revealAll;
      const m = Math.floor(index / cols), t = index % cols;
      const pred = predOf(m, t);
      flat.forEach((cell, k) => {
        const hidden = !showAll && k >= cols && k > index;
        cell.classList.toggle("is-hidden", hidden);
        cell.disabled = hidden;
        cell.classList.toggle("is-active", index === k);
        cell.setAttribute("aria-pressed", String(index === k));
        cell.classList.toggle("is-pred", Boolean(pred && k === pred[0] * cols + pred[1]));
      });
      previous.disabled = index === 0;
      next.disabled = index === flat.length - 1;
      all.setAttribute("aria-pressed", String(showAll));

      const header = `G[${m}][${t}] = ${show(G.values[m][t])}`;
      if (!m) return describe([header, "With no landings the cost is zero."]);
      if (!pred) return describe([header, `Even the fastest ${m === 1 ? "trip needs" : "trips need"} a budget of ${m * Math.min(...ex.d)}.`]);
      const city = G.pred[m][t], [pm, pt] = pred;
      describe([header, `City ${city} uses ${ex.d[city - 1]} units and costs ${ex.c[city - 1]}. The remaining budget is ${pt}.`,
        `c${sub(city)} + G[${pm}][${pt}] = ${ex.c[city - 1]} + ${G.values[pm][pt]} = ${G.values[m][t]}.  Cities ${groups([G.witness[m][t]])}.`]);
    };
    flat.forEach((cell, index) => {
      cell.type = "button";
      cell.setAttribute("aria-label", `${Math.floor(index / cols)} landings, budget ${index % cols}, cost ${cell.textContent}`);
      cell.addEventListener("click", () => choose(index, showAll));
    });
    previous.addEventListener("click", () => choose(current - 1));
    next.addEventListener("click", () => choose(current + 1));
    all.addEventListener("click", () => choose(current, true));
    choose(current);
  }

  // wiring

  function whenSized(host, draw) {
    let width = 0, frame = 0;
    const redraw = () => {
      const w = Math.floor(host.clientWidth);
      if (w && w !== width) {
        width = w;
        draw();
      }
    };
    if (window.ResizeObserver) {
      new ResizeObserver(() => {
        cancelAnimationFrame(frame);
        frame = requestAnimationFrame(redraw);
      }).observe(host);
    }
    redraw();
  }

  function fail(hosts, err) {
    hosts.forEach((h) => {
      if (h) htmlEl("p", "alg-error", h, "The figure data (algorithm/data.json) could not be loaded. The table view below has the same numbers.");
    });
    if (window.console) console.error(err);
  }

  function start() {
    const stair = document.getElementById("alg-staircase");
    const bracket = document.getElementById("alg-bracket");
    const table = document.getElementById("alg-table");
    if (!stair && !bracket && !table) return;
    const url = new URL("../algorithm/data.json", document.baseURI);
    fetch(url)
      .then((r) => {
        if (!r.ok) throw new Error(r.status + " " + url);
        return r.json();
      })
      .then((data) => {
        if (stair) whenSized(stair, () => drawStaircase(stair, data.example));
        if (bracket) {
          let render = null;
          whenSized(bracket, () => {
            render = render ? (render(), render) : setupBracket(bracket, data);
          });
        }
        if (table) {
          const controls = document.getElementById("alg-table-controls");
          drawTable(table, data.example, controls);
        }
      })
      .catch((err) => fail([stair, bracket, table], err));
  }

  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", start);
  else start();
})();
