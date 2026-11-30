use std::{ffi::CString, ptr};

use ash::{Entry, Instance, Device, vk};

/// Owns the Vulkan loader, instance and a graphics-capable logical device.
///
/// This is the Vulkan bootstrap. Offscreen images, pipelines and readback are
/// added by the renderer implementation in the next milestone.
pub struct VulkanContext {
    _entry: Entry,
    instance: Instance,
    device: Device,
    physical_device: vk::PhysicalDevice,
    queue: vk::Queue,
    queue_family_index: u32,
    device_name: String,
}

impl VulkanContext {
    pub fn new() -> anyhow::Result<Self> {
        unsafe {
            let entry = Entry::load()?;
            let app_name = CString::new("Plombir: Deep Zone")?;
            let engine_name = CString::new("Deep Zone Renderer")?;

            let app_info = vk::ApplicationInfo::default()
                .application_name(&app_name)
                .application_version(vk::make_api_version(0, 0, 1, 0))
                .engine_name(&engine_name)
                .engine_version(vk::make_api_version(0, 0, 1, 0))
                .api_version(vk::API_VERSION_1_1);

            let instance_info = vk::InstanceCreateInfo::default().application_info(&app_info);
            let instance = entry.create_instance(&instance_info, None)?;

            let physical_devices = instance.enumerate_physical_devices()?;
            for physical_device in physical_devices {
                let properties = instance.get_physical_device_properties(physical_device);
                let queue_families =
                    instance.get_physical_device_queue_family_properties(physical_device);

                let Some((queue_family_index, _)) = queue_families
                    .iter()
                    .enumerate()
                    .find(|(_, family)| family.queue_flags.contains(vk::QueueFlags::GRAPHICS))
                else {
                    continue;
                };

                let priority = [1.0_f32];
                let queue_info = vk::DeviceQueueCreateInfo::default()
                    .queue_family_index(queue_family_index as u32)
                    .queue_priorities(&priority);
                let device_info = vk::DeviceCreateInfo::default()
                    .queue_create_infos(std::slice::from_ref(&queue_info));

                let device = instance.create_device(physical_device, &device_info, None)?;
                let queue = device.get_device_queue(queue_family_index as u32, 0);
                let device_name = std::ffi::CStr::from_ptr(
                    properties.device_name.as_ptr(),
                )
                .to_string_lossy()
                .into_owned();

                return Ok(Self {
                    _entry: entry,
                    instance,
                    device,
                    physical_device,
                    queue,
                    queue_family_index: queue_family_index as u32,
                    device_name,
                });
            }

            instance.destroy_instance(None);
            anyhow::bail!("No Vulkan physical device with a graphics queue was found");
        }
    }

    pub fn device_name(&self) -> &str {
        &self.device_name
    }

    pub fn physical_device(&self) -> vk::PhysicalDevice {
        self.physical_device
    }

    pub fn graphics_queue(&self) -> vk::Queue {
        self.queue
    }

    pub fn graphics_queue_family_index(&self) -> u32 {
        self.queue_family_index
    }

    pub fn device(&self) -> &Device {
        &self.device
    }

    pub fn instance(&self) -> &Instance {
        &self.instance
    }
}

impl Drop for VulkanContext {
    fn drop(&mut self) {
        unsafe {
            let _ = self.device.device_wait_idle();
            self.device.destroy_device(None);
            self.instance.destroy_instance(None);
        }
    }
}
