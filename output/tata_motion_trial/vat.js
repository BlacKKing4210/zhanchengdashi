// Player for the two independently authored rigs. The vertex shader fetches one
// position and opacity per vertex for the selected frame. Pose code is not run
// during ordinary playback.
window.TrialVAT = (() => {
  'use strict';
  const vertex = `#version 300 es
    layout(location=0) in vec2 uv;
    uniform highp sampler2D poses;
    uniform int frame;
    out vec2 atlasUV;
    out float opacity;
    void main() {
      vec4 data=texelFetch(poses,ivec2(gl_VertexID,frame),0);
      vec2 stage=(data.xy-vec2(210.0,280.0))*.88+vec2(210.0,287.0);
      gl_Position=vec4(stage.x/210.0-1.0,1.0-stage.y/180.0,0.0,1.0);
      atlasUV=uv;
      opacity=data.z;
    }`;
  const fragment = `#version 300 es
    precision highp float;
    uniform sampler2D art;
    in vec2 atlasUV;
    in float opacity;
    out vec4 color;
    void main(){color=texture(art,atlasUV)*opacity;}`;
  function bytes(base64) {return Uint8Array.from(atob(base64), c=>c.charCodeAt(0));}
  async function prepare(data) {
    const img=new Image();img.src=data.atlas;
    const stream=new Blob([bytes(data.vat)]).stream().pipeThrough(new DecompressionStream('gzip'));
    const [buffer]=await Promise.all([new Response(stream).arrayBuffer(),img.decode()]);
    if(buffer.byteLength!==data.vertices*data.frames*8) throw Error('顶点数据尺寸错误');
    return {...data, img, positions:new Uint16Array(buffer), texcoords:new Float32Array(bytes(data.uv).buffer),
      order:new Uint16Array(bytes(data.indices).buffer)};
  }
  function create(canvas) {
    const gl=canvas.getContext('webgl2',{alpha:true,antialias:true,premultipliedAlpha:true,preserveDrawingBuffer:true});
    if (!gl) throw Error('需要支持 WebGL 2 的浏览器');
    const program=gl.createProgram();
    for(const [stage,source] of [[gl.VERTEX_SHADER,vertex],[gl.FRAGMENT_SHADER,fragment]]) {
      const shader=gl.createShader(stage);gl.shaderSource(shader,source);gl.compileShader(shader);
      if(!gl.getShaderParameter(shader,gl.COMPILE_STATUS)) throw Error(gl.getShaderInfoLog(shader));
      gl.attachShader(program,shader);gl.deleteShader(shader);
    }
    gl.linkProgram(program);
    if(!gl.getProgramParameter(program,gl.LINK_STATUS)) throw Error(gl.getProgramInfoLog(program));
    gl.useProgram(program);
    const frame=gl.getUniformLocation(program,'frame');
    gl.uniform1i(gl.getUniformLocation(program,'poses'),0);
    gl.uniform1i(gl.getUniformLocation(program,'art'),1);
    gl.enable(gl.BLEND);gl.blendFunc(gl.ONE,gl.ONE_MINUS_SRC_ALPHA);
    const uv=gl.createBuffer(), order=gl.createBuffer();
    const textures=[gl.createTexture(),gl.createTexture()];
    let asset;
    function bindTexture(unit,filter) {
      gl.activeTexture(gl.TEXTURE0+unit);gl.bindTexture(gl.TEXTURE_2D,textures[unit]);
      for(const name of [gl.TEXTURE_MIN_FILTER,gl.TEXTURE_MAG_FILTER]) gl.texParameteri(gl.TEXTURE_2D,name,filter);
      for(const name of [gl.TEXTURE_WRAP_S,gl.TEXTURE_WRAP_T]) gl.texParameteri(gl.TEXTURE_2D,name,gl.CLAMP_TO_EDGE);
    }
    function set(data) {
      asset=data;
      gl.bindBuffer(gl.ARRAY_BUFFER,uv);gl.bufferData(gl.ARRAY_BUFFER,data.texcoords,gl.STATIC_DRAW);
      gl.enableVertexAttribArray(0);gl.vertexAttribPointer(0,2,gl.FLOAT,false,0,0);
      gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER,order);gl.bufferData(gl.ELEMENT_ARRAY_BUFFER,data.order,gl.STATIC_DRAW);
      bindTexture(0,gl.NEAREST);
      gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL,false);
      gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA16F,data.vertices,data.frames,0,gl.RGBA,gl.HALF_FLOAT,data.positions);
      bindTexture(1,gl.LINEAR);gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL,true);
      gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,data.img);
    }
    function draw(index) {
      const ratio=Math.min(devicePixelRatio||1,2),w=Math.max(1,Math.round(canvas.clientWidth*ratio)),h=Math.max(1,Math.round(canvas.clientHeight*ratio));
      if(canvas.width!==w || canvas.height!==h){canvas.width=w;canvas.height=h;}
      gl.viewport(0,0,w,h);gl.clearColor(0,0,0,0);gl.clear(gl.COLOR_BUFFER_BIT);
      gl.uniform1i(frame,index);
      const [start,count]=asset.ranges[index];
      gl.drawElements(gl.TRIANGLES,count,gl.UNSIGNED_SHORT,start*2);
    }
    return {set,draw};
  }
  return {create,prepare};
})();
