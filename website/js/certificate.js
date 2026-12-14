/* certificate.js: a front certificate next to the regions of the cost-makespan plane it proves.
 * Root: .zs-cert with data-src="<selector of the element holding the certificate text>".
 * Parts inside the root (data-part): text, plot, note, check, and an optional plan viewer
 * (data-part="viewer", needs plan-viewer.js).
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
  function nums(line) { return line.trim().split(/\s+/).slice(1).map(Number); }

  function parse(text) {
    var lines = text.replace(/\s+$/, "").split("\n");
    var c = { lines: lines, blocks: [], front: [], plans: [], gaps: [], central: [] };
    var i = 0;
    function block(kind, from, to, extra) {
      var b = { kind: kind, from: from, to: to };
      for (var k in extra) b[k] = extra[k];
      c.blocks.push(b);
      return b;
    }
    while (i < lines.length) {
      var w = lines[i].trim().split(/\s+/), start = i;
      if (w[0] === "zeno-certificate") {
        c.format = Number(w[1]);
        i++;
        while (i < lines.length && /^(instance|d|dbar|c)\b/.test(lines[i])) {
          var v = lines[i].trim().split(/\s+/);
          if (v[0] === "instance") { c.n = +v[1]; c.t = +v[2]; c.p = +v[3]; }
          else c[v[0]] = v.slice(1).map(Number);
          i++;
        }
        block("header", start, i);
      } else if (w[0] === "central") {
        var m = +w[1];
        for (var j = 1; j <= m; j++) c.central.push(lines[i + j].trim().split(/\s+/).map(Number));
        i += m + 1;
        block("central", start, i);
      } else if (w[0] === "assume") {
        c.assume = w.slice(1);
        block("assume", i, ++i);
      } else if (w[0] === "front") {
        var r = +w[1];
        for (var q = 1; q <= r; q++) { var cm = lines[i + q].trim().split(/\s+/).map(Number); c.front.push({ cost: cm[0], makespan: cm[1] }); }
        i += r + 1;
        block("front", start, i);
      } else if (w[0] === "fastest") {
        c.fastest = w[1];
        block("fastest", i, ++i, { bound: w[1] });
      } else if (w[0] === "plan") {
        var idx = +w[1], planes = [];
        i++;
        for (var k = 0; k < +w[2]; k++) {
          var legs = +nums(lines[i])[1], route = [];
          for (var l = 1; l <= legs; l++) route.push(lines[i + l].trim().split(/\s+/).map(Number));
          planes.push(route);
          i += legs + 1;
        }
        c.plans[idx - 1] = planes;
        block("plan", start, i, { index: idx });
      } else if (w[0] === "lower-bounds") {
        i++;
        block("lower-bounds", start, i);
        for (var g = 0; g < +w[1]; g++) {
          var gw = lines[i].trim().split(/\s+/);
          c.gaps.push({ index: +gw[0], bound: gw[1] });
          block("gap", i, ++i, { index: +gw[0], bound: gw[1] });
        }
      } else {
        block("end", i, ++i);
      }
    }
    return c;
  }

  function where(c, v) { return v === 0 ? "CI" : v === c.n + 1 ? "CG" : "c" + v; }

  // The data of plan-viewer.js, read from the plans of the certificate (as gen_problem.py does).
  function viewerPlan(c, planes, i) {
    var plan = { cost: c.front[i].cost, makespan: c.front[i].makespan, planes: [], landings: [], handoffs: [] };
    var journeys = {};
    planes.forEach(function (route, k) {
      plan.planes.push(route.map(function (l) {
        var leg = { from: where(c, l[0]), to: where(c, l[1]), dep: l[2], arr: l[3], pax: l[4] || null };
        if (l[1] >= 1 && l[1] <= c.n) plan.landings.push({ plane: k + 1, city: leg.to, time: leg.arr, cost: c.c[l[1] - 1] });
        if (leg.pax) (journeys[leg.pax] = journeys[leg.pax] || []).push({ leg: leg, plane: k + 1 });
        return leg;
      }));
    });
    Object.keys(journeys).forEach(function (pax) {
      var legs = journeys[pax].sort(function (a, b) { return a.leg.dep - b.leg.dep; });
      for (var j = 1; j < legs.length; j++) {
        var a = legs[j - 1], b = legs[j];
        if (a.plane !== b.plane) plan.handoffs.push({ pax: +pax, city: a.leg.to, from: a.plane, to: b.plane, drop: a.leg.arr, pick: b.leg.dep });
      }
    });
    plan.landings.sort(function (a, b) { return a.time - b.time || a.plane - b.plane; });
    return plan;
  }
  function viewerData(c) {
    return {
      instance: { n: c.n, t: c.t, p: c.p, d: c.d, dbar: c.dbar, c: c.c, listed: c.central },
      front: c.front.map(function (f) { return [f.cost, f.makespan]; }),
      plans: c.plans.map(function (planes, i) { return viewerPlan(c, planes, i); })
    };
  }

  // The regions of the plane that the checker rules out, in the order it checks them.
  function regions(c) {
    var f = c.front, r = f.length, out = [];
    out.push({ key: "fastest", x0: 0, x1: f[0].makespan, y0: 0, y1: Infinity, cls: "zs-cert-r1",
               label: "nothing before " + f[0].makespan,
               note: "No plan finishes before " + f[0].makespan + ". The checker recomputes the " + c.fastest +
                     " bound named on the line \u201cfastest " + c.fastest + "\u201d." });
    c.gaps.forEach(function (g) {
      var a = f[g.index - 1], b = f[g.index];
      out.push({ key: "gap" + g.index, x0: a.makespan, x1: b.makespan, y0: 0, y1: a.cost, cls: "zs-cert-r2",
                 label: "cost ≥ " + a.cost,
                 note: "Every plan that finishes before " + b.makespan + " costs at least " + a.cost +
                       ". The " + g.bound + " bound on this line proves it, and the checker verifies it." });
    });
    out.push({ key: "mincost", x0: f[r - 1].makespan, x1: Infinity, y0: 0, y1: f[r - 1].cost, cls: "zs-cert-r3",
               label: "nothing under " + f[r - 1].cost,
               note: "No plan costs less than " + f[r - 1].cost + ". The checker computes the least cost of any plan." });
    return out;
  }

  function Cert(root) {
    var src = document.querySelector(root.getAttribute("data-src"));
    if (!src) return;
    this.root = root;
    this.c = parse(src.textContent);
    this.parts = {};
    var self = this;
    root.querySelectorAll("[data-part]").forEach(function (e) { self.parts[e.getAttribute("data-part")] = e; });
    this.regions = regions(this.c);
    this.drawText();
    this.drawPlot();
    if (this.parts.viewer && window.ZenoPlanViewer) {
      this.viewer = window.ZenoPlanViewer.mount(this.parts.viewer, viewerData(this.c));
    }
    if (this.parts.check) this.parts.check.addEventListener("click", function () { self.check(); });
    this.show(null);
  }

  Cert.prototype.blockNote = function (b) {
    var c = this.c;
    switch (b.kind) {
      case "header": return "Format " + c.format + ". The instance: " + c.n + " cities, " + c.t + " passengers, " +
        c.p + " planes, flight times to each hub and landing costs. Compare them with your instance.";
      case "central": return "The flights between cities that the plans use, with their durations. The claim is only for tables that agree.";
      case "assume": return "The assumptions the bounds need: " + c.assume.join(", ") + ". They must hold on the full table of central flights.";
      case "front": return "The claimed front: " + c.front.map(function (f) { return "(" + f.cost + ", " + f.makespan + ")"; }).join(" and ") +
        ", as cost and makespan.";
      case "plan": var f = c.front[b.index - 1];
        return "Plan " + b.index + ": the checker flies it and finds cost " + f.cost + " and makespan " + f.makespan + ". The point is reachable.";
      case "fastest": return this.regions[0].note;
      case "gap": return this.regions[b.index].note;
      case "lower-bounds": return "One lower bound per gap between consecutive points.";
      default: return "";
    }
  };

  Cert.prototype.drawText = function () {
    var box = this.parts.text, self = this, c = this.c;
    if (!box) return;
    var pre = document.createElement("pre");
    pre.className = "zs-cert-text";
    c.blocks.forEach(function (b, k) {
      var span = document.createElement("span");
      span.className = "zs-cert-block zs-cert-" + b.kind;
      span.textContent = c.lines.slice(b.from, b.to).join("\n") + "\n";
      if (b.kind !== "end") {
        span.tabIndex = 0;
        span.setAttribute("role", "button");
        span.setAttribute("aria-label", self.blockNote(b));
        var on = function () { self.show(k); };
        span.addEventListener("mouseenter", on);
        span.addEventListener("focus", on);
        span.addEventListener("click", on);
      }
      b.span = span;
      pre.appendChild(span);
    });
    box.appendChild(pre);
  };

  Cert.prototype.drawPlot = function () {
    var box = this.parts.plot, c = this.c;
    if (!box) return;
    var W = 460, H = 320, L = 52, R = 16, T = 14, B = 44;
    var f = c.front;
    var xmax = Math.ceil(f[f.length - 1].makespan * 1.5), ymax = Math.ceil(f[0].cost * 1.25);
    var sx = function (x) { return L + Math.min(x, xmax) / xmax * (W - L - R); };
    var sy = function (y) { return H - B - Math.min(y, ymax) / ymax * (H - T - B); };
    var svg = el("svg", { viewBox: "0 0 " + W + " " + H, role: "img", "class": "zs-cert-svg",
                          "aria-label": "The cost-makespan plane. Shaded regions hold no plan. The dots are the plans of the certificate." }, box);
    // dominated: above and right of the staircase
    var d = "M" + sx(f[0].makespan) + "," + sy(ymax);
    f.forEach(function (p, i) {
      d += " L" + sx(p.makespan) + "," + sy(p.cost);
      d += " L" + sx(i + 1 < f.length ? f[i + 1].makespan : xmax) + "," + sy(p.cost);
    });
    d += " L" + sx(xmax) + "," + sy(ymax) + " Z";
    this.dominated = el("path", { d: d, "class": "zs-cert-dom" }, svg);
    this.domLabel = el("text", { x: sx(xmax) - 8, y: sy(ymax) + 18, "text-anchor": "end", "class": "zs-cert-rlabel" }, svg);
    this.domLabel.textContent = "a plan of the front does as well";
    var self = this;
    this.regions.forEach(function (g) {
      var x0 = sx(g.x0), x1 = sx(g.x1), y0 = sy(g.y0), y1 = sy(g.y1);
      g.rect = el("rect", { x: x0, y: y1, width: x1 - x0, height: y0 - y1, "class": "zs-cert-region " + g.cls }, svg);
      g.text = el("text", { x: (x0 + x1) / 2, y: (y0 + y1) / 2 + 4, "text-anchor": "middle", "class": "zs-cert-rlabel" }, svg);
      g.text.textContent = g.label;
    });
    for (var x = 0; x <= xmax; x += Math.max(1, Math.round(xmax / 8))) {
      el("line", { x1: sx(x), y1: sy(0), x2: sx(x), y2: sy(0) + 4, "class": "zs-cert-axis" }, svg);
      el("text", { x: sx(x), y: sy(0) + 17, "text-anchor": "middle", "class": "zs-cert-tick" }, svg).textContent = String(x);
    }
    for (var y = 0; y <= ymax; y += Math.max(1, Math.round(ymax / 6))) {
      el("line", { x1: sx(0) - 4, y1: sy(y), x2: sx(0), y2: sy(y), "class": "zs-cert-axis" }, svg);
      el("text", { x: sx(0) - 8, y: sy(y) + 4, "text-anchor": "end", "class": "zs-cert-tick" }, svg).textContent = String(y);
    }
    el("line", { x1: sx(0), y1: sy(0), x2: sx(xmax), y2: sy(0), "class": "zs-cert-axis" }, svg);
    el("line", { x1: sx(0), y1: sy(0), x2: sx(0), y2: sy(ymax), "class": "zs-cert-axis" }, svg);
    el("text", { x: (L + W - R) / 2, y: H - 6, "text-anchor": "middle", "class": "zs-cert-title" }, svg).textContent = "makespan";
    el("text", { x: 14, y: (T + H - B) / 2, "text-anchor": "middle", "class": "zs-cert-title",
                 transform: "rotate(-90 14 " + (T + H - B) / 2 + ")" }, svg).textContent = "cost";
    this.dots = f.map(function (p, i) {
      var g = el("g", { "class": "zs-cert-dot" }, svg);
      el("circle", { cx: sx(p.makespan), cy: sy(p.cost), r: 6 }, g);
      var t = el("text", { x: sx(p.makespan) + 10, y: sy(p.cost) - 8, "class": "zs-cert-dlabel" }, g);
      t.textContent = "plan " + (i + 1) + " (" + p.cost + ", " + p.makespan + ")";
      return g;
    });
  };

  // Highlight block k (null: everything at rest).
  Cert.prototype.show = function (k) {
    var c = this.c, self = this, b = k === null ? null : c.blocks[k];
    c.blocks.forEach(function (x, j) { if (x.span) x.span.classList.toggle("is-on", j === k); });
    var key = !b ? null : b.kind === "fastest" ? "fastest" : b.kind === "gap" ? "gap" + b.index : null;
    this.regions.forEach(function (g) { g.rect.classList.toggle("is-on", g.key === key); g.rect.classList.toggle("is-dim", key !== null && g.key !== key); });
    this.dots.forEach(function (d, i) {
      var on = b && ((b.kind === "plan" && b.index === i + 1) || b.kind === "front");
      d.classList.toggle("is-on", !!on);
    });
    if (b && b.kind === "plan" && this.viewer) this.viewer.select(b.index - 1);
    if (this.parts.note) this.parts.note.textContent = b ? this.blockNote(b)
      : "Point at a part of the certificate to see what it proves.";
  };

  // Replay the checker: plans first, then each region, until nothing is left.
  Cert.prototype.check = function () {
    var self = this, steps = [], c = this.c;
    var all = [this.dominated].concat(this.regions.map(function (g) { return g.rect; }), this.dots);
    c.front.forEach(function (p, i) {
      steps.push(function () { self.dots[i].classList.add("is-shown"); return self.blockNote({ kind: "plan", index: i + 1 }); });
    });
    this.regions.forEach(function (g) {
      steps.push(function () { g.rect.classList.add("is-shown"); return g.note; });
    });
    steps.push(function () { self.dominated.classList.add("is-shown"); return "Every other plan is matched or beaten by a plan of the front."; });
    steps.push(function () {
      return "Nothing is left. Certificate accepted, assuming " + c.assume.join(", ") + ": the " + c.front.length + " points are the front.";
    });
    var reduce = window.matchMedia && window.matchMedia("(prefers-reduced-motion: reduce)").matches;
    clearTimeout(this.timer);
    this.root.classList.add("is-checking");
    all.forEach(function (e) { e.classList.remove("is-shown"); });
    var i = 0;
    function next() {
      var note = steps[i]();
      if (self.parts.note) self.parts.note.textContent = note;
      i++;
      if (i === steps.length) self.root.classList.remove("is-checking");
      else if (!reduce) self.timer = setTimeout(next, 1400);
    }
    do next(); while (reduce && i < steps.length);
  };

  function init() {
    document.querySelectorAll(".zs-cert[data-src]").forEach(function (root) { new Cert(root); });
  }
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", init);
  else init();
})();
