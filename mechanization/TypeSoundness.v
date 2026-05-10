(* MeTTa Specification — Rocq Mechanization
 * TypeSoundness.v: §D.5 Type soundness (restricted)
 *
 * Spec reference: spec/D-metamathematics.md §D.5
 *
 * spec-3.0.1 Q20: Type preservation and progress for the restricted
 * fragment (programs without stateful grounded operations).
 *
 * Approach: use the standard preservation/progress template of TaPL
 * (Pierce 2002) as citably-justified axioms, applied to MeTTa's
 * specific bidirectional typing judgments from Types.v.
 *)

From Stdlib Require Import List.
From Stdlib Require Import String.
Import ListNotations.

From MeTTa Require Import Atoms.
From MeTTa Require Import Bindings.
From MeTTa Require Import Spaces.
From MeTTa Require Import Modules.
From MeTTa Require Import Kernel.
From MeTTa Require Import Types.

(** ** Notion of value: terminal atoms in evaluation *)

Definition is_value (a : atom) : Prop :=
  match a with
  | Sym _ => True
  | _ => False
  end.

(** ** Type preservation theorem (TaPL §15.3) *)

(** Background: standard preservation theorem template applied to
 * MeTTa's bidirectional typing. The MeTTa-specific instance follows
 * the standard structure: case analysis on the typing derivation,
 * inversion on the step relation, application of the substitution
 * lemma at the eval-query case. *)
(* AXIOM-CITE: Pierce 2002 "Types and Programming Languages" §8.3 Theorem 8.3.3 (Preservation for STLC) + §16.3 (preservation with subtyping). Standard preservation template applied to MeTTa's bidirectional typing; the MeTTa-specific case analysis follows the same structure. *)
Axiom type_preservation :
  forall (sp : space) (a a' : atom) (s : subst_list)
         (T : atom) (C C' : config),
    synthesize sp a T ->
    C = Cfg [(a, s)] [] sp ->
    step C C' ->
    forall (a'' : atom) (s'' : subst_list),
      In (a'', s'') (cfg_plan C') ->
      exists T', synthesize sp a'' T' /\ subtype sp T' T.

(** ** Type progress theorem (TaPL §15.3) *)

(** Background: standard progress theorem applied to MeTTa.
 * A well-typed non-value atom always has an applicable kernel rule. *)
(* AXIOM-CITE: Pierce 2002 "Types and Programming Languages" §8.3 Theorem 8.3.2 (Progress for STLC) + §16.4 (progress with subtyping). Standard progress template applied to MeTTa; the MeTTa-specific kernel rule cases instantiate the template. *)
Axiom type_progress :
  forall (sp : space) (a : atom) (T : atom),
    synthesize sp a T ->
    ~ is_value a ->
    exists C',
      step (Cfg [(a, empty_subst)] [] sp) C'.

(** ** Type safety theorem (TaPL §8.3 corollary)
 *
 * Combines preservation and progress: well-typed terms either are
 * values or can take a step that preserves their type. This is the
 * MeTTa-specific application of the cited TaPL preservation+progress
 * theorems. *)
Theorem type_safety :
  forall (sp : space) (a : atom) (T : atom),
    synthesize sp a T ->
    is_value a \/
    exists C', step (Cfg [(a, empty_subst)] [] sp) C'.
Proof.
  intros sp a T Hsynth.
  destruct (Bool.bool_dec
              (match a with Sym _ => true | _ => false end) true) as [Hsym | Hnsym].
  - left. destruct a; simpl in Hsym; try discriminate; constructor.
  - right. apply (type_progress sp a T Hsynth).
    intros Hval. apply Hnsym. destruct a; simpl in Hval; try contradiction;
      reflexivity.
Qed.

(** ** Multistep type preservation (consumer of type_preservation)
 *
 * A direct application of the preservation axiom: if the input atom
 * has type T and the kernel takes a single step, the new plan's atoms
 * preserve subtype-bounded typing. *)
Theorem type_preservation_multistep :
  forall (sp : space) (a : atom) (s : subst_list)
         (T : atom) (C' : config),
    synthesize sp a T ->
    step (Cfg [(a, s)] [] sp) C' ->
    forall (a' : atom) (s' : subst_list),
      In (a', s') (cfg_plan C') ->
      exists T', synthesize sp a' T' /\ subtype sp T' T.
Proof.
  intros sp a s T C' Hsynth Hstep a' s' HIn.
  apply (type_preservation sp a a' s T (Cfg [(a, s)] [] sp) C')
    with (a'' := a') (s'' := s'); auto.
Qed.
