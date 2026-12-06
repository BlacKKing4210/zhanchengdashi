/* Plays the separately installed 0.51.1 pet-model archive on a caller-owned canvas. */
(() => {
  "use strict";
  const libraries = new Map();

  function loadScript(doc, url) {
    return new Promise((resolve, reject) => {
      const script = doc.createElement("script");
      script.src = url;
      script.onload = () => { script.remove(); resolve(); };
      script.onerror = () => { script.remove(); reject(new Error("原版资源读取失败：" + url)); };
      doc.head.append(script);
    });
  }

  async function openLibrary(root) {
    // Original files publish window globals. Isolate each source directory and
    // allow the same page to load both samples in parallel, including from file:.
    const frame = document.createElement("iframe");
    frame.hidden = true;
    frame.title = "本地动画资源";
    document.body.append(frame);
    const scope = frame.contentWindow;
    const doc = frame.contentDocument;
    const buffers = new Map();
    const waiting = new Map();
    scope.petStream = (key, encoded) => waiting.get(key)?.(encoded);
    try {
      await Promise.all(["models.js", "program.js"].map(name => loadScript(doc, new URL(name, root))));
      if (!scope.PET_GPU_MODELS?.length || !scope.PET_GPU_PROGRAM?.vertex || !scope.PET_GPU_PROGRAM?.fragment)
        throw new Error("所选目录缺少原版角色目录或着色器");
    } catch (error) {
      frame.remove();
      throw error;
    }

    async function loadBuffer(key) {
      let payload;
      waiting.set(key, value => { payload = value; });
      try {
        await loadScript(doc, new URL("streams/" + key + ".js", root));
        if (typeof payload !== "string") throw new Error("原版数据未返回：" + key);
        const bytes = Uint8Array.from(atob(payload), character => character.charCodeAt(0));
        const raw = new Blob([bytes]).stream().pipeThrough(new DecompressionStream("gzip"));
        return await new Response(raw).arrayBuffer();
      } finally {
        waiting.delete(key);
      }
    }
    return {
      models: scope.PET_GPU_MODELS, shaders: scope.PET_GPU_PROGRAM,
      buffer(key) {
        if (!buffers.has(key)) buffers.set(key, loadBuffer(key).catch(error => { buffers.delete(key); throw error; }));
        return buffers.get(key);
      }
    };
  }

  function compile(gl, code) {
    const program = gl.createProgram();
    try {
      for (const [type, source] of [[gl.VERTEX_SHADER, code.vertex], [gl.FRAGMENT_SHADER, code.fragment]]) {
        const shader = gl.createShader(type);
        try {
          gl.shaderSource(shader, source);
          gl.compileShader(shader);
          if (!gl.getShaderParameter(shader, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(shader));
          gl.attachShader(program, shader);
        } finally {
          gl.deleteShader(shader);
        }
      }
      gl.linkProgram(program);
      if (!gl.getProgramParameter(program, gl.LINK_STATUS)) throw new Error(gl.getProgramInfoLog(program));
      return program;
    } catch (error) {
      gl.deleteProgram(program);
      throw error;
    }
  }

  async function create(canvas, sourceDirectory) {
    if (typeof DecompressionStream === "undefined") throw new Error("此浏览器缺少 gzip 解压支持");
    const root = new URL(String(sourceDirectory).replace(/\/?$/, "/"), document.baseURI).href;
    if (!libraries.has(root)) libraries.set(root, openLibrary(root).catch(error => { libraries.delete(root); throw error; }));
    const library = await libraries.get(root);
    const gl = canvas.getContext("webgl2", {alpha:true, antialias:true, premultipliedAlpha:true, preserveDrawingBuffer:true});
    if (!gl) throw new Error("原版动画需要 WebGL 2");
    const program = compile(gl, library.shaders);
    const uniforms = new Map();
    for (let i = 0; i < gl.getProgramParameter(program, gl.ACTIVE_UNIFORMS); i++) {
      const info = gl.getActiveUniform(program, i);
      uniforms.set(info.name.replace(/\[0\]$/, ""), {loc:gl.getUniformLocation(program, info.name), type:info.type});
    }
    function set(name, value) {
      const uniform = uniforms.get(name);
      if (!uniform) return;
      if (uniform.type === gl.FLOAT) gl.uniform1f(uniform.loc, value);
      else if (uniform.type === gl.FLOAT_VEC4) gl.uniform4fv(uniform.loc, value);
      else if (uniform.type === gl.INT || uniform.type === gl.SAMPLER_2D) gl.uniform1i(uniform.loc, value);
    }
    gl.useProgram(program);
    gl.enable(gl.BLEND);
    gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA);
    gl.pixelStorei(gl.UNPACK_ALIGNMENT, 1);
    set("hlslcc_mtx4x4unity_ObjectToWorld", [1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,1]);
    const buffers = [], textures = [];
    let active = null, revision = 0, disposed = false;
    function releaseAssets() {
      for (const buffer of buffers.splice(0)) gl.deleteBuffer(buffer);
      for (const texture of textures.splice(0)) gl.deleteTexture(texture);
    }
    function uploadBuffer(target, bytes) {
      const buffer = gl.createBuffer();
      buffers.push(buffer);
      gl.bindBuffer(target, buffer);
      gl.bufferData(target, bytes, gl.STATIC_DRAW);
    }
    function uploadTexture(slot, unit, info, data) {
      const texture = gl.createTexture();
      textures.push(texture);
      gl.activeTexture(gl.TEXTURE0 + unit);
      gl.bindTexture(gl.TEXTURE_2D, texture);
      const filter = info.filter === 0 ? gl.NEAREST : gl.LINEAR;
      const wrap = info.wrap === 0 ? gl.REPEAT : gl.CLAMP_TO_EDGE;
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, filter);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, filter);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, wrap);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, wrap);
      const position = slot === "_VertexPositionTexture", opacity = slot === "_ColorTexture";
      gl.texImage2D(gl.TEXTURE_2D, 0, position ? gl.RGBA16F : opacity ? gl.R8 : gl.RGBA8,
        info.w, info.h, 0, opacity ? gl.RED : gl.RGBA, position ? gl.HALF_FLOAT : gl.UNSIGNED_BYTE,
        position ? new Uint16Array(data) : new Uint8Array(data));
      set(slot, unit);
      set(slot + "_TexelSize", [1/info.w, 1/info.h, info.w, info.h]);
    }
    function draw(phase, camera = {scale:1, x:0, y:0}) {
      if (!active || disposed) return;
      const {model, clip} = active;
      const ratio = Math.min(window.devicePixelRatio || 1, 2);
      const w = Math.max(1, Math.round(canvas.clientWidth * ratio));
      const h = Math.max(1, Math.round(canvas.clientHeight * ratio));
      if (canvas.width !== w || canvas.height !== h) { canvas.width = w; canvas.height = h; }
      gl.viewport(0, 0, w, h);
      gl.clearColor(0, 0, 0, 0);
      gl.clear(gl.COLOR_BUFFER_BIT);
      const [x0,y0,x1,y1] = clip.bounds;
      const aspect = w/h, sy = 2/(Math.max(y1-y0, (x1-x0)/aspect, 1)*1.16), sx = sy/aspect;
      const zoom = camera.scale;
      set("hlslcc_mtx4x4unity_MatrixVP", [sx*zoom,0,0,0, 0,sy*zoom,0,0, 0,0,0.0001,0,
        -sx*(x0+x1)/2*zoom+camera.x,-sy*(y0+y1)/2*zoom+camera.y,0,1]);
      set("_GlobalTime", Math.max(0, Math.min(phase, 1-1e-6)) * clip.seconds);
      gl.drawElements(gl.TRIANGLES, model.indexCount, gl.UNSIGNED_SHORT, clip.triangles*model.indexCount*2);
    }
    async function setModel(name, action = "Attack") {
      if (disposed) throw new Error("原版播放器已经关闭");
      const ticket = ++revision;
      const model = library.models.find(entry => entry.name === name);
      const clip = model?.clips.find(entry => entry.name === action);
      if (!clip) throw new Error("原版动作不存在：" + name + " / " + action);
      if (active?.model !== model) {
        const slots = Object.entries(model.tex);
        const keys = [model.geometry, model.indices, ...slots.map(([,info]) => info.data)];
        const [vertices, indices, ...pixels] = await Promise.all(keys.map(key => library.buffer(key)));
        if (ticket !== revision) return;
        releaseAssets();
        uploadBuffer(gl.ARRAY_BUFFER, vertices);
        uploadBuffer(gl.ELEMENT_ARRAY_BUFFER, indices);
        for (const [name,size,offset] of [["in_POSITION0",3,0], ["in_TEXCOORD0",2,12], ["in_TEXCOORD1",2,20]]) {
          const loc = gl.getAttribLocation(program, name);
          gl.enableVertexAttribArray(loc);
          gl.vertexAttribPointer(loc, size, gl.FLOAT, false, 28, offset);
        }
        const color = gl.getAttribLocation(program, "in_COLOR0");
        if (color >= 0) gl.vertexAttrib4f(color, ...model.uiColor);
        slots.forEach(([slot,info], unit) => uploadTexture(slot, unit, info, pixels[unit]));
        uploadTexture("_CostumeTex", slots.length, {w:1,h:1,filter:0,wrap:1}, [255,255,255,255]);
        for (const [key,value] of Object.entries({...model.props, ...model.colors})) set(key, value);
      }
      active = {model, clip};
      set("_Length", clip.seconds);
      set("_StartFrame", clip.start);
      set("_EndFrame", clip.end);
      set("_IsTextureGroup0", clip.group);
      set("_AniLoop", clip.loop);
      draw(0);
      return {seconds:clip.seconds, frames:clip.end-clip.start+1, sourceName:model.name, action:clip.name};
    }
    function dispose() {
      revision++;
      disposed = true;
      active = null;
      releaseAssets();
      gl.deleteProgram(program);
    }
    return {setModel, draw, dispose};
  }
  window.TataReference = Object.freeze({create});
})();
