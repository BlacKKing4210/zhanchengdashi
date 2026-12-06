// The editable rigs send textured triangles here during baking. The same rig
// can draw its joint guides to a 2D overlay without duplicating the character.
(() => {
  "use strict";
  let record;
  const square = [0,0, 1,0, 1,1, 0,1], indices = [0,1,2, 0,2,3];
  function paint(ctx, image, xy, uv, triangles) {
    if (!record) return;
    const m = ctx.getTransform(), points = [];
    for (let i=0; i<xy.length; i+=2) {
      points.push(m.a*xy[i]+m.c*xy[i+1]+m.e, m.b*xy[i]+m.d*xy[i+1]+m.f);
    }
    record.push({image, points, uv, triangles, alpha:ctx.globalAlpha});
  }
  function capture(actor, t, ctx) {
    record = [];
    try { actor.draw(ctx, t, {rig:false}); return record; }
    finally { record = null; }
  }
  window.TrialMesh = {
    paint, capture,
    sprite(ctx, img, x, y, w, h) { paint(ctx, img, [x,y, x+w,y, x+w,y+h, x,y+h], square, indices); }
  };
})();
