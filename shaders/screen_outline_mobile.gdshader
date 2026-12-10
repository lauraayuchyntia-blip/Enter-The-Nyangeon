shader_type canvas_item;
render_mode unshaded;

// 移动端低端 GPU 安全版描边：用自身纹理(TEXTURE/UV)代替屏幕缓冲(SCREEN_TEXTURE)。
// 与 shaders/screen_outline.gdshader 保持完全相同的 uniform 接口
// (outline_width / outline_color / flash_opacity / design_size)，
// 脚本侧 set_shader_parameter 调用无需任何改动。
// 仅由 Android 构建流水线（.github/workflows/build-android.yml）在打包阶段
// 整体替换 .tscn 对 screen_outline.gdshader 的引用，桌面/编辑器版本不受影响、
// 本文件不在非 Android 构建中被实际使用。
//
// 原理：不声明 hint_screen_texture / SCREEN_TEXTURE，因此引擎不会为挂了本
// shader 的节点触发逐精灵的 backbuffer 拷贝——这是 PowerVR 等 tile-based
// 移动 GPU 在战斗中（大量敌人/子弹同时挂 screen_outline）持续掉帧的主因。
// 对单精灵 Sprite2D 与 CanvasGroup（合批多子节点后再整体描边）两种场景，
// TEXTURE/UV 都指向"本物体自身已渲染好的像素"，与屏幕采样版本视觉效果一致
// （差异仅在于：不会把下层场景颜色一并纳入描边取色，而原版同理也只取
// outline_color，实际渲染结果应不可见差异）。
uniform float outline_width = 1.0;
uniform vec4 outline_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float flash_opacity : hint_range(0.0, 1.0, 0.1) = 0.0;
uniform vec2 design_size = vec2(640.0, 360.0);

void fragment() {
	vec2 uv = UV;
	vec2 step_uv = outline_width * TEXTURE_PIXEL_SIZE;

	vec2 uv_up = uv + vec2(0.0, step_uv.y);
	vec2 uv_down = uv - vec2(0.0, step_uv.y);
	vec2 uv_left = uv - vec2(step_uv.x, 0.0);
	vec2 uv_right = uv + vec2(step_uv.x, 0.0);

	vec4 color_up = texture(TEXTURE, uv_up);
	vec4 color_down = texture(TEXTURE, uv_down);
	vec4 color_left = texture(TEXTURE, uv_left);
	vec4 color_right = texture(TEXTURE, uv_right);

	vec4 outline = color_up + color_down + color_left + color_right;
	outline.rgb = outline_color.rgb;
	outline.a = min(outline.a, 1.0);

	vec4 orginal_color = texture(TEXTURE, uv);
	orginal_color.rgb = mix(orginal_color.rgb, outline_color.rgb, flash_opacity);

	COLOR = mix(outline, orginal_color, orginal_color.a);
}
