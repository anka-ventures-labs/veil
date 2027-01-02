// WebGL 2 draw census for ad-hoc browser/phone profiling (not loaded by the normal page).
// Inject before Godot starts; call `await veilCensus(n)` for mean draws, triangles and render-target switches by pass over n frames.
(() => {
  const glProto = WebGL2RenderingContext.prototype;
  const READ_FRAMEBUFFER = 0x8ca8; // 36008
  const TRIANGLES = 4;
  const TRIANGLE_STRIP = 5;
  const TRIANGLE_FAN = 6;

  let totalDraws = 0;
  let active = false;
  let buckets = {};
  let inFeedback = false;
  let currentFb = null;
  const fbNames = new Map();
  let viewport = "";
  let colorWrite = true;
  let frameCount = 0;
  let switches = 0;
  let wantedFrames = 0;
  let finish = null;

  function fbLabel(fb) {
    if (!fb) return "screen";
    if (!fbNames.has(fb)) fbNames.set(fb, "fb" + fbNames.size);
    return fbNames.get(fb);
  }

  function wrap(name, before) {
    const orig = glProto[name];
    if (!orig) return;
    glProto[name] = function (...args) {
      before(...args);
      return orig.apply(this, args);
    };
  }

  function trianglesFor(mode, count) {
    if (mode === TRIANGLES) return count / 3;
    if (mode === TRIANGLE_STRIP || mode === TRIANGLE_FAN) return Math.max(0, count - 2);
    return 0;
  }

  function record(tris, instances) {
    if (!active) return;
    totalDraws++;
    const key = inFeedback
      ? "feedback"
      : `${fbLabel(currentFb)} ${viewport}${colorWrite ? "" : " depth"}`;
    const row = (buckets[key] ??= [0, 0, 0]);
    row[0] += 1;
    row[1] += tris * instances;
    if (instances > 1) row[2] += 1;
  }

  wrap("beginTransformFeedback", () => {
    inFeedback = true;
    if (active) switches++;
  });
  wrap("endTransformFeedback", () => {
    inFeedback = false;
  });
  wrap("bindFramebuffer", (target, fb) => {
    if (target !== READ_FRAMEBUFFER) {
      if (fb !== currentFb && active) switches++;
      currentFb = fb;
    }
  });
  wrap("viewport", (_x, _y, w, h) => {
    viewport = `${w}x${h}`;
  });
  wrap("colorMask", (r, g, b, a) => {
    colorWrite = Boolean(r || g || b || a);
  });

  wrap("drawArrays", (mode, _first, count) => record(trianglesFor(mode, count), 1));
  wrap("drawElements", (mode, count) => record(trianglesFor(mode, count), 1));
  wrap("drawRangeElements", (mode, _start, _end, count) => record(trianglesFor(mode, count), 1));
  wrap("drawArraysInstanced", (mode, _first, count, instances) => record(trianglesFor(mode, count), instances));
  wrap("drawElementsInstanced", (mode, count, _type, _offset, instances) => record(trianglesFor(mode, count), instances));

  const origRaf = window.requestAnimationFrame.bind(window);
  window.requestAnimationFrame = (cb) => origRaf((ts) => {
    const before = totalDraws;
    cb(ts);
    if (active && totalDraws > before && ++frameCount >= wantedFrames) {
      active = false;
      finish();
    }
  });

  window.veilCensus = (n) => new Promise((resolve) => {
    buckets = {};
    frameCount = 0;
    switches = 0;
    wantedFrames = n;
    active = true;
    finish = () => {
      const rows = Object.entries(buckets)
        .map(([pass, [draws, tris, instanced]]) => ({
          pass,
          draws: +(draws / n).toFixed(1),
          tris: Math.round(tris / n),
          instanced: +(instanced / n).toFixed(1),
        }))
        .sort((a, b) => b.draws - a.draws);
      resolve(JSON.stringify({
        draws: +rows.reduce((sum, r) => sum + r.draws, 0).toFixed(0),
        tris: rows.reduce((sum, r) => sum + r.tris, 0),
        switches: +(switches / n).toFixed(1),
        rows,
      }));
    };
  });
})();
