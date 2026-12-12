class_name ParticleBackend
extends RefCounted

## The macOS release Compatibility renderer retains ParticleProcessMaterial
## shaders during teardown. Opt in only for the two affected effects.

static func requires_cpu_particles() -> bool:
	return needs_cpu_particles(OS.has_feature("macos"), OS.has_feature("template_release"), RenderingServer.get_current_rendering_method())


static func needs_cpu_particles(macos: bool, release_template: bool, renderer: StringName) -> bool:
	return macos and release_template and renderer == &"gl_compatibility"
