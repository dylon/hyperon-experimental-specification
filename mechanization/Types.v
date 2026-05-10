(* MeTTa Specification — Rocq Mechanization
 * Types.v: §08 Type System
 *
 * Spec reference: spec/08-type-system.md
 *
 * spec-3.0.1 Q16: Mechanizes the §08 bidirectional typing judgments,
 * subtype relation, and type-match relation. Inductive rules mirror
 * the spec's named rules.
 *)

From Stdlib Require Import List.
From Stdlib Require Import String.
Import ListNotations.

From MeTTa Require Import Atoms.
From MeTTa Require Import Bindings.
From MeTTa Require Import Spaces.
From MeTTa Require Import Grounded.

(** Reserved type atoms per spec §8.1b *)

Definition type_undefined : atom := Sym "%Undefined%".
Definition type_atom : atom := Sym "Atom".
Definition type_symbol : atom := Sym "Symbol".
Definition type_variable : atom := Sym "Variable".
Definition type_expression : atom := Sym "Expression".
Definition type_grounded : atom := Sym "Grounded".
Definition type_type : atom := Sym "Type".
Definition arrow_sym : atom := Sym "->".

(** ** is_func predicate per §8.3.1 (forward-declared, used by
    synthesize's tuple rule for the not-function-typed restriction).
    Full equivalence lemmas are below after the synthesize Inductive. *)

(* Gap-8: is_func as Inductive predicate *)
Inductive is_func : atom -> Prop :=
  | IsFunc :
      forall args ret,
        is_func (Expr (Sym "->" :: List.app args [ret])).

(** ** Synthesize judgment: Σ ⊢ a ⇒ T (§8.2.1, §8.7) *)

Inductive synthesize : space -> atom -> atom -> Prop :=

  (* SYNTH-SYM (§8.7.3): symbol type from space *)
  | SYNTH_SYM_DECL :
      forall sp s t,
        In (Expr [Sym ":"; Sym s; t], t) sp ->
        synthesize sp (Sym s) t

  (* SYNTH-VAR (§8.7.1): variables have %Undefined% type *)
  | SYNTH_VAR :
      forall sp name id,
        synthesize sp (Var name id) type_undefined

  (* Gap-8 (spec-3.0.2): SYNTH-EXPR-FUNC (§8.7.4) — function
     application typing. If head has function type and args have
     correct types, expression has return type. *)
  | SYNTH_EXPR_FUNC :
      forall sp head arg_atoms arg_types ret_type,
        synthesize sp head (Expr (Sym "->" :: List.app arg_types [ret_type])) ->
        List.Forall2 (synthesize sp) arg_atoms arg_types ->
        synthesize sp (Expr (head :: arg_atoms)) ret_type

  (* Gap-8 / G-F (spec-3.0.3): SYNTH-EXPR-TUPLE (§8.7.4) — tuple
     typing as a fallback when the head's type is NOT a function
     type. Per spec §8.7.4, tuple typing is the fallback for
     non-function-headed expressions; SYNTH_EXPR_FUNC handles the
     function-application case.

     The "head not function-typed" constraint is expressed
     structurally on the resulting type list `ts` (which already
     witnesses the head's synthesized type via the Forall2 premise).
     This avoids the non-strictly-positive occurrence that would
     arise from referencing synthesize within a negation. *)
  | SYNTH_EXPR_TUPLE :
      forall sp es ts,
        List.Forall2 (synthesize sp) es ts ->
        (forall head_type tail_types,
           ts = head_type :: tail_types ->
           ~ is_func head_type) ->
        synthesize sp (Expr es) (Expr ts)

  (* SYNTH-EXPR-FALLBACK: empty expression and edge cases *)
  | SYNTH_EXPR_FALLBACK :
      forall sp,
        synthesize sp (Expr []) type_undefined

  (* Gap-8: SYNTH-GND (§8.7.2) — grounded atoms have their gv_type *)
  | SYNTH_GND :
      forall sp g,
        synthesize sp (Gnd g) (gv_type g).

(** ** Check judgment: Σ ⊢ a ⇐ T (§8.2.2) *)

Inductive check : space -> atom -> atom -> Prop :=

  (* CHECK from synthesis *)
  | CHECK_SYNTH :
      forall sp a t,
        synthesize sp a t ->
        check sp a t

  (* CHECK-UNDEF: %Undefined% accepts any atom *)
  | CHECK_UNDEF :
      forall sp a,
        check sp a type_undefined

  (* Gap-8: CHECK-ATOM (§8.5.1) — Atom wildcard at interpreter level *)
  | CHECK_ATOM :
      forall sp a,
        check sp a type_atom.

(** ** Subtype judgment: Σ ⊢ T1 <: T2 (§8.2.3, §8.4) *)

Inductive subtype : space -> atom -> atom -> Prop :=

  (* SUB-REFL: reflexivity *)
  | SUB_REFL :
      forall sp t,
        subtype sp t t

  (* SUB-ATOM-META (§8.4): every type is a subtype of Atom *)
  | SUB_ATOM_META :
      forall sp t,
        subtype sp t type_atom

  (* SUB-DECL: declared subtype via :< *)
  | SUB_DECL :
      forall sp t1 t2,
        In (Expr [Sym ":<"; t1; t2], t2) sp ->
        subtype sp t1 t2

  (* Gap-8: SUB-TRANS — transitivity of subtype *)
  | SUB_TRANS :
      forall sp t1 t2 t3,
        subtype sp t1 t2 ->
        subtype sp t2 t3 ->
        subtype sp t1 t3

  (* Gap-8: SUB-ARROW (§8.4) — arrow contravariance/covariance.
     For (-> A1 ... An R) <: (-> B1 ... Bn S), we need
     B_i <: A_i (contravariant args) and R <: S (covariant return). *)
  | SUB_ARROW :
      forall sp args1 args2 ret1 ret2,
        List.Forall2 (subtype sp) args2 args1 ->  (* contravariant *)
        subtype sp ret1 ret2 ->                    (* covariant *)
        subtype sp (Expr (Sym "->" :: List.app args1 [ret1]))
                   (Expr (Sym "->" :: List.app args2 [ret2]))

  (* Gap-8: SUB-UNDEF — %Undefined% is the bottom type *)
  | SUB_UNDEF_BOT :
      forall sp t,
        subtype sp type_undefined t.

(** ** Type-match judgment: Σ ⊢ T1 ≈ᵀ T2 ⊣ θ (§8.2.4, §8.5) *)

Inductive type_match : atom -> atom -> subst_list -> subst_list -> Prop :=

  (* TMATCH-SYM: symbols match by structural equality *)
  | TMATCH_SYM :
      forall s1 s2 b,
        s1 = s2 ->
        type_match (Sym s1) (Sym s2) b b

  (* TMATCH-UNDEF-LEFT (§8.5.1): %Undefined% matches anything *)
  | TMATCH_UNDEF_LEFT :
      forall t b,
        type_match type_undefined t b b

  (* TMATCH-UNDEF-RIGHT: symmetric *)
  | TMATCH_UNDEF_RIGHT :
      forall t b,
        type_match t type_undefined b b

  (* TMATCH-ATOM (§8.5.1): Atom is a wildcard at the interpreter level *)
  | TMATCH_ATOM_LEFT :
      forall t b,
        type_match type_atom t b b
  | TMATCH_ATOM_RIGHT :
      forall t b,
        type_match t type_atom b b

  (* Gap-8: TMATCH-VAR (§8.7.2) — type variables bind during type-match *)
  | TMATCH_VAR :
      forall name id t b,
        type_match (Var name id) t (extend b (name, id) t) b

  (* Gap-8: TMATCH-EXPR (§8.5) — recurses into expression children *)
  | TMATCH_EXPR_NIL :
      forall b,
        type_match (Expr []) (Expr []) b b
  | TMATCH_EXPR_CONS :
      forall x xs y ys b b' b'',
        type_match x y b b' ->
        type_match (Expr xs) (Expr ys) b' b'' ->
        type_match (Expr (x :: xs)) (Expr (y :: ys)) b b''.

(** ** is_func decidable form per §8.3.1 (Inductive moved earlier) *)

(* Decidable form (for reflection in proofs).
   Rewritten in spec-3.0.3 to be proof-friendly: explicit string check. *)
Definition is_func_dec (t : atom) : bool :=
  match t with
  | Expr (Sym s :: x :: rest) =>
      if string_dec_eq s "->" then true else false
  | _ => false
  end.

(** ** Helpers: arg_types, ret_type per §8.3.2 *)

Definition arg_types (t : atom) : option (list atom) :=
  match t with
  | Expr (Sym "->" :: rest) =>
      match List.rev rest with
      | _ :: rev_args => Some (List.rev rev_args)
      | _ => None
      end
  | _ => None
  end.

Definition ret_type (t : atom) : option atom :=
  match t with
  | Expr (Sym "->" :: rest) =>
      match List.rev rest with
      | r :: _ => Some r
      | _ => None
      end
  | _ => None
  end.

(** ** Lemmas *)

Lemma sub_refl_trivial : forall sp t, subtype sp t t.
Proof. intros. apply SUB_REFL. Qed.

Lemma sub_trans_trivial :
  forall sp t1 t2 t3,
    subtype sp t1 t2 ->
    subtype sp t2 t3 ->
    subtype sp t1 t3.
Proof. apply SUB_TRANS. Qed.

(* Gap-8 note: type_match is NOT generally deterministic across all
 * rules. TMATCH-UNDEF-LEFT, TMATCH-ATOM-LEFT, etc., can all be applied
 * to overlapping input shapes producing the same input bindings.
 * Per spec §4.5 BindingsSet, type_match is multi-valued. *)

(** ** G-K (spec-3.0.3): type_match quasi-determinism
 *
 * type_match has overlapping rule fires on inputs involving
 * %Undefined% or Atom (the wildcard types). Outside these
 * "overlap" inputs, type_match is deterministic.
 *
 * Spec reference: §8.5 (type-match relation) and §4.5 (BindingsSet
 * multi-valued semantics).
 *)

(** Inputs where multiple type_match rules can fire. *)
Definition type_match_overlap (a b : atom) : Prop :=
  a = type_undefined \/ b = type_undefined \/
  a = type_atom \/ b = type_atom.

(** Sub-atom predicate: an atom contains a "wildcard" symbol
    (%Undefined% or Atom) somewhere in its structure. *)
Fixpoint atom_has_wildcard (a : atom) : bool :=
  match a with
  | Sym s =>
      if string_dec_eq s "%Undefined%" then true
      else if string_dec_eq s "Atom" then true
      else false
  | Var _ _ => false
  | Expr es => List.existsb atom_has_wildcard es
  | Gnd _ => false
  end.

(** Recursive non-overlap: neither operand contains a wildcard
    symbol anywhere. This is the precondition under which type_match
    is deterministic. *)
Definition no_wildcard_subatoms (a b : atom) : Prop :=
  atom_has_wildcard a = false /\ atom_has_wildcard b = false.

Lemma type_match_quasi_det :
  forall a b bin bout1,
    type_match a b bin bout1 ->
    forall bout2,
      no_wildcard_subatoms a b ->
      type_match a b bin bout2 ->
      bout1 = bout2.
Proof.
  intros a b bin bout1 H1.
  induction H1; intros bout2 [Hwa Hwb] H2.
  - (* TMATCH_SYM *)
    inversion H2; subst; reflexivity.
  - (* TMATCH_UNDEF_LEFT *) simpl in Hwa. discriminate.
  - (* TMATCH_UNDEF_RIGHT *) simpl in Hwb. discriminate.
  - (* TMATCH_ATOM_LEFT *) simpl in Hwa. discriminate.
  - (* TMATCH_ATOM_RIGHT *) simpl in Hwb. discriminate.
  - (* TMATCH_VAR *)
    inversion H2; subst; try reflexivity.
    + simpl in Hwb. discriminate.
    + simpl in Hwb. discriminate.
  - (* TMATCH_EXPR_NIL *)
    inversion H2; subst; reflexivity.
  - (* TMATCH_EXPR_CONS *)
    inversion H2; subst.
    simpl in Hwa, Hwb.
    apply Bool.orb_false_iff in Hwa as [Hwx Hwxs].
    apply Bool.orb_false_iff in Hwb as [Hwy Hwys].
    assert (Hb' : b' = b'0).
    { apply IHtype_match1; [split; assumption | assumption]. }
    subst b'0.
    apply IHtype_match2; [split; simpl; assumption | assumption].
Qed.

(** ** G-G (spec-3.0.3): is_func_dec ↔ is_func equivalence
 *
 * Spec reference: §8.3.1 normative form.
 *)

Lemma is_func_intro_app :
  forall args ret,
    is_func (Expr (Sym "->" :: List.app args [ret])).
Proof. intros. apply IsFunc. Qed.

(** Helper: any non-empty list can be split as prefix ++ [last]. *)
Lemma snoc_decomp :
  forall (A : Type) (l : list A),
    l <> [] -> exists xs y, l = List.app xs [y].
Proof.
  intros A l Hne.
  induction l as [|h t IH].
  - exfalso. apply Hne. reflexivity.
  - destruct t as [|h2 t2].
    + exists []. exists h. reflexivity.
    + assert (Hne' : h2 :: t2 <> []) by discriminate.
      specialize (IH Hne').
      destruct IH as [xs [y Heq]].
      exists (h :: xs). exists y.
      simpl. rewrite Heq. reflexivity.
Qed.

(** Forward: dec → Inductive *)
Lemma is_func_dec_to_prop :
  forall t, is_func_dec t = true -> is_func t.
Proof.
  intros t H. unfold is_func_dec in H.
  destruct t as [s | n i | l | g]; try discriminate.
  destruct l as [|x rest]; try discriminate.
  destruct x as [s' | | |]; try discriminate.
  destruct rest as [|y ys]; try discriminate.
  destruct (string_dec_eq s' "->") as [-> | Hne]; [| discriminate].
  (* l = Sym "->" :: y :: ys. Need is_func: need form Sym "->" :: args ++ [ret]. *)
  assert (HneList : y :: ys <> []) by discriminate.
  destruct (snoc_decomp atom (y :: ys) HneList) as [args [ret Hsnoc]].
  rewrite Hsnoc.
  apply IsFunc.
Qed.

(** Backward: Inductive → dec. Trivial since is_func only has one constructor. *)
Lemma is_func_to_dec :
  forall t, is_func t -> is_func_dec t = true.
Proof.
  intros t H. inversion H; subst.
  unfold is_func_dec.
  (* Goal: match (Sym "->" :: List.app args [ret]) with ... = true *)
  destruct args as [|x xs]; simpl.
  - reflexivity.
  - reflexivity.
Qed.

Lemma is_func_dec_spec :
  forall t, is_func_dec t = true <-> is_func t.
Proof.
  intros. split.
  - apply is_func_dec_to_prop.
  - apply is_func_to_dec.
Qed.

(** ** G-H (spec-3.0.3): arg_types / ret_type correctness lemmas *)

Lemma arg_types_func :
  forall args ret,
    arg_types (Expr (Sym "->" :: List.app args [ret])) = Some args.
Proof.
  intros args ret. unfold arg_types. simpl.
  rewrite List.rev_app_distr. simpl.
  rewrite List.rev_involutive. reflexivity.
Qed.

Lemma ret_type_func :
  forall args ret,
    ret_type (Expr (Sym "->" :: List.app args [ret])) = Some ret.
Proof.
  intros args ret. unfold ret_type. simpl.
  rewrite List.rev_app_distr. simpl. reflexivity.
Qed.

Lemma arg_types_non_func_sym :
  forall s, arg_types (Sym s) = None.
Proof. reflexivity. Qed.

Lemma arg_types_non_func_var :
  forall n i, arg_types (Var n i) = None.
Proof. reflexivity. Qed.

Lemma arg_types_non_func_gnd :
  forall g, arg_types (Gnd g) = None.
Proof. reflexivity. Qed.

Lemma arg_types_empty_expr :
  arg_types (Expr []) = None.
Proof. reflexivity. Qed.

Lemma ret_type_non_func_sym :
  forall s, ret_type (Sym s) = None.
Proof. reflexivity. Qed.

Lemma ret_type_non_func_var :
  forall n i, ret_type (Var n i) = None.
Proof. reflexivity. Qed.

Lemma ret_type_non_func_gnd :
  forall g, ret_type (Gnd g) = None.
Proof. reflexivity. Qed.

Lemma ret_type_empty_expr :
  ret_type (Expr []) = None.
Proof. reflexivity. Qed.

(** ** G-E (spec-3.0.3): SYNTH-MULTI-ALT (§8.7.6a)
 *
 * Multi-alternative type synthesis: when an atom has multiple type
 * declarations or rules apply, all alternatives must be enumerated.
 * The `synthesize_all sp a ts` predicate captures "ts is the
 * complete enumeration (without duplicates) of all types T such
 * that synthesize sp a T holds".
 *
 * Per spec §8.7.6a, this is uniquely determined modulo permutation.
 *)

From Stdlib Require Import Sorting.Permutation.

Definition synthesize_all (sp : space) (a : atom) (ts : list atom) : Prop :=
  List.NoDup ts /\
  (forall t, In t ts -> synthesize sp a t) /\
  (forall t, synthesize sp a t -> In t ts).

(** synthesize_all is unique modulo Permutation: any two complete
    enumerations of the same atom's types must be permutations of
    each other. Proof uses Coq stdlib's NoDup_Permutation. *)
Lemma synthesize_all_unique :
  forall sp a ts1 ts2,
    synthesize_all sp a ts1 ->
    synthesize_all sp a ts2 ->
    Permutation ts1 ts2.
Proof.
  intros sp a ts1 ts2 [Hnd1 [Hsound1 Hcomp1]] [Hnd2 [Hsound2 Hcomp2]].
  apply NoDup_Permutation; [assumption | assumption |].
  intros t. split.
  - intros HIn. apply Hcomp2. apply Hsound1. assumption.
  - intros HIn. apply Hcomp1. apply Hsound2. assumption.
Qed.

(** Empty enumeration: when no derivation exists for atom a in sp. *)
Lemma synthesize_all_empty :
  forall sp a,
    (forall t, ~ synthesize sp a t) ->
    synthesize_all sp a [].
Proof.
  intros sp a Hno_deriv.
  unfold synthesize_all.
  split; [apply NoDup_nil|].
  split; intros t HIn; [contradiction | exfalso; apply (Hno_deriv t); exact HIn].
Qed.

(** Singleton enumeration: when exactly one type derivation exists. *)
Lemma synthesize_all_singleton :
  forall sp a t,
    synthesize sp a t ->
    (forall t', synthesize sp a t' -> t' = t) ->
    synthesize_all sp a [t].
Proof.
  intros sp a t Hsynth Hunique.
  unfold synthesize_all.
  split; [apply NoDup_cons; [intros []|apply NoDup_nil]|].
  split.
  - intros t' [Heq | []]. subst. assumption.
  - intros t' Hsynth'. left. symmetry. apply Hunique. assumption.
Qed.
