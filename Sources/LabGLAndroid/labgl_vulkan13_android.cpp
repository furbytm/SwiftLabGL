// labgl_vulkan13_android.cpp: the Vulkan 1.3 calls that an app built for an older Android can't link against.
//
// Android's loader only lists these from API 33 on, so they are looked up on the device instead. LabGL turns away a
// device without Vulkan 1.3 before it calls any of them.

#include <vulkan/vulkan.h>

#include <dlfcn.h>

template <typename Function>
static Function find(const char* name)
{
  static void* loader = dlopen("libvulkan.so", RTLD_NOW | RTLD_LOCAL);
  return loader ? reinterpret_cast<Function>(dlsym(loader, name)) : nullptr;
}

extern "C"
{
VKAPI_ATTR void VKAPI_CALL vkCmdBeginRendering(VkCommandBuffer commands, const VkRenderingInfo* info)
{
  static const auto call = find<PFN_vkCmdBeginRendering>("vkCmdBeginRendering");
  if (call) call(commands, info);
}

VKAPI_ATTR void VKAPI_CALL vkCmdEndRendering(VkCommandBuffer commands)
{
  static const auto call = find<PFN_vkCmdEndRendering>("vkCmdEndRendering");
  if (call) call(commands);
}

VKAPI_ATTR void VKAPI_CALL vkCmdPipelineBarrier2(VkCommandBuffer commands, const VkDependencyInfo* info)
{
  static const auto call = find<PFN_vkCmdPipelineBarrier2>("vkCmdPipelineBarrier2");
  if (call) call(commands, info);
}

VKAPI_ATTR void VKAPI_CALL vkGetDeviceBufferMemoryRequirements(VkDevice device,
                                                               const VkDeviceBufferMemoryRequirements* info,
                                                               VkMemoryRequirements2* requirements)
{
  static const auto call = find<PFN_vkGetDeviceBufferMemoryRequirements>("vkGetDeviceBufferMemoryRequirements");
  if (call) call(device, info, requirements);
}

VKAPI_ATTR void VKAPI_CALL vkGetDeviceImageMemoryRequirements(VkDevice device,
                                                              const VkDeviceImageMemoryRequirements* info,
                                                              VkMemoryRequirements2* requirements)
{
  static const auto call = find<PFN_vkGetDeviceImageMemoryRequirements>("vkGetDeviceImageMemoryRequirements");
  if (call) call(device, info, requirements);
}
}
