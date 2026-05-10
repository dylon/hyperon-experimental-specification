; Test: (== <a> <b>) returns False (not Error) for cross-type args.
; Spec: §11.6 — `==` is polymorphic; cross-type comparison returns
; False silently. Earlier drafts claimed Error; corrected in spec-2.2.

!(== 1 "1")
!(== 1 foo)
!(== True 1)
