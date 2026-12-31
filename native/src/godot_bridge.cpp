// Verbindung zwischen Godot und land.cpp: meldet die Klasse «ScoutCore» an und wandelt die Listen um.
//
// Benutzt nur die C-Schnittstelle von Godot (gdextension_interface.h, ausgegeben mit «godot --dump-gdextension-interface»), kein
// godot-cpp: Es gibt nur fünf Funktionen, und so braucht es zum Bauen nichts ausser einem C++-Compiler (native/build.ps1).
// Aufgerufen wird alles aus scripts/world/terrain/native_core.gd. Die Funktionen sind statisch und merken sich nichts, darum dürfen
// mehrere Hintergrund-Threads sie gleichzeitig aufrufen.
#include "gdextension_interface.h"
#include "land.h"

#include <cstring>

namespace {

// Ändert sich die Reihenfolge der Zahlen (NativeCore.describe, Layer), wird diese Zahl hier und in native_core.gd erhöht. Eine alte
// Bibliothek mit neuen Skripten fällt so auf, und das Spiel rechnet mit GDScript.
const int64_t FORMAT = 3;
const char *CLASS_NAME = "ScoutCore";

// --- Funktionen aus Godot --------------------------------------------------------------------

GDExtensionInterfaceGetProcAddress get_proc = nullptr;
GDExtensionClassLibraryPtr library = nullptr;

GDExtensionInterfaceStringNameNewWithUtf8Chars new_string_name;
GDExtensionPtrDestructor destroy_string_name;
GDExtensionInterfaceObjectMethodBindPtrcall call_method;
GDExtensionInterfaceArrayOperatorIndex array_item;
GDExtensionInterfacePackedByteArrayOperatorIndexConst read_bytes;
GDExtensionInterfacePackedFloat32ArrayOperatorIndexConst read_floats;
GDExtensionInterfacePackedFloat32ArrayOperatorIndex write_floats;
GDExtensionInterfacePackedFloat64ArrayOperatorIndexConst read_doubles;
GDExtensionInterfacePackedFloat64ArrayOperatorIndex write_doubles;
GDExtensionInterfacePackedVector3ArrayOperatorIndexConst read_vectors;
GDExtensionInterfacePackedVector3ArrayOperatorIndex write_vectors;
GDExtensionInterfacePackedColorArrayOperatorIndex write_colors;

GDExtensionVariantFromTypeConstructorFunc variant_from_vector3i, variant_from_int, variant_from_float;
GDExtensionTypeFromVariantConstructorFunc int_from_variant, float_from_variant, object_from_variant;
GDExtensionPtrUtilityFunction util_cos, util_acos, util_atan, util_hash;
GDExtensionMethodBindPtr noise_get, rng_set_seed, rng_randf, rng_randi_range, rng_randf_range;

// Alles, was es zum Umgang mit einer Listen-Art braucht.
struct ListType {
	GDExtensionVariantFromTypeConstructorFunc to_variant;
	GDExtensionTypeFromVariantConstructorFunc from_variant;
	GDExtensionPtrConstructor create;
	GDExtensionPtrDestructor destroy;
	GDExtensionPtrBuiltInMethod size, resize;
};

ListType bytes_type, floats_type, doubles_type, vectors_type, colors_type, array_type;
bool is_complete = true;  // hat Godot alle Funktionen geliefert?

// Ein Name für Godot (StringName).
struct Name {
	uint64_t data = 0;  // in Godot ein Zeiger

	explicit Name(const char *text) { new_string_name(&data, text); }
	Name(const Name &) = delete;
	~Name() { destroy_string_name(&data); }
	operator const void *() const { return &data; }
	operator void *() { return &data; }
};

template <class T>
void fetch(T &target, const char *name) {
	target = (T)get_proc(name);
	is_complete = is_complete && target != nullptr;
}

template <class T>
T checked(T value) {
	is_complete = is_complete && value != nullptr;
	return value;
}

void fetch_list_type(ListType &type, GDExtensionVariantType id) {
	auto from = (GDExtensionInterfaceGetVariantFromTypeConstructor)get_proc("get_variant_from_type_constructor");
	auto to = (GDExtensionInterfaceGetVariantToTypeConstructor)get_proc("get_variant_to_type_constructor");
	auto constructor = (GDExtensionInterfaceVariantGetPtrConstructor)get_proc("variant_get_ptr_constructor");
	auto destructor = (GDExtensionInterfaceVariantGetPtrDestructor)get_proc("variant_get_ptr_destructor");
	auto method = (GDExtensionInterfaceVariantGetPtrBuiltinMethod)get_proc("variant_get_ptr_builtin_method");
	type.to_variant = checked(from(id));
	type.from_variant = checked(to(id));
	type.create = checked(constructor(id, 0));
	type.destroy = checked(destructor(id));
	type.size = checked(method(id, Name("size"), 3173160232));
	type.resize = checked(method(id, Name("resize"), 848867239));
}

// Die langen Zahlen sind Prüfsummen der Godot-Funktionen (aus «godot --dump-extension-api»). Ändert Godot eine Funktion, liefert es
// nichts mehr, format() gibt 0 zurück, und das Spiel rechnet mit GDScript.
void fetch_functions() {
	fetch(new_string_name, "string_name_new_with_utf8_chars");
	destroy_string_name = checked(((GDExtensionInterfaceVariantGetPtrDestructor)get_proc("variant_get_ptr_destructor"))(GDEXTENSION_VARIANT_TYPE_STRING_NAME));
	fetch(call_method, "object_method_bind_ptrcall");
	fetch(array_item, "array_operator_index");
	fetch(read_bytes, "packed_byte_array_operator_index_const");
	fetch(read_floats, "packed_float32_array_operator_index_const");
	fetch(write_floats, "packed_float32_array_operator_index");
	fetch(read_doubles, "packed_float64_array_operator_index_const");
	fetch(write_doubles, "packed_float64_array_operator_index");
	fetch(read_vectors, "packed_vector3_array_operator_index_const");
	fetch(write_vectors, "packed_vector3_array_operator_index");
	fetch(write_colors, "packed_color_array_operator_index");
	auto from = (GDExtensionInterfaceGetVariantFromTypeConstructor)get_proc("get_variant_from_type_constructor");
	auto to = (GDExtensionInterfaceGetVariantToTypeConstructor)get_proc("get_variant_to_type_constructor");
	auto utility = (GDExtensionInterfaceVariantGetPtrUtilityFunction)get_proc("variant_get_ptr_utility_function");
	auto method = (GDExtensionInterfaceClassdbGetMethodBind)get_proc("classdb_get_method_bind");
	variant_from_vector3i = checked(from(GDEXTENSION_VARIANT_TYPE_VECTOR3I));
	variant_from_int = checked(from(GDEXTENSION_VARIANT_TYPE_INT));
	variant_from_float = checked(from(GDEXTENSION_VARIANT_TYPE_FLOAT));
	int_from_variant = checked(to(GDEXTENSION_VARIANT_TYPE_INT));
	float_from_variant = checked(to(GDEXTENSION_VARIANT_TYPE_FLOAT));
	object_from_variant = checked(to(GDEXTENSION_VARIANT_TYPE_OBJECT));
	util_cos = checked(utility(Name("cos"), 2140049587));
	util_acos = checked(utility(Name("acos"), 2140049587));
	util_atan = checked(utility(Name("atan"), 2140049587));
	util_hash = checked(utility(Name("hash"), 326422594));
	Name rng("RandomNumberGenerator");
	noise_get = checked(method(Name("Noise"), Name("get_noise_2d"), 2753205203));
	rng_set_seed = checked(method(rng, Name("set_seed"), 1286410249));
	rng_randf = checked(method(rng, Name("randf"), 191475506));
	rng_randi_range = checked(method(rng, Name("randi_range"), 50157827));
	rng_randf_range = checked(method(rng, Name("randf_range"), 4269894367));
	fetch_list_type(bytes_type, GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY);
	fetch_list_type(floats_type, GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY);
	fetch_list_type(doubles_type, GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT64_ARRAY);
	fetch_list_type(vectors_type, GDEXTENSION_VARIANT_TYPE_PACKED_VECTOR3_ARRAY);
	fetch_list_type(colors_type, GDEXTENSION_VARIANT_TYPE_PACKED_COLOR_ARRAY);
	fetch_list_type(array_type, GDEXTENSION_VARIANT_TYPE_ARRAY);
}

double call_utility(GDExtensionPtrUtilityFunction function, double value) {
	double result = 0.0;
	GDExtensionConstTypePtr args[] = {&value};
	function(&result, args, 1);
	return result;
}

const Engine ENGINE = {
	[](double angle) { return call_utility(util_cos, angle); },
	[](double value) { return call_utility(util_acos, value); },
	[](double value) { return call_utility(util_atan, value); },
	[](void *noise, double x, double z) {
		double result = 0.0;
		GDExtensionConstTypePtr args[] = {&x, &z};
		call_method(noise_get, noise, args, &result);
		return result;
	},
	[](void *rng, int64_t seed, int32_t cell_x, int32_t cell_z) {
		int32_t cell[3] = {(int32_t)seed, cell_x, cell_z};
		uint64_t variant[3];  // ein Variant mit Vector3i braucht keinen eigenen Speicher und muss nicht freigegeben werden
		int64_t hash = 0;
		variant_from_vector3i(variant, cell);
		GDExtensionConstTypePtr hash_args[] = {variant};
		util_hash(&hash, hash_args, 1);
		GDExtensionConstTypePtr seed_args[] = {&hash};
		call_method(rng_set_seed, rng, seed_args, nullptr);
	},
	[](void *rng) {
		double result = 0.0;
		call_method(rng_randf, rng, nullptr, &result);
		return result;
	},
	[](void *rng, int64_t from, int64_t to) {
		int64_t result = 0;
		GDExtensionConstTypePtr args[] = {&from, &to};
		call_method(rng_randi_range, rng, args, &result);
		return result;
	},
	[](void *rng, double from, double to) {
		double result = 0.0;
		GDExtensionConstTypePtr args[] = {&from, &to};
		call_method(rng_randf_range, rng, args, &result);
		return result;
	},
};

// --- Listen hin und zurück -------------------------------------------------------------------

// Eine Liste aus Godot. Gibt sie am Ende des Blocks wieder frei; die Zahlen werden nicht kopiert.
class List {
public:
	// aus einem Argument lesen
	List(const ListType &list_type, GDExtensionConstVariantPtr variant) : type(list_type) {
		type.from_variant(data, (GDExtensionVariantPtr)variant);
	}
	// neu anlegen
	List(const ListType &list_type, int64_t count) : type(list_type) {
		type.create(data, nullptr);
		resize(count);
	}
	List(const List &) = delete;
	~List() { type.destroy(data); }

	int64_t size() const {
		int64_t result = 0;
		type.size((GDExtensionTypePtr)data, nullptr, &result, 0);
		return result;
	}
	void resize(int64_t count) {
		int64_t error = 0;
		GDExtensionConstTypePtr args[] = {&count};
		type.resize(data, args, &error, 1);
	}
	void give(GDExtensionVariantPtr target) { type.to_variant(target, data); }

	uint64_t data[2] = {0, 0};  // Listen sind in Godot höchstens 16 Byte gross, die Zahlen liegen woanders

private:
	const ListType &type;
};

// Die Argumente eines Aufrufs, der Reihe nach gelesen.
struct Arguments {
	const GDExtensionConstVariantPtr *next;

	int64_t whole() {
		int64_t result = 0;
		int_from_variant(&result, (GDExtensionVariantPtr)*next++);
		return result;
	}
	double number() {
		double result = 0.0;
		float_from_variant(&result, (GDExtensionVariantPtr)*next++);
		return result;
	}
	void *object() {
		void *result = nullptr;
		object_from_variant(&result, (GDExtensionVariantPtr)*next++);
		return result;
	}
	GDExtensionConstVariantPtr raw() { return *next++; }
	Grid grid() {
		Grid result;
		result.x = number();
		result.z = number();
		result.count = (int)whole();
		result.step = number();
		return result;
	}
};

// Die ersten fünf Argumente aller Landschafts-Funktionen: Zahlen (NativeCore.describe) und vier Rauschen.
struct LandArguments {
	List numbers;
	void *noises[4];
	Land land;

	explicit LandArguments(Arguments &in) :
			numbers(doubles_type, in.raw()), noises{in.object(), in.object(), in.object(), in.object()}, land(ENGINE, read_doubles(numbers.data, 0), noises) {}
};

// --- Die Funktionen von ScoutCore ------------------------------------------------------------

void format(Arguments &, GDExtensionVariantPtr result) {
	int64_t value = is_complete ? FORMAT : 0;
	variant_from_int(result, &value);
}

void height_grid(Arguments &in, GDExtensionVariantPtr result) {
	LandArguments world(in);
	Grid grid = in.grid();
	List heights(floats_type, (int64_t)grid.count * grid.count);
	world.land.height_grid(grid, write_floats(heights.data, 0));
	heights.give(result);
}

void ground_look(Arguments &in, GDExtensionVariantPtr result) {
	LandArguments world(in);
	Grid grid = in.grid();
	List heights(floats_type, in.raw());
	int64_t points = (int64_t)grid.count * grid.count;
	if (heights.size() != points) {
		return;
	}
	List vertices(vectors_type, points), normals(vectors_type, points), colors(colors_type, points), custom(floats_type, points * 4);
	world.land.ground_look(grid, read_floats(heights.data, 0), (float *)write_vectors(vertices.data, 0),
			(float *)write_vectors(normals.data, 0), (float *)write_colors(colors.data, 0), write_floats(custom.data, 0));
	List all(array_type, 4);
	vertices.give(array_item(all.data, 0));
	normals.give(array_item(all.data, 1));
	colors.give(array_item(all.data, 2));
	custom.give(array_item(all.data, 3));
	all.give(result);
}

void find_spots(Arguments &in, GDExtensionVariantPtr result) {
	LandArguments world(in);
	Grid grid = in.grid();
	List heights(floats_type, in.raw());
	List layer(doubles_type, in.raw());
	List free_spots(vectors_type, in.raw());
	void *rng = in.object();
	if (heights.size() != (int64_t)grid.count * grid.count || !rng) {
		return;
	}
	int64_t free_count = free_spots.size();
	std::vector<double> spots;
	world.land.find_spots(grid, read_floats(heights.data, 0), Layer(read_doubles(layer.data, 0)),
			free_count > 0 ? (const float *)read_vectors(free_spots.data, 0) : nullptr, free_count, rng, spots);
	List found(doubles_type, (int64_t)spots.size());
	if (!spots.empty()) {
		std::memcpy(write_doubles(found.data, 0), spots.data(), spots.size() * sizeof(double));
	}
	found.give(result);
}

void exact_noise(Arguments &in, GDExtensionVariantPtr result) {
	List numbers(doubles_type, in.raw());
	const double *at = read_doubles(numbers.data, 0);
	NoiseNumbers noise = {(int64_t)at[0], at[1], (int)at[2], at[3], at[4], at[5]};
	double x = in.number();
	double z = in.number();
	double value = ::exact_noise(ENGINE, noise, x, z);
	variant_from_float(result, &value);
}

void pick(Arguments &in, GDExtensionVariantPtr result) {
	List list(floats_type, in.raw());
	List map(bytes_type, in.raw());
	int side = (int)in.whole();
	Vec2 corner;
	corner.x = (float)in.number();
	corner.y = (float)in.number();
	float likes[3];
	for (float &like : likes) {
		like = (float)in.number();
	}
	List picked(floats_type, list.size());
	if (list.size() > 0 && map.size() >= (int64_t)side * side * 4) {
		int64_t count = pick_cover(read_floats(list.data, 0), list.size() / 16, read_bytes(map.data, 0), side, corner, likes,
				write_floats(picked.data, 0));
		picked.resize(count * 16);
	}
	picked.give(result);
}

// --- Anmeldung -------------------------------------------------------------------------------

typedef void (*Function)(Arguments &, GDExtensionVariantPtr);

struct Method {
	const char *name;
	Function function;
	GDExtensionVariantType result;
	int argument_count;
	GDExtensionVariantType arguments[14];
};

const GDExtensionVariantType WHOLE = GDEXTENSION_VARIANT_TYPE_INT, NUMBER = GDEXTENSION_VARIANT_TYPE_FLOAT,
							 OBJECT = GDEXTENSION_VARIANT_TYPE_OBJECT, LIST = GDEXTENSION_VARIANT_TYPE_ARRAY,
							 BYTES = GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY, FLOATS = GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY,
							 DOUBLES = GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT64_ARRAY, VECTORS = GDEXTENSION_VARIANT_TYPE_PACKED_VECTOR3_ARRAY;

const Method METHODS[] = {
	{"format", format, WHOLE, 0, {}},
	// Zahlen eines Rauschens (LandNoise.numbers), Stelle in der Welt (x, z)
	{"exact_noise", exact_noise, NUMBER, 3, {DOUBLES, NUMBER, NUMBER}},
	// Zahlen der Landschaft, vier Rauschen, Raster (x, z, Punkte pro Seite, Abstand)
	{"height_grid", height_grid, FLOATS, 9, {DOUBLES, OBJECT, OBJECT, OBJECT, OBJECT, NUMBER, NUMBER, WHOLE, NUMBER}},
	// … und die Höhen
	{"ground_look", ground_look, LIST, 10, {DOUBLES, OBJECT, OBJECT, OBJECT, OBJECT, NUMBER, NUMBER, WHOLE, NUMBER, FLOATS}},
	// … und die Schicht, die freizuhaltenden Stellen und der Zufall
	{"find_spots", find_spots, DOUBLES, 13, {DOUBLES, OBJECT, OBJECT, OBJECT, OBJECT, NUMBER, NUMBER, WHOLE, NUMBER, FLOATS, DOUBLES, VECTORS, OBJECT}},
	// Stellen, Bewuchskarte, Bildpunkte pro Seite, Ecke (x, z), Vorlieben (Wiese, Wald, Steine)
	{"pick", pick, FLOATS, 8, {FLOATS, BYTES, WHOLE, NUMBER, NUMBER, NUMBER, NUMBER, NUMBER}},
};

// Godot ruft jede Funktion hierüber auf.
void call_function(void *userdata, GDExtensionClassInstancePtr, const GDExtensionConstVariantPtr *args, GDExtensionInt count,
		GDExtensionVariantPtr result, GDExtensionCallError *error) {
	const Method &method = *(const Method *)userdata;
	if (count != method.argument_count) {
		error->error = count < method.argument_count ? GDEXTENSION_CALL_ERROR_TOO_FEW_ARGUMENTS : GDEXTENSION_CALL_ERROR_TOO_MANY_ARGUMENTS;
		error->expected = method.argument_count;
		return;
	}
	error->error = GDEXTENSION_CALL_OK;
	Arguments in = {args};
	method.function(in, result);
}

void register_class() {
	auto register_extension_class = (GDExtensionInterfaceClassdbRegisterExtensionClass6)get_proc("classdb_register_extension_class6");
	auto register_method = (GDExtensionInterfaceClassdbRegisterExtensionClassMethod)get_proc("classdb_register_extension_class_method");
	if (!register_extension_class || !register_method) {
		return;
	}
	Name name(CLASS_NAME), parent("Object"), empty("");
	uint64_t no_text = 0;  // leerer String
	GDExtensionClassCreationInfo6 info = {};
	info.is_abstract = true;  // nur statische Funktionen, es gibt keine Objekte dieser Klasse
	info.is_exposed = true;
	register_extension_class(library, name, parent, &info);
	for (const Method &method : METHODS) {
		Name method_name(method.name), argument_name("value");
		GDExtensionPropertyInfo arguments[14];
		GDExtensionClassMethodArgumentMetadata metadata[14] = {};
		for (int i = 0; i < method.argument_count; i++) {
			arguments[i] = {method.arguments[i], argument_name, empty, 0, &no_text, 6};
		}
		GDExtensionPropertyInfo result = {method.result, empty, empty, 0, &no_text, 6};
		GDExtensionClassMethodInfo method_info = {};
		method_info.name = method_name;
		method_info.method_userdata = (void *)&method;
		method_info.call_func = call_function;
		method_info.method_flags = GDEXTENSION_METHOD_FLAG_NORMAL | GDEXTENSION_METHOD_FLAG_STATIC;
		method_info.has_return_value = true;
		method_info.return_value_info = &result;
		method_info.argument_count = method.argument_count;
		method_info.arguments_info = arguments;
		method_info.arguments_metadata = metadata;
		register_method(library, name, &method_info);
	}
}

void initialize(void *, GDExtensionInitializationLevel level) {
	if (level == GDEXTENSION_INITIALIZATION_SCENE) {
		fetch_functions();
		register_class();
	}
}

void deinitialize(void *, GDExtensionInitializationLevel level) {
	if (level == GDEXTENSION_INITIALIZATION_SCENE) {
		auto unregister = (GDExtensionInterfaceClassdbUnregisterExtensionClass)get_proc("classdb_unregister_extension_class");
		if (unregister) {
			unregister(library, Name(CLASS_NAME));
		}
	}
}

}  // namespace

#ifdef _WIN32
#define SCOUTCORE_EXPORT __declspec(dllexport)
#else
#define SCOUTCORE_EXPORT __attribute__((visibility("default")))
#endif

// Hier beginnt Godot (Name steht in scoutcore.gdextension).
extern "C" SCOUTCORE_EXPORT GDExtensionBool scoutcore_init(GDExtensionInterfaceGetProcAddress get_proc_address,
		GDExtensionClassLibraryPtr class_library, GDExtensionInitialization *initialization) {
	get_proc = get_proc_address;
	library = class_library;
	initialization->minimum_initialization_level = GDEXTENSION_INITIALIZATION_SCENE;
	initialization->userdata = nullptr;
	initialization->initialize = initialize;
	initialization->deinitialize = deinitialize;
	return true;
}
