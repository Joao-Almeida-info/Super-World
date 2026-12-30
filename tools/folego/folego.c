// FÔLEGO: diz ao Android que este é o fio do jogo e quanto tempo ele tem para cada quadro.
// Sem isso o celular vê o jogo esperar a tela, acha que sobra força, baixa a marcha do processador e o quadro seguinte dobra de tempo.
// Só usa a porta pública do sistema (APerformanceHint, Android 13+). Onde não existe, não faz nada.
#include <stdint.h>
#include <stddef.h>
#include "gdextension_interface.h"

void *dlopen(const char *, int);
void *dlsym(void *, const char *);
int gettid(void);

static void *(*h_man)(void);
static void *(*h_cria)(void *, const int32_t *, size_t, int64_t);
static int (*h_alvo)(void *, int64_t);
static int (*h_conta)(void *, int64_t);
static void *sessao;
static int fio;

static int64_t comeca(int64_t alvo) {
	if (sessao && fio == gettid()) return h_alvo(sessao, alvo) == 0 ? 1 : -5;
	void *lib = dlopen("libandroid.so", 2);
	if (!lib) return -1;
	*(void **)&h_man = dlsym(lib, "APerformanceHint_getManager");
	*(void **)&h_cria = dlsym(lib, "APerformanceHint_createSession");
	*(void **)&h_alvo = dlsym(lib, "APerformanceHint_updateTargetWorkDuration");
	*(void **)&h_conta = dlsym(lib, "APerformanceHint_reportActualWorkDuration");
	if (!h_man || !h_cria || !h_alvo || !h_conta) return -2;
	void *m = h_man();
	if (!m) return -3;
	fio = gettid();
	int32_t t[1] = {fio};
	sessao = h_cria(m, t, 1, alvo);
	return sessao ? 1 : -4;
}
static int64_t gastou(int64_t ns) {
	if (!sessao || ns <= 0) return -1;
	return h_conta(sessao, ns);
}

// ---- o mínimo para o Godot enxergar
static GDExtensionInterfaceGetProcAddress pega;
static GDExtensionClassLibraryPtr biblio;
static GDExtensionInterfaceStringNameNewWithLatin1Chars nome;
static GDExtensionInterfaceStringNewWithUtf8Chars texto;
static GDExtensionInterfaceClassdbConstructObject constroi;
static GDExtensionInterfaceObjectSetInstance liga;
static GDExtensionVariantFromTypeConstructorFunc de_int;
static GDExtensionTypeFromVariantConstructorFunc para_int;
static uint64_t n_classe[2], n_mae[2], n_vazio[2], n_met[2][2], n_arg[2], s_vazio[2];
static char corpo;

static GDExtensionObjectPtr cria(void *u) {
	GDExtensionObjectPtr o = constroi(n_mae);
	liga(o, n_classe, &corpo);
	return o;
}
static void solta(void *u, GDExtensionClassInstancePtr i) {}
typedef int64_t (*Fn)(int64_t);
static void chama(void *u, GDExtensionClassInstancePtr i, const GDExtensionConstVariantPtr *a, GDExtensionInt n, GDExtensionVariantPtr r, GDExtensionCallError *e) {
	int64_t x = 0;
	if (n < 1) { e->error = GDEXTENSION_CALL_ERROR_TOO_FEW_ARGUMENTS; e->expected = 1; return; }
	para_int(&x, (GDExtensionVariantPtr)a[0]);
	x = ((Fn)u)(x);
	de_int(r, &x);
	e->error = GDEXTENSION_CALL_OK;
}
static void chama_p(void *u, GDExtensionClassInstancePtr i, const GDExtensionConstTypePtr *a, GDExtensionTypePtr r) {
	*(int64_t *)r = ((Fn)u)(*(const int64_t *)a[0]);
}

static void acorda(void *u, GDExtensionInitializationLevel nivel) {
	if (nivel != GDEXTENSION_INITIALIZATION_SCENE) return;
	nome(n_classe, "Folego", 0); nome(n_mae, "RefCounted", 0); nome(n_vazio, "", 0); nome(n_arg, "ns", 0);
	nome(n_met[0], "comeca", 0); nome(n_met[1], "gastou", 0); texto(s_vazio, "");
	static GDExtensionClassCreationInfo3 c;
	c.is_exposed = 1;
	c.create_instance_func = cria;
	c.free_instance_func = solta;
	((GDExtensionInterfaceClassdbRegisterExtensionClass3)pega("classdb_register_extension_class3"))(biblio, n_classe, n_mae, &c);
	GDExtensionInterfaceClassdbRegisterExtensionClassMethod poe = (GDExtensionInterfaceClassdbRegisterExtensionClassMethod)pega("classdb_register_extension_class_method");
	Fn f[2] = {comeca, gastou};
	for (int k = 0; k < 2; k++) {
		GDExtensionPropertyInfo volta = {GDEXTENSION_VARIANT_TYPE_INT, n_vazio, n_vazio, 0, s_vazio, 6};
		GDExtensionPropertyInfo arg = {GDEXTENSION_VARIANT_TYPE_INT, n_arg, n_vazio, 0, s_vazio, 6};
		GDExtensionClassMethodArgumentMetadata meta = GDEXTENSION_METHOD_ARGUMENT_METADATA_INT_IS_INT64;
		GDExtensionClassMethodInfo m = {0};
		m.name = n_met[k];
		m.method_userdata = (void *)f[k];
		m.call_func = chama;
		m.ptrcall_func = chama_p;
		m.method_flags = GDEXTENSION_METHOD_FLAGS_DEFAULT;
		m.has_return_value = 1;
		m.return_value_info = &volta;
		m.return_value_metadata = meta;
		m.argument_count = 1;
		m.arguments_info = &arg;
		m.arguments_metadata = &meta;
		poe(biblio, n_classe, &m);
	}
}
static void dorme(void *u, GDExtensionInitializationLevel nivel) {
	if (nivel == GDEXTENSION_INITIALIZATION_SCENE)
		((GDExtensionInterfaceClassdbUnregisterExtensionClass)pega("classdb_unregister_extension_class"))(biblio, n_classe);
}

__attribute__((visibility("default"))) GDExtensionBool folego_entra(GDExtensionInterfaceGetProcAddress p, GDExtensionClassLibraryPtr b, GDExtensionInitialization *r) {
	pega = p; biblio = b;
	nome = (GDExtensionInterfaceStringNameNewWithLatin1Chars)p("string_name_new_with_latin1_chars");
	texto = (GDExtensionInterfaceStringNewWithUtf8Chars)p("string_new_with_utf8_chars");
	constroi = (GDExtensionInterfaceClassdbConstructObject)p("classdb_construct_object");
	liga = (GDExtensionInterfaceObjectSetInstance)p("object_set_instance");
	de_int = ((GDExtensionInterfaceGetVariantFromTypeConstructor)p("get_variant_from_type_constructor"))(GDEXTENSION_VARIANT_TYPE_INT);
	para_int = ((GDExtensionInterfaceGetVariantToTypeConstructor)p("get_variant_to_type_constructor"))(GDEXTENSION_VARIANT_TYPE_INT);
	r->minimum_initialization_level = GDEXTENSION_INITIALIZATION_SCENE;
	r->userdata = 0;
	r->initialize = acorda;
	r->deinitialize = dorme;
	return 1;
}
