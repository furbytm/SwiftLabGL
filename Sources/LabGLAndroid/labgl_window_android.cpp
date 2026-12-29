// labgl_window_android.cpp: windows for the Vulkan backend on Android.
//
// The backend asks RGFW for a window's surface and size, and RGFW has no Android support. These answer for it, and the
// window that is handed to labgl_attachWindow is an ANativeWindow.

#define VK_USE_PLATFORM_ANDROID_KHR
#include <vulkan/vulkan.h>

#include <android/native_window.h>

#define RGFW_VULKAN
#define RGFW_NO_GL_HEADER
#include <RGFW.h>

static ANativeWindow* native(RGFW_window* window)
{
  return reinterpret_cast<ANativeWindow*>(window);
}

extern "C"
{
const char** RGFW_getRequiredInstanceExtensions_Vulkan(size_t* count)
{
  static const char* extensions[] = {
    VK_KHR_SURFACE_EXTENSION_NAME,
    VK_KHR_ANDROID_SURFACE_EXTENSION_NAME,
  };
  if (count) *count = 2;
  return extensions;
}

VkResult RGFW_window_createSurface_Vulkan(RGFW_window* window, VkInstance instance, VkSurfaceKHR* surface)
{
  VkAndroidSurfaceCreateInfoKHR info = {VK_STRUCTURE_TYPE_ANDROID_SURFACE_CREATE_INFO_KHR};
  info.window = native(window);
  return vkCreateAndroidSurfaceKHR(instance, &info, nullptr, surface);
}

RGFW_bool RGFW_window_getSizeInPixels(RGFW_window* window, i32* width, i32* height)
{
  if (!window) return RGFW_FALSE;

  if (width) *width = ANativeWindow_getWidth(native(window));
  if (height) *height = ANativeWindow_getHeight(native(window));
  return RGFW_TRUE;
}
}
