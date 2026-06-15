#pragma once

#include "visual_runtime/api.h"

#include <memory>

struct RendererBackend;

struct Renderer {
  Renderer();
  ~Renderer();

  Renderer(const Renderer &) = delete;
  Renderer &operator=(const Renderer &) = delete;
  Renderer(Renderer &&) noexcept;
  Renderer &operator=(Renderer &&) noexcept;

  bool init(SurfaceDescriptor *surface);
  void resize(uint32_t width, uint32_t height);
  void pan(float x, float y);
  void zoom(float factor, float pivot_x, float pivot_y);
  void render_frame(float t);
  void shutdown();

private:
  std::unique_ptr<RendererBackend> backend_;
};
