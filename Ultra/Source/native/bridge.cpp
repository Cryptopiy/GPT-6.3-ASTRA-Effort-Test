// Minimal Godot 4.7 C ABI for the local physics solver. Sizes and method
// hashes below come from --dump-extension-api (float_64, standard x86-64).
#include "gdextension_interface.h"
#include "lattice.h"
#include <cstdint>
#include <climits>
#include <cstring>
#include <new>
#include <vector>

#if defined(_WIN32)
#define RW_EXPORT __declspec(dllexport)
#else
#define RW_EXPORT __attribute__((visibility("default")))
#endif

namespace {
static_assert(sizeof(void *) == 8);
constexpr auto FLOATS = GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY;
constexpr auto INTEGER = GDEXTENSION_VARIANT_TYPE_INT;
constexpr auto NAME = GDEXTENSION_VARIANT_TYPE_STRING_NAME;
constexpr auto TEXT = GDEXTENSION_VARIANT_TYPE_STRING;

// These are only storage. Construct and destroy values through the engine.
struct alignas(8) Text { unsigned char bytes[8]; };
struct alignas(8) Floats { unsigned char bytes[16]; };
Text class_name, base_name;
GDExtensionClassLibraryPtr library;
GDExtensionMethodBindPtr notify;
GDExtensionInterfaceGlobalGetSingleton singleton;
bool registered = false;
GDExtensionInterfaceStringNameNewWithLatin1Chars make_name;
GDExtensionInterfaceClassdbRegisterExtensionClass6 register_class;
GDExtensionInterfaceClassdbUnregisterExtensionClass unregister_class;
GDExtensionInterfaceClassdbRegisterExtensionClassMethod register_method;
GDExtensionInterfaceClassdbConstructObject3 construct;
GDExtensionInterfaceClassdbGetMethodBind bind_method;
GDExtensionInterfaceObjectMethodBindPtrcall ptrcall;
GDExtensionInterfaceObjectSetInstance set_instance;
GDExtensionInterfaceVariantGetType type_of;
GDExtensionInterfaceVariantDestroy destroy;
GDExtensionInterfaceVariantGetPtrBuiltinMethod builtin;
GDExtensionInterfacePackedFloat32ArrayOperatorIndex write_data;
GDExtensionInterfacePackedFloat32ArrayOperatorIndexConst read_data;
GDExtensionInterfacePrintError report_error;
GDExtensionPtrBuiltInMethod size_of, resize;
GDExtensionTypeFromVariantConstructorFunc to_int, to_floats;
GDExtensionVariantFromTypeConstructorFunc from_floats;
GDExtensionPtrConstructor init_text, init_floats;
GDExtensionPtrDestructor drop_name, drop_text, drop_floats;

struct Name : Text {
    explicit Name(const char *name) { make_name(this, name, false); }
    ~Name() { drop_name(this); }
};

void *create(void *, GDExtensionBool postinitialize) {
    auto *solver = new (std::nothrow) rw::Lattice;
    if (!solver) return nullptr;
    // Both the 4.7 create callback and construct_object3 use one owned ref.
    void *object = construct(&base_name);
    if (!object) { delete solver; return nullptr; }
    set_instance(object, &class_name, solver);
    if (postinitialize) {
        const int64_t code = 0; // Object.NOTIFICATION_POSTINITIALIZE
        const GDExtensionBool reverse = false;
        const void *args[] = {&code, &reverse};
        ptrcall(notify, object, args, nullptr);
    }
    return object;
}

void release(void *, void *instance) {
    delete static_cast<rw::Lattice *>(instance);
}

void run(void *instance, int64_t op, const void *input, void *output) noexcept {
    int64_t count = 0;
    size_of(const_cast<void *>(input), nullptr, &count, 0);
    std::vector<float> values;
    try {
        if (op >= INT_MIN && op <= INT_MAX && count >= 0 && count <= INT_MAX) {
            const float *data = count ? read_data(input, 0) : nullptr;
            values = static_cast<rw::Lattice *>(instance)->run(int(op), data, int(count));
        }
    } catch (...) {
        report_error("Lattice solver failed", __func__, __FILE__, __LINE__, false);
    }
    int64_t status = 0;
    const int64_t length = int64_t(values.size());
    const void *args[] = {&length};
    resize(output, args, &status, 1);
    if (status != 0) {
        report_error("Failed to allocate lattice result", __func__, __FILE__, __LINE__, false);
    } else if (length != 0) {
        std::memcpy(write_data(output, 0), values.data(), values.size()*sizeof(float));
    }
}

// Static GDScript dispatch uses caller-owned, initialized type storage.
void run_ptr(void *, void *instance, const void *const *args, void *result) {
    if (result) {
        run(instance, *static_cast<const int64_t *>(args[0]), args[1], result);
    } else {
        // A setup/step invocation can discard its return value.
        Floats scratch;
        init_floats(&scratch, nullptr);
        run(instance, *static_cast<const int64_t *>(args[0]), args[1], &scratch);
        drop_floats(&scratch);
    }
}

// Calls via Variant, including Object.call(), arrive with typed Variants.
void run_variant(void *, void *instance, const void *const *args, int64_t argc,
                 void *result, GDExtensionCallError *err) {
    if (argc != 2) {
        err->error = argc > 2 ? GDEXTENSION_CALL_ERROR_TOO_MANY_ARGUMENTS
                              : GDEXTENSION_CALL_ERROR_TOO_FEW_ARGUMENTS;
        err->expected = 2;
        return;
    }
    for (int i=0; i<2; ++i) {
        auto expected = i == 0 ? INTEGER : FLOATS;
        if (type_of(args[i]) != expected) {
            err->error = GDEXTENSION_CALL_ERROR_INVALID_ARGUMENT;
            err->argument = i;
            err->expected = expected;
            return;
        }
    }
    err->error = GDEXTENSION_CALL_OK;
    int64_t op = 0;
    Floats input, output;
    to_int(&op, const_cast<void *>(args[0]));
    to_floats(&input, const_cast<void *>(args[1]));
    init_floats(&output, nullptr);
    run(instance, op, &input, &output);
    if (result) {
        destroy(result);
        from_floats(result, &output);
    }
    drop_floats(&output);
    drop_floats(&input);
}

void initialize(void *, GDExtensionInitializationLevel level) {
    if (level != GDEXTENSION_INITIALIZATION_SCENE) return;
    // Godot 4.7.2 eagerly rebuilds documentation for newly discovered
    // classes during an editor scan. Skip late hot registration while the
    // editor is running. Startup and game processes still register the class.
    Name engine("Engine"), has_singleton("has_singleton"), editor("EditorInterface");
    const void *query[] = {&editor};
    GDExtensionBool hot = false;
    ptrcall(bind_method(&engine, &has_singleton, 2619796661LL), singleton(&engine), query, &hot);
    if (hot) return;
    registered = true;
    make_name(&class_name, "RidgeLattice", false);
    make_name(&base_name, "RefCounted", false);
    Name obj("Object"), notification("notification"), nsize("size"), nresize("resize");
    notify = bind_method(&obj, &notification, 4023243586LL);
    size_of = builtin(FLOATS, &nsize, 3173160232LL);
    resize = builtin(FLOATS, &nresize, 848867239LL);

    GDExtensionClassCreationInfo6 info{};
    info.is_exposed = true;
    info.create_instance_func = create;
    info.free_instance_func = release;
    register_class(library, &class_name, &base_name, &info);

    Name method("run"), op("op"), data("data"), empty("");
    Text hint;
    init_text(&hint, nullptr);
    GDExtensionPropertyInfo args[] = {
        {INTEGER, &op, &empty, 0, &hint, 6},
        {FLOATS, &data, &empty, 0, &hint, 6}
    };
    GDExtensionClassMethodArgumentMetadata meta[] = {
        GDEXTENSION_METHOD_ARGUMENT_METADATA_INT_IS_INT64, GDEXTENSION_METHOD_ARGUMENT_METADATA_NONE
    };
    GDExtensionPropertyInfo ret{FLOATS, &empty, &empty, 0, &hint, 6};
    GDExtensionClassMethodInfo m{};
    m.name = &method;
    m.method_flags = GDEXTENSION_METHOD_FLAG_NORMAL;
    m.call_func = run_variant;
    m.ptrcall_func = run_ptr;
    m.has_return_value = true;
    m.return_value_info = &ret;
    m.argument_count = 2;
    m.arguments_info = args;
    m.arguments_metadata = meta;
    register_method(library, &class_name, &m);
    drop_text(&hint);
}

void deinitialize(void *, GDExtensionInitializationLevel level) {
    if (level != GDEXTENSION_INITIALIZATION_SCENE) return;
    if (!registered) return;
    registered = false;
    unregister_class(library, &class_name);
    drop_name(&base_name);
    drop_name(&class_name);
}
} // namespace

extern "C" RW_EXPORT GDExtensionBool ridge_lattice_init(
    GDExtensionInterfaceGetProcAddress get, GDExtensionClassLibraryPtr lib,
    GDExtensionInitialization *init) {
    library = lib;
    GDExtensionInterfaceVariantGetPtrConstructor ctor;
    GDExtensionInterfaceVariantGetPtrDestructor dtor;
    GDExtensionInterfaceGetVariantToTypeConstructor unpack;
    GDExtensionInterfaceGetVariantFromTypeConstructor pack;
#define FETCH(name, symbol) \
    name = reinterpret_cast<decltype(name)>(get(#symbol)); \
    if (!name) return false
    FETCH(make_name, string_name_new_with_latin1_chars);
    FETCH(register_class, classdb_register_extension_class6);
    FETCH(unregister_class, classdb_unregister_extension_class);
    FETCH(register_method, classdb_register_extension_class_method);
    FETCH(singleton, global_get_singleton);
    FETCH(construct, classdb_construct_object3);
    FETCH(bind_method, classdb_get_method_bind);
    FETCH(ptrcall, object_method_bind_ptrcall);
    FETCH(set_instance, object_set_instance);
    FETCH(type_of, variant_get_type);
    FETCH(destroy, variant_destroy);
    FETCH(builtin, variant_get_ptr_builtin_method);
    FETCH(write_data, packed_float32_array_operator_index);
    FETCH(read_data, packed_float32_array_operator_index_const);
    FETCH(report_error, print_error);
    FETCH(ctor, variant_get_ptr_constructor);
    FETCH(dtor, variant_get_ptr_destructor);
    FETCH(unpack, get_variant_to_type_constructor);
    FETCH(pack, get_variant_from_type_constructor);
#undef FETCH
    init_text = ctor(TEXT, 0);
    init_floats = ctor(FLOATS, 0);
    drop_name = dtor(NAME);
    drop_text = dtor(TEXT);
    drop_floats = dtor(FLOATS);
    to_int = unpack(INTEGER);
    to_floats = unpack(FLOATS);
    from_floats = pack(FLOATS);
    init->minimum_initialization_level = GDEXTENSION_INITIALIZATION_SCENE;
    init->initialize = initialize;
    init->deinitialize = deinitialize;
    init->userdata = nullptr;
    return true;
}
