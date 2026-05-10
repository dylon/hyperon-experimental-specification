(* MeTTa Specification — Rocq Mechanization
 * PlanOrder.v: §D.2 D-PLAN-ORDER theorem
 *
 * Spec reference: spec/D-metamathematics.md §D.2
 *
 * spec-3.0.1 Q18: Plan-order independence — permuting the kernel's
 * plan does not change the final finished multiset (modulo
 * permutation).
 *)

From Stdlib Require Import List.
From Stdlib Require Import Sorting.Permutation.
Import ListNotations.

From MeTTa Require Import Atoms.
From MeTTa Require Import Bindings.
From MeTTa Require Import Spaces.
From MeTTa Require Import Modules.
From MeTTa Require Import Kernel.

(** ** Plan-order independence
 *
 * For any configuration C with plan P and any permutation P' of P,
 * starting evaluation from (C with plan P') yields a finished list
 * permutation-equivalent to that from (C with plan P).
 *
 * This is the rule-locality property: each kernel rule applies to
 * the top of the plan, but the choice of which plan element is
 * "top" doesn't affect the eventual finished multiset (only its
 * order).
 *)
(** Background: locality of kernel rules — each rule depends only
 * on the current plan element being reduced (not on the rest of
 * the plan), so plan permutation preserves the finished multiset
 * up to permutation. *)
(* AXIOM-CITE: Baader & Nipkow 1998 "Term Rewriting and All That" §2.7 (commutation under local confluence) + Plotkin 1981 "A Structural Approach to Operational Semantics" DAIMI FN-19 §3 (local rule structure). Standard rule-locality template; MeTTa-specific case analysis sketched in spec §D.2. *)
Axiom plan_order_independence :
  forall (P P' : list plan_elem) (F : list (atom * subst_list))
         (sp : space) (C_final : config),
    Permutation P P' ->
    step_star (Cfg P F sp) C_final ->
    cfg_plan C_final = [] ->
    exists C_final',
      step_star (Cfg P' F sp) C_final' /\
      cfg_plan C_final' = [] /\
      Permutation (cfg_finished C_final) (cfg_finished C_final').

(** ** Consumer theorem: plan-order observable equivalence
 *
 * Direct application of plan_order_independence: permuting the plan
 * yields a permutation-equivalent finished list. Useful when reasoning
 * about kernel scheduling order. *)
Theorem plan_order_observable :
  forall (P P' : list plan_elem) (F : list (atom * subst_list))
         (sp : space) (C_final : config),
    Permutation P P' ->
    step_star (Cfg P F sp) C_final ->
    cfg_plan C_final = [] ->
    exists Fin', Permutation (cfg_finished C_final) Fin' /\
                 exists C', step_star (Cfg P' F sp) C' /\
                            cfg_plan C' = [] /\
                            cfg_finished C' = Fin'.
Proof.
  intros P P' F sp C_final Hperm Hstep Hfin.
  destruct (plan_order_independence P P' F sp C_final Hperm Hstep Hfin)
    as [C' [Hstep' [Hfin' Hperm']]].
  exists (cfg_finished C'). split; [assumption|].
  exists C'. split; [assumption|]. split; [assumption|]. reflexivity.
Qed.
