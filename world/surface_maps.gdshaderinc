#ifndef VEIL_SURFACE_MAPS
#define VEIL_SURFACE_MAPS
#include "res://addons/anka_world/environment/field.gdshaderinc"

uniform sampler2DArray surface_albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2DArray surface_relief : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D surface_stain : hint_default_white, repeat_enable, filter_linear_mipmap;
#endif
