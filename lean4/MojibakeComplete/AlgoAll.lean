/- All 20 algorithmic encodings (7 UTF + 13 STATEFUL_7BIT) and pairwise theorems against SBCS/Algo. -/
import MojibakeProofs.Algorithmic
import MojibakeComplete.SBCSAll

set_option maxRecDepth 8192

open Mojibake.FastSBCS
open Mojibake.Algorithmic

namespace MojibakeComplete.AlgoAll

def algoSig_1190 : AlgoSig where
  idx := 1190
  id := "std:cp50220"
  kind := .stateful7 true
  is7Bit := true
  selfRT := false
  ctrlZero := false
  ctrlId := 16
  hasMultibyteC1 := false
  validOut := ⟨0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  nonctrlUsed := ⟨0xFFFFFFFF08000000, 0x7FFFFFFFFFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  ctrlUsed := ⟨0x00000000FFFFFFFF, 0x8000000000000000, 0x0000000000000000, 0x0000000000000000⟩
  standalone1 := ⟨0xFFFFFFFFF7FFFFFF, 0xFFFFFFFFFFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  leadBytes := ⟨0x0000000008000000, 0x0000000000000000, 0x0000000000000000, 0x0000000000000000⟩
  ctrl1Mask := ⟨0x00000000FFFFFFFF, 0x8000000000000000, 0x0000000000000000, 0x0000000000000000⟩

def algoSig_1191 : AlgoSig where
  idx := 1191
  id := "std:cp50221"
  kind := .stateful7 false
  is7Bit := true
  selfRT := true
  ctrlZero := false
  ctrlId := 16
  hasMultibyteC1 := false
  validOut := ⟨0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  nonctrlUsed := ⟨0xFFFFFFFF08000000, 0x7FFFFFFFFFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  ctrlUsed := ⟨0x00000000FFFFFFFF, 0x8000000000000000, 0x0000000000000000, 0x0000000000000000⟩
  standalone1 := ⟨0xFFFFFFFFF7FFFFFF, 0xFFFFFFFFFFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  leadBytes := ⟨0x0000000008000000, 0x0000000000000000, 0x0000000000000000, 0x0000000000000000⟩
  ctrl1Mask := ⟨0x00000000FFFFFFFF, 0x8000000000000000, 0x0000000000000000, 0x0000000000000000⟩

def algoSig_1192 : AlgoSig where
  idx := 1192
  id := "std:cp50222"
  kind := .stateful7 false
  is7Bit := true
  selfRT := true
  ctrlZero := false
  ctrlId := 16
  hasMultibyteC1 := false
  validOut := ⟨0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  nonctrlUsed := ⟨0xFFFFFFFF0800C000, 0x7FFFFFFFFFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  ctrlUsed := ⟨0x00000000FFFFFFFF, 0x8000000000000000, 0x0000000000000000, 0x0000000000000000⟩
  standalone1 := ⟨0xFFFFFFFFF7FF3FFF, 0xFFFFFFFFFFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  leadBytes := ⟨0x000000000800C000, 0x0000000000000000, 0x0000000000000000, 0x0000000000000000⟩
  ctrl1Mask := ⟨0x00000000FFFFFFFF, 0x8000000000000000, 0x0000000000000000, 0x0000000000000000⟩

def algoSig_1193 : AlgoSig where
  idx := 1193
  id := "std:hz-gb-2312"
  kind := .stateful7 false
  is7Bit := true
  selfRT := true
  ctrlZero := false
  ctrlId := 16
  hasMultibyteC1 := false
  validOut := ⟨0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  nonctrlUsed := ⟨0xFFFFFFFF00000000, 0x7FFFFFFFFFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  ctrlUsed := ⟨0x00000000FFFFFFFF, 0x8000000000000000, 0x0000000000000000, 0x0000000000000000⟩
  standalone1 := ⟨0xFFFFFFFFFFFFFFFF, 0xBFFFFFFFFFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  leadBytes := ⟨0x0000000000000000, 0x4000000000000000, 0x0000000000000000, 0x0000000000000000⟩
  ctrl1Mask := ⟨0x00000000FFFFFFFF, 0x8000000000000000, 0x0000000000000000, 0x0000000000000000⟩

def algoSig_1194 : AlgoSig where
  idx := 1194
  id := "std:iso-2022-cn"
  kind := .stateful7 false
  is7Bit := true
  selfRT := true
  ctrlZero := false
  ctrlId := 16
  hasMultibyteC1 := false
  validOut := ⟨0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  nonctrlUsed := ⟨0xFFFFFFFF0800C000, 0x7FFFFFFFFFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  ctrlUsed := ⟨0x00000000FFFFFFFF, 0x8000000000000000, 0x0000000000000000, 0x0000000000000000⟩
  standalone1 := ⟨0xFFFFFFFFF7FF3FFF, 0xFFFFFFFFFFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  leadBytes := ⟨0x000000000800C000, 0x0000000000000000, 0x0000000000000000, 0x0000000000000000⟩
  ctrl1Mask := ⟨0x00000000FFFFFFFF, 0x8000000000000000, 0x0000000000000000, 0x0000000000000000⟩

def algoSig_1195 : AlgoSig where
  idx := 1195
  id := "std:iso-2022-jp"
  kind := .stateful7 false
  is7Bit := true
  selfRT := true
  ctrlZero := false
  ctrlId := 16
  hasMultibyteC1 := false
  validOut := ⟨0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  nonctrlUsed := ⟨0xFFFFFFFF08000000, 0x7FFFFFFFFFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  ctrlUsed := ⟨0x00000000FFFFFFFF, 0x8000000000000000, 0x0000000000000000, 0x0000000000000000⟩
  standalone1 := ⟨0xFFFFFFFFF7FFFFFF, 0xFFFFFFFFFFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  leadBytes := ⟨0x0000000008000000, 0x0000000000000000, 0x0000000000000000, 0x0000000000000000⟩
  ctrl1Mask := ⟨0x00000000FFFFFFFF, 0x8000000000000000, 0x0000000000000000, 0x0000000000000000⟩

def algoSig_1196 : AlgoSig where
  idx := 1196
  id := "std:iso-2022-jp-1"
  kind := .stateful7 false
  is7Bit := true
  selfRT := true
  ctrlZero := false
  ctrlId := 16
  hasMultibyteC1 := false
  validOut := ⟨0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  nonctrlUsed := ⟨0xFFFFFFFF08000000, 0x7FFFFFFFFFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  ctrlUsed := ⟨0x00000000FFFFFFFF, 0x8000000000000000, 0x0000000000000000, 0x0000000000000000⟩
  standalone1 := ⟨0xFFFFFFFFF7FFFFFF, 0xFFFFFFFFFFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  leadBytes := ⟨0x0000000008000000, 0x0000000000000000, 0x0000000000000000, 0x0000000000000000⟩
  ctrl1Mask := ⟨0x00000000FFFFFFFF, 0x8000000000000000, 0x0000000000000000, 0x0000000000000000⟩

def algoSig_1197 : AlgoSig where
  idx := 1197
  id := "std:iso-2022-jp-2"
  kind := .stateful7 false
  is7Bit := true
  selfRT := true
  ctrlZero := false
  ctrlId := 16
  hasMultibyteC1 := false
  validOut := ⟨0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  nonctrlUsed := ⟨0xFFFFFFFF08000000, 0x7FFFFFFFFFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  ctrlUsed := ⟨0x00000000FFFFFFFF, 0x8000000000000000, 0x0000000000000000, 0x0000000000000000⟩
  standalone1 := ⟨0xFFFFFFFFF7FF3FFF, 0xFFFFFFFFFFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  leadBytes := ⟨0x000000000800C000, 0x0000000000000000, 0x0000000000000000, 0x0000000000000000⟩
  ctrl1Mask := ⟨0x00000000FFFFFFFF, 0x8000000000000000, 0x0000000000000000, 0x0000000000000000⟩

def algoSig_1198 : AlgoSig where
  idx := 1198
  id := "std:iso-2022-jp-2004"
  kind := .stateful7 false
  is7Bit := true
  selfRT := true
  ctrlZero := false
  ctrlId := 16
  hasMultibyteC1 := false
  validOut := ⟨0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  nonctrlUsed := ⟨0xFFFFFFFF08000000, 0x7FFFFFFFFFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  ctrlUsed := ⟨0x00000000FFFFFFFF, 0x8000000000000000, 0x0000000000000000, 0x0000000000000000⟩
  standalone1 := ⟨0xFFFFFFFFF7FFFFFF, 0xFFFFFFFFFFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  leadBytes := ⟨0x0000000008000000, 0x0000000000000000, 0x0000000000000000, 0x0000000000000000⟩
  ctrl1Mask := ⟨0x00000000FFFFFFFF, 0x8000000000000000, 0x0000000000000000, 0x0000000000000000⟩

def algoSig_1199 : AlgoSig where
  idx := 1199
  id := "std:iso-2022-jp-3"
  kind := .stateful7 false
  is7Bit := true
  selfRT := true
  ctrlZero := false
  ctrlId := 16
  hasMultibyteC1 := false
  validOut := ⟨0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  nonctrlUsed := ⟨0xFFFFFFFF08000000, 0x7FFFFFFFFFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  ctrlUsed := ⟨0x00000000FFFFFFFF, 0x8000000000000000, 0x0000000000000000, 0x0000000000000000⟩
  standalone1 := ⟨0xFFFFFFFFF7FFFFFF, 0xFFFFFFFFFFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  leadBytes := ⟨0x0000000008000000, 0x0000000000000000, 0x0000000000000000, 0x0000000000000000⟩
  ctrl1Mask := ⟨0x00000000FFFFFFFF, 0x8000000000000000, 0x0000000000000000, 0x0000000000000000⟩

def algoSig_1200 : AlgoSig where
  idx := 1200
  id := "std:iso-2022-kr"
  kind := .stateful7 false
  is7Bit := true
  selfRT := true
  ctrlZero := false
  ctrlId := 16
  hasMultibyteC1 := false
  validOut := ⟨0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  nonctrlUsed := ⟨0xFFFFFFFF0800C000, 0x7FFFFFFFFFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  ctrlUsed := ⟨0x00000000FFFFFFFF, 0x8000000000000000, 0x0000000000000000, 0x0000000000000000⟩
  standalone1 := ⟨0xFFFFFFFFF7FF3FFF, 0xFFFFFFFFFFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  leadBytes := ⟨0x000000000800C000, 0x0000000000000000, 0x0000000000000000, 0x0000000000000000⟩
  ctrl1Mask := ⟨0x00000000FFFFFFFF, 0x8000000000000000, 0x0000000000000000, 0x0000000000000000⟩

def algoSig_1201 : AlgoSig where
  idx := 1201
  id := "std:utf-7"
  kind := .stateful7 false
  is7Bit := true
  selfRT := true
  ctrlZero := false
  ctrlId := 16
  hasMultibyteC1 := false
  validOut := ⟨0xFFFFFFFF00002600, 0x3FFFFFFFEFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  nonctrlUsed := ⟨0xFFFFFFFF00000000, 0x3FFFFFFFEFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  ctrlUsed := ⟨0x0000000000002600, 0x0000000000000000, 0x0000000000000000, 0x0000000000000000⟩
  standalone1 := ⟨0xFFFFF7FFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  leadBytes := ⟨0x0000080000000000, 0x0000000000000000, 0x0000000000000000, 0x0000000000000000⟩
  ctrl1Mask := ⟨0x00000000FFFFFFFF, 0x8000000000000000, 0x0000000000000000, 0x0000000000000000⟩

def algoSig_1202 : AlgoSig where
  idx := 1202
  id := "std:utf-7-imap"
  kind := .stateful7 false
  is7Bit := true
  selfRT := true
  ctrlZero := false
  ctrlId := 16
  hasMultibyteC1 := false
  validOut := ⟨0xFFFFFFFF00000000, 0x7FFFFFFFFFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  nonctrlUsed := ⟨0xFFFFFFFF00000000, 0x7FFFFFFFFFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  ctrlUsed := ⟨0x0000000000000000, 0x0000000000000000, 0x0000000000000000, 0x0000000000000000⟩
  standalone1 := ⟨0xFFFFFFBFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  leadBytes := ⟨0x0000004000000000, 0x0000000000000000, 0x0000000000000000, 0x0000000000000000⟩
  ctrl1Mask := ⟨0x00000000FFFFFFFF, 0x8000000000000000, 0x0000000000000000, 0x0000000000000000⟩

def algoSig_1203 : AlgoSig where
  idx := 1203
  id := "std:cesu-8"
  kind := .cesu8
  is7Bit := false
  selfRT := true
  ctrlZero := false
  ctrlId := 16
  hasMultibyteC1 := true
  validOut := ⟨0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0x0000FFFFFFFFFFFC⟩
  nonctrlUsed := ⟨0xFFFFFFFF00000000, 0x7FFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0x0000FFFFFFFFFFFC⟩
  ctrlUsed := ⟨0x00000000FFFFFFFF, 0x8000000000000000, 0x0000000000000000, 0x0000000000000000⟩
  standalone1 := ⟨0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  leadBytes := ⟨0x0000000000000000, 0x0000000000000000, 0x0000000000000000, 0x0000FFFFFFFFFFFC⟩
  ctrl1Mask := ⟨0x00000000FFFFFFFF, 0x8000000000000000, 0x0000000000000000, 0x0000000000000000⟩

def algoSig_1204 : AlgoSig where
  idx := 1204
  id := "std:mutf-8"
  kind := .mutf8
  is7Bit := false
  selfRT := true
  ctrlZero := false
  ctrlId := 76
  hasMultibyteC1 := true
  validOut := ⟨0xFFFFFFFFFFFFFFFE, 0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0x0000FFFFFFFFFFFF⟩
  nonctrlUsed := ⟨0xFFFFFFFF00000000, 0x7FFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0x0000FFFFFFFFFFFF⟩
  ctrlUsed := ⟨0x00000000FFFFFFFE, 0x8000000000000000, 0x0000000000000001, 0x0000000000000001⟩
  standalone1 := ⟨0xFFFFFFFFFFFFFFFE, 0xFFFFFFFFFFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  leadBytes := ⟨0x0000000000000000, 0x0000000000000000, 0x0000000000000000, 0x0000FFFFFFFFFFFF⟩
  ctrl1Mask := ⟨0x00000000FFFFFFFE, 0x8000000000000000, 0x0000000000000000, 0x0000000000000000⟩

def algoSig_1205 : AlgoSig where
  idx := 1205
  id := "std:utf-16be"
  kind := .utf16be
  is7Bit := false
  selfRT := true
  ctrlZero := false
  ctrlId := 0
  hasMultibyteC1 := true
  validOut := ⟨0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF⟩
  nonctrlUsed := ⟨0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF⟩
  ctrlUsed := ⟨0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF⟩
  standalone1 := ⟨0x0000000000000000, 0x0000000000000000, 0x0000000000000000, 0x0000000000000000⟩
  leadBytes := ⟨0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF⟩
  ctrl1Mask := ⟨0x0000000000000000, 0x0000000000000000, 0x0000000000000000, 0x0000000000000000⟩

def algoSig_1206 : AlgoSig where
  idx := 1206
  id := "std:utf-16le"
  kind := .utf16le
  is7Bit := false
  selfRT := true
  ctrlZero := false
  ctrlId := 0
  hasMultibyteC1 := true
  validOut := ⟨0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF⟩
  nonctrlUsed := ⟨0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF⟩
  ctrlUsed := ⟨0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF⟩
  standalone1 := ⟨0x0000000000000000, 0x0000000000000000, 0x0000000000000000, 0x0000000000000000⟩
  leadBytes := ⟨0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF⟩
  ctrl1Mask := ⟨0x0000000000000000, 0x0000000000000000, 0x0000000000000000, 0x0000000000000000⟩

def algoSig_1207 : AlgoSig where
  idx := 1207
  id := "std:utf-32be"
  kind := .utf32be
  is7Bit := false
  selfRT := true
  ctrlZero := false
  ctrlId := 0
  hasMultibyteC1 := true
  validOut := ⟨0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF⟩
  nonctrlUsed := ⟨0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF⟩
  ctrlUsed := ⟨0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF⟩
  standalone1 := ⟨0x0000000000000000, 0x0000000000000000, 0x0000000000000000, 0x0000000000000000⟩
  leadBytes := ⟨0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF⟩
  ctrl1Mask := ⟨0x0000000000000000, 0x0000000000000000, 0x0000000000000000, 0x0000000000000000⟩

def algoSig_1208 : AlgoSig where
  idx := 1208
  id := "std:utf-32le"
  kind := .utf32le
  is7Bit := false
  selfRT := true
  ctrlZero := false
  ctrlId := 0
  hasMultibyteC1 := true
  validOut := ⟨0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF⟩
  nonctrlUsed := ⟨0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF⟩
  ctrlUsed := ⟨0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF⟩
  standalone1 := ⟨0x0000000000000000, 0x0000000000000000, 0x0000000000000000, 0x0000000000000000⟩
  leadBytes := ⟨0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF⟩
  ctrl1Mask := ⟨0x0000000000000000, 0x0000000000000000, 0x0000000000000000, 0x0000000000000000⟩

def algoSig_1209 : AlgoSig where
  idx := 1209
  id := "std:utf-8"
  kind := .utf8
  is7Bit := false
  selfRT := true
  ctrlZero := false
  ctrlId := 16
  hasMultibyteC1 := true
  validOut := ⟨0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0x001FFFFFFFFFFFFC⟩
  nonctrlUsed := ⟨0xFFFFFFFF00000000, 0x7FFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0x001FFFFFFFFFFFFC⟩
  ctrlUsed := ⟨0x00000000FFFFFFFF, 0x8000000000000000, 0x0000000000000000, 0x0000000000000000⟩
  standalone1 := ⟨0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF, 0x0000000000000000, 0x0000000000000000⟩
  leadBytes := ⟨0x0000000000000000, 0x0000000000000000, 0x0000000000000000, 0x001FFFFFFFFFFFFC⟩
  ctrl1Mask := ⟨0x00000000FFFFFFFF, 0x8000000000000000, 0x0000000000000000, 0x0000000000000000⟩

def allAlgoSigs : List AlgoSig := [algoSig_1190, algoSig_1191, algoSig_1192, algoSig_1193, algoSig_1194, algoSig_1195, algoSig_1196, algoSig_1197, algoSig_1198, algoSig_1199, algoSig_1200, algoSig_1201, algoSig_1202, algoSig_1203, algoSig_1204, algoSig_1205, algoSig_1206, algoSig_1207, algoSig_1208, algoSig_1209]
theorem all_algo_count : allAlgoSigs.length = 20 := rfl

def add4 (a b : Nat × Nat × Nat × Nat) : Nat × Nat × Nat × Nat :=
  (a.1 + b.1, a.2.1 + b.2.1, a.2.2.1 + b.2.2.1, a.2.2.2 + b.2.2.2)

def sum4 (xs : List (Nat × Nat × Nat × Nat)) : Nat × Nat × Nat × Nat :=
  xs.foldl add4 (0, 0, 0, 0)

def tallyAlgoAlgo (diag : Bool) (as : List AlgoSig) : Nat × Nat × Nat × Nat :=
  as.foldl (fun acc a =>
    as.foldl (fun (c0, c1, c2, c3) b =>
      if (a.idx == b.idx) != diag then (c0, c1, c2, c3)
      else
        let l := algoToAlgoLevel a b
        if l == 0 then (c0 + 1, c1, c2, c3)
        else if l == 1 then (c0, c1 + 1, c2, c3)
        else if l == 2 then (c0, c1, c2 + 1, c3)
        else (c0, c1, c2, c3 + 1)) acc) (0, 0, 0, 0)

def tallyAlgoToSbcs (as : List AlgoSig) (bs : List SBCSSig) : Nat × Nat × Nat × Nat :=
  as.foldl (fun acc a =>
    bs.foldl (fun (c0, c1, c2, c3) b =>
      let l := algoToSbcsLevel a b
      if l == 0 then (c0 + 1, c1, c2, c3)
      else if l == 1 then (c0, c1 + 1, c2, c3)
      else if l == 2 then (c0, c1, c2 + 1, c3)
      else (c0, c1, c2, c3 + 1)) acc) (0, 0, 0, 0)

def tallySbcsToAlgo (as : List SBCSSig) (bs : List AlgoSig) : Nat × Nat × Nat × Nat :=
  as.foldl (fun acc a =>
    bs.foldl (fun (c0, c1, c2, c3) b =>
      let l := sbcsToAlgoLevel a b
      if l == 0 then (c0 + 1, c1, c2, c3)
      else if l == 1 then (c0, c1 + 1, c2, c3)
      else if l == 2 then (c0, c1, c2 + 1, c3)
      else (c0, c1, c2, c3 + 1)) acc) (0, 0, 0, 0)

theorem algo_to_algo_diag : tallyAlgoAlgo true allAlgoSigs = (1, 0, 0, 19) := rfl
theorem algo_to_algo_off  : tallyAlgoAlgo false allAlgoSigs = (331, 20, 8, 21) := rfl

theorem a2s_01 : tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard01.shardSigs = (412, 308, 0, 0) := rfl
theorem s2a_01 : tallySbcsToAlgo MojibakeComplete.SBCS.SigShard01.shardSigs allAlgoSigs = (720, 0, 0, 0) := rfl
theorem a2s_02 : tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard02.shardSigs = (485, 235, 0, 0) := rfl
theorem s2a_02 : tallySbcsToAlgo MojibakeComplete.SBCS.SigShard02.shardSigs allAlgoSigs = (720, 0, 0, 0) := rfl
theorem a2s_03 : tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard03.shardSigs = (247, 473, 0, 0) := rfl
theorem s2a_03 : tallySbcsToAlgo MojibakeComplete.SBCS.SigShard03.shardSigs allAlgoSigs = (720, 0, 0, 0) := rfl
theorem a2s_04 : tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard04.shardSigs = (187, 533, 0, 0) := rfl
theorem s2a_04 : tallySbcsToAlgo MojibakeComplete.SBCS.SigShard04.shardSigs allAlgoSigs = (720, 0, 0, 0) := rfl
theorem a2s_05 : tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard05.shardSigs = (425, 295, 0, 0) := rfl
theorem s2a_05 : tallySbcsToAlgo MojibakeComplete.SBCS.SigShard05.shardSigs allAlgoSigs = (720, 0, 0, 0) := rfl
theorem a2s_06 : tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard06.shardSigs = (186, 534, 0, 0) := rfl
theorem s2a_06 : tallySbcsToAlgo MojibakeComplete.SBCS.SigShard06.shardSigs allAlgoSigs = (720, 0, 0, 0) := rfl
theorem a2s_07 : tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard07.shardSigs = (552, 146, 10, 12) := rfl
theorem s2a_07 : tallySbcsToAlgo MojibakeComplete.SBCS.SigShard07.shardSigs allAlgoSigs = (622, 3, 70, 25) := rfl
theorem a2s_08 : tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard08.shardSigs = (330, 300, 0, 90) := rfl
theorem s2a_08 : tallySbcsToAlgo MojibakeComplete.SBCS.SigShard08.shardSigs allAlgoSigs = (619, 0, 98, 3) := rfl
theorem a2s_09 : tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard09.shardSigs = (277, 340, 22, 81) := rfl
theorem s2a_09 : tallySbcsToAlgo MojibakeComplete.SBCS.SigShard09.shardSigs allAlgoSigs = (653, 2, 64, 1) := rfl
theorem a2s_10 : tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard10.shardSigs = (335, 295, 51, 39) := rfl
theorem s2a_10 : tallySbcsToAlgo MojibakeComplete.SBCS.SigShard10.shardSigs allAlgoSigs = (720, 0, 0, 0) := rfl
theorem a2s_11 : tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard11.shardSigs = (104, 455, 80, 81) := rfl
theorem s2a_11 : tallySbcsToAlgo MojibakeComplete.SBCS.SigShard11.shardSigs allAlgoSigs = (720, 0, 0, 0) := rfl
theorem a2s_12 : tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard12.shardSigs = (320, 357, 34, 9) := rfl
theorem s2a_12 : tallySbcsToAlgo MojibakeComplete.SBCS.SigShard12.shardSigs allAlgoSigs = (720, 0, 0, 0) := rfl
theorem a2s_13 : tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard13.shardSigs = (276, 356, 67, 21) := rfl
theorem s2a_13 : tallySbcsToAlgo MojibakeComplete.SBCS.SigShard13.shardSigs allAlgoSigs = (720, 0, 0, 0) := rfl
theorem a2s_14 : tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard14.shardSigs = (170, 414, 112, 24) := rfl
theorem s2a_14 : tallySbcsToAlgo MojibakeComplete.SBCS.SigShard14.shardSigs allAlgoSigs = (720, 0, 0, 0) := rfl
theorem a2s_15 : tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard15.shardSigs = (232, 369, 65, 54) := rfl
theorem s2a_15 : tallySbcsToAlgo MojibakeComplete.SBCS.SigShard15.shardSigs allAlgoSigs = (720, 0, 0, 0) := rfl
theorem a2s_16 : tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard16.shardSigs = (155, 436, 96, 33) := rfl
theorem s2a_16 : tallySbcsToAlgo MojibakeComplete.SBCS.SigShard16.shardSigs allAlgoSigs = (720, 0, 0, 0) := rfl
theorem a2s_17 : tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard17.shardSigs = (108, 457, 113, 42) := rfl
theorem s2a_17 : tallySbcsToAlgo MojibakeComplete.SBCS.SigShard17.shardSigs allAlgoSigs = (720, 0, 0, 0) := rfl
theorem a2s_18 : tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard18.shardSigs = (157, 426, 101, 36) := rfl
theorem s2a_18 : tallySbcsToAlgo MojibakeComplete.SBCS.SigShard18.shardSigs allAlgoSigs = (720, 0, 0, 0) := rfl
theorem a2s_19 : tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard19.shardSigs = (114, 448, 152, 6) := rfl
theorem s2a_19 : tallySbcsToAlgo MojibakeComplete.SBCS.SigShard19.shardSigs allAlgoSigs = (720, 0, 0, 0) := rfl
theorem a2s_20 : tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard20.shardSigs = (378, 267, 54, 21) := rfl
theorem s2a_20 : tallySbcsToAlgo MojibakeComplete.SBCS.SigShard20.shardSigs allAlgoSigs = (720, 0, 0, 0) := rfl
theorem a2s_21 : tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard21.shardSigs = (300, 299, 46, 75) := rfl
theorem s2a_21 : tallySbcsToAlgo MojibakeComplete.SBCS.SigShard21.shardSigs allAlgoSigs = (720, 0, 0, 0) := rfl
theorem a2s_22 : tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard22.shardSigs = (110, 448, 84, 78) := rfl
theorem s2a_22 : tallySbcsToAlgo MojibakeComplete.SBCS.SigShard22.shardSigs allAlgoSigs = (720, 0, 0, 0) := rfl
theorem a2s_23 : tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard23.shardSigs = (66, 523, 101, 30) := rfl
theorem s2a_23 : tallySbcsToAlgo MojibakeComplete.SBCS.SigShard23.shardSigs allAlgoSigs = (720, 0, 0, 0) := rfl
theorem a2s_24 : tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard24.shardSigs = (7, 370, 75, 48) := rfl
theorem s2a_24 : tallySbcsToAlgo MojibakeComplete.SBCS.SigShard24.shardSigs allAlgoSigs = (500, 0, 0, 0) := rfl

def algoToSbcsTotal : Nat × Nat × Nat × Nat := sum4 [
  tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard01.shardSigs,
  tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard02.shardSigs,
  tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard03.shardSigs,
  tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard04.shardSigs,
  tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard05.shardSigs,
  tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard06.shardSigs,
  tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard07.shardSigs,
  tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard08.shardSigs,
  tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard09.shardSigs,
  tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard10.shardSigs,
  tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard11.shardSigs,
  tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard12.shardSigs,
  tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard13.shardSigs,
  tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard14.shardSigs,
  tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard15.shardSigs,
  tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard16.shardSigs,
  tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard17.shardSigs,
  tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard18.shardSigs,
  tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard19.shardSigs,
  tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard20.shardSigs,
  tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard21.shardSigs,
  tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard22.shardSigs,
  tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard23.shardSigs,
  tallyAlgoToSbcs allAlgoSigs MojibakeComplete.SBCS.SigShard24.shardSigs
]
def sbcsToAlgoTotal : Nat × Nat × Nat × Nat := sum4 [
  tallySbcsToAlgo MojibakeComplete.SBCS.SigShard01.shardSigs allAlgoSigs,
  tallySbcsToAlgo MojibakeComplete.SBCS.SigShard02.shardSigs allAlgoSigs,
  tallySbcsToAlgo MojibakeComplete.SBCS.SigShard03.shardSigs allAlgoSigs,
  tallySbcsToAlgo MojibakeComplete.SBCS.SigShard04.shardSigs allAlgoSigs,
  tallySbcsToAlgo MojibakeComplete.SBCS.SigShard05.shardSigs allAlgoSigs,
  tallySbcsToAlgo MojibakeComplete.SBCS.SigShard06.shardSigs allAlgoSigs,
  tallySbcsToAlgo MojibakeComplete.SBCS.SigShard07.shardSigs allAlgoSigs,
  tallySbcsToAlgo MojibakeComplete.SBCS.SigShard08.shardSigs allAlgoSigs,
  tallySbcsToAlgo MojibakeComplete.SBCS.SigShard09.shardSigs allAlgoSigs,
  tallySbcsToAlgo MojibakeComplete.SBCS.SigShard10.shardSigs allAlgoSigs,
  tallySbcsToAlgo MojibakeComplete.SBCS.SigShard11.shardSigs allAlgoSigs,
  tallySbcsToAlgo MojibakeComplete.SBCS.SigShard12.shardSigs allAlgoSigs,
  tallySbcsToAlgo MojibakeComplete.SBCS.SigShard13.shardSigs allAlgoSigs,
  tallySbcsToAlgo MojibakeComplete.SBCS.SigShard14.shardSigs allAlgoSigs,
  tallySbcsToAlgo MojibakeComplete.SBCS.SigShard15.shardSigs allAlgoSigs,
  tallySbcsToAlgo MojibakeComplete.SBCS.SigShard16.shardSigs allAlgoSigs,
  tallySbcsToAlgo MojibakeComplete.SBCS.SigShard17.shardSigs allAlgoSigs,
  tallySbcsToAlgo MojibakeComplete.SBCS.SigShard18.shardSigs allAlgoSigs,
  tallySbcsToAlgo MojibakeComplete.SBCS.SigShard19.shardSigs allAlgoSigs,
  tallySbcsToAlgo MojibakeComplete.SBCS.SigShard20.shardSigs allAlgoSigs,
  tallySbcsToAlgo MojibakeComplete.SBCS.SigShard21.shardSigs allAlgoSigs,
  tallySbcsToAlgo MojibakeComplete.SBCS.SigShard22.shardSigs allAlgoSigs,
  tallySbcsToAlgo MojibakeComplete.SBCS.SigShard23.shardSigs allAlgoSigs,
  tallySbcsToAlgo MojibakeComplete.SBCS.SigShard24.shardSigs allAlgoSigs
]

theorem algo_to_sbcs_all : algoToSbcsTotal = (5933, 9084, 1263, 780) := by
  unfold algoToSbcsTotal; rw [a2s_01, a2s_02, a2s_03, a2s_04, a2s_05, a2s_06, a2s_07, a2s_08, a2s_09, a2s_10, a2s_11, a2s_12, a2s_13, a2s_14, a2s_15, a2s_16, a2s_17, a2s_18, a2s_19, a2s_20, a2s_21, a2s_22, a2s_23, a2s_24]; rfl
theorem sbcs_to_algo_all : sbcsToAlgoTotal = (16794, 5, 232, 29) := by
  unfold sbcsToAlgoTotal; rw [s2a_01, s2a_02, s2a_03, s2a_04, s2a_05, s2a_06, s2a_07, s2a_08, s2a_09, s2a_10, s2a_11, s2a_12, s2a_13, s2a_14, s2a_15, s2a_16, s2a_17, s2a_18, s2a_19, s2a_20, s2a_21, s2a_22, s2a_23, s2a_24]; rfl

end MojibakeComplete.AlgoAll
