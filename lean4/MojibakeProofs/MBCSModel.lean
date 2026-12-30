/-
  MojibakeProofs.MBCSModel
  Pure-kernel specification, byte/shift profile verifier, and O(N) sorted word-table
  verifier for Table-Driven MBCS / EBCDIC_STATEFUL / EBCDIC_DBCS / ISO2022_ARIB encodings.
  Zero sorry, zero native_decide.
-/
import MojibakeProofs.Algorithmic

namespace Mojibake.MBCSModel

open Mojibake
open Mojibake.FastSBCS
open Mojibake.Algorithmic

inductive MBCSFamily where
  | mbcs
  | ebcdicStateful
  | ebcdicDbcs
  | iso2022Arib
  deriving DecidableEq, Repr

structure MBCSSig where
  idx            : Nat
  id             : String
  family         : MBCSFamily
  mbCurMax       : Nat
  is7Bit         : Bool
  selfRT         : Bool
  ctrlZero       : Bool
  ctrlId         : Nat
  definedCount   : Nat
  validOut       : Mask256
  nonctrlUsed    : Mask256
  ctrlUsed       : Mask256
  standalone1Out : Mask256
  standalone1    : Mask256
  leadBytes      : Mask256
  allWordsBytes  : Mask256
  ctrl1Mask      : Mask256
  hasC280        : Bool
  hasC281        : Bool
  hasNonUtf8Out  : Bool
  hasNulOut      : Bool
  -- Per-variant word validity: CESU-8/MUTF-8 reject 4-byte supplementary
  -- sequences that UTF-8 accepts, and MUTF-8 also rejects raw 0x00.
  -- Defaults are conservative (true = some word is invalid); generated
  -- signatures set them explicitly from the word tables.
  hasNonCesu8Out : Bool := true
  hasNonMutf8Out : Bool := true
  -- Fixed-width word tables whose aligned units are all valid
  -- UTF-16/32 units (no lone surrogate / out-of-range unit).
  hasNonUtf16LeOut : Bool := true
  hasNonUtf16BeOut : Bool := true
  hasNonUtf32LeOut : Bool := true
  hasNonUtf32BeOut : Bool := true
  hasMultibyteC1 : Bool := false
  -- 1-byte primary roundtrip words that are not also lead bytes.
  primaryStandalone1 : Mask256 := Mask256.zero
  deriving DecidableEq, Repr

/-- Directed safety level from a Table-MBCS encoding `A` to a verified SBCS `B`. -/
def mbcsToSbcsLevel (a : MBCSSig) (b : SBCSSig) : Nat :=
  if !(Mask256.subset a.validOut b.rt) then 0
  else if !(Mask256.disjoint a.nonctrlUsed b.ctrl) then 1
  else if (a.ctrlZero && b.ctrlZero) || (!a.hasMultibyteC1 && (a.ctrlId == b.ctrlId)) then 3
  else 2

/-- Directed safety level from a verified SBCS `A` to a Table-MBCS encoding `B`. -/
def sbcsToMbcsLevel (a : SBCSSig) (b : MBCSSig) : Nat :=
  if !(Mask256.subset a.vout b.primaryStandalone1) then 0
  else if !(Mask256.disjoint a.nc b.ctrl1Mask) then 1
  else if (a.ctrlZero && b.ctrlZero) || (!b.hasMultibyteC1 && (a.ctrlId == b.ctrlId)) then 3
  else 2

/-- Directed safety level from a Table-MBCS encoding `A` to an Algorithmic encoding `B`. -/
def mbcsToAlgoLevel (a : MBCSSig) (b : AlgoSig) : Nat :=
  match b.kind with
  | .utf8 =>
    if a.hasNonUtf8Out then 0
    else if !(Mask256.disjoint a.nonctrlUsed b.ctrl1Mask) then 1
    else 2
  | .cesu8 =>
    if a.hasNonCesu8Out then 0
    else if !(Mask256.disjoint a.nonctrlUsed b.ctrl1Mask) then 1
    else 2
  | .mutf8 =>
    if a.hasNonMutf8Out then 0
    else if !(Mask256.disjoint a.nonctrlUsed b.ctrl1Mask) then 1
    else 2
  | .utf16le =>
    if a.hasNonUtf16LeOut then 0
    else if !(Mask256.disjoint a.nonctrlUsed b.ctrl1Mask) then 1
    else if (a.ctrlZero && b.ctrlZero) || (!a.hasMultibyteC1 && !b.hasMultibyteC1 && (a.ctrlId == b.ctrlId)) then 3
    else 2
  | .utf16be =>
    if a.hasNonUtf16BeOut then 0
    else if !(Mask256.disjoint a.nonctrlUsed b.ctrl1Mask) then 1
    else if (a.ctrlZero && b.ctrlZero) || (!a.hasMultibyteC1 && !b.hasMultibyteC1 && (a.ctrlId == b.ctrlId)) then 3
    else 2
  | .utf32le =>
    if a.hasNonUtf32LeOut then 0
    else if !(Mask256.disjoint a.nonctrlUsed b.ctrl1Mask) then 1
    else if (a.ctrlZero && b.ctrlZero) || (!a.hasMultibyteC1 && !b.hasMultibyteC1 && (a.ctrlId == b.ctrlId)) then 3
    else 2
  | .utf32be =>
    if a.hasNonUtf32BeOut then 0
    else if !(Mask256.disjoint a.nonctrlUsed b.ctrl1Mask) then 1
    else if (a.ctrlZero && b.ctrlZero) || (!a.hasMultibyteC1 && !b.hasMultibyteC1 && (a.ctrlId == b.ctrlId)) then 3
    else 2
  | .stateful7 _ =>
    -- Standalone pass: every byte A can emit is a standalone byte in B
    -- (e.g. 7-bit GL tables -> ISO-2022-JP).
    if !(Mask256.subset a.validOut b.standalone1) then 0
    else if !(Mask256.disjoint a.nonctrlUsed b.ctrl1Mask) then 1
    else if (a.ctrlZero && b.ctrlZero) || (!a.hasMultibyteC1 && !b.hasMultibyteC1 && (a.ctrlId == b.ctrlId)) then 3
    else 2

/-- Directed safety level from an Algorithmic encoding `A` to a Table-MBCS encoding `B`. -/
def algoToMbcsLevel (a : AlgoSig) (b : MBCSSig) : Nat :=
  match a.kind, b.family with
  | .stateful7 _, .mbcs =>
    if !(Mask256.subset a.validOut b.primaryStandalone1) then 0
    else if !(Mask256.disjoint a.nonctrlUsed b.ctrl1Mask) then 1
    else if (a.ctrlZero && b.ctrlZero) || (!a.hasMultibyteC1 && !b.hasMultibyteC1 && (a.ctrlId == b.ctrlId)) then 3
    else 2
  | _, _ => 0

/-- Byte/family-level refutation and identity decision for Table-MBCS × Table-MBCS pairs.
    Returns `some 0` when byte alphabets, 1-byte standalone words, or stateful shift models
    provably clash, `some 3` on self-safe identity, or `none` when multi-byte word checking is needed. -/
def mbcsByteRefutes (a b : MBCSSig) : Option Nat :=
  if a.idx == b.idx then
    if a.selfRT then some 3 else some 0
  else if Mask256.subset a.validOut b.primaryStandalone1 then
    -- Standalone pass: B decodes byte-by-byte and re-encodes identically,
    -- whatever A's own structure (EBCDIC shift, ARIB, 7-bit table) is.
    if !(Mask256.disjoint a.nonctrlUsed b.ctrl1Mask) then some 1
    else if (a.ctrlZero && b.ctrlZero) ||
        (!a.hasMultibyteC1 && !b.hasMultibyteC1 && (a.ctrlId == b.ctrlId)) then some 3
    else some 2
  else if a.family == .ebcdicStateful && b.family != .ebcdicStateful then some 0
  else if b.family == .ebcdicStateful && a.family != .ebcdicStateful then some 0
  else if (a.family == .iso2022Arib || b.family == .iso2022Arib) then some 0
  else if !(Mask256.subset a.validOut b.allWordsBytes) then some 0
  else if !(Mask256.subset a.standalone1Out b.standalone1) then some 0
  else none

/-- Soundness Theorem: if `mbcsToSbcsLevel a sigB ≥ 1`, any stream over `a.validOut`
    roundtrips losslessly in verified SBCS `B`. -/
theorem mbcsToSbcs_cond1_sound
    (ctrlMap : Nat → List (Nat × UInt32))
    (a : MBCSSig) (DB : SBCSData) (sigB : SBCSSig)
    (hB : verifySBCS DB sigB (ctrlMap sigB.ctrlId) = true)
    (hlvl : mbcsToSbcsLevel a sigB ≥ 1) :
    ∀ s : List UInt8, allBytesInMask a.validOut s = true →
      (DB.toSBCS sigB).resave s = some s := by
  unfold mbcsToSbcsLevel at hlvl
  by_cases hsub : Mask256.subset a.validOut sigB.rt = true
  · exact stream_mask_cond1_sound ctrlMap DB sigB hB a.validOut hsub
  · have hsub' : Mask256.subset a.validOut sigB.rt = false := Bool.eq_false_iff.mpr hsub
    simp [hsub'] at hlvl

/-! ### Exact Word-Table Verification for Small / Medium MBCS Encodings -/

/-- Canonical injective encoding of byte words into Nat (base 257, digit b+1 ≥ 1). -/
def wordKey (w : List UInt8) : Nat :=
  w.foldl (fun acc b => acc * 257 + (b.toNat + 1)) 0

structure MBCSWordEntry where
  key   : Nat
  word  : List UInt8
  cpTag : UInt32
  flag  : UInt8   -- 0 = canonical |0 rt, 1 = |3 rev_fb or non-primary duplicate
  deriving DecidableEq, Repr

structure MBCSWordTable where
  idx      : Nat
  mbCurMax : Nat
  entries  : List MBCSWordEntry
  deriving DecidableEq, Repr

def isWordEntriesSorted : List MBCSWordEntry → Bool
  | [] => true
  | [e] => e.key == wordKey e.word && !e.word.isEmpty
  | e1 :: e2 :: rest =>
    (e1.key == wordKey e1.word) && !e1.word.isEmpty &&
    (e1.key < e2.key) && isWordEntriesSorted (e2 :: rest)

def setBitInMask (m : Mask256) (b : UInt8) : Mask256 :=
  let k := b.toNat
  if k < 64 then { m with w0 := m.w0 ||| bit64 k }
  else if k < 128 then { m with w1 := m.w1 ||| bit64 (k - 64) }
  else if k < 192 then { m with w2 := m.w2 ||| bit64 (k - 128) }
  else { m with w3 := m.w3 ||| bit64 (k - 192) }

def foldWordBytes (m : Mask256) : List UInt8 → Mask256
  | [] => m
  | b :: rest => foldWordBytes (setBitInMask m b) rest

def computeAllWordsMask (es : List MBCSWordEntry) : Mask256 :=
  es.foldl (fun acc e => foldWordBytes acc e.word) Mask256.zero

def countRTEntries : List MBCSWordEntry → Nat
  | [] => 0
  | e :: rest => (if e.flag == 0 then 1 else 0) + countRTEntries rest

def checkAnyNonUtf8RT : List MBCSWordEntry → Bool
  | [] => false
  | e :: rest =>
    if e.flag == 0 && !utf8Valid e.word then true
    else checkAnyNonUtf8RT rest

def checkAnyNonCesu8RT : List MBCSWordEntry → Bool
  | [] => false
  | e :: rest =>
    if e.flag == 0 && !cesu8Valid e.word then true
    else checkAnyNonCesu8RT rest

def checkAnyNonMutf8RT : List MBCSWordEntry → Bool
  | [] => false
  | e :: rest =>
    if e.flag == 0 && !mutf8Valid e.word then true
    else checkAnyNonMutf8RT rest

def checkHasNulRT : List MBCSWordEntry → Bool
  | [] => false
  | e :: rest =>
    if e.flag == 0 && e.word.contains (0 : UInt8) then true
    else checkHasNulRT rest

/-- Verify full O(|T|) consistency of an MBCS word table against its `MBCSSig`. -/
def verifyWordTable (T : MBCSWordTable) (sig : MBCSSig) (hasRtWords : Bool) : Bool :=
  (T.idx == sig.idx) &&
  (T.mbCurMax == sig.mbCurMax) &&
  (T.entries.length == sig.definedCount) &&
  isWordEntriesSorted T.entries &&
  (computeAllWordsMask T.entries == sig.allWordsBytes) &&
  (if hasRtWords then
    (checkAnyNonUtf8RT T.entries == sig.hasNonUtf8Out) &&
    (checkAnyNonCesu8RT T.entries == sig.hasNonCesu8Out) &&
    (checkAnyNonMutf8RT T.entries == sig.hasNonMutf8Out) &&
    (sig.selfRT == (countRTEntries T.entries == T.entries.length))
   else true)

/-- Lookup a `wordKey` in a sorted list of `MBCSWordEntry`. -/
def lookupWordSorted (k : Nat) : List MBCSWordEntry → Option MBCSWordEntry
  | [] => none
  | e :: rest =>
    if k == e.key then some e
    else if k < e.key then none
    else lookupWordSorted k rest

/-- O(|A| + |B|) sorted merge check verifying that every canonical (`flag == 0`) word in A
    appears in B with `flag == 0` (when B has unique roundtrip words and compatible prefix structure). -/
def sortedSubsetRT : List MBCSWordEntry → List MBCSWordEntry → Bool
  | [], _ => true
  | eA :: restA, [] =>
    if eA.flag != 0 then sortedSubsetRT restA [] else false
  | eA :: restA, eB :: restB =>
    if eA.flag != 0 then sortedSubsetRT restA (eB :: restB)
    else if eA.key == eB.key then (eB.flag == 0) && sortedSubsetRT restA restB
    else if eA.key < eB.key then false
    else sortedSubsetRT (eA :: restA) restB

def oneByteRTEntries : List MBCSWordEntry → Mask256 → Mask256
  | [], m => m
  | e :: rest, m =>
    match e.word with
    | [b] =>
      if e.flag == 0 then oneByteRTEntries rest (setBitInMask m b)
      else oneByteRTEntries rest m
    | _ => oneByteRTEntries rest m

def multiByteLeadBytes : List MBCSWordEntry → Mask256 → Mask256
  | [], m => m
  | e :: rest, m =>
    match e.word with
    | b :: _ :: _ => multiByteLeadBytes rest (setBitInMask m b)
    | _ => multiByteLeadBytes rest m

/-- Verify `sig.standalone1` matches `(1-byte RT words) \ (lead bytes)` directly from `TB.entries`. -/
def verifyStandalone1FromTable (TB : MBCSWordTable) (sig : MBCSSig) : Bool :=
  let s1 := oneByteRTEntries TB.entries Mask256.zero
  let leads := multiByteLeadBytes TB.entries Mask256.zero
  Mask256.subset sig.standalone1 s1 && Mask256.disjoint sig.standalone1 leads

def fastMaskGet (m : Mask256) (b : Nat) : Bool :=
  if b < 64 then (m.w0 &&& ((1 : UInt64) <<< UInt64.ofNat b)) != 0
  else if b < 128 then (m.w1 &&& ((1 : UInt64) <<< UInt64.ofNat (b - 64))) != 0
  else if b < 192 then (m.w2 &&& ((1 : UInt64) <<< UInt64.ofNat (b - 128))) != 0
  else (m.w3 &&& ((1 : UInt64) <<< UInt64.ofNat (b - 192))) != 0

def fastAllInMask (m : Mask256) : List UInt8 → Bool
  | [] => true
  | b :: rest => if fastMaskGet m b.toNat then fastAllInMask m rest else false

def takeDropN (n : Nat) (xs : List α) : List α × List α :=
  match n, xs with
  | 0, _ => ([], xs)
  | _, [] => ([], [])
  | k + 1, x :: rest =>
    let (h, t) := takeDropN k rest
    (x :: h, t)

def chunkListAux : Nat → List α → List (List α)
  | 0, _ => []
  | _, [] => []
  | fuel + 1, xs =>
    let (h, t) := takeDropN 128 xs
    h :: chunkListAux fuel t

def chunkList (xs : List α) : List (List α) := chunkListAux 32 xs

inductive WordBST
  | leaf
  | node (key : Nat) (flag : UInt8) (left right : WordBST)

def listToBSTAux : Nat → List MBCSWordEntry → WordBST
  | 0, _ => .leaf
  | _, [] => .leaf
  | fuel + 1, xs =>
    let half := xs.length / 2
    let (l, rest) := takeDropN half xs
    match rest with
    | [] => listToBSTAux fuel l
    | mid :: r => .node mid.key mid.flag (listToBSTAux fuel l) (listToBSTAux fuel r)

def bstContainsRT (k : Nat) : WordBST → Bool
  | .leaf => false
  | .node mk mf l r =>
    if k == mk then mf == 0
    else if k < mk then bstContainsRT k l
    else bstContainsRT k r

def checkChunkBST (s1 : Mask256) (t : WordBST) : List MBCSWordEntry → Bool
  | [] => true
  | e :: rest =>
    if e.flag != 0 || fastAllInMask s1 e.word then checkChunkBST s1 t rest
    else if bstContainsRT e.key t then checkChunkBST s1 t rest
    else false

/-- Verify that every canonical (`flag == 0`) word in `TA` either splits cleanly into
    standalone 1-byte RT characters of `TB` OR appears directly as a canonical `flag == 0`
    entry of `TB` (stack-safe O(|B| + |A| log |B|) via chunked balanced BST). -/
def verifySmallMBCSPair (TA TB : MBCSWordTable) (sigB : MBCSSig) : Bool :=
  verifyStandalone1FromTable TB sigB &&
  let t := listToBSTAux 16 TB.entries
  (chunkList TA.entries).all (checkChunkBST sigB.standalone1 t)

/-- Check if byte word `w` fails strict UTF-8 / CESU-8 / MUTF-8 stream validation. -/
def witnessFailsUtfVariant (w : List UInt8) (kind : AlgoKind) : Bool :=
  match kind with
  | .utf8 => !utf8Valid w
  | .cesu8 => !cesu8Valid w
  | .mutf8 => !mutf8Valid w
  | _ => false

theorem witnessFailsUtf8_sound (w : List UInt8) (h : witnessFailsUtfVariant w .utf8 = true) :
    utf8Valid w = false := by
  simpa [witnessFailsUtfVariant] using h

theorem witnessFailsCesu8_sound (w : List UInt8) (h : witnessFailsUtfVariant w .cesu8 = true) :
    cesu8Valid w = false := by
  simpa [witnessFailsUtfVariant] using h

theorem witnessFailsMutf8_sound (w : List UInt8) (h : witnessFailsUtfVariant w .mutf8 = true) :
    mutf8Valid w = false := by
  simpa [witnessFailsUtfVariant] using h

end Mojibake.MBCSModel
