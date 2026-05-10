(* MeTTa Specification — Rocq Mechanization
 * Atoms.v: §03 Atom data model
 *
 * Spec reference: spec/03-atoms.md
 *)

From Stdlib Require Import List.
From Stdlib Require Import String.
From Stdlib Require Import Arith.
From Stdlib Require Import Bool.
Import ListNotations.

Open Scope string_scope.

(** ** Symbol names and variable IDs *)

Definition symbol_name := string.
Definition variable_id := nat.
Definition variable_name := string.

(** ** Atom inductive type
 *
 * Per §3.2-§3.6:
 * - Sym s    — a symbol atom with name s
 * - Var n i  — a variable atom with name n and id i
 * - Expr es  — an expression atom with children es
 *
 * For the spec-3.0 mechanization, Grounded atoms are NOT included.
 * The MeTTa-Mini sub-language (§19.7) excludes them; the worked
 * bisimilarity proof in Examples/SmallSubLang.v operates over this
 * subset.
 *)

(** ** Grounded values (spec §3.6, §18 FFI)
 *
 * Grounded values are host-language opaque values. We declare
 * `grounded_value` as a Parameter so atoms can carry them without
 * Coq needing to know their internal structure. The FFI axioms
 * for equality, type, and matching are declared in Grounded.v
 * (which imports this file).
 *)

Parameter grounded_value : Type.
Parameter grounded_value_eq_dec :
  forall (g1 g2 : grounded_value), {g1 = g2} + {g1 <> g2}.

Inductive atom : Type :=
  | Sym  : symbol_name -> atom
  | Var  : variable_name -> variable_id -> atom
  | Expr : list atom -> atom
  | Gnd  : grounded_value -> atom.

(** ** A custom induction principle for atoms with proper handling of
 * the list children. Coq's automatically-generated atom_ind treats
 * the [list atom] argument as a black-box List.list type and does not
 * give an inductive hypothesis for the children. We define our own
 * induction principle that does, parameterized over Type so that it
 * works for both Prop-valued and Set-valued conclusions. *)

(* ForallT is a Type-valued analog of Forall, suitable for decision
   procedures. *)
Inductive ForallT {A : Type} (P : A -> Type) : list A -> Type :=
  | ForallT_nil  : ForallT P []
  | ForallT_cons : forall x xs, P x -> ForallT P xs -> ForallT P (x :: xs).

Section AtomRect.
  Variable P : atom -> Type.
  Hypothesis HSym : forall s, P (Sym s).
  Hypothesis HVar : forall n i, P (Var n i).
  Hypothesis HExpr : forall es, ForallT P es -> P (Expr es).
  Hypothesis HGnd : forall g, P (Gnd g).

  Fixpoint atom_strong_rect (a : atom) : P a :=
    match a with
    | Sym s     => HSym s
    | Var n i   => HVar n i
    | Expr es   => HExpr es (
        (fix list_rect (xs : list atom) : ForallT P xs :=
           match xs with
           | []       => ForallT_nil P
           | x :: xs' => ForallT_cons P x xs' (atom_strong_rect x) (list_rect xs')
           end) es)
    | Gnd g     => HGnd g
    end.
End AtomRect.

Section AtomInduction.
  Variable P : atom -> Prop.
  Hypothesis HSym : forall s, P (Sym s).
  Hypothesis HVar : forall n i, P (Var n i).
  Hypothesis HExpr : forall es, Forall P es -> P (Expr es).
  Hypothesis HGnd : forall g, P (Gnd g).

  Fixpoint atom_strong_ind (a : atom) : P a :=
    match a with
    | Sym s     => HSym s
    | Var n i   => HVar n i
    | Expr es   => HExpr es (
        (fix list_ind (xs : list atom) : Forall P xs :=
           match xs with
           | []       => Forall_nil P
           | x :: xs' => Forall_cons x (atom_strong_ind x) (list_ind xs')
           end) es)
    | Gnd g     => HGnd g
    end.
End AtomInduction.

(** ** Decidable equality on atoms *)

Definition string_dec_eq : forall (s1 s2 : string), {s1 = s2} + {s1 <> s2} :=
  string_dec.

Definition nat_dec_eq : forall (n1 n2 : nat), {n1 = n2} + {n1 <> n2} :=
  Nat.eq_dec.

(* Decidable equality on lists of atoms, parameterized by the
   element-level decision procedure. *)

Definition list_eq_dec_param {A : Type} (eq_dec : forall a b : A, {a = b} + {a <> b})
  : forall xs ys : list A, {xs = ys} + {xs <> ys}.
Proof.
  fix list_eq_dec_param 1.
  intros xs ys. destruct xs, ys.
  - left; reflexivity.
  - right; discriminate.
  - right; discriminate.
  - destruct (eq_dec a a0).
    + destruct (list_eq_dec_param xs ys).
      * left; subst; reflexivity.
      * right; intros H; injection H; intros; contradiction.
    + right; intros H; injection H; intros; contradiction.
Defined.

(* Helper: decidable equality on lists, given decidable equality on elements,
   in ForallT-augmented form so it can use per-element decision procedures. *)
Lemma list_atom_eq_dec_forallT :
  forall (xs : list atom),
    ForallT (fun a => forall b, {a = b} + {a <> b}) xs ->
    forall ys, {xs = ys} + {xs <> ys}.
Proof.
  induction 1 as [|x xs Hx Hxs IH]; intros ys.
  - destruct ys; [left; reflexivity | right; discriminate].
  - destruct ys as [|y ys'].
    + right; discriminate.
    + destruct (Hx y) as [Heq | Hneq].
      * subst. destruct (IH ys') as [Heq2 | Hneq2].
        -- left; subst; reflexivity.
        -- right; intros H; injection H; intros; subst; apply Hneq2; reflexivity.
      * right; intros H; injection H; intros; subst; apply Hneq; reflexivity.
Defined.

(* atom_eq_dec via the Type-level strong recursion principle. *)
Theorem atom_eq_dec : forall (a b : atom), {a = b} + {a <> b}.
Proof.
  intros a. induction a as [s | n i | es Hes | g] using atom_strong_rect;
    intros b; destruct b;
    try (right; discriminate).
  - (* Sym, Sym *)
    destruct (string_dec_eq s s0).
    + left; subst; reflexivity.
    + right; intros H'; injection H'; intros; contradiction.
  - (* Var, Var *)
    destruct (string_dec_eq n v).
    + destruct (nat_dec_eq i v0).
      * left; subst; reflexivity.
      * right; intros H'; injection H'; intros; contradiction.
    + right; intros H'; injection H'; intros; contradiction.
  - (* Expr, Expr *)
    destruct (list_atom_eq_dec_forallT es Hes l) as [Heq | Hneq].
    + left; subst; reflexivity.
    + right; intros H'; injection H'; intros; subst; apply Hneq; reflexivity.
  - (* Gnd, Gnd: use grounded_value_eq_dec parameter *)
    destruct (grounded_value_eq_dec g g0) as [Heq | Hneq].
    + left; subst; reflexivity.
    + right; intros H'; injection H'; intros; subst; apply Hneq; reflexivity.
Defined.

(** ** Free variables of an atom (§4.5a) *)

Fixpoint fv (a : atom) : list (variable_name * variable_id) :=
  match a with
  | Sym _      => []
  | Var n i    => [(n, i)]
  | Expr es    =>
      (fix collect (xs : list atom) : list (variable_name * variable_id) :=
         match xs with
         | [] => []
         | x :: rest => List.app (fv x) (collect rest)
         end) es
  | Gnd _      => []  (* grounded values are opaque; no free variables observable *)
  end.

(** ** Reserved/special atoms (§6.2)
 *
 * The four control atoms used by the kernel's special-position rules.
 *)

Definition empty_sym : atom := Sym "Empty".
Definition not_reducible_sym : atom := Sym "NotReducible".
Definition unit_atom : atom := Expr [].
Definition error_sym : atom := Sym "Error".

(** Test predicates for the worked example. *)

Definition is_empty (a : atom) : bool :=
  match atom_eq_dec a empty_sym with
  | left _ => true
  | right _ => false
  end.

Definition is_not_reducible (a : atom) : bool :=
  match atom_eq_dec a not_reducible_sym with
  | left _ => true
  | right _ => false
  end.

(** An atom is an Error expression iff its head is the symbol Error. *)
Definition is_error_expr (a : atom) : bool :=
  match a with
  | Expr (Sym n :: _) => if string_dec n "Error" then true else false
  | _ => false
  end.

(** ** Q4 (spec-3.0.1): Real α-equivalence (§4.8.2, §19.3)
 *
 * Two atoms are α-equivalent if they are equal modulo a bijective
 * renaming of variable IDs. We mechanize this via canonicalization:
 * each variable's (name, id) pair is mapped to a synthetic
 * (positional) integer based on left-to-right traversal order.
 * Two atoms are α-equivalent iff their canonical forms are
 * structurally equal.
 *)

Definition var_pair := (variable_name * variable_id)%type.

Definition var_pair_eq_dec : forall (k1 k2 : var_pair), {k1 = k2} + {k1 <> k2}.
Proof.
  intros [n1 i1] [n2 i2].
  destruct (string_dec_eq n1 n2).
  - destruct (nat_dec_eq i1 i2).
    + left; subst; reflexivity.
    + right; intros H; injection H; intros; contradiction.
  - right; intros H; injection H; intros; contradiction.
Defined.

Definition rename_map := list (var_pair * nat).

Fixpoint rename_lookup (m : rename_map) (k : var_pair) : option nat :=
  match m with
  | [] => None
  | (k', n) :: rest =>
      match var_pair_eq_dec k k' with
      | left _ => Some n
      | right _ => rename_lookup rest k
      end
  end.

Definition rename_extend (m : rename_map) (k : var_pair) : (nat * rename_map) :=
  match rename_lookup m k with
  | Some n => (n, m)
  | None =>
      let n := List.length m in
      (n, (k, n) :: m)
  end.

(** Canonicalize an atom: rename each fresh variable to a synthetic
    positional name. Uses fuel for termination on the recursive
    expression case. *)

Fixpoint atom_size_bound (a : atom) : nat :=
  match a with
  | Sym _ => 1
  | Var _ _ => 1
  | Expr es =>
      1 + (fix list_size (xs : list atom) : nat :=
             match xs with
             | [] => 0
             | x :: rest => atom_size_bound x + list_size rest
             end) es
  | Gnd _ => 1
  end.

Fixpoint canonicalize_helper (n : nat) (m : rename_map) (a : atom) : (atom * rename_map) :=
  match n with
  | 0 => (a, m)
  | S n' =>
      match a with
      | Sym _ => (a, m)
      | Var name i =>
          let result := rename_extend m (name, i) in
          let canonical_n := fst result in
          let m' := snd result in
          (Var "_" canonical_n, m')
      | Expr es =>
          let inner_result :=
            (fix loop (m : rename_map) (xs : list atom) : (list atom * rename_map) :=
              match xs with
              | [] => ([], m)
              | x :: rest =>
                  let r1 := canonicalize_helper n' m x in
                  let x' := fst r1 in
                  let m'1 := snd r1 in
                  let r2 := loop m'1 rest in
                  let rest' := fst r2 in
                  let m'2 := snd r2 in
                  (x' :: rest', m'2)
              end) m es in
          (Expr (fst inner_result), snd inner_result)
      | Gnd _ => (a, m)  (* grounded values are opaque — no internal renaming *)
      end
  end.

Definition canonicalize_atom (a : atom) : atom :=
  fst (canonicalize_helper (atom_size_bound a) [] a).

Definition alpha_eq (a b : atom) : Prop := canonicalize_atom a = canonicalize_atom b.

Lemma alpha_eq_refl : forall a, alpha_eq a a.
Proof. unfold alpha_eq; reflexivity. Qed.

Lemma alpha_eq_sym : forall a b, alpha_eq a b -> alpha_eq b a.
Proof. unfold alpha_eq; intros; symmetry; assumption. Qed.

Lemma alpha_eq_trans : forall a b c,
  alpha_eq a b -> alpha_eq b c -> alpha_eq a c.
Proof. unfold alpha_eq; intros a b c H1 H2. rewrite H1. exact H2. Qed.

Lemma alpha_eq_dec : forall a b, {alpha_eq a b} + {~ alpha_eq a b}.
Proof.
  intros a b. unfold alpha_eq.
  apply atom_eq_dec.
Defined.
