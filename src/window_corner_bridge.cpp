#include <napi.h>
#include <string>
#include "WindowCorner.h"

// Get pointer to window ID buffer for native calls
const void* GetWindowIdPointer(const Napi::Value& value, Napi::Env env) {
    if (value.IsBuffer()) {
        Napi::Buffer<uint8_t> buffer = value.As<Napi::Buffer<uint8_t>>();
        if (buffer.Length() >= 8) {
            // Return pointer to the buffer data (contains the window ID)
            return buffer.Data();
        }
    }
    
    Napi::TypeError::New(env, "Invalid window ID buffer - expected Buffer with at least 8 bytes").ThrowAsJavaScriptException();
    return nullptr;
}

// Set corner radius with vibrancy
Napi::Value SetCornerRadiusWithVibrancy(const Napi::CallbackInfo& info) {
    Napi::Env env = info.Env();
    
    if (info.Length() < 2) {
        Napi::TypeError::New(env, "Expected at least 2 arguments").ThrowAsJavaScriptException();
        return env.Null();
    }
    
    const void* windowIdPointer = GetWindowIdPointer(info[0], env);
    if (!windowIdPointer) {
        return Napi::Boolean::New(env, false);
    }
    
    double radius = info[1].As<Napi::Number>().DoubleValue();
    
    const char* vibrancyMaterial = nullptr;
    const char* effectState = nullptr;
    
    if (info.Length() > 2 && info[2].IsString()) {
        std::string materialStr = info[2].As<Napi::String>().Utf8Value();
        vibrancyMaterial = materialStr.c_str();
    }
    
    if (info.Length() > 3 && info[3].IsString()) {
        std::string stateStr = info[3].As<Napi::String>().Utf8Value();
        effectState = stateStr.c_str();
    }
    
    bool result = window_corner_set_radius_with_vibrancy(
        windowIdPointer, 
        radius, 
        vibrancyMaterial, 
        effectState
    );
    
    return Napi::Boolean::New(env, result);
}

// Get current corner radius
Napi::Value GetCornerRadius(const Napi::CallbackInfo& info) {
    Napi::Env env = info.Env();
    
    if (info.Length() < 1) {
        Napi::TypeError::New(env, "Expected view pointer argument").ThrowAsJavaScriptException();
        return env.Null();
    }
    
    const void* windowIdPointer = GetWindowIdPointer(info[0], env);
    if (!windowIdPointer) {
        return Napi::Number::New(env, -1.0);
    }
    
    double radius = window_corner_get_radius(windowIdPointer);
    return Napi::Number::New(env, radius);
}

// Set debug mode
Napi::Value SetDebugMode(const Napi::CallbackInfo& info) {
    Napi::Env env = info.Env();
    
    if (info.Length() < 1) {
        Napi::TypeError::New(env, "Expected boolean argument").ThrowAsJavaScriptException();
        return env.Null();
    }
    
    bool enabled = info[0].As<Napi::Boolean>().Value();
    window_corner_set_debug_mode(enabled);
    
    return env.Undefined();
}

// Get debug mode
Napi::Value GetDebugMode(const Napi::CallbackInfo& info) {
    Napi::Env env = info.Env();
    bool debugMode = window_corner_get_debug_mode();
    return Napi::Boolean::New(env, debugMode);
}

// Adjust border properties
Napi::Value AdjustBorderProperties(const Napi::CallbackInfo& info) {
    Napi::Env env = info.Env();
    
    if (info.Length() < 6) {
        Napi::TypeError::New(env, "Expected 6 arguments: viewPointer, borderWidth, r, g, b, a").ThrowAsJavaScriptException();
        return env.Null();
    }
    
    const void* windowIdPointer = GetWindowIdPointer(info[0], env);
    if (!windowIdPointer) {
        return Napi::Boolean::New(env, false);
    }
    
    double borderWidth = info[1].As<Napi::Number>().DoubleValue();
    double r = info[2].As<Napi::Number>().DoubleValue();
    double g = info[3].As<Napi::Number>().DoubleValue();
    double b = info[4].As<Napi::Number>().DoubleValue();
    double a = info[5].As<Napi::Number>().DoubleValue();
    
    bool result = window_corner_adjust_border_properties(
        windowIdPointer, borderWidth, r, g, b, a
    );
    
    return Napi::Boolean::New(env, result);
}

// Initialize module
Napi::Object Init(Napi::Env env, Napi::Object exports) {
    // Initialize the WindowCorner module
    window_corner_init();
    
    exports.Set("setCornerRadiusWithVibrancy", Napi::Function::New(env, SetCornerRadiusWithVibrancy));
    exports.Set("getCornerRadius", Napi::Function::New(env, GetCornerRadius));
    exports.Set("setDebugMode", Napi::Function::New(env, SetDebugMode));
    exports.Set("getDebugMode", Napi::Function::New(env, GetDebugMode));
    exports.Set("adjustBorderProperties", Napi::Function::New(env, AdjustBorderProperties));
    
    return exports;
}

NODE_API_MODULE(window_corner_native, Init)