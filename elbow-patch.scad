// Elbow patch drilling-template (Top=70, Bottom=90, Height=120, corner R=3)
// Geometry: four corner cylinders hulled (outer), perforation holes (inner path)

//////////////////// Parameters ////////////////////
thickness     = 3;     // Z thickness
W_top         = 70;    // Upper width (shoulder side)
W_bot         = 90;    // Lower width (cuff side)
H             = 140;   // Height
R             = 1;     // Corner radius (outer)
// Stitch guide
stitch_offset = 2;     // Distance from outer edge to hole path
stitch_pitch  = 3.2;   // Spacing between holes (center-to-center)
hole_d        = 1.4;   // Hole diameter for awl/drill
$fn           = 120;   // Curve smoothness (requested)

//////////////////// Safety checks //////////////////
assert(W_top >= 2*R && W_bot >= 2*R && H >= 2*R, "Outer dims must be >= 2*R");
assert(W_top > 2*stitch_offset && W_bot > 2*stitch_offset && H > 2*stitch_offset,
       "stitch_offset too large for given sizes");

//////////////////// Helpers //////////////////
module dot_at(x, y, r=R, h=thickness) {
  translate([x, y, 0]) cylinder(h=h, r=r, center=false);
}

function vlen(v) = sqrt(v[0]*v[0] + v[1]*v[1]);

// Place holes along a straight segment from p0 -> p1,
// trimming 'end_margin' at both ends to avoid corner arcs overlap.
module line_holes(p0, p1, pitch, end_margin, d=hole_d) {
  v = [p1[0]-p0[0], p1[1]-p0[1]];
  L = vlen(v);
  u = (L > 0) ? [v[0]/L, v[1]/L] : [0,0];
  usable = L - 2*end_margin;
  if (usable > 0) {
    n = floor(usable / pitch) + 1;
    shift = (usable - (n-1)*pitch)/2;   // center the pattern
    for (i = [0:n-1]) {
      t = end_margin + shift + i*pitch;
      pos = [p0[0] + u[0]*t, p0[1] + u[1]*t];
      translate(pos) cylinder(h=thickness+0.2, d=d);
    }
  }
}

// Place holes along a quarter arc centered at c, radius r,
// from angle a0 to a1 (deg), trimming angle by 'ang_margin'.
module arc_holes(c, r, a0, a1, pitch, ang_margin, d=hole_d) {
  step = (r > 0) ? (pitch / r) : 360;       // radians
  step_deg = step * 180 / 3.1415926535;     // degrees
  a_start = a0 + ang_margin;
  a_end   = a1 - ang_margin;
  for (a = [a_start : step_deg : a_end]) {
    translate([ c[0] + r*cos(a), c[1] + r*sin(a), 0 ])
      cylinder(h=thickness+0.2, d=d);
  }
}

//////////////////// Outer shape (hull of 4 corner cylinders) //////////////////
x_lb = -(W_bot/2 - R);  // left-bottom corner center
x_rb =  +(W_bot/2 - R);  // right-bottom
x_lt = -(W_top/2 - R);  // left-top
x_rt =  +(W_top/2 - R);  // right-top
y_b  = R;
y_t  = H - R;

module outer_shell() {
  hull() {
    dot_at(x_lb, y_b);
    dot_at(x_rb, y_b);
    dot_at(x_lt, y_t);
    dot_at(x_rt, y_t);
  }
}

//////////////////// Stitch path (inset polygon + rounded corners) //////////////////
// Inset dimensions
W_top_in = W_top - 2*stitch_offset;
W_bot_in = W_bot - 2*stitch_offset;
H_in     = H     - 2*stitch_offset;
// Inner corner radius: reduce by offset, clamp to small positive to keep arc math
R_in     = max(R - stitch_offset, 0.1);

// Inner corner centers
x_lb_i = -(W_bot_in/2 - R_in);
x_rb_i =  +(W_bot_in/2 - R_in);
x_lt_i = -(W_top_in/2 - R_in);
x_rt_i =  +(W_top_in/2 - R_in);
y_b_i  = stitch_offset + R_in;
y_t_i  = H - stitch_offset - R_in;

// End margins so holes don't collide with arc regions on straights
end_margin = R_in;
// Arc angle margin so we don't place a hole exactly at tangency
ang_margin = (R_in > 0) ? ( (stitch_pitch/(2*R_in)) * 180 / 3.1415926535 ) : 0;

//////////////////// Build: solid minus holes //////////////////
difference() {
  // Solid template
  outer_shell();

  // Through holes (union of cylinders)
  union() {
    // Bottom straight (left→right)
    line_holes([x_lb_i, y_b_i], [x_rb_i, y_b_i], stitch_pitch, end_margin);

    // Top straight (left→right)
    line_holes([x_lt_i, y_t_i], [x_rt_i, y_t_i], stitch_pitch, end_margin);

    // Left slanted straight (bottom→top), trimmed away from arcs
    line_holes([x_lb_i, y_b_i+R_in], [x_lt_i, y_t_i-R_in], stitch_pitch, end_margin/2);

    // Right slanted straight (bottom→top)
    line_holes([x_rb_i, y_b_i+R_in], [x_rt_i, y_t_i-R_in], stitch_pitch, end_margin/2);

    // Corner arcs (CCW angles in degrees)
    // Bottom-left: 180°→270°
    arc_holes([x_lb_i, y_b_i], R_in, 180, 270, stitch_pitch, ang_margin);
    // Bottom-right: 270°→360°
    arc_holes([x_rb_i, y_b_i], R_in, 270, 360, stitch_pitch, ang_margin);
    // Top-right: 0°→90°
    arc_holes([x_rt_i, y_t_i], R_in, 0, 90, stitch_pitch, ang_margin);
    // Top-left: 90°→180°
    arc_holes([x_lt_i, y_t_i], R_in, 90, 180, stitch_pitch, ang_margin);
  }
}
