/* theory.js: the two figures of theory.qmd, on the instance of problem/plans.json.
 *   .zs-forest[data-src]      build an assignment and a transfer, see its point (supplement A.1-A.5)
 *   .zs-notransfer[data-src]  the front with and without transfers (supplement A.12)
 * Colours: the --zs-* tokens of styles/tokens.css, classes in styles/theory.css.
 */
(function () {
  "use strict";
  var SVGNS = "http://www.w3.org/2000/svg";
  function el(name, attrs, parent) {
    var e = document.createElementNS(SVGNS, name);
    for (var k in attrs) e.setAttribute(k, attrs[k]);
    if (parent) parent.appendChild(e);
    return e;
  }
  function html(tag, cls, parent, text) {
    var e = document.createElement(tag);
    if (cls) e.className = cls;
    if (text !== undefined) e.textContent = text;
    if (parent) parent.appendChild(e);
    return e;
  }
  function nondominated(pts) {
    var seen = {}, u = pts.filter(function (q) { var k = q[0] + "," + q[1]; return seen[k] ? false : (seen[k] = true); });
    return u.filter(function (q) {
      return !u.some(function (r) { return r[0] <= q[0] && r[1] <= q[1] && (r[0] !== q[0] || r[1] !== q[1]); });
    }).sort(function (a, b) { return a[0] - b[0]; });
  }
  function multisets(n, size) {
    var out = [];
    (function rec(start, acc) {
      if (acc.length === size) { out.push(acc.slice()); return; }
      for (var i = start; i < n; i++) { acc.push(i); rec(i, acc); acc.pop(); }
    })(0, []);
    return out;
  }

  // A cost-makespan plot. series: [{pts, cls, line}], mark: [cost, makespan] or null.
  function plot(box, series, mark, bounds) {
    box.textContent = "";
    var W = 420, H = 280, L = 46, R = 14, T = 12, B = 40;
    var x0 = 0, x1 = bounds.cost, y0 = 0, y1 = bounds.makespan;
    var sx = function (x) { return L + (x - x0) / (x1 - x0) * (W - L - R); };
    var sy = function (y) { return H - B - (y - y0) / (y1 - y0) * (H - T - B); };
    var svg = el("svg", { viewBox: "0 0 " + W + " " + H, "class": "zs-th-svg", role: "img",
                          "aria-label": "Cost against makespan." }, box);
    var step = function (span) { return span <= 12 ? 2 : span <= 30 ? 5 : 10; };
    for (var x = 0; x <= x1; x += step(x1)) {
      el("line", { x1: sx(x), y1: sy(0), x2: sx(x), y2: sy(y1), "class": "zs-th-grid" }, svg);
      el("text", { x: sx(x), y: sy(0) + 16, "text-anchor": "middle", "class": "zs-th-tick" }, svg).textContent = String(x);
    }
    for (var y = 0; y <= y1; y += step(y1)) {
      el("line", { x1: sx(0), y1: sy(y), x2: sx(x1), y2: sy(y), "class": "zs-th-grid" }, svg);
      el("text", { x: sx(0) - 6, y: sy(y) + 4, "text-anchor": "end", "class": "zs-th-tick" }, svg).textContent = String(y);
    }
    el("text", { x: (L + W - R) / 2, y: H - 4, "text-anchor": "middle", "class": "zs-th-title" }, svg).textContent = "cost";
    el("text", { x: 12, y: (T + H - B) / 2, "text-anchor": "middle", "class": "zs-th-title",
                 transform: "rotate(-90 12 " + (T + H - B) / 2 + ")" }, svg).textContent = "makespan";
    series.forEach(function (s) {
      if (!s.pts.length) return;
      var g = el("g", { "class": s.cls }, svg);
      var d = "";
      s.pts.forEach(function (q, i) {
        d += (i ? " H" + sx(q[0]) + " V" : "M" + sx(q[0]) + "," + sy(y1) + " V") + sy(q[1]);
      });
      d += " H" + sx(x1);
      el("path", { d: d, "class": "zs-th-line" }, g);
      s.pts.forEach(function (q) { el("circle", { cx: sx(q[0]), cy: sy(q[1]), r: 4.5, "class": "zs-th-dot" }, g); });
    });
    if (mark) {
      var g = el("g", { "class": "zs-th-mark" }, svg);
      el("circle", { cx: sx(mark[0]), cy: sy(mark[1]), r: 7 }, g);
      el("text", { x: sx(mark[0]) + 10, y: sy(mark[1]) - 9, "class": "zs-th-label" }, g)
        .textContent = "(" + mark[0] + ", " + mark[1] + ")";
    }
  }

  /* ---------- build a transfer forest ---------- */

  function Forest(root, data) {
    var I = data.instance, self = this;
    this.I = I;
    this.s = 2 * I.t - I.p;
    this.front = data.front.map(function (q) { return [q[0], q[1]]; });
    this.data = data;
    this.counts = [];
    for (var k = 0; k < I.p; k++) { var row = []; for (var i = 0; i < I.n; i++) row.push(0); this.counts.push(row); }
    this.transfer = null;
    this.bounds = { cost: Math.max.apply(null, this.front.map(function (q) { return q[0]; })) + 6,
                    makespan: Math.max.apply(null, this.front.map(function (q) { return q[1]; })) + 8 };

    var left = html("div", "zs-fo-left", root);
    var presets = html("div", "zs-fo-presets", left);
    html("span", "zs-fo-plabel", presets, "Start from");
    [["the cheapest plan", 0], ["the fastest plan", this.front.length - 1]].forEach(function (pr) {
      var b = html("button", "zs-th-btn", presets, pr[0]);
      b.type = "button";
      b.addEventListener("click", function () { self.preset(pr[1]); });
    });
    this.rows = [];
    for (var kk = 0; kk < I.p; kk++) this.rows.push(this.planeRow(left, kk));
    var tr = html("fieldset", "zs-fo-transfer", left);
    html("legend", null, tr, "Transfer between plane 1 and plane 2");
    this.radios = [];
    [null].concat(I.c.map(function (_, i) { return i; })).forEach(function (city) {
      var lab = html("label", "zs-fo-radio", tr);
      var r = html("input", null, lab);
      r.type = "radio"; r.name = "zs-fo-transfer-" + (root.id || "x");
      r.addEventListener("change", function () { self.transfer = city; self.update(); });
      lab.appendChild(document.createTextNode(city === null ? "none" : "at city " + (city + 1)));
      self.radios.push({ input: r, city: city });
    });
    this.checks = html("ul", "zs-fo-checks", left);
    var right = html("div", "zs-fo-right", root);
    this.plotBox = html("div", "zs-fo-plot", right);
    this.note = html("p", "zs-fo-note", right);
    this.note.setAttribute("aria-live", "polite");
    this.preset(this.front.length - 1);
  }

  Forest.prototype.planeRow = function (parent, k) {
    var self = this, I = this.I;
    var row = html("div", "zs-fo-plane", parent);
    var head = html("span", "zs-fo-head", row);
    html("span", "zs-fo-name", head, "Plane " + (k + 1));
    var load = html("span", "zs-fo-load", head, "");
    var cells = [];
    for (var i = 0; i < I.n; i++) {
      var cell = html("span", "zs-fo-city zs-fo-c" + ((i % 3) + 1), row);
      var minus = html("button", "zs-fo-step", cell, "−");
      var val = html("span", "zs-fo-val", cell, "0");
      var plus = html("button", "zs-fo-step", cell, "+");
      minus.type = plus.type = "button";
      minus.setAttribute("aria-label", "one trip fewer through city " + (i + 1) + " for plane " + (k + 1));
      plus.setAttribute("aria-label", "one more trip through city " + (i + 1) + " for plane " + (k + 1));
      (function (i) {
        minus.addEventListener("click", function () { if (self.counts[k][i] > 0) { self.counts[k][i]--; self.update(); } });
        plus.addEventListener("click", function () { if (self.counts[k][i] < self.s) { self.counts[k][i]++; self.update(); } });
      })(i);
      html("span", "zs-fo-cname", cell, "city " + (i + 1));
      cells.push(val);
    }
    return { cells: cells, load: load };
  };

  // Load the assignment of the plan of front point j: its trips by plane, and one transfer.
  Forest.prototype.preset = function (j) {
    var I = this.I, plan = this.data.plans.find(function (pl) { return pl.cost === this.front[j][0]; }, this);
    var counts = this.counts;
    counts.forEach(function (row) { for (var i = 0; i < row.length; i++) row[i] = 0; });
    this.transfer = null;
    if (plan) {
      plan.landings.forEach(function (l) { counts[l.plane - 1][Number(l.city.slice(1)) - 1]++; });
      if (plan.handoffs.length) this.transfer = Number(plan.handoffs[0].city.slice(1)) - 1;
    }
    this.update();
  };

  Forest.prototype.update = function () {
    var I = this.I, self = this, counts = this.counts, tr = this.transfer;
    var total = counts.reduce(function (a, row) { return a + row.reduce(function (x, y) { return x + y; }, 0); }, 0);
    var loads = counts.map(function (row) { return row.reduce(function (a, n, i) { return a + n * (I.d[i] + I.dbar[i]); }, 0); });
    var sizes = counts.map(function (row) { return row.reduce(function (a, n) { return a + n; }, 0); });
    var used = counts.map(function () { return tr === null ? 0 : 1; });
    var transferOk = tr === null || counts.every(function (row) { return row[tr] > 0; });
    var odd = sizes.map(function (n, k) { return (n - used[k]) % 2 === 1; });
    var ok = total === this.s && transferOk && odd.every(Boolean);
    this.rows.forEach(function (r, k) {
      r.cells.forEach(function (v, i) { v.textContent = String(counts[k][i]); });
      r.load.textContent = "load " + loads[k];
    });
    this.radios.forEach(function (r) { r.input.checked = r.city === tr; });
    this.checks.textContent = "";
    var item = function (good, text) {
      var li = html("li", good ? "is-ok" : "is-bad", self.checks);
      html("span", "zs-fo-mark", li, good ? "✓" : "✗");
      li.appendChild(document.createTextNode(text));
    };
    item(total === this.s, total + " trips, and " + I.t + " passengers with " + I.p + " planes need 2t − p = " + this.s);
    if (tr !== null) item(transferOk, "the transfer at city " + (tr + 1) + " uses a trip of each plane there");
    odd.forEach(function (good, k) {
      var u = sizes[k] - used[k];
      item(good, "plane " + (k + 1) + " keeps " + u + " unpaired trip" + (u === 1 ? "" : "s") +
           (good ? ", an odd number, so it ends at the goal hub" : ". It needs an odd number to end at the goal hub"));
    });
    var cost = counts.reduce(function (a, row) { return a + row.reduce(function (x, n, i) { return x + n * I.c[i]; }, 0); }, 0);
    var makespan = Math.max.apply(null, loads);
    plot(this.plotBox, [{ pts: this.front, cls: "zs-th-exact" }], ok ? [cost, makespan] : null, this.bounds);
    if (!ok) { this.note.textContent = "Not admissible yet. Fix the items marked ✗."; return; }
    var hit = this.front.some(function (q) { return q[0] === cost && q[1] === makespan; });
    var better = this.front.filter(function (q) { return q[0] <= cost && q[1] <= makespan; })[0];
    this.note.textContent = "Admissible. The transfer forest gives a plan that costs " + cost + " (the landing fees) and finishes at " +
      makespan + " (the largest plane load). " + (hit ? "This is a point of the front."
        : "The front point (" + better[0] + ", " + better[1] + ") does at least as well.");
  };

  /* ---------- with and without transfers ---------- */

  function NoTransfer(root, data) {
    var I = data.instance, s = 2 * I.t - I.p, w = I.d.map(function (x, i) { return x + I.dbar[i]; });
    var exact = data.front.map(function (q) { return [q[0], q[1]]; });
    // Prop. A.12: odd assignments, each plane a positive odd number of landings, s in all.
    var pts = [];
    (function rec(k, left, acc) {
      if (k === I.p) {
        if (left === 0) pts.push([acc.reduce(function (a, X) { return a + X.reduce(function (b, i) { return b + I.c[i]; }, 0); }, 0),
                                  Math.max.apply(null, acc.map(function (X) { return X.reduce(function (b, i) { return b + w[i]; }, 0); }))]);
        return;
      }
      for (var size = 1; size <= left; size += 2) {
        multisets(I.n, size).forEach(function (X) { rec(k + 1, left - size, acc.concat([X])); });
      }
    })(0, s, []);
    var none = nondominated(pts);
    var all = exact.concat(none);
    var bounds = { cost: Math.max.apply(null, all.map(function (q) { return q[0]; })) + 4,
                   makespan: Math.max.apply(null, all.map(function (q) { return q[1]; })) + 4 };
    var bar = html("div", "zs-nt-bar", root);
    var box = html("div", "zs-nt-plot", root);
    var note = html("p", "zs-nt-note", root);
    var need = exact.filter(function (q) { return !none.some(function (r) { return r[0] === q[0] && r[1] === q[1]; }); });
    var modes = [["Both", true, true], ["With transfers", true, false], ["Without transfers", false, true]];
    var buttons = modes.map(function (m) {
      var b = html("button", "zs-th-btn", bar, m[0]);
      b.type = "button";
      b.addEventListener("click", function () { show(m); });
      return b;
    });
    function show(m) {
      buttons.forEach(function (b, i) { b.setAttribute("aria-pressed", String(modes[i] === m)); });
      plot(box, [m[2] ? { pts: none, cls: "zs-th-none" } : { pts: [], cls: "" },
                 m[1] ? { pts: exact, cls: "zs-th-exact" } : { pts: [], cls: "" }], null, bounds);
    }
    var key = html("p", "zs-nt-key", root);
    html("span", "zs-nt-k zs-nt-k-exact", key, "with transfers (the exact front)");
    html("span", "zs-nt-k zs-nt-k-none", key, "without transfers");
    root.insertBefore(key, box);
    show(modes[0]);
    note.textContent = "With transfers, the fastest plan finishes at " + exact[exact.length - 1][1] +
      ". Without them, at " + none[none.length - 1][1] + ". " +
      (need.length === exact.length ? "Every point of the front needs a transfer."
        : need.length + " of the " + exact.length + " points of the front need a transfer.");
  }

  function init() {
    document.querySelectorAll(".zs-forest[data-src], .zs-notransfer[data-src]").forEach(function (root) {
      fetch(root.getAttribute("data-src")).then(function (r) { return r.json(); }).then(function (data) {
        if (root.classList.contains("zs-forest")) new Forest(root, data);
        else NoTransfer(root, data);
      });
    });
  }
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", init);
  else init();
})();
