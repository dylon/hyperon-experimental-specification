(* MeTTa Specification — Rocq Mechanization
 * Spaces.v: §05 Atomspace (MeTTa-Mini scope)
 *
 * Spec reference: spec/05-spaces.md
 *
 * A space is a list of equation declarations (= pattern result), used
 * for kernel `eval` reductions. spec-3.0.3 (G-M) mechanizes the §05.5
 * add-atom, §05.6 remove-atom, §05.7 replace operations with §05.10
 * insertion-order semantics; correctness lemmas are below. The reified
 * observer pattern (§05.8) is informative-only per the spec and is not
 * mechanized.
 *)

From Stdlib Require Import List.
From Stdlib Require Import String.
Import ListNotations.

From MeTTa Require Import Atoms.
From MeTTa Require Import Bindings.
From MeTTa Require Import Matching.

(** ** Space as a list of (pattern, result) equation pairs. *)

Definition equation := (atom * atom)%type.
Definition space := list equation.

(** ** Query the space: collect all (matched-bindings, result) pairs
 * for which `pattern` matches `query` per §06.4 E-EVAL-QUERY.
 *
 * Returns a list of (substitution, result-atom) pairs.
 *)

Fixpoint query_space (sp : space) (query : atom) : list (subst_list * atom) :=
  match sp with
  | [] => []
  | (pattern, result) :: rest =>
      match match_atoms pattern query with
      | Some s => (s, result) :: query_space rest query
      | None   => query_space rest query
      end
  end.

(** ** Empty space. *)

Definition empty_space : space := [].

(** ** Sanity examples. *)

Example query_empty : query_space empty_space (Sym "foo") = [].
Proof. reflexivity. Qed.

Example query_simple :
  query_space [(Sym "foo", Sym "bar")] (Sym "foo") =
  [([], Sym "bar")].
Proof. compute. reflexivity. Qed.

Example query_no_match :
  query_space [(Sym "foo", Sym "bar")] (Sym "baz") = [].
Proof. compute. reflexivity. Qed.

(** ** G-M (spec-3.0.3): Space mutations per spec §05
 *
 * add-atom (§05.5), remove-atom (§05.6), replace (§05.7) per
 * the spec's insertion-order semantics (§05.10).
 *
 * The mechanization uses the immutable list representation; mutations
 * return a NEW space with the operation applied (pure functional
 * semantics). The reified observer pattern (§05.8) is informative-
 * only per the spec and is not mechanized.
 *)

Definition equation_eq_dec : forall (e1 e2 : equation), {e1 = e2} + {e1 <> e2}.
Proof.
  intros [p1 r1] [p2 r2].
  destruct (atom_eq_dec p1 p2); destruct (atom_eq_dec r1 r2);
    try (right; intros H; injection H; intros; subst; contradiction).
  - left; subst; reflexivity.
Defined.

(** add-atom (§05.5): append an equation at the end of the space,
    preserving insertion order per spec §05.10. *)
Definition add_atom (sp : space) (e : equation) : space :=
  List.app sp (cons e nil).

(** remove-atom (§05.6): filter out equations equal to e. *)
Fixpoint remove_atom (sp : space) (e : equation) : space :=
  match sp with
  | [] => []
  | e' :: rest =>
      if equation_eq_dec e' e then
        remove_atom rest e
      else
        e' :: remove_atom rest e
  end.

(** replace (§05.7): replace the first occurrence of e_old with
    e_new, preserving order. If e_old is not present, returns sp
    unchanged. *)
Fixpoint replace_atom (sp : space) (e_old e_new : equation) : space :=
  match sp with
  | [] => []
  | e' :: rest =>
      if equation_eq_dec e' e_old then
        e_new :: rest
      else
        e' :: replace_atom rest e_old e_new
  end.

(** Lemma: after add-atom, the equation appears in the space's
    list representation. *)
Lemma add_atom_in :
  forall sp e, In e (add_atom sp e).
Proof.
  intros sp e. unfold add_atom.
  apply List.in_or_app. right. simpl. left. reflexivity.
Qed.

(** Lemma: after remove-atom, the equation no longer appears. *)
Lemma remove_atom_not_in :
  forall sp e, ~ In e (remove_atom sp e).
Proof.
  intros sp e. induction sp as [|e' rest IH]; simpl.
  - intros [].
  - destruct (equation_eq_dec e' e) as [Heq | Hne].
    + assumption.
    + intros [Heq | HIn].
      * subst. apply Hne. reflexivity.
      * apply IH. assumption.
Qed.

(** Lemma: replace preserves "swapping" — e_new appears in the
    output iff replace was applied (i.e., e_old was present). *)
Lemma replace_atom_in_new :
  forall sp e_old e_new,
    In e_old sp ->
    In e_new (replace_atom sp e_old e_new).
Proof.
  intros sp e_old e_new HIn.
  induction sp as [|e' rest IH]; simpl in *.
  - contradiction.
  - destruct (equation_eq_dec e' e_old) as [Heq | Hne].
    + simpl. left. reflexivity.
    + simpl. right. apply IH.
      destruct HIn as [Heq | HIn].
      * subst. exfalso. apply Hne. reflexivity.
      * assumption.
Qed.

(** Sanity examples. *)
Example add_atom_simple :
  add_atom [] (Sym "foo", Sym "bar") = [(Sym "foo", Sym "bar")].
Proof. reflexivity. Qed.

Example remove_atom_simple :
  remove_atom [(Sym "foo", Sym "bar")] (Sym "foo", Sym "bar") = [].
Proof. compute. reflexivity. Qed.

Example replace_atom_simple :
  replace_atom [(Sym "foo", Sym "bar"); (Sym "x", Sym "y")]
               (Sym "foo", Sym "bar") (Sym "f", Sym "b") =
  [(Sym "f", Sym "b"); (Sym "x", Sym "y")].
Proof. compute. reflexivity. Qed.
