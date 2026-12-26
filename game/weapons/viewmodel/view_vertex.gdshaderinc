// Body of vertex() for everything on the weapon. Shadow passes keep the light's own projection.
if (!IN_SHADOW_PASS) {
	float focal = 1.0 / tan(radians(view_fov) * 0.5);
	PROJECTION_MATRIX[0][0] = focal * VIEWPORT_SIZE.y / VIEWPORT_SIZE.x;
	// The renderer may draw upside down, so keep its sign.
	PROJECTION_MATRIX[1][1] = focal * sign(PROJECTION_MATRIX[1][1]);
	Z_CLIP_SCALE = depth_scale;
}
