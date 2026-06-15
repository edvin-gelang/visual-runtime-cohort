#pragma once

#include <cstdint>

struct Camera {
  double position[2];
  float scale = 1.0;

  void visible_extents(uint32_t render_width, uint32_t render_height, float out[2]) const {
    const double aspect = static_cast<double>(render_width) / static_cast<double>(render_height);
    if (aspect >= 1.0) {
      out[0] = static_cast<float>(2.0 * aspect / scale);
      out[1] = static_cast<float>(2.0 / scale);
    } else {
      out[0] = static_cast<float>(2.0 / scale);
      out[1] = static_cast<float>(2.0 / aspect / scale);
    }
  }
};

struct Viewport {
  Camera camera;
  float zoomExponent;
};

struct Shape {
  double position[2];
  float size[2];
  float rotation;
  float color[3];
};
