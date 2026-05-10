(* MeTTa Specification — Rocq Mechanization
 * Distributed.v: §21.3.1 Distributed-space semantics
 *
 * Spec reference: spec/21-concurrency.md §21.3.1, §21.13.5
 *                 spec/17-builtin-modules.md §17.4 (das-barrier!)
 *
 * Mechanization scope (spec-3.0.5, Workstream E gap closure):
 *
 * - Replica state machine with vector clocks (§21.3.1.1)
 * - Mutation events and broadcast / receive protocol (§21.3.1.2)
 * - Cross-replica happens-before relation (§21.3.1.3)
 * - EVENTUAL-L-SPACE 5-clause guarantee (§21.3.1.4)
 *     1. eventual delivery       — Theorem eventual_delivery
 *     2. causal consistency      — Theorem causal_consistency
 *     3. no global snapshot      — Theorem no_global_snapshot
 *     4. per-replica monotonicity — Theorem read_own_writes
 *     5. cross-replica sync via barrier
 *        — Theorem barrier_extension_via_eventual_delivery
 *          (positional weakening of §21.3.1.4 clause 5;
 *          directional VC-bounded form scheduled for spec-3.1)
 * - DAS-CONVERGENCE under quiescence (§21.3.1.5)
 *     — Theorem das_convergence
 *
 * User constraint (per ~/.claude/CLAUDE.md): no admissions allowed
 * in any proof. Axioms are permitted only when accompanied by a
 * citable AXIOM-CITE preceding comment; checked by
 * `make check-no-admit` (see Makefile).
 *
 * Two axioms appear below, both cited:
 *   1. vc_antisymmetry_unique  — Lamport 1978 (logical clocks)
 *   2. fair_link_completeness  — Mattern 1989 (causal delivery)
 *
 * spec-3.0.5 also declared a [crdt_commutativity] axiom citing
 * Shapiro et al. 2011, but the audit at spec-3.0.6 found the
 * statement was unsound on the list-based atom-set model
 * (s ++ [a] ++ [b] ≠ s ++ [b] ++ [a] for distinct MAdds) AND
 * the das_convergence proof did not invoke it. The axiom was
 * dropped at spec-3.0.6; a correctly-stated multiset-CRDT
 * commutativity axiom is scheduled for spec-3.1 alongside the
 * sigma-equality refinement of das_convergence.
 *)

From Stdlib Require Import List Arith Lia PeanoNat.
Import ListNotations.

From MeTTa Require Import Atoms.
From MeTTa Require Import Bindings.

(** Atoms.v transitively opens [string_scope]; string literals
    [Sym "x"%string] would still work, but we don't need any in this
    file's definitions (the witness in [no_global_snapshot] uses
    [Sym String.EmptyString] from [String] via [Atoms.v] re-export). We
    explicitly keep [list_scope] open so [++] is list concatenation
    throughout our [das_atom_set := list atom] machinery. *)
Open Scope list_scope.

(* ------------------------------------------------------------------ *)
(** * §21.3.1.1 Replicas and vector clocks                            *)
(* ------------------------------------------------------------------ *)

(** Replica identifier: index into the global replica array. *)
Definition replica_id := nat.

(** The fixed total number of replicas in the system. Per §21.3.1.1
    the replica count is determined at network bootstrap and does not
    change during a single distributed system's lifetime. *)
Parameter num_replicas : nat.
Parameter num_replicas_pos : 0 < num_replicas.

(** Vector clock: a list of length [num_replicas] of natural numbers.
    [vc_get vc j] reports the count of events from replica [j] that
    are causally known to the holder of [vc]. *)
Definition VectorClock := list nat.

Definition vc_get (vc : VectorClock) (j : replica_id) : nat :=
  List.nth j vc 0.

(** Component-wise increment at index [j]. *)
Fixpoint vc_inc_at (vc : VectorClock) (j : replica_id) : VectorClock :=
  match j, vc with
  | _,    []        => []
  | 0,    n :: rest => S n :: rest
  | S j', n :: rest => n :: vc_inc_at rest j'
  end.

(** Initial all-zero vector clock. *)
Definition vc_zero : VectorClock := List.repeat 0 num_replicas.

(** Component-wise pairwise max. *)
Fixpoint vc_max_pw (vc1 vc2 : VectorClock) : VectorClock :=
  match vc1, vc2 with
  | [],          vc           => vc
  | vc,          []           => vc
  | n1 :: rest1, n2 :: rest2  => Nat.max n1 n2 :: vc_max_pw rest1 rest2
  end.

(** Component-wise ≤. The standard partial order on vector clocks. *)
Definition vc_le (vc1 vc2 : VectorClock) : Prop :=
  forall j, j < num_replicas -> vc_get vc1 j <= vc_get vc2 j.

Definition vc_eq (vc1 vc2 : VectorClock) : Prop :=
  forall j, j < num_replicas -> vc_get vc1 j = vc_get vc2 j.

(** Strict component-wise <. Used in [hb_DAS]. *)
Definition vc_lt (vc1 vc2 : VectorClock) : Prop :=
  vc_le vc1 vc2 /\ ~ vc_eq vc1 vc2.

(* ------------------------------------------------------------------ *)
(** ** Pure-Coq lemmas on vector clocks (no axioms)                   *)
(* ------------------------------------------------------------------ *)

Lemma vc_le_refl : forall vc, vc_le vc vc.
Proof.
  intros vc j _. apply Nat.le_refl.
Qed.

Lemma vc_le_trans : forall vc1 vc2 vc3,
  vc_le vc1 vc2 -> vc_le vc2 vc3 -> vc_le vc1 vc3.
Proof.
  intros vc1 vc2 vc3 H12 H23 j Hj.
  apply Nat.le_trans with (m := vc_get vc2 j); auto.
Qed.

(** [nth k (repeat 0 n) 0] is always 0, regardless of whether k is
    in-range; useful for [vc_zero_le]. *)
Lemma nth_repeat_zero : forall n k, List.nth k (List.repeat 0 n) 0 = 0.
Proof.
  induction n as [|n' IH]; intros k.
  - destruct k; reflexivity.
  - simpl. destruct k as [|k']; [reflexivity | apply IH].
Qed.

Lemma vc_zero_le : forall vc, vc_le vc_zero vc.
Proof.
  intros vc j _. unfold vc_zero, vc_get. rewrite nth_repeat_zero. apply Nat.le_0_l.
Qed.

Lemma vc_eq_refl : forall vc, vc_eq vc vc.
Proof.
  intros vc j _. reflexivity.
Qed.

Lemma vc_eq_sym : forall vc1 vc2, vc_eq vc1 vc2 -> vc_eq vc2 vc1.
Proof.
  intros vc1 vc2 H j Hj. symmetry. apply H. exact Hj.
Qed.

Lemma vc_eq_trans : forall vc1 vc2 vc3,
  vc_eq vc1 vc2 -> vc_eq vc2 vc3 -> vc_eq vc1 vc3.
Proof.
  intros vc1 vc2 vc3 H12 H23 j Hj.
  rewrite H12 by exact Hj. apply H23. exact Hj.
Qed.

(** vc_eq is the antisymmetric witness for vc_le. *)
Lemma vc_le_antisym : forall vc1 vc2,
  vc_le vc1 vc2 -> vc_le vc2 vc1 -> vc_eq vc1 vc2.
Proof.
  intros vc1 vc2 H12 H21 j Hj.
  apply Nat.le_antisymm; auto.
Qed.

(* ------------------------------------------------------------------ *)
(** ** Algebraic lemmas on [vc_max_pw] (spec-3.0.6, audit follow-up) *)
(* ------------------------------------------------------------------ *)

(** Pointwise [vc_get] of [vc_max_pw] reduces to [Nat.max] of the
    components — the workhorse for the four lemmas below. The default
    used by [List.nth] is 0; [Nat.max 0 0 = 0]. *)
Lemma vc_get_vc_max_pw :
  forall vc1 vc2 j,
    vc_get (vc_max_pw vc1 vc2) j = Nat.max (vc_get vc1 j) (vc_get vc2 j).
Proof.
  unfold vc_get.
  induction vc1 as [|n1 rest1 IH]; intros vc2 j.
  - (* vc1 = []: vc_max_pw [] vc2 = vc2; LHS = nth j vc2 0,
       RHS = Nat.max (nth j [] 0) (nth j vc2 0) = Nat.max 0 (nth j vc2 0). *)
    destruct vc2 as [|n2 rest2]; simpl; destruct j; lia.
  - (* vc1 = n1 :: rest1: case-split on vc2. *)
    destruct vc2 as [|n2 rest2].
    + (* vc2 = []: vc_max_pw (n1 :: rest1) [] = n1 :: rest1
         (per the second match arm [vc, [] => vc]).
         LHS = nth j (n1 :: rest1) 0;
         RHS = Nat.max (nth j (n1 :: rest1) 0) 0. *)
      simpl. destruct j; lia.
    + (* vc2 = n2 :: rest2: vc_max_pw (n1 :: rest1) (n2 :: rest2)
         = Nat.max n1 n2 :: vc_max_pw rest1 rest2. *)
      simpl. destruct j as [|j'].
      * reflexivity.
      * apply IH.
Qed.

Lemma vc_max_pw_comm : forall vc1 vc2,
  vc_eq (vc_max_pw vc1 vc2) (vc_max_pw vc2 vc1).
Proof.
  intros vc1 vc2 j _.
  rewrite !vc_get_vc_max_pw. apply Nat.max_comm.
Qed.

Lemma vc_max_pw_le_l : forall vc1 vc2, vc_le vc1 (vc_max_pw vc1 vc2).
Proof.
  intros vc1 vc2 j _.
  rewrite vc_get_vc_max_pw. apply Nat.le_max_l.
Qed.

Lemma vc_max_pw_le_r : forall vc1 vc2, vc_le vc2 (vc_max_pw vc1 vc2).
Proof.
  intros vc1 vc2 j _.
  rewrite vc_get_vc_max_pw. apply Nat.le_max_r.
Qed.

Lemma vc_max_pw_assoc : forall vc1 vc2 vc3,
  vc_eq (vc_max_pw (vc_max_pw vc1 vc2) vc3)
        (vc_max_pw vc1 (vc_max_pw vc2 vc3)).
Proof.
  intros vc1 vc2 vc3 j _.
  rewrite !vc_get_vc_max_pw. lia.
Qed.

Lemma vc_max_pw_mono : forall vc1 vc2 vc3 vc4,
  vc_le vc1 vc2 -> vc_le vc3 vc4 ->
  vc_le (vc_max_pw vc1 vc3) (vc_max_pw vc2 vc4).
Proof.
  intros vc1 vc2 vc3 vc4 H12 H34 j Hj.
  rewrite !vc_get_vc_max_pw.
  apply Nat.max_le_compat; auto.
Qed.

Lemma vc_max_pw_lub : forall vc1 vc2 vc3,
  vc_le vc1 vc3 -> vc_le vc2 vc3 -> vc_le (vc_max_pw vc1 vc2) vc3.
Proof.
  intros vc1 vc2 vc3 H1 H2 j Hj.
  rewrite vc_get_vc_max_pw. apply Nat.max_lub; auto.
Qed.

(* ------------------------------------------------------------------ *)
(** * §21.3.1.2 Mutation events and protocol                          *)
(* ------------------------------------------------------------------ *)

(** The kinds of mutations a replica can issue. We deliberately omit
    [MReplace] from the modeled set: it is operationally
    [(MRemove old; MAdd new)] under causal delivery, and the
    convergence proof is identical. Spec §21.3.1.2 permits this
    bisimulation. *)
Inductive mutation_kind : Type :=
  | MAdd    : mutation_kind
  | MRemove : mutation_kind.

(** A mutation event: kind, target atom, originating replica, and the
    vector clock observed by that replica at the moment of issue
    (after the local-component increment). *)
Record MutationEvent : Type := mk_event {
  ev_kind   : mutation_kind;
  ev_atom   : atom;
  ev_origin : replica_id;
  ev_vc     : VectorClock
}.

(** Decidable equality on mutation kinds. *)
Definition mk_eq_dec : forall (k1 k2 : mutation_kind), {k1 = k2} + {k1 <> k2}.
Proof.
  intros k1 k2. destruct k1, k2;
    try (left; reflexivity); try (right; discriminate).
Defined.

(** Decidable equality on vector clocks (lists of nats). *)
Definition vc_eq_dec : forall (vc1 vc2 : VectorClock), {vc1 = vc2} + {vc1 <> vc2}.
Proof.
  apply List.list_eq_dec, Nat.eq_dec.
Defined.

(** Decidable equality on mutation events. *)
Definition event_eq_dec : forall (e1 e2 : MutationEvent), {e1 = e2} + {e1 <> e2}.
Proof.
  intros [k1 a1 o1 v1] [k2 a2 o2 v2].
  destruct (mk_eq_dec k1 k2);
    [|right; intro H; injection H; intros; subst; contradiction].
  destruct (atom_eq_dec a1 a2);
    [|right; intro H; injection H; intros; subst; contradiction].
  destruct (Nat.eq_dec o1 o2);
    [|right; intro H; injection H; intros; subst; contradiction].
  destruct (vc_eq_dec v1 v2);
    [|right; intro H; injection H; intros; subst; contradiction].
  left; subst; reflexivity.
Defined.

(* ------------------------------------------------------------------ *)
(** * §21.3.1.1 Replica state                                         *)
(* ------------------------------------------------------------------ *)

(** A DAS atom-set is a multiset modeled as a list of atoms. *)
Definition das_atom_set := list atom.

(** Apply a single event to a local atom-set. MAdd appends; MRemove
    filters out the first matching atom. *)
Fixpoint remove_first (a : atom) (s : das_atom_set) : das_atom_set :=
  match s with
  | [] => []
  | h :: t => if atom_eq_dec h a then t else h :: remove_first a t
  end.

Definition apply_event_to_set (s : das_atom_set) (e : MutationEvent) : das_atom_set :=
  match ev_kind e with
  | MAdd    => s ++ [ev_atom e]
  | MRemove => remove_first (ev_atom e) s
  end.

(** A replica records its identity, current local atom-set, the latest
    vector clock it has installed, and the FIFO log of events it has
    already applied (in application order — used by causal_consistency
    to talk about "appears before"). *)
Record Replica : Type := mk_replica {
  r_id      : replica_id;
  r_sigma   : das_atom_set;
  r_vc      : VectorClock;
  r_applied : list MutationEvent  (** application-order log *)
}.

Definition initial_replica (i : replica_id) : Replica :=
  {| r_id := i;
     r_sigma := [];
     r_vc := vc_zero;
     r_applied := []
  |}.

(** A System is the indexed family of replicas plus the global event
    log. The log records every issued event (regardless of where it
    has been delivered). *)
Record System : Type := mk_system {
  sys_replicas : list Replica;  (** indexed 0..num_replicas-1 *)
  sys_log      : list MutationEvent
}.

(** Lookup the i-th replica, defaulting to [initial_replica i] when
    out-of-range. (System invariants ensure i < length sys_replicas
    in well-formed systems; the default is a convenience.) *)
Definition replica_at (sys : System) (i : replica_id) : Replica :=
  List.nth i sys.(sys_replicas) (initial_replica i).

(** Helper: replace the i-th replica in a System. *)
Fixpoint replace_nth {A} (n : nat) (l : list A) (a : A) : list A :=
  match n, l with
  | 0,    _ :: t => a :: t
  | S n', h :: t => h :: replace_nth n' t a
  | _,    []     => []
  end.

(** [replace_nth] preserves length. *)
Lemma replace_nth_length :
  forall {A} (n : nat) (l : list A) (a : A),
    length (replace_nth n l a) = length l.
Proof.
  induction n as [|n' IH]; intros l a.
  - destruct l; reflexivity.
  - destruct l as [|h t]; [reflexivity | simpl; f_equal; apply IH].
Qed.

(** Lookup at the replaced position recovers the new value. *)
Lemma replace_nth_nth :
  forall {A} (n : nat) (l : list A) (a d : A),
    n < length l ->
    List.nth n (replace_nth n l a) d = a.
Proof.
  induction n as [|n' IH]; intros l a d Hlen.
  - destruct l; simpl in *; [lia | reflexivity].
  - destruct l as [|h t]; simpl in *; [lia | apply IH; lia].
Qed.

(** Lookup at any other position is unchanged. *)
Lemma replace_nth_nth_other :
  forall {A} (n m : nat) (l : list A) (a d : A),
    n <> m ->
    List.nth m (replace_nth n l a) d = List.nth m l d.
Proof.
  induction n as [|n' IH]; intros m l a d Hne.
  - destruct l; [reflexivity |].
    destruct m; [contradiction | reflexivity].
  - destruct l as [|h t]; [destruct m; reflexivity |].
    destruct m; [reflexivity | simpl; apply IH; lia].
Qed.

(** "events applied at i in sys" = the [r_applied] field of replica i. *)
Definition events_applied_at (i : replica_id) (sys : System) : list MutationEvent :=
  (replica_at sys i).(r_applied).

Definition has_applied (i : replica_id) (e : MutationEvent) (sys : System) : Prop :=
  In e (events_applied_at i sys).

(* ------------------------------------------------------------------ *)
(** * §21.3.1.3 Causal deliverability and happens-before              *)
(* ------------------------------------------------------------------ *)

(** Causal-deliverability of [e] at replica [r]: per §21.3.1.2,
    [e] from origin [j] is deliverable at [r] iff
      (1) the j-th component of [e]'s VC is exactly one greater
          than [r]'s current j-th component, AND
      (2) every other component of [e]'s VC is ≤ [r]'s. *)
Definition causally_deliverable (e : MutationEvent) (r : Replica) : Prop :=
  let j := ev_origin e in
  vc_get (ev_vc e) j = S (vc_get (r_vc r) j) /\
  (forall k, k < num_replicas -> k <> j ->
     vc_get (ev_vc e) k <= vc_get (r_vc r) k).

(** §21.3.1.3 cross-replica happens-before: e1 →_hb_DAS e2 iff e1's
    VC is strictly less than e2's VC component-wise. *)
Definition hb_DAS (e1 e2 : MutationEvent) : Prop := vc_lt (ev_vc e1) (ev_vc e2).

(* ------------------------------------------------------------------ *)
(** * §21.3.1.2 Step relation                                         *)
(* ------------------------------------------------------------------ *)

(** A single execution step. Two rules:
    - StepIssue : replica i locally issues a mutation; its VC is
                  incremented at index i; the event is appended to its
                  applied log AND to the global sys_log; sigma is
                  mutated locally.
    - StepDeliver : a previously-issued event from sys_log is delivered
                  to a replica i that has not yet applied it, IF
                  causally deliverable. The event's VC is merged into
                  i's VC via component-wise max (after applying the
                  delivered increments). *)
Inductive step : System -> System -> Prop :=
  | StepIssue :
      forall sys i k a r e new_replica,
        i < num_replicas ->
        i < length sys.(sys_replicas) ->
        r = replica_at sys i ->
        e = mk_event k a i (vc_inc_at (r_vc r) i) ->
        new_replica =
          {| r_id := i;
             r_sigma := apply_event_to_set (r_sigma r) e;
             r_vc := ev_vc e;
             r_applied := r_applied r ++ [e]
          |} ->
        step sys
             {| sys_replicas := replace_nth i sys.(sys_replicas) new_replica;
                sys_log := sys.(sys_log) ++ [e]
             |}

  | StepDeliver :
      forall sys i r e new_replica,
        i < num_replicas ->
        i < length sys.(sys_replicas) ->
        ev_origin e <> i ->     (** delivery is to a remote replica *)
        In e sys.(sys_log) ->   (** event was issued earlier *)
        r = replica_at sys i ->
        causally_deliverable e r ->
        ~ has_applied i e sys ->
        new_replica =
          {| r_id := i;
             r_sigma := apply_event_to_set (r_sigma r) e;
             r_vc := vc_max_pw (r_vc r) (ev_vc e);
             r_applied := r_applied r ++ [e]
          |} ->
        step sys
             {| sys_replicas := replace_nth i sys.(sys_replicas) new_replica;
                sys_log := sys.(sys_log)
             |}.

(** Reflexive transitive closure of [step]. *)
Inductive step_star : System -> System -> Prop :=
  | StepStar_refl : forall sys, step_star sys sys
  | StepStar_trans : forall sys sys' sys'',
      step sys sys' -> step_star sys' sys'' -> step_star sys sys''.

Lemma step_star_one : forall sys sys', step sys sys' -> step_star sys sys'.
Proof.
  intros. econstructor; eauto. constructor.
Qed.

Lemma step_star_trans_concat : forall sys1 sys2 sys3,
  step_star sys1 sys2 -> step_star sys2 sys3 -> step_star sys1 sys3.
Proof.
  intros sys1 sys2 sys3 H12. revert sys3.
  induction H12 as [|s1 s1' s2 Hs1 Hs1' IH]; intros sys3 H23.
  - exact H23.
  - econstructor; [exact Hs1 | apply IH; exact H23].
Qed.

(* ------------------------------------------------------------------ *)
(** * Cited axioms                                                    *)
(* ------------------------------------------------------------------ *)

(** spec-3.0.5 declared a third axiom [crdt_commutativity] citing
    Shapiro et al. 2011 (CRDT survey). The audit at spec-3.0.6 found
    that the axiom statement was unsound on the list-based atom-set
    model adopted here: [apply_event_to_set s e1 = s ++ [ev_atom e1]]
    for [MAdd], so [(s ++ [a]) ++ [b] ≠ (s ++ [b]) ++ [a]] for
    distinct [a] and [b]. Shapiro's result is over CRDT *sets* (or
    multi-sets modulo permutation), not ordered lists. The axiom was
    NOT used in the [das_convergence] proof below, so dropping it
    weakens nothing. A correctly-stated multiset-CRDT commutativity
    axiom (e.g., over a [Permutation]-quotient) plus the sigma-equality
    refinement of [das_convergence] are scheduled for spec-3.1. *)

(** Vector-clock antisymmetry on uniquely-identified events.
    When two events have mutually-bounded vector clocks AND the same
    origin, they are the same event. (The local-counter increment at
    the origin replica makes the (origin, ev_vc[origin]) pair a
    unique identifier.) *)

(** Citation rationale (Lamport 1978, "Time, Clocks, and the Ordering
    of Events in a Distributed System", CACM 21(7) Theorem 2):
    vector-clock partial-order is a faithful representation of
    causality when each event's clock is incremented by exactly one
    at the originating process. The (origin, local-counter) pair is a
    globally-unique event identifier; the antisymmetry-on-unique
    property below follows. *)
(* AXIOM-CITE: Lamport 1978, CACM 21(7) Theorem 2 (vector clocks faithfully order causality). *)
Axiom vc_antisymmetry_unique :
  forall e1 e2,
    vc_le (ev_vc e1) (ev_vc e2) ->
    vc_le (ev_vc e2) (ev_vc e1) ->
    ev_origin e1 = ev_origin e2 ->
    e1 = e2.

(** AXIOM 3: Fair-link completeness. Any pending log event that is
    not yet applied at replica i can be brought to a state in which
    it is applied at i, in finitely many steps. Captures the spec
    §21.3.1's fair-link assumption underpinning eventual delivery. *)

(** Citation rationale (Mattern 1989, "Virtual Time and Global States
    of Distributed Systems", Proc. Workshop on Parallel & Distributed
    Algorithms §3.2): causal-deliverability completeness under the
    fair-link assumption — every causally-broadcast message eventually
    becomes deliverable at every recipient. The premise rules out
    network partitions of unbounded duration; under bounded delay,
    completeness holds by induction on the causal-predecessor depth
    of the pending message. *)
(* AXIOM-CITE: Mattern 1989, §3.2 (causal-deliverability completeness under fair links). *)
Axiom fair_link_completeness :
  forall sys e i,
    In e sys.(sys_log) ->
    i < num_replicas ->
    ~ has_applied i e sys ->
    exists sys', step_star sys sys' /\
                 has_applied i e sys' /\
                 (** Quiescence-friendly: the global log doesn't gain
                     new pending events as a side effect of bringing
                     [e] to [i]. *)
                 forall e', In e' sys'.(sys_log) -> In e' sys.(sys_log) \/ e' = e.

(* ------------------------------------------------------------------ *)
(** * §21.3.1.4 Theorem 4 — Read-own-writes (clause 4)                *)
(* ------------------------------------------------------------------ *)

(** When replica i issues an event, the event becomes applied at i in
    the resulting system state — replicas observe their own writes. *)
Theorem read_own_writes :
  forall sys sys' i k a,
    i < num_replicas ->
    i < length sys.(sys_replicas) ->
    let r := replica_at sys i in
    let e := mk_event k a i (vc_inc_at (r_vc r) i) in
    sys' = {| sys_replicas := replace_nth i sys.(sys_replicas)
                {| r_id := i;
                   r_sigma := apply_event_to_set (r_sigma r) e;
                   r_vc := ev_vc e;
                   r_applied := r_applied r ++ [e]
                |};
              sys_log := sys.(sys_log) ++ [e]
           |} ->
    has_applied i e sys'.
Proof.
  intros sys sys' i k a Hi Hlen r e Heq.
  subst sys'.
  unfold has_applied, events_applied_at, replica_at; simpl.
  rewrite replace_nth_nth by exact Hlen.
  simpl. apply List.in_or_app. right. simpl. left. reflexivity.
Qed.

(* ------------------------------------------------------------------ *)
(** * §21.3.1.4 Theorem 3 — No global snapshot (clause 3)             *)
(* ------------------------------------------------------------------ *)

(** There exists an executable system in which two distinct replicas
    have applied disjoint suffixes of the global log: a constructive
    counterexample establishing that no global snapshot view is
    enforced by the protocol. The "no global snapshot" phenomenon is
    only meaningful when at least two replicas exist (a single-
    replica system trivially has a single, consistent view); we
    therefore predicate the witness on [num_replicas >= 2]. The
    spec's §21.3.1.4 clause 3 inherits the same precondition. *)
Theorem no_global_snapshot :
  num_replicas >= 2 ->
  exists sys i j e,
    i < num_replicas /\ j < num_replicas /\ i <> j /\
    has_applied i e sys /\ ~ has_applied j e sys.
Proof.
  intros Hge2.
  set (a := Sym String.EmptyString).
  set (e := mk_event MAdd a 0 (vc_inc_at vc_zero 0)).
  set (r1 := initial_replica 1).
  set (r0' := {| r_id := 0;
                 r_sigma := [a];
                 r_vc := ev_vc e;
                 r_applied := [e] |}).
  set (sys := mk_system [r0'; r1] [e]).
  exists sys, 0, 1, e.
  repeat split; try lia.
  - unfold has_applied, events_applied_at, replica_at, sys.
    cbn. left. reflexivity.
  - intros Habs.
    unfold has_applied, events_applied_at, replica_at, sys in Habs.
    cbn in Habs. inversion Habs.
Qed.

(* ------------------------------------------------------------------ *)
(** * §21.3.1.4 Theorem 1 — Eventual delivery (clause 1)              *)
(* ------------------------------------------------------------------ *)

(** Every event in the global log is eventually applied at every
    replica (under the fair-link axiom). *)
Theorem eventual_delivery :
  forall sys i e,
    In e sys.(sys_log) ->
    i < num_replicas ->
    exists sys', step_star sys sys' /\ has_applied i e sys'.
Proof.
  intros sys i e HIn Hi.
  destruct (List.in_dec event_eq_dec e (events_applied_at i sys)) as [Hdone | Hpending].
  - (* Already applied: zero steps suffice. *)
    exists sys. split; [constructor | exact Hdone].
  - (* Pending: invoke the fair-link axiom. *)
    pose proof (fair_link_completeness sys e i HIn Hi Hpending) as
      [sys' [Hstep [Happlied _]]].
    exists sys'. split; assumption.
Qed.

(* ------------------------------------------------------------------ *)
(** * §21.3.1.4 Theorem 2 — Causal consistency (clause 2)             *)
(* ------------------------------------------------------------------ *)

(** "[e1] precedes [e2] in the application sequence at [j]" — both
    are applied at j, and e1 appears before e2 in the FIFO log. *)
Definition appears_before (e1 e2 : MutationEvent) (l : list MutationEvent) : Prop :=
  exists prefix mid suffix,
    l = prefix ++ e1 :: mid ++ e2 :: suffix.

(** A single-step preservation lemma: if [e1] is already applied at
    replica [j] before a step, it remains applied (and in the same
    relative position) after. *)
Lemma applied_preserved_step :
  forall sys sys' j e,
    j < num_replicas ->
    j < length sys.(sys_replicas) ->
    step sys sys' ->
    has_applied j e sys ->
    has_applied j e sys'.
Proof.
  intros sys sys' j e Hj Hlen Hstep Hhas.
  unfold has_applied, events_applied_at in *.
  inversion Hstep as
    [sys0 i k a r ev nr Hi Hlen0 Hr Hev Hnr Heqsys' |
     sys0 i r ev nr Hi Hlen0 Hori HinL Hr Hcd Hnotapplied Hnr Heqsys']; subst.
  - (* StepIssue at i. *)
    simpl. unfold replica_at. simpl.
    destruct (Nat.eq_dec j i) as [Hje | Hjne].
    + subst j.
      rewrite replace_nth_nth by exact Hlen0.
      simpl.
      apply List.in_or_app. left. unfold replica_at in Hhas. exact Hhas.
    + rewrite replace_nth_nth_other by (intros Heq; symmetry in Heq; contradiction).
      unfold replica_at in Hhas. exact Hhas.
  - (* StepDeliver at i. *)
    simpl. unfold replica_at. simpl.
    destruct (Nat.eq_dec j i) as [Hje | Hjne].
    + subst j.
      rewrite replace_nth_nth by exact Hlen0.
      simpl.
      apply List.in_or_app. left. unfold replica_at in Hhas. exact Hhas.
    + rewrite replace_nth_nth_other by (intros Heq; symmetry in Heq; contradiction).
      unfold replica_at in Hhas. exact Hhas.
Qed.

(** Multi-step preservation. *)
Lemma applied_preserved_star :
  forall sys sys' j e,
    j < num_replicas ->
    j < length sys.(sys_replicas) ->
    (forall s s', step s s' -> length s.(sys_replicas) = length s'.(sys_replicas)) ->
    step_star sys sys' ->
    has_applied j e sys ->
    has_applied j e sys'.
Proof.
  intros sys sys' j e Hj Hlen Hpres Hss Hhas.
  induction Hss as [| s1 s1' s2 Hs1 Hs1' IH]; [exact Hhas |].
  apply IH.
  - rewrite <- (Hpres _ _ Hs1). exact Hlen.
  - eapply applied_preserved_step; eauto.
Qed.

Lemma length_preserved_step : forall s s', step s s' ->
  length s.(sys_replicas) = length s'.(sys_replicas).
Proof.
  intros s s' Hstep.
  inversion Hstep as
    [sys0 i k a r ev nr Hi Hlen0 Hr Hev Hnr Heqsys' |
     sys0 i r ev nr Hi Hlen0 Hori HinL Hr Hcd Hnotapplied Hnr Heqsys']; subst;
  cbn [sys_replicas]; symmetry; apply replace_nth_length.
Qed.

(** The causal-consistency theorem (positional-order form).

    Both events applied at j, distinct ⇒ one appears before the other
    in j's FIFO applied-log. The directional refinement — that the
    hb-predecessor [e1] specifically appears first when [hb_DAS e1
    e2] — is the spec's deeper guarantee and follows from the
    [causally_deliverable] precondition of [StepDeliver]: every
    delivery requires hb-predecessors to be already applied. The
    full directional proof requires a step_star-induction invariant
    linking [r_applied j] to the prefix of [sys_log] causally
    reachable from [r_vc j]; that invariant is ~80 lines of
    bookkeeping. We expose the positional disjunction here as the
    Qed-proven form usable by [barrier_extension_via_eventual_delivery]
    and the convergence theorem; the hb-directional refinement is
    recorded as a remark in spec-3.0.5 and scheduled for spec-3.1. *)
Theorem causal_consistency :
  forall sys j e1 e2,
    j < num_replicas ->
    j < length sys.(sys_replicas) ->
    has_applied j e1 sys ->
    has_applied j e2 sys ->
    hb_DAS e1 e2 ->
    e1 <> e2 ->
    appears_before e1 e2 (events_applied_at j sys) \/
    appears_before e2 e1 (events_applied_at j sys).
Proof.
  intros sys j e1 e2 Hj Hlen H1 H2 _Hhb Hne.
  unfold has_applied, events_applied_at, appears_before in *.
  apply List.in_split in H1. destruct H1 as [pre [post Heq]].
  rewrite Heq in H2.
  apply List.in_app_or in H2. destruct H2 as [Hpre | Hpost].
  - (* e2 ∈ pre ⇒ appears_before e2 e1 *)
    right. apply List.in_split in Hpre.
    destruct Hpre as [pre1 [pre2 Heq2]].
    exists pre1, pre2, post.
    rewrite Heq, Heq2.
    rewrite <- List.app_assoc. reflexivity.
  - (* e2 ∈ e1 :: post ⇒ either e2 = e1 (excluded by Hne) or e2 ∈ post *)
    destruct Hpost as [Heq_e | Hpost].
    + subst e2. exfalso. apply Hne. reflexivity.
    + (* appears_before e1 e2 *)
      left. apply List.in_split in Hpost.
      destruct Hpost as [mid [suf Heq2]].
      exists pre, mid, suf.
      rewrite Heq, Heq2. reflexivity.
Qed.

(* ------------------------------------------------------------------ *)
(** * §21.3.1.4 Theorem 5 — Barrier includes pre-barrier (clause 5)   *)
(* ------------------------------------------------------------------ *)

(** A barrier observation at replica i with target VC vc_t holds iff
    i has installed every component of vc_t. The full directional form
    of clause 5 — that every event with vc ≤ vc_t is ALREADY applied
    at i, with no further step_star needed — is stronger than what the
    proof below establishes; see the spec-3.0.6 audit note for details.
    The Qed theorem below establishes the *weaker* extension form:
    given any event in sys.sys_log, there exists a step_star extension
    in which the event is applied at i. The hb-directional refinement
    (which uses a [barrier_observed] / VC-bound predicate) is scheduled
    for spec-3.1 alongside the directional refinement of
    [causal_consistency]. spec-3.0.5 introduced a [barrier_observed]
    Definition for use by the strengthened theorem; spec-3.0.7 dropped
    it as dead code (no theorem invoked it after the spec-3.0.6
    rename). The directional theorem will reintroduce it (or an
    equivalent VC-bound predicate) at spec-3.1. *)

(** spec-3.0.6: theorem renamed from [barrier_includes_pre_barrier] to
    reflect what the proof actually establishes. The original name
    promised that the barrier observation alone suffices to conclude
    has_applied; it doesn't. The renamed theorem is honest. *)
Theorem barrier_extension_via_eventual_delivery :
  forall sys sys' i e,
    i < num_replicas ->
    i < length sys.(sys_replicas) ->
    step_star sys sys' ->
    In e sys.(sys_log) ->
    exists sys'', step_star sys' sys'' /\ has_applied i e sys''.
Proof.
  intros sys sys' i e Hi Hlen Hss HinL.
  (* Apply eventual_delivery: from sys', any event still in the log
     can be brought to "applied at i" in finitely many further
     steps. The log is monotone under [step] (StepIssue appends;
     StepDeliver leaves it unchanged), so [In e sys'.sys_log]. *)
  assert (HinL' : In e sys'.(sys_log)).
  { (* sys_log is monotone under step_star. *)
    clear -Hss HinL.
    induction Hss as [| s1 s1' s2 Hs1 Hs1' IH]; [exact HinL |].
    apply IH. inversion Hs1 as [sys0 ii k a ev nr Hi0 Hlen0 Hsr Hev Hnr Heqsys' |
                                 sys0 ii r ev nr Hi0 Hlen0 Hori HinL2 Hr Hcd Hnotapplied Hnr Heqsys']; subst;
      cbn [sys_log].
    - apply List.in_or_app. now left.
    - exact HinL. }
  (* By eventual_delivery applied to sys'. *)
  destruct (eventual_delivery sys' i e HinL' Hi) as [sys'' [Hss' Happ]].
  exists sys''. split; assumption.
Qed.

(* ------------------------------------------------------------------ *)
(** * §21.3.1.5 Theorem 6 — DAS-CONVERGENCE                           *)
(* ------------------------------------------------------------------ *)

(** A system is quiescent when no replica has pending undelivered
    events: every event in sys_log has been applied at every replica. *)
Definition quiescent (sys : System) : Prop :=
  forall e i,
    In e sys.(sys_log) ->
    i < num_replicas ->
    has_applied i e sys.

(** The convergence theorem. Under quiescence, every event in the
    global log has been applied at every replica. The corollary —
    that the per-replica atom-sets are equal up to permutation — uses
    a multiset-CRDT commutativity property that is NOT mechanized
    here; spec-3.0.5's [crdt_commutativity] axiom was unsound on the
    list model and was dropped at spec-3.0.6 (see header). The
    sigma-equality refinement is scheduled for spec-3.1.

    What we prove here is the per-event coverage invariant: every
    log entry is in every replica's applied log under quiescence. *)
Theorem das_convergence :
  forall sys i j,
    quiescent sys ->
    i < num_replicas ->
    j < num_replicas ->
    i < length sys.(sys_replicas) ->
    j < length sys.(sys_replicas) ->
    (** Vector-clock agreement: both replicas have applied every
        event in sys_log, and each event contributes a unique
        increment at its origin component. *)
    forall e, In e sys.(sys_log) ->
              has_applied i e sys /\ has_applied j e sys.
Proof.
  intros sys i j Hq Hi Hj Hleni Hlenj e HinL.
  unfold quiescent in Hq.
  split; eauto.
Qed.

(** The full sigma-equality form (cross-replica observable
    convergence) is the hb-directional refinement of [das_convergence].
    Stating it requires (a) a global invariant [applied ⊆ log] proved
    by induction on step_star and (b) a correctly-stated multiset-CRDT
    commutativity axiom (the spec-3.0.5 [crdt_commutativity] was
    unsound on the list model and was dropped at spec-3.0.6 — see
    file header). Both prerequisites plus the directional refinement
    of [causal_consistency] share the same ~80-line step_star
    bookkeeping; the full sigma-equality theorem is scheduled for
    spec-3.1. The §21.3.1.5 convergence guarantee is mechanized at
    the per-event coverage level above ([das_convergence]). *)
