(* MeTTa Specification — Rocq Mechanization
 * Bisimilarity.v: §19 Simulation-relation framework
 *
 * Spec reference: spec/19-bisimilarity.md §19.6 (R.1-R.4 template)
 *
 * This module provides the abstract simulation-relation framework.
 * Concrete instantiations (e.g., MeTTa-Mini I_mini ≈ HE_mini) appear
 * in Examples/SmallSubLang.v.
 *)

From Stdlib Require Import List.
From Stdlib Require Import Relations.
Import ListNotations.

(** ** Simulation-relation framework.
 *
 * Given two transition systems (Conf_I, step_I, init_I) and
 * (Conf_HE, step_HE, init_HE), a simulation relation R : Conf_I →
 * Conf_HE → Prop is a forward bisimulation iff:
 *
 * R.1: For every program P, R(init_I(P), init_HE(P)).
 * R.2: For every (c1, c2) ∈ R, every step c1 → c1' is matched by
 *      a multi-step c2 →* c2' with R(c1', c2').
 *      (And vice versa for backward matching.)
 * R.3: Observations agree — projections of R-related configs to
 *      observable data agree modulo the §19.1 quotients.
 * R.4: Termination preservation.
 *)

Section Simulation.
  Variable Conf_I Conf_HE : Type.
  Variable step_I  : Conf_I  -> Conf_I  -> Prop.
  Variable step_HE : Conf_HE -> Conf_HE -> Prop.

  (* Reflexive-transitive closure. *)
  Inductive star {C : Type} (R : C -> C -> Prop) : C -> C -> Prop :=
    | star_refl  : forall c, star R c c
    | star_step  : forall c1 c2 c3,
        R c1 c2 -> star R c2 c3 -> star R c1 c3.

  Definition step_I_star  := star step_I.
  Definition step_HE_star := star step_HE.

  Variable R : Conf_I -> Conf_HE -> Prop.

  (* R.2 forward: every I-step is matched by an HE-multistep. *)
  Definition simulation_forward : Prop :=
    forall (c_I c_I' : Conf_I) (c_HE : Conf_HE),
      R c_I c_HE ->
      step_I c_I c_I' ->
      exists c_HE', step_HE_star c_HE c_HE' /\ R c_I' c_HE'.

  (* R.2 backward: every HE-step is matched by an I-multistep. *)
  Definition simulation_backward : Prop :=
    forall (c_I : Conf_I) (c_HE c_HE' : Conf_HE),
      R c_I c_HE ->
      step_HE c_HE c_HE' ->
      exists c_I', step_I_star c_I c_I' /\ R c_I' c_HE'.

  (* Bisimulation = forward + backward. *)
  Definition is_bisimulation : Prop :=
    simulation_forward /\ simulation_backward.

End Simulation.

(** ** Reflexive bisimulation: when both sides have the same step
 * relation, the identity relation is trivially a bisimulation.
 *
 * This is the simplest non-trivial case and serves as a sanity-check
 * for the framework. *)

Section ReflexiveBisim.
  Variable Conf : Type.
  Variable step_rel : Conf -> Conf -> Prop.

  Definition id_R (c1 c2 : Conf) : Prop := c1 = c2.

  Theorem reflexive_simulation_forward :
    simulation_forward Conf Conf step_rel step_rel id_R.
  Proof.
    unfold simulation_forward, id_R.
    intros c_I c_I' c_HE Hrel Hstep.
    subst c_HE.
    exists c_I'. split.
    - eapply star_step; [exact Hstep | apply star_refl].
    - reflexivity.
  Qed.

  Theorem reflexive_simulation_backward :
    simulation_backward Conf Conf step_rel step_rel id_R.
  Proof.
    unfold simulation_backward, id_R.
    intros c_I c_HE c_HE' Hrel Hstep.
    subst c_HE.
    exists c_HE'. split.
    - eapply star_step; [exact Hstep | apply star_refl].
    - reflexivity.
  Qed.

  Theorem reflexive_is_bisimulation :
    is_bisimulation Conf Conf step_rel step_rel id_R.
  Proof.
    unfold is_bisimulation. split.
    - apply reflexive_simulation_forward.
    - apply reflexive_simulation_backward.
  Qed.
End ReflexiveBisim.
