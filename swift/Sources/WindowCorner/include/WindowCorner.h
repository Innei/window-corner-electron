#ifndef WindowCorner_h
#define WindowCorner_h

#ifdef __cplusplus
extern "C" {
#endif

// C interface for WindowCorner Swift functionality
typedef struct WindowCornerC WindowCornerC;

// Initialize WindowCorner module
bool window_corner_init(void);

// Set corner radius with vibrancy effect
bool window_corner_set_radius_with_vibrancy(const void* window_id_pointer, 
                                           double radius,
                                           const char* vibrancy_material,
                                           const char* effect_state);

// Get current corner radius
double window_corner_get_radius(const void* window_id_pointer);

// Set debug mode
void window_corner_set_debug_mode(bool enabled);

// Get debug mode status
bool window_corner_get_debug_mode(void);

// Adjust border properties
bool window_corner_adjust_border_properties(const void* window_id_pointer,
                                           double border_width,
                                           double border_color_red,
                                           double border_color_green,
                                           double border_color_blue,
                                           double border_color_alpha);

#ifdef __cplusplus
}
#endif

#endif /* WindowCorner_h */