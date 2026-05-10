(* MeTTa Specification — Rocq Mechanization
 * Modules.v: §06.1.3 Module context μ
 *
 * Spec reference: spec/06-kernel-semantics.md §6.1.3,
 *                 spec/09-modules.md §9.8.2 per-module pragma scoping.
 *
 * G-C (spec-3.0.3): module context that propagates through the
 * kernel and top-level interpreter. Carries module identity, the
 * per-module pragma table, and the import chain.
 *)

From Stdlib Require Import List.
From Stdlib Require Import String.
Import ListNotations.

From MeTTa Require Import Atoms.

(** ** Module identifier (opaque string). *)
Definition module_id := string.

(** ** Pragma table: per-module pragma key → value mapping. *)
Definition pragma_table := list (string * atom).

(** ** Import chain: stack of module ids forming the current import context. *)
Definition import_chain := list module_id.

(** ** Module context μ per spec §6.1.3.
 *
 * Fields:
 * - module_id: the current module being executed.
 * - pragmas: pragma table for this module.
 * - imports: import chain leading here. *)
Record module_ctx : Type := mk_module_ctx {
  mu_module_id : module_id;
  mu_pragmas : pragma_table;
  mu_imports : import_chain
}.

(** Default empty module context (root module, no pragmas, empty
    import chain). *)
Definition empty_module_ctx : module_ctx :=
  {| mu_module_id := "main";
     mu_pragmas := [];
     mu_imports := [] |}.

(** Pragma lookup helper: get the value for a pragma key in the
    current module's pragma table. *)
Fixpoint pragma_lookup (pt : pragma_table) (key : string) : option atom :=
  match pt with
  | [] => None
  | (k, v) :: rest =>
      if string_dec_eq k key then Some v else pragma_lookup rest key
  end.

(** Pragma set: extend the table with a new (key, value) — shadows
    any existing binding. *)
Definition pragma_set (mu : module_ctx) (key : string) (v : atom)
  : module_ctx :=
  {| mu_module_id := mu_module_id mu;
     mu_pragmas := (key, v) :: mu_pragmas mu;
     mu_imports := mu_imports mu |}.
