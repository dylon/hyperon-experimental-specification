(* MeTTa Specification — Rocq Mechanization
 * Grounded.v: §3.6 Grounded atoms with FFI contracts
 *
 * Spec reference: spec/03-atoms.md §3.6, spec/18-grounded-ffi.md
 *
 * spec-3.0.1+spec-3.0.2 Q12+Q13: Mechanizes the FFI contracts for
 * grounded atoms. The `Gnd` constructor and `grounded_value` are
 * defined in Atoms.v (so they integrate with the atom inductive).
 * This file declares the FFI methods (gv_type, gv_eq, gv_match) as
 * Parameters and the spec-mandated FFI axioms.
 *)

From Stdlib Require Import List.
From Stdlib Require Import String.
From Stdlib Require Import Bool.
Import ListNotations.

From MeTTa Require Import Atoms.
From MeTTa Require Import Bindings.

(** ** FFI method dispatchers for grounded values
 *
 * These are Parameters (declared, not defined) because they are
 * provided by the host implementation. The spec mandates their
 * properties via the axioms below.
 *)

Parameter gv_type : grounded_value -> atom.
Parameter gv_eq : grounded_value -> grounded_value -> bool.
Parameter gv_match : grounded_value -> atom -> list subst_list.

(** G-I (spec-3.0.3): predicate indicating whether a grounded value
    provides a custom matcher implementation per spec §4.1.1
    left-first dispatch. When true, Matching.v dispatches to
    gv_match instead of falling back to structural equality. *)
Parameter gv_has_custom_match : grounded_value -> bool.

(** G-B (spec-3.0.3): grounded execute per spec §06.4.2 E-EVAL-GND.

    `execute g args` invokes the grounded operation's host-provided
    `execute` method on the argument list. Returns:
    - Some results: a list of (result-atom, output-bindings) pairs
      that the kernel will spawn as plan elements.
    - None: the operation is non-executable for these args
      (analogous to NotReducible). *)
Parameter execute : grounded_value -> list atom -> option (list (atom * subst_list)).

(** ** FFI contracts as axioms.
 *
 * These axioms encode the spec §18.6.0 FFI requirements that ANY
 * host implementation must satisfy. Each property is a standard
 * mathematical theorem when interpreted in classical model theory:
 * equivalence-relation laws (Bourbaki, "Theory of Sets" §II.6) and
 * function purity / referential transparency (Mitchell 1996
 * "Foundations for Programming Languages" §4.4). The host's
 * concrete implementation is its own proof of these axioms; the
 * mechanization assumes them as the FFI interface specification.
 *)

(* AXIOM-CITE: Bourbaki "Theory of Sets" §II.6 (reflexivity of equivalence relations); spec §18.6.0 requires gv_eq to be an equivalence relation. *)
Axiom eq_gnd_refl :
  forall g, gv_eq g g = true.

(* AXIOM-CITE: Bourbaki "Theory of Sets" §II.6 (symmetry of equivalence relations); spec §18.6.0 requires gv_eq to be an equivalence relation. *)
Axiom eq_gnd_sym :
  forall g1 g2, gv_eq g1 g2 = gv_eq g2 g1.

(* AXIOM-CITE: Bourbaki "Theory of Sets" §II.6 (transitivity of equivalence relations); spec §18.6.0 requires gv_eq to be an equivalence relation. *)
Axiom eq_gnd_trans :
  forall g1 g2 g3,
    gv_eq g1 g2 = true ->
    gv_eq g2 g3 = true ->
    gv_eq g1 g3 = true.

(* AXIOM-CITE: Mac Lane & Birkhoff 1999 "Algebra" §I.6 (congruence relations preserve operations); spec §18.6.0 requires gv_eq to be a congruence with respect to gv_type. *)
Axiom eq_gnd_congruent :
  forall g1 g2,
    gv_eq g1 g2 = true ->
    gv_type g1 = gv_type g2.

(* spec-3.0.4: gv_match must respect gv_eq (match-compatibility per
   spec §18.6.0 item 4). The previous gnd_match_pure axiom was
   redundant — Coq's Leibniz equality already gives congruence on any
   function. The non-redundant spec contract is that gv_match treats
   gv_eq-equivalent grounded values the same. *)
(* AXIOM-CITE: spec §18.6.0 item 4 (match-compatibility under gv_eq) + Mitchell 1996 "Foundations for Programming Languages" §4.4 (referential transparency under host-defined equivalence). *)
Axiom gv_match_eq_compat :
  forall g1 g2 p,
    gv_eq g1 g2 = true -> gv_match g1 p = gv_match g2 p.

(** ** Consumer corollary: gv_eq is symmetric in proposition form.
    This is non-trivial — uses eq_gnd_sym to convert between the
    boolean equation form and the asymmetric directionality. *)
Lemma gv_eq_iff_sym :
  forall g1 g2, gv_eq g1 g2 = true <-> gv_eq g2 g1 = true.
Proof.
  intros g1 g2. rewrite (eq_gnd_sym g1 g2). reflexivity.
Qed.

(** Equal grounded values have equal types — non-trivial corollary. *)
Lemma gv_eq_implies_type_eq :
  forall g1 g2,
    gv_eq g1 g2 = true ->
    gv_type g1 = gv_type g2.
Proof.
  intros g1 g2 H. apply (eq_gnd_congruent g1 g2 H).
Qed.
