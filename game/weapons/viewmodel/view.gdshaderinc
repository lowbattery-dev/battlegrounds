// Draws a mesh with the weapon's own field of view, and pulls its depth towards the eye so it
// never pokes into walls. Positions in view space are unchanged, so lights and shadows still fit.
uniform float view_fov = 52.0;
uniform float depth_scale = 0.2;
