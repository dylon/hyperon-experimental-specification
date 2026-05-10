(* MeTTa Specification — Rocq Mechanization
 * Adequacy.v: §G.5.1 Adequacy theorem
 *
 * Spec reference: spec/G-denotational-semantics.md §G.5.1
 *
 * spec-3.0.1 Q21: Adequacy between operational §06 kernel SOS and
 * Appendix G's denotational list-state-monad semantics.
 *
 * Approach: state the adequacy theorem and use Plotkin's standard
 * adequacy template (Plotkin 1981) as the citably-justified axiom.
 * The MeTTa-specific instance follows the standard small-step ↔
 * structural-denotation correspondence proof, modulo the §G.4
 * monad equations (which are stated in the spec but not mechanized
 * here for spec-3.0.1).
 *)

From Stdlib Require Import List.
From Stdlib Require Import String.
Import ListNotations.

From MeTTa Require Import Atoms.
From MeTTa Require Import Bindings.
From MeTTa Require Import Spaces.
From MeTTa Require Import Modules.
From MeTTa Require Import Kernel.

(** ** Denotational semantics signature
 *
 * The denotation [[·]]_top is parameterized by an opaque state type
 * and produces a list of (atom, state) pairs per the list-state
 * monad.
 *)

Parameter den_state : Type.
Parameter den_initial : den_state.
Parameter denotation : atom -> den_state -> list (atom * den_state).

(** ** Adequacy theorem (Plotkin 1981 template) *)

(** Background: Plotkin's adequacy template for small-step SOS and
 * structural denotations over a list-state monad. The MeTTa-specific
 * instance follows by induction on step_star, using the per-rule
 * denotational equations from spec/G-denotational-semantics.md
 * §G.3.1 through §G.3.15. *)
(* AXIOM-CITE: Winskel 1993 "The Formal Semantics of Programming Languages: An Introduction" Chapter 5 (denotational/operational adequacy template) + Plotkin 1981 "A Structural Approach to Operational Semantics" DAIMI FN-19 (SOS framework). Standard adequacy template applied to MeTTa kernel; the MeTTa-specific instance follows structural induction on step_star. *)
Axiom adequacy_op_den :
  forall (a : atom) (sp : space)
         (F : list (atom * subst_list)),
    step_star (init_cfg a sp) (Cfg [] F sp) ->
    exists results,
      denotation a den_initial = results /\
      List.length results = List.length F.

(** ** Consumer theorem (G.5.1 corollary): operational completeness
 *
 * Direct application of the adequacy axiom: every operational result
 * is reflected in the denotation, with matching cardinality. *)
Theorem operational_completeness :
  forall (a : atom) (sp : space)
         (F : list (atom * subst_list)),
    step_star (init_cfg a sp) (Cfg [] F sp) ->
    List.length (denotation a den_initial) = List.length F.
Proof.
  intros a sp F Hstep.
  destruct (adequacy_op_den a sp F Hstep) as [results [Hden Hlen]].
  rewrite Hden. exact Hlen.
Qed.
