(* MeTTa Specification — Rocq Mechanization
 * Matching.v: §04 Structural matching with BindingsSet output
 *
 * Spec reference: spec/04-matching.md §4.3
 *
 * For the spec-3.0.1 mechanization (Q6), matching exposes both:
 * - `match_atoms` returning `option subst_list` (structural fragment;
 *   convenient for kernel rules)
 * - `match_atoms_set` returning `BindingsSet` (matches spec §4.3
 *   multi-set semantics)
 *
 * For structural matching with no custom matchers, the BindingsSet
 * has cardinality at most 1 (proven by `match_atoms_singleton`).
 * Custom-grounded matchers (Q13) can produce multi-set results
 * directly via the BindingsSet API.
 *)

From Stdlib Require Import List.
From Stdlib Require Import String.
From Stdlib Require Import Arith.
From Stdlib Require Import Bool.
Import ListNotations.

From MeTTa Require Import Atoms.
From MeTTa Require Import Bindings.
From MeTTa Require Import Grounded.

(** ** Structural matching with substitution lists.
 *
 * The function [match_atoms s a b] tries to match pattern atom [a]
 * against value atom [b] under existing substitution [s]. It returns:
 * - [Some s'] if matching succeeds with extended substitution [s'].
 * - [None]    if matching fails.
 *
 * The current implementation handles:
 * - Sym × Sym: match iff names equal.
 * - Var × any: bind the variable (or check consistency if already bound).
 * - any × Var: symmetric (with the spec-2.x left-first dispatch §4.1.1).
 * - Expr × Expr: match iff lengths equal AND each child matches.
 *)

(** Helper: structural-equality check. *)
Definition atom_equal (a b : atom) : bool :=
  match atom_eq_dec a b with
  | left _  => true
  | right _ => false
  end.

(** Match function with explicit fuel for termination.
 *
 * To make Coq accept the recursion, we structure the recursion so the
 * outer fix decreases on fuel n. The list traversal is done with an
 * explicit auxiliary function that takes the recursive caller as a
 * higher-order argument. *)

Fixpoint match_atoms_fuel (n : nat) (s : subst_list) (a b : atom) : option subst_list :=
  match n with
  | 0 => None  (* fuel exhausted *)
  | S n' =>
      match a, b with
      | Sym s1, Sym s2 =>
          if string_dec s1 s2 then Some s else None
      | Var name i, _ =>
          match lookup s (name, i) with
          | Some bound => if atom_equal bound b then Some s else None
          | None => Some (extend s (name, i) b)
          end
      | _, Var name i =>
          (* Symmetric case: a is not a Var (the prior branch handled that) *)
          match lookup s (name, i) with
          | Some bound => if atom_equal bound a then Some s else None
          | None => Some (extend s (name, i) a)
          end
      | Expr es1, Expr es2 =>
          (fix match_lists (s : subst_list) (xs ys : list atom) : option subst_list :=
             match xs, ys with
             | [], [] => Some s
             | x :: xs', y :: ys' =>
                 match match_atoms_fuel n' s x y with
                 | Some s' => match_lists s' xs' ys'
                 | None => None
                 end
             | _, _ => None
             end) s es1 es2
      | Sym _, Expr _ => None
      | Expr _, Sym _ => None
      (* spec-3.0.4: Gnd × Gnd matching uses gv_eq (the host-provided
         equivalence relation per spec §18.6.0), not Leibniz equality.
         This faithfully models HE: HE's matcher.rs:1132-1133 calls
         eq_gnd which can be looser than PartialEq (e.g., HE's Number
         type promotes Integer 1 ≡ Float 1.0 under eq_gnd).
         Custom-matcher dispatch via gv_match handled in
         match_atoms_set below per spec §4.1.1. *)
      | Gnd g1, Gnd g2 =>
          if gv_eq g1 g2 then Some s else None
      | Gnd _, _ => None    (* Gnd vs Sym/Expr: structural mismatch *)
      | _, Gnd _ => None
      end
  end.

(** A reasonable fuel: bounded by the sum of atom sizes plus subst length. *)
Definition match_atoms (a b : atom) : option subst_list :=
  match_atoms_fuel (atom_size a + atom_size b + 1) empty_subst a b.

(** ** Decidability: matching is decidable.
 *
 * This is D-MATCH-DEC (§D.6 of the spec), restricted to the structural
 * fragment. The proof is direct from the definition: match_atoms_fuel
 * returns either Some or None, and we compare the result.
 *)

Theorem match_atoms_decidable :
  forall (a b : atom),
    {s : subst_list | match_atoms a b = Some s}
    + {match_atoms a b = None}.
Proof.
  intros a b.
  destruct (match_atoms a b) as [s | ] eqn:Heq.
  - left. exists s. reflexivity.
  - right. reflexivity.
Defined.

(** ** Sanity examples (compile-time tests). *)

Example match_sym_sym_eq :
  match_atoms (Sym "foo") (Sym "foo") = Some [].
Proof. reflexivity. Qed.

Example match_sym_sym_neq :
  match_atoms (Sym "foo") (Sym "bar") = None.
Proof. reflexivity. Qed.

Example match_var_sym :
  match_atoms (Var "x" 0) (Sym "foo") = Some [(("x", 0), Sym "foo")].
Proof. reflexivity. Qed.

Example match_expr_expr :
  match_atoms (Expr [Sym "f"; Var "x" 0]) (Expr [Sym "f"; Sym "a"]) =
  Some [(("x", 0), Sym "a")].
Proof. reflexivity. Qed.

Example match_expr_expr_len_mismatch :
  match_atoms (Expr [Sym "f"; Var "x" 0]) (Expr [Sym "f"]) = None.
Proof. reflexivity. Qed.

Example match_var_consistency_ok :
  (* (f $x $x) matches (f a a) with $x → a *)
  match_atoms (Expr [Sym "f"; Var "x" 0; Var "x" 0])
              (Expr [Sym "f"; Sym "a"; Sym "a"]) =
  Some [(("x", 0), Sym "a")].
Proof. compute. reflexivity. Qed.

Example match_var_consistency_fail :
  (* (f $x $x) does NOT match (f a b) — second occurrence inconsistent *)
  match_atoms (Expr [Sym "f"; Var "x" 0; Var "x" 0])
              (Expr [Sym "f"; Sym "a"; Sym "b"]) =
  None.
Proof. compute. reflexivity. Qed.

(** ** Q6 (spec-3.0.1): BindingsSet wrapper
 *
 * Spec reference: §4.3 — matching produces a BindingsSet (multi-set
 * of bindings). For structural matching this multi-set has at most
 * one element; custom-grounded matchers (Q13) may produce more.
 *)

(** G-I (spec-3.0.3): match_atoms_set with custom-matcher dispatch
    per spec §4.1.1 left-first rule.

    When the left operand is a grounded atom with a custom matcher
    (gv_has_custom_match g = true), dispatch to gv_match. Otherwise,
    fall back to the structural match_atoms (which delegates Gnd × Gnd
    to gv_eq, the host-provided equivalence per spec §18.6.0). *)
Definition match_atoms_set (a b : atom) : BindingsSet :=
  match a with
  | Gnd g =>
      if gv_has_custom_match g then
        gv_match g b
      else
        match match_atoms a b with
        | Some s => BindingsSet_singleton s
        | None => BindingsSet_empty
        end
  | _ =>
      match match_atoms a b with
      | Some s => BindingsSet_singleton s
      | None => BindingsSet_empty
      end
  end.

(** Lemma: structural matching produces at most one binding. With G-I
    custom-matcher dispatch, this only holds when the LHS is NOT a
    grounded atom with custom matcher; gv_match may legally return
    any list length (per spec §4.16). *)
Lemma match_atoms_singleton :
  forall a b,
    (forall g, a = Gnd g -> gv_has_custom_match g = false) ->
    List.length (match_atoms_set a b) <= 1.
Proof.
  intros a b Hno_custom. unfold match_atoms_set.
  destruct a as [s | n i | l | g].
  - destruct (match_atoms (Sym s) b); simpl; auto.
  - destruct (match_atoms (Var n i) b); simpl; auto.
  - destruct (match_atoms (Expr l) b); simpl; auto.
  - rewrite (Hno_custom g eq_refl).
    destruct (match_atoms (Gnd g) b); simpl; auto.
Qed.

(** D-MATCH-DEC at the BindingsSet level: matching is decidable.
    With G-I dispatch, decidability still holds for the structural
    case (LHS not a custom-grounded). *)
Theorem match_atoms_set_decidable :
  forall (a b : atom),
    (forall g, a = Gnd g -> gv_has_custom_match g = false) ->
    {match_atoms_set a b <> []} + {match_atoms_set a b = []}.
Proof.
  intros a b Hno_custom. unfold match_atoms_set.
  destruct a as [s | n i | l | g].
  - destruct (match_atoms (Sym s) b) as [s' | ] eqn:Heq.
    + left. unfold BindingsSet_singleton; simpl; discriminate.
    + right. reflexivity.
  - destruct (match_atoms (Var n i) b) as [s' | ] eqn:Heq.
    + left. unfold BindingsSet_singleton; simpl; discriminate.
    + right. reflexivity.
  - destruct (match_atoms (Expr l) b) as [s' | ] eqn:Heq.
    + left. unfold BindingsSet_singleton; simpl; discriminate.
    + right. reflexivity.
  - rewrite (Hno_custom g eq_refl).
    destruct (match_atoms (Gnd g) b) as [s | ] eqn:Heq.
    + left. unfold BindingsSet_singleton. discriminate.
    + right. reflexivity.
Defined.

(** Examples on the BindingsSet API. *)
Example match_atoms_set_sym_eq :
  match_atoms_set (Sym "foo") (Sym "foo") = [[]].
Proof. reflexivity. Qed.

Example match_atoms_set_sym_neq :
  match_atoms_set (Sym "foo") (Sym "bar") = [].
Proof. reflexivity. Qed.

Example match_atoms_set_var :
  match_atoms_set (Var "x" 0) (Sym "foo") = [[(("x", 0), Sym "foo")]].
Proof. reflexivity. Qed.

(** ** spec-3.0.4: FFI axiom consumer lemmas.
 *
 * Now that match_atoms uses gv_eq (the host-provided equivalence) for
 * Gnd × Gnd matching per spec §18.6.0, the four FFI axioms become
 * load-bearing through the kernel. The lemmas below exercise each
 * axiom in non-trivial proofs about match_atoms behavior. *)

(** Reflexivity: match_atoms (Gnd g) (Gnd g) always succeeds with
    empty bindings. Uses eq_gnd_refl. *)
Lemma match_atoms_gnd_refl :
  forall g, match_atoms (Gnd g) (Gnd g) = Some [].
Proof.
  intros g. unfold match_atoms.
  simpl. rewrite eq_gnd_refl. reflexivity.
Qed.

(** Symmetry: match_atoms is symmetric on grounded operands.
    Uses eq_gnd_sym. *)
Lemma match_atoms_gnd_sym :
  forall g1 g2,
    match_atoms (Gnd g1) (Gnd g2) = match_atoms (Gnd g2) (Gnd g1).
Proof.
  intros g1 g2. unfold match_atoms.
  simpl. rewrite (eq_gnd_sym g1 g2). reflexivity.
Qed.

(** Transitivity at the success level: if g1 ~ g2 and g2 ~ g3 match
    via gv_eq, then so does g1 ~ g3. Uses eq_gnd_trans. *)
Lemma match_atoms_gnd_trans :
  forall g1 g2 g3,
    match_atoms (Gnd g1) (Gnd g2) = Some [] ->
    match_atoms (Gnd g2) (Gnd g3) = Some [] ->
    match_atoms (Gnd g1) (Gnd g3) = Some [].
Proof.
  intros g1 g2 g3 H12 H23.
  unfold match_atoms in *. simpl in *.
  destruct (gv_eq g1 g2) eqn:Eq12; [|discriminate].
  destruct (gv_eq g2 g3) eqn:Eq23; [|discriminate].
  pose proof (eq_gnd_trans g1 g2 g3 Eq12 Eq23) as Eq13.
  rewrite Eq13. reflexivity.
Qed.

(** Type-compatibility: when match succeeds, the grounded values have
    the same type. Uses eq_gnd_congruent. *)
Lemma match_atoms_gnd_type_compat :
  forall g1 g2 s,
    match_atoms (Gnd g1) (Gnd g2) = Some s ->
    gv_type g1 = gv_type g2.
Proof.
  intros g1 g2 s H. unfold match_atoms in H. simpl in H.
  destruct (gv_eq g1 g2) eqn:Eq; [|discriminate].
  apply (eq_gnd_congruent g1 g2 Eq).
Qed.

(** Custom-matcher dispatch respects gv_eq: matching against a
    custom-grounded operand gives the same BindingsSet for any
    gv_eq-equivalent input on the right. Uses gv_match_eq_compat. *)
Lemma match_atoms_set_eq_compat :
  forall g1 g2 a,
    gv_has_custom_match g1 = true ->
    gv_eq g1 g2 = true ->
    gv_has_custom_match g2 = true ->
    match_atoms_set (Gnd g1) a = match_atoms_set (Gnd g2) a.
Proof.
  intros g1 g2 a Hc1 Heq Hc2.
  unfold match_atoms_set.
  rewrite Hc1. rewrite Hc2.
  apply (gv_match_eq_compat g1 g2 a Heq).
Qed.
