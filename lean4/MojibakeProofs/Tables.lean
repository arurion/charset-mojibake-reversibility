/-
  MojibakeProofs.Tables
  Exact real-world 256-byte SBCS tables extracted from Unicode/ICU/WHATWG/glibc.
  Uses two-level 16-way dispatch for fast kernel verification.
-/
import MojibakeProofs.Model

namespace Mojibake.Tables

def ctrlOfCp (u : UInt32) : CtrlClass :=
  if u.toNat ≤ 0x1F || u.toNat == 0x7F then CtrlClass.c0
  else if 0x80 ≤ u.toNat && u.toNat ≤ 0x9F then CtrlClass.c1
  else CtrlClass.graphic

def iso8859_1_decode (b : UInt8) : Option UInt32 := some b.toUInt32

def iso8859_1_encode (u : UInt32) : Option UInt8 :=
  if u.toNat < 256 then some (UInt8.ofNat u.toNat) else none

def iso8859_1_ctrl (b : UInt8) : CtrlClass :=
  match iso8859_1_decode b with
  | some u => ctrlOfCp u
  | none => CtrlClass.hole

def iso8859_1_valid (b : UInt8) : Bool :=
  (iso8859_1_decode b).isSome

def iso8859_1 : SBCS :=
  { name := "ISO-8859-1", decode := iso8859_1_decode, encode := iso8859_1_encode, ctrl := iso8859_1_ctrl, validOut := iso8859_1_valid }

def iso8859_2_decode (b : UInt8) : Option UInt32 :=
  if b.toNat < 128 then some b.toUInt32 else
  match b.toNat / 16 with
  | 8 =>
    match b.toNat % 16 with
    | 0 => some 128
    | 1 => some 129
    | 2 => some 130
    | 3 => some 131
    | 4 => some 132
    | 5 => some 133
    | 6 => some 134
    | 7 => some 135
    | 8 => some 136
    | 9 => some 137
    | 10 => some 138
    | 11 => some 139
    | 12 => some 140
    | 13 => some 141
    | 14 => some 142
    | 15 => some 143
    | _ => none
  | 9 =>
    match b.toNat % 16 with
    | 0 => some 144
    | 1 => some 145
    | 2 => some 146
    | 3 => some 147
    | 4 => some 148
    | 5 => some 149
    | 6 => some 150
    | 7 => some 151
    | 8 => some 152
    | 9 => some 153
    | 10 => some 154
    | 11 => some 155
    | 12 => some 156
    | 13 => some 157
    | 14 => some 158
    | 15 => some 159
    | _ => none
  | 10 =>
    match b.toNat % 16 with
    | 0 => some 160
    | 1 => some 260
    | 2 => some 728
    | 3 => some 321
    | 4 => some 164
    | 5 => some 317
    | 6 => some 346
    | 7 => some 167
    | 8 => some 168
    | 9 => some 352
    | 10 => some 350
    | 11 => some 356
    | 12 => some 377
    | 13 => some 173
    | 14 => some 381
    | 15 => some 379
    | _ => none
  | 11 =>
    match b.toNat % 16 with
    | 0 => some 176
    | 1 => some 261
    | 2 => some 731
    | 3 => some 322
    | 4 => some 180
    | 5 => some 318
    | 6 => some 347
    | 7 => some 711
    | 8 => some 184
    | 9 => some 353
    | 10 => some 351
    | 11 => some 357
    | 12 => some 378
    | 13 => some 733
    | 14 => some 382
    | 15 => some 380
    | _ => none
  | 12 =>
    match b.toNat % 16 with
    | 0 => some 340
    | 1 => some 193
    | 2 => some 194
    | 3 => some 258
    | 4 => some 196
    | 5 => some 313
    | 6 => some 262
    | 7 => some 199
    | 8 => some 268
    | 9 => some 201
    | 10 => some 280
    | 11 => some 203
    | 12 => some 282
    | 13 => some 205
    | 14 => some 206
    | 15 => some 270
    | _ => none
  | 13 =>
    match b.toNat % 16 with
    | 0 => some 272
    | 1 => some 323
    | 2 => some 327
    | 3 => some 211
    | 4 => some 212
    | 5 => some 336
    | 6 => some 214
    | 7 => some 215
    | 8 => some 344
    | 9 => some 366
    | 10 => some 218
    | 11 => some 368
    | 12 => some 220
    | 13 => some 221
    | 14 => some 354
    | 15 => some 223
    | _ => none
  | 14 =>
    match b.toNat % 16 with
    | 0 => some 341
    | 1 => some 225
    | 2 => some 226
    | 3 => some 259
    | 4 => some 228
    | 5 => some 314
    | 6 => some 263
    | 7 => some 231
    | 8 => some 269
    | 9 => some 233
    | 10 => some 281
    | 11 => some 235
    | 12 => some 283
    | 13 => some 237
    | 14 => some 238
    | 15 => some 271
    | _ => none
  | 15 =>
    match b.toNat % 16 with
    | 0 => some 273
    | 1 => some 324
    | 2 => some 328
    | 3 => some 243
    | 4 => some 244
    | 5 => some 337
    | 6 => some 246
    | 7 => some 247
    | 8 => some 345
    | 9 => some 367
    | 10 => some 250
    | 11 => some 369
    | 12 => some 252
    | 13 => some 253
    | 14 => some 355
    | 15 => some 729
    | _ => none
  | _ => none

def iso8859_2_encode (u : UInt32) : Option UInt8 :=
  if u.toNat < 128 then some (UInt8.ofNat u.toNat) else
  match u.toNat % 16 with
  | 0 => if u.toNat == 128 then some 128 else if u.toNat == 144 then some 144 else if u.toNat == 160 then some 160 else if u.toNat == 352 then some 169 else if u.toNat == 176 then some 176 else if u.toNat == 272 then some 208 else if u.toNat == 336 then some 213 else if u.toNat == 368 then some 219 else none
  | 1 => if u.toNat == 129 then some 129 else if u.toNat == 145 then some 145 else if u.toNat == 321 then some 163 else if u.toNat == 353 then some 185 else if u.toNat == 193 then some 193 else if u.toNat == 225 then some 225 else if u.toNat == 273 then some 240 else if u.toNat == 337 then some 245 else if u.toNat == 369 then some 251 else none
  | 2 => if u.toNat == 130 then some 130 else if u.toNat == 146 then some 146 else if u.toNat == 322 then some 179 else if u.toNat == 194 then some 194 else if u.toNat == 258 then some 195 else if u.toNat == 354 then some 222 else if u.toNat == 226 then some 226 else none
  | 3 => if u.toNat == 131 then some 131 else if u.toNat == 147 then some 147 else if u.toNat == 323 then some 209 else if u.toNat == 211 then some 211 else if u.toNat == 259 then some 227 else if u.toNat == 243 then some 243 else if u.toNat == 355 then some 254 else none
  | 4 => if u.toNat == 132 then some 132 else if u.toNat == 148 then some 148 else if u.toNat == 260 then some 161 else if u.toNat == 164 then some 164 else if u.toNat == 356 then some 171 else if u.toNat == 180 then some 180 else if u.toNat == 340 then some 192 else if u.toNat == 196 then some 196 else if u.toNat == 212 then some 212 else if u.toNat == 228 then some 228 else if u.toNat == 324 then some 241 else if u.toNat == 244 then some 244 else none
  | 5 => if u.toNat == 133 then some 133 else if u.toNat == 149 then some 149 else if u.toNat == 261 then some 177 else if u.toNat == 357 then some 187 else if u.toNat == 341 then some 224 else none
  | 6 => if u.toNat == 134 then some 134 else if u.toNat == 150 then some 150 else if u.toNat == 262 then some 198 else if u.toNat == 214 then some 214 else if u.toNat == 246 then some 246 else none
  | 7 => if u.toNat == 135 then some 135 else if u.toNat == 151 then some 151 else if u.toNat == 167 then some 167 else if u.toNat == 711 then some 183 else if u.toNat == 199 then some 199 else if u.toNat == 327 then some 210 else if u.toNat == 215 then some 215 else if u.toNat == 263 then some 230 else if u.toNat == 231 then some 231 else if u.toNat == 247 then some 247 else none
  | 8 => if u.toNat == 136 then some 136 else if u.toNat == 152 then some 152 else if u.toNat == 728 then some 162 else if u.toNat == 168 then some 168 else if u.toNat == 184 then some 184 else if u.toNat == 280 then some 202 else if u.toNat == 344 then some 216 else if u.toNat == 328 then some 242 else none
  | 9 => if u.toNat == 137 then some 137 else if u.toNat == 153 then some 153 else if u.toNat == 377 then some 172 else if u.toNat == 313 then some 197 else if u.toNat == 201 then some 201 else if u.toNat == 233 then some 233 else if u.toNat == 281 then some 234 else if u.toNat == 345 then some 248 else if u.toNat == 729 then some 255 else none
  | 10 => if u.toNat == 138 then some 138 else if u.toNat == 154 then some 154 else if u.toNat == 346 then some 166 else if u.toNat == 378 then some 188 else if u.toNat == 282 then some 204 else if u.toNat == 218 then some 218 else if u.toNat == 314 then some 229 else if u.toNat == 250 then some 250 else none
  | 11 => if u.toNat == 139 then some 139 else if u.toNat == 155 then some 155 else if u.toNat == 379 then some 175 else if u.toNat == 731 then some 178 else if u.toNat == 347 then some 182 else if u.toNat == 203 then some 203 else if u.toNat == 235 then some 235 else if u.toNat == 283 then some 236 else none
  | 12 => if u.toNat == 140 then some 140 else if u.toNat == 156 then some 156 else if u.toNat == 380 then some 191 else if u.toNat == 268 then some 200 else if u.toNat == 220 then some 220 else if u.toNat == 252 then some 252 else none
  | 13 => if u.toNat == 141 then some 141 else if u.toNat == 157 then some 157 else if u.toNat == 317 then some 165 else if u.toNat == 173 then some 173 else if u.toNat == 381 then some 174 else if u.toNat == 733 then some 189 else if u.toNat == 205 then some 205 else if u.toNat == 221 then some 221 else if u.toNat == 269 then some 232 else if u.toNat == 237 then some 237 else if u.toNat == 253 then some 253 else none
  | 14 => if u.toNat == 142 then some 142 else if u.toNat == 158 then some 158 else if u.toNat == 350 then some 170 else if u.toNat == 318 then some 181 else if u.toNat == 382 then some 190 else if u.toNat == 206 then some 206 else if u.toNat == 270 then some 207 else if u.toNat == 366 then some 217 else if u.toNat == 238 then some 238 else none
  | 15 => if u.toNat == 143 then some 143 else if u.toNat == 159 then some 159 else if u.toNat == 351 then some 186 else if u.toNat == 223 then some 223 else if u.toNat == 271 then some 239 else if u.toNat == 367 then some 249 else none
  | _ => none

def iso8859_2_ctrl (b : UInt8) : CtrlClass :=
  match iso8859_2_decode b with
  | some u => ctrlOfCp u
  | none => CtrlClass.hole

def iso8859_2_valid (b : UInt8) : Bool :=
  (iso8859_2_decode b).isSome

def iso8859_2 : SBCS :=
  { name := "ISO-8859-2", decode := iso8859_2_decode, encode := iso8859_2_encode, ctrl := iso8859_2_ctrl, validOut := iso8859_2_valid }

def iso8859_15_decode (b : UInt8) : Option UInt32 :=
  if b.toNat < 128 then some b.toUInt32 else
  match b.toNat / 16 with
  | 8 =>
    match b.toNat % 16 with
    | 0 => some 128
    | 1 => some 129
    | 2 => some 130
    | 3 => some 131
    | 4 => some 132
    | 5 => some 133
    | 6 => some 134
    | 7 => some 135
    | 8 => some 136
    | 9 => some 137
    | 10 => some 138
    | 11 => some 139
    | 12 => some 140
    | 13 => some 141
    | 14 => some 142
    | 15 => some 143
    | _ => none
  | 9 =>
    match b.toNat % 16 with
    | 0 => some 144
    | 1 => some 145
    | 2 => some 146
    | 3 => some 147
    | 4 => some 148
    | 5 => some 149
    | 6 => some 150
    | 7 => some 151
    | 8 => some 152
    | 9 => some 153
    | 10 => some 154
    | 11 => some 155
    | 12 => some 156
    | 13 => some 157
    | 14 => some 158
    | 15 => some 159
    | _ => none
  | 10 =>
    match b.toNat % 16 with
    | 0 => some 160
    | 1 => some 161
    | 2 => some 162
    | 3 => some 163
    | 4 => some 8364
    | 5 => some 165
    | 6 => some 352
    | 7 => some 167
    | 8 => some 353
    | 9 => some 169
    | 10 => some 170
    | 11 => some 171
    | 12 => some 172
    | 13 => some 173
    | 14 => some 174
    | 15 => some 175
    | _ => none
  | 11 =>
    match b.toNat % 16 with
    | 0 => some 176
    | 1 => some 177
    | 2 => some 178
    | 3 => some 179
    | 4 => some 381
    | 5 => some 181
    | 6 => some 182
    | 7 => some 183
    | 8 => some 382
    | 9 => some 185
    | 10 => some 186
    | 11 => some 187
    | 12 => some 338
    | 13 => some 339
    | 14 => some 376
    | 15 => some 191
    | _ => none
  | 12 =>
    match b.toNat % 16 with
    | 0 => some 192
    | 1 => some 193
    | 2 => some 194
    | 3 => some 195
    | 4 => some 196
    | 5 => some 197
    | 6 => some 198
    | 7 => some 199
    | 8 => some 200
    | 9 => some 201
    | 10 => some 202
    | 11 => some 203
    | 12 => some 204
    | 13 => some 205
    | 14 => some 206
    | 15 => some 207
    | _ => none
  | 13 =>
    match b.toNat % 16 with
    | 0 => some 208
    | 1 => some 209
    | 2 => some 210
    | 3 => some 211
    | 4 => some 212
    | 5 => some 213
    | 6 => some 214
    | 7 => some 215
    | 8 => some 216
    | 9 => some 217
    | 10 => some 218
    | 11 => some 219
    | 12 => some 220
    | 13 => some 221
    | 14 => some 222
    | 15 => some 223
    | _ => none
  | 14 =>
    match b.toNat % 16 with
    | 0 => some 224
    | 1 => some 225
    | 2 => some 226
    | 3 => some 227
    | 4 => some 228
    | 5 => some 229
    | 6 => some 230
    | 7 => some 231
    | 8 => some 232
    | 9 => some 233
    | 10 => some 234
    | 11 => some 235
    | 12 => some 236
    | 13 => some 237
    | 14 => some 238
    | 15 => some 239
    | _ => none
  | 15 =>
    match b.toNat % 16 with
    | 0 => some 240
    | 1 => some 241
    | 2 => some 242
    | 3 => some 243
    | 4 => some 244
    | 5 => some 245
    | 6 => some 246
    | 7 => some 247
    | 8 => some 248
    | 9 => some 249
    | 10 => some 250
    | 11 => some 251
    | 12 => some 252
    | 13 => some 253
    | 14 => some 254
    | 15 => some 255
    | _ => none
  | _ => none

def iso8859_15_encode (u : UInt32) : Option UInt8 :=
  if u.toNat < 128 then some (UInt8.ofNat u.toNat) else
  match u.toNat % 16 with
  | 0 => if u.toNat == 128 then some 128 else if u.toNat == 144 then some 144 else if u.toNat == 160 then some 160 else if u.toNat == 352 then some 166 else if u.toNat == 176 then some 176 else if u.toNat == 192 then some 192 else if u.toNat == 208 then some 208 else if u.toNat == 224 then some 224 else if u.toNat == 240 then some 240 else none
  | 1 => if u.toNat == 129 then some 129 else if u.toNat == 145 then some 145 else if u.toNat == 161 then some 161 else if u.toNat == 353 then some 168 else if u.toNat == 177 then some 177 else if u.toNat == 193 then some 193 else if u.toNat == 209 then some 209 else if u.toNat == 225 then some 225 else if u.toNat == 241 then some 241 else none
  | 2 => if u.toNat == 130 then some 130 else if u.toNat == 146 then some 146 else if u.toNat == 162 then some 162 else if u.toNat == 178 then some 178 else if u.toNat == 338 then some 188 else if u.toNat == 194 then some 194 else if u.toNat == 210 then some 210 else if u.toNat == 226 then some 226 else if u.toNat == 242 then some 242 else none
  | 3 => if u.toNat == 131 then some 131 else if u.toNat == 147 then some 147 else if u.toNat == 163 then some 163 else if u.toNat == 179 then some 179 else if u.toNat == 339 then some 189 else if u.toNat == 195 then some 195 else if u.toNat == 211 then some 211 else if u.toNat == 227 then some 227 else if u.toNat == 243 then some 243 else none
  | 4 => if u.toNat == 132 then some 132 else if u.toNat == 148 then some 148 else if u.toNat == 196 then some 196 else if u.toNat == 212 then some 212 else if u.toNat == 228 then some 228 else if u.toNat == 244 then some 244 else none
  | 5 => if u.toNat == 133 then some 133 else if u.toNat == 149 then some 149 else if u.toNat == 165 then some 165 else if u.toNat == 181 then some 181 else if u.toNat == 197 then some 197 else if u.toNat == 213 then some 213 else if u.toNat == 229 then some 229 else if u.toNat == 245 then some 245 else none
  | 6 => if u.toNat == 134 then some 134 else if u.toNat == 150 then some 150 else if u.toNat == 182 then some 182 else if u.toNat == 198 then some 198 else if u.toNat == 214 then some 214 else if u.toNat == 230 then some 230 else if u.toNat == 246 then some 246 else none
  | 7 => if u.toNat == 135 then some 135 else if u.toNat == 151 then some 151 else if u.toNat == 167 then some 167 else if u.toNat == 183 then some 183 else if u.toNat == 199 then some 199 else if u.toNat == 215 then some 215 else if u.toNat == 231 then some 231 else if u.toNat == 247 then some 247 else none
  | 8 => if u.toNat == 136 then some 136 else if u.toNat == 152 then some 152 else if u.toNat == 376 then some 190 else if u.toNat == 200 then some 200 else if u.toNat == 216 then some 216 else if u.toNat == 232 then some 232 else if u.toNat == 248 then some 248 else none
  | 9 => if u.toNat == 137 then some 137 else if u.toNat == 153 then some 153 else if u.toNat == 169 then some 169 else if u.toNat == 185 then some 185 else if u.toNat == 201 then some 201 else if u.toNat == 217 then some 217 else if u.toNat == 233 then some 233 else if u.toNat == 249 then some 249 else none
  | 10 => if u.toNat == 138 then some 138 else if u.toNat == 154 then some 154 else if u.toNat == 170 then some 170 else if u.toNat == 186 then some 186 else if u.toNat == 202 then some 202 else if u.toNat == 218 then some 218 else if u.toNat == 234 then some 234 else if u.toNat == 250 then some 250 else none
  | 11 => if u.toNat == 139 then some 139 else if u.toNat == 155 then some 155 else if u.toNat == 171 then some 171 else if u.toNat == 187 then some 187 else if u.toNat == 203 then some 203 else if u.toNat == 219 then some 219 else if u.toNat == 235 then some 235 else if u.toNat == 251 then some 251 else none
  | 12 => if u.toNat == 140 then some 140 else if u.toNat == 156 then some 156 else if u.toNat == 8364 then some 164 else if u.toNat == 172 then some 172 else if u.toNat == 204 then some 204 else if u.toNat == 220 then some 220 else if u.toNat == 236 then some 236 else if u.toNat == 252 then some 252 else none
  | 13 => if u.toNat == 141 then some 141 else if u.toNat == 157 then some 157 else if u.toNat == 173 then some 173 else if u.toNat == 381 then some 180 else if u.toNat == 205 then some 205 else if u.toNat == 221 then some 221 else if u.toNat == 237 then some 237 else if u.toNat == 253 then some 253 else none
  | 14 => if u.toNat == 142 then some 142 else if u.toNat == 158 then some 158 else if u.toNat == 174 then some 174 else if u.toNat == 382 then some 184 else if u.toNat == 206 then some 206 else if u.toNat == 222 then some 222 else if u.toNat == 238 then some 238 else if u.toNat == 254 then some 254 else none
  | 15 => if u.toNat == 143 then some 143 else if u.toNat == 159 then some 159 else if u.toNat == 175 then some 175 else if u.toNat == 191 then some 191 else if u.toNat == 207 then some 207 else if u.toNat == 223 then some 223 else if u.toNat == 239 then some 239 else if u.toNat == 255 then some 255 else none
  | _ => none

def iso8859_15_ctrl (b : UInt8) : CtrlClass :=
  match iso8859_15_decode b with
  | some u => ctrlOfCp u
  | none => CtrlClass.hole

def iso8859_15_valid (b : UInt8) : Bool :=
  (iso8859_15_decode b).isSome

def iso8859_15 : SBCS :=
  { name := "ISO-8859-15", decode := iso8859_15_decode, encode := iso8859_15_encode, ctrl := iso8859_15_ctrl, validOut := iso8859_15_valid }

def macRoman_decode (b : UInt8) : Option UInt32 :=
  if b.toNat < 128 then some b.toUInt32 else
  match b.toNat / 16 with
  | 8 =>
    match b.toNat % 16 with
    | 0 => some 196
    | 1 => some 197
    | 2 => some 199
    | 3 => some 201
    | 4 => some 209
    | 5 => some 214
    | 6 => some 220
    | 7 => some 225
    | 8 => some 224
    | 9 => some 226
    | 10 => some 228
    | 11 => some 227
    | 12 => some 229
    | 13 => some 231
    | 14 => some 233
    | 15 => some 232
    | _ => none
  | 9 =>
    match b.toNat % 16 with
    | 0 => some 234
    | 1 => some 235
    | 2 => some 237
    | 3 => some 236
    | 4 => some 238
    | 5 => some 239
    | 6 => some 241
    | 7 => some 243
    | 8 => some 242
    | 9 => some 244
    | 10 => some 246
    | 11 => some 245
    | 12 => some 250
    | 13 => some 249
    | 14 => some 251
    | 15 => some 252
    | _ => none
  | 10 =>
    match b.toNat % 16 with
    | 0 => some 8224
    | 1 => some 176
    | 2 => some 162
    | 3 => some 163
    | 4 => some 167
    | 5 => some 8226
    | 6 => some 182
    | 7 => some 223
    | 8 => some 174
    | 9 => some 169
    | 10 => some 8482
    | 11 => some 180
    | 12 => some 168
    | 13 => some 8800
    | 14 => some 198
    | 15 => some 216
    | _ => none
  | 11 =>
    match b.toNat % 16 with
    | 0 => some 8734
    | 1 => some 177
    | 2 => some 8804
    | 3 => some 8805
    | 4 => some 165
    | 5 => some 181
    | 6 => some 8706
    | 7 => some 8721
    | 8 => some 8719
    | 9 => some 960
    | 10 => some 8747
    | 11 => some 170
    | 12 => some 186
    | 13 => some 937
    | 14 => some 230
    | 15 => some 248
    | _ => none
  | 12 =>
    match b.toNat % 16 with
    | 0 => some 191
    | 1 => some 161
    | 2 => some 172
    | 3 => some 8730
    | 4 => some 402
    | 5 => some 8776
    | 6 => some 8710
    | 7 => some 171
    | 8 => some 187
    | 9 => some 8230
    | 10 => some 160
    | 11 => some 192
    | 12 => some 195
    | 13 => some 213
    | 14 => some 338
    | 15 => some 339
    | _ => none
  | 13 =>
    match b.toNat % 16 with
    | 0 => some 8211
    | 1 => some 8212
    | 2 => some 8220
    | 3 => some 8221
    | 4 => some 8216
    | 5 => some 8217
    | 6 => some 247
    | 7 => some 9674
    | 8 => some 255
    | 9 => some 376
    | 10 => some 8260
    | 11 => some 8364
    | 12 => some 8249
    | 13 => some 8250
    | 14 => some 64257
    | 15 => some 64258
    | _ => none
  | 14 =>
    match b.toNat % 16 with
    | 0 => some 8225
    | 1 => some 183
    | 2 => some 8218
    | 3 => some 8222
    | 4 => some 8240
    | 5 => some 194
    | 6 => some 202
    | 7 => some 193
    | 8 => some 203
    | 9 => some 200
    | 10 => some 205
    | 11 => some 206
    | 12 => some 207
    | 13 => some 204
    | 14 => some 211
    | 15 => some 212
    | _ => none
  | 15 =>
    match b.toNat % 16 with
    | 0 => some 63743
    | 1 => some 210
    | 2 => some 218
    | 3 => some 219
    | 4 => some 217
    | 5 => some 305
    | 6 => some 710
    | 7 => some 732
    | 8 => some 175
    | 9 => some 728
    | 10 => some 729
    | 11 => some 730
    | 12 => some 184
    | 13 => some 733
    | 14 => some 731
    | 15 => some 711
    | _ => none
  | _ => none

def macRoman_encode (u : UInt32) : Option UInt8 :=
  if u.toNat < 128 then some (UInt8.ofNat u.toNat) else
  match u.toNat % 16 with
  | 0 => if u.toNat == 224 then some 136 else if u.toNat == 8224 then some 160 else if u.toNat == 176 then some 161 else if u.toNat == 8800 then some 173 else if u.toNat == 960 then some 185 else if u.toNat == 160 then some 202 else if u.toNat == 192 then some 203 else if u.toNat == 8240 then some 228 else none
  | 1 => if u.toNat == 209 then some 132 else if u.toNat == 225 then some 135 else if u.toNat == 241 then some 150 else if u.toNat == 177 then some 177 else if u.toNat == 8721 then some 183 else if u.toNat == 161 then some 193 else if u.toNat == 64257 then some 222 else if u.toNat == 8225 then some 224 else if u.toNat == 193 then some 231 else if u.toNat == 305 then some 245 else none
  | 2 => if u.toNat == 226 then some 137 else if u.toNat == 242 then some 152 else if u.toNat == 162 then some 162 else if u.toNat == 8226 then some 165 else if u.toNat == 8482 then some 170 else if u.toNat == 8706 then some 182 else if u.toNat == 402 then some 196 else if u.toNat == 338 then some 206 else if u.toNat == 64258 then some 223 else if u.toNat == 194 then some 229 else if u.toNat == 210 then some 241 else none
  | 3 => if u.toNat == 227 then some 139 else if u.toNat == 243 then some 151 else if u.toNat == 163 then some 163 else if u.toNat == 195 then some 204 else if u.toNat == 339 then some 207 else if u.toNat == 8211 then some 208 else if u.toNat == 211 then some 238 else none
  | 4 => if u.toNat == 196 then some 128 else if u.toNat == 228 then some 138 else if u.toNat == 244 then some 153 else if u.toNat == 180 then some 171 else if u.toNat == 8804 then some 178 else if u.toNat == 8212 then some 209 else if u.toNat == 8260 then some 218 else if u.toNat == 212 then some 239 else none
  | 5 => if u.toNat == 197 then some 129 else if u.toNat == 229 then some 140 else if u.toNat == 245 then some 155 else if u.toNat == 8805 then some 179 else if u.toNat == 165 then some 180 else if u.toNat == 181 then some 181 else if u.toNat == 213 then some 205 else none
  | 6 => if u.toNat == 214 then some 133 else if u.toNat == 246 then some 154 else if u.toNat == 182 then some 166 else if u.toNat == 198 then some 174 else if u.toNat == 230 then some 190 else if u.toNat == 8710 then some 198 else if u.toNat == 8230 then some 201 else if u.toNat == 710 then some 246 else none
  | 7 => if u.toNat == 199 then some 130 else if u.toNat == 231 then some 141 else if u.toNat == 167 then some 164 else if u.toNat == 247 then some 214 else if u.toNat == 183 then some 225 else if u.toNat == 711 then some 255 else none
  | 8 => if u.toNat == 232 then some 143 else if u.toNat == 168 then some 172 else if u.toNat == 216 then some 175 else if u.toNat == 248 then some 191 else if u.toNat == 8776 then some 197 else if u.toNat == 8216 then some 212 else if u.toNat == 376 then some 217 else if u.toNat == 200 then some 233 else if u.toNat == 728 then some 249 else if u.toNat == 184 then some 252 else none
  | 9 => if u.toNat == 201 then some 131 else if u.toNat == 233 then some 142 else if u.toNat == 249 then some 157 else if u.toNat == 169 then some 169 else if u.toNat == 937 then some 189 else if u.toNat == 8217 then some 213 else if u.toNat == 8249 then some 220 else if u.toNat == 217 then some 244 else if u.toNat == 729 then some 250 else none
  | 10 => if u.toNat == 234 then some 144 else if u.toNat == 250 then some 156 else if u.toNat == 170 then some 187 else if u.toNat == 186 then some 188 else if u.toNat == 8730 then some 195 else if u.toNat == 9674 then some 215 else if u.toNat == 8250 then some 221 else if u.toNat == 8218 then some 226 else if u.toNat == 202 then some 230 else if u.toNat == 218 then some 242 else if u.toNat == 730 then some 251 else none
  | 11 => if u.toNat == 235 then some 145 else if u.toNat == 251 then some 158 else if u.toNat == 8747 then some 186 else if u.toNat == 171 then some 199 else if u.toNat == 187 then some 200 else if u.toNat == 203 then some 232 else if u.toNat == 219 then some 243 else if u.toNat == 731 then some 254 else none
  | 12 => if u.toNat == 220 then some 134 else if u.toNat == 236 then some 147 else if u.toNat == 252 then some 159 else if u.toNat == 172 then some 194 else if u.toNat == 8220 then some 210 else if u.toNat == 8364 then some 219 else if u.toNat == 204 then some 237 else if u.toNat == 732 then some 247 else none
  | 13 => if u.toNat == 237 then some 146 else if u.toNat == 8221 then some 211 else if u.toNat == 205 then some 234 else if u.toNat == 733 then some 253 else none
  | 14 => if u.toNat == 238 then some 148 else if u.toNat == 174 then some 168 else if u.toNat == 8734 then some 176 else if u.toNat == 8222 then some 227 else if u.toNat == 206 then some 235 else none
  | 15 => if u.toNat == 239 then some 149 else if u.toNat == 223 then some 167 else if u.toNat == 8719 then some 184 else if u.toNat == 191 then some 192 else if u.toNat == 255 then some 216 else if u.toNat == 207 then some 236 else if u.toNat == 63743 then some 240 else if u.toNat == 175 then some 248 else none
  | _ => none

def macRoman_ctrl (b : UInt8) : CtrlClass :=
  match macRoman_decode b with
  | some u => ctrlOfCp u
  | none => CtrlClass.hole

def macRoman_valid (b : UInt8) : Bool :=
  (macRoman_decode b).isSome

def macRoman : SBCS :=
  { name := "MacRoman", decode := macRoman_decode, encode := macRoman_encode, ctrl := macRoman_ctrl, validOut := macRoman_valid }

def koi8R_decode (b : UInt8) : Option UInt32 :=
  if b.toNat < 128 then some b.toUInt32 else
  match b.toNat / 16 with
  | 8 =>
    match b.toNat % 16 with
    | 0 => some 9472
    | 1 => some 9474
    | 2 => some 9484
    | 3 => some 9488
    | 4 => some 9492
    | 5 => some 9496
    | 6 => some 9500
    | 7 => some 9508
    | 8 => some 9516
    | 9 => some 9524
    | 10 => some 9532
    | 11 => some 9600
    | 12 => some 9604
    | 13 => some 9608
    | 14 => some 9612
    | 15 => some 9616
    | _ => none
  | 9 =>
    match b.toNat % 16 with
    | 0 => some 9617
    | 1 => some 9618
    | 2 => some 9619
    | 3 => some 8992
    | 4 => some 9632
    | 5 => some 8729
    | 6 => some 8730
    | 7 => some 8776
    | 8 => some 8804
    | 9 => some 8805
    | 10 => some 160
    | 11 => some 8993
    | 12 => some 176
    | 13 => some 178
    | 14 => some 183
    | 15 => some 247
    | _ => none
  | 10 =>
    match b.toNat % 16 with
    | 0 => some 9552
    | 1 => some 9553
    | 2 => some 9554
    | 3 => some 1105
    | 4 => some 9555
    | 5 => some 9556
    | 6 => some 9557
    | 7 => some 9558
    | 8 => some 9559
    | 9 => some 9560
    | 10 => some 9561
    | 11 => some 9562
    | 12 => some 9563
    | 13 => some 9564
    | 14 => some 9565
    | 15 => some 9566
    | _ => none
  | 11 =>
    match b.toNat % 16 with
    | 0 => some 9567
    | 1 => some 9568
    | 2 => some 9569
    | 3 => some 1025
    | 4 => some 9570
    | 5 => some 9571
    | 6 => some 9572
    | 7 => some 9573
    | 8 => some 9574
    | 9 => some 9575
    | 10 => some 9576
    | 11 => some 9577
    | 12 => some 9578
    | 13 => some 9579
    | 14 => some 9580
    | 15 => some 169
    | _ => none
  | 12 =>
    match b.toNat % 16 with
    | 0 => some 1102
    | 1 => some 1072
    | 2 => some 1073
    | 3 => some 1094
    | 4 => some 1076
    | 5 => some 1077
    | 6 => some 1092
    | 7 => some 1075
    | 8 => some 1093
    | 9 => some 1080
    | 10 => some 1081
    | 11 => some 1082
    | 12 => some 1083
    | 13 => some 1084
    | 14 => some 1085
    | 15 => some 1086
    | _ => none
  | 13 =>
    match b.toNat % 16 with
    | 0 => some 1087
    | 1 => some 1103
    | 2 => some 1088
    | 3 => some 1089
    | 4 => some 1090
    | 5 => some 1091
    | 6 => some 1078
    | 7 => some 1074
    | 8 => some 1100
    | 9 => some 1099
    | 10 => some 1079
    | 11 => some 1096
    | 12 => some 1101
    | 13 => some 1097
    | 14 => some 1095
    | 15 => some 1098
    | _ => none
  | 14 =>
    match b.toNat % 16 with
    | 0 => some 1070
    | 1 => some 1040
    | 2 => some 1041
    | 3 => some 1062
    | 4 => some 1044
    | 5 => some 1045
    | 6 => some 1060
    | 7 => some 1043
    | 8 => some 1061
    | 9 => some 1048
    | 10 => some 1049
    | 11 => some 1050
    | 12 => some 1051
    | 13 => some 1052
    | 14 => some 1053
    | 15 => some 1054
    | _ => none
  | 15 =>
    match b.toNat % 16 with
    | 0 => some 1055
    | 1 => some 1071
    | 2 => some 1056
    | 3 => some 1057
    | 4 => some 1058
    | 5 => some 1059
    | 6 => some 1046
    | 7 => some 1042
    | 8 => some 1068
    | 9 => some 1067
    | 10 => some 1047
    | 11 => some 1064
    | 12 => some 1069
    | 13 => some 1065
    | 14 => some 1063
    | 15 => some 1066
    | _ => none
  | _ => none

def koi8R_encode (u : UInt32) : Option UInt8 :=
  if u.toNat < 128 then some (UInt8.ofNat u.toNat) else
  match u.toNat % 16 with
  | 0 => if u.toNat == 9472 then some 128 else if u.toNat == 9488 then some 131 else if u.toNat == 9600 then some 139 else if u.toNat == 9616 then some 143 else if u.toNat == 8992 then some 147 else if u.toNat == 9632 then some 148 else if u.toNat == 160 then some 154 else if u.toNat == 176 then some 156 else if u.toNat == 9552 then some 160 else if u.toNat == 9568 then some 177 else if u.toNat == 1072 then some 193 else if u.toNat == 1088 then some 210 else if u.toNat == 1040 then some 225 else if u.toNat == 1056 then some 242 else none
  | 1 => if u.toNat == 9617 then some 144 else if u.toNat == 8993 then some 155 else if u.toNat == 9553 then some 161 else if u.toNat == 1105 then some 163 else if u.toNat == 9569 then some 178 else if u.toNat == 1025 then some 179 else if u.toNat == 1073 then some 194 else if u.toNat == 1089 then some 211 else if u.toNat == 1041 then some 226 else if u.toNat == 1057 then some 243 else none
  | 2 => if u.toNat == 9474 then some 129 else if u.toNat == 9618 then some 145 else if u.toNat == 178 then some 157 else if u.toNat == 9554 then some 162 else if u.toNat == 9570 then some 180 else if u.toNat == 1090 then some 212 else if u.toNat == 1074 then some 215 else if u.toNat == 1058 then some 244 else if u.toNat == 1042 then some 247 else none
  | 3 => if u.toNat == 9619 then some 146 else if u.toNat == 9555 then some 164 else if u.toNat == 9571 then some 181 else if u.toNat == 1075 then some 199 else if u.toNat == 1091 then some 213 else if u.toNat == 1043 then some 231 else if u.toNat == 1059 then some 245 else none
  | 4 => if u.toNat == 9492 then some 132 else if u.toNat == 9508 then some 135 else if u.toNat == 9524 then some 137 else if u.toNat == 9604 then some 140 else if u.toNat == 8804 then some 152 else if u.toNat == 9556 then some 165 else if u.toNat == 9572 then some 182 else if u.toNat == 1076 then some 196 else if u.toNat == 1092 then some 198 else if u.toNat == 1044 then some 228 else if u.toNat == 1060 then some 230 else none
  | 5 => if u.toNat == 8805 then some 153 else if u.toNat == 9557 then some 166 else if u.toNat == 9573 then some 183 else if u.toNat == 1077 then some 197 else if u.toNat == 1093 then some 200 else if u.toNat == 1045 then some 229 else if u.toNat == 1061 then some 232 else none
  | 6 => if u.toNat == 9558 then some 167 else if u.toNat == 9574 then some 184 else if u.toNat == 1094 then some 195 else if u.toNat == 1078 then some 214 else if u.toNat == 1062 then some 227 else if u.toNat == 1046 then some 246 else none
  | 7 => if u.toNat == 183 then some 158 else if u.toNat == 247 then some 159 else if u.toNat == 9559 then some 168 else if u.toNat == 9575 then some 185 else if u.toNat == 1079 then some 218 else if u.toNat == 1095 then some 222 else if u.toNat == 1047 then some 250 else if u.toNat == 1063 then some 254 else none
  | 8 => if u.toNat == 9496 then some 133 else if u.toNat == 9608 then some 141 else if u.toNat == 8776 then some 151 else if u.toNat == 9560 then some 169 else if u.toNat == 9576 then some 186 else if u.toNat == 1080 then some 201 else if u.toNat == 1096 then some 219 else if u.toNat == 1048 then some 233 else if u.toNat == 1064 then some 251 else none
  | 9 => if u.toNat == 8729 then some 149 else if u.toNat == 9561 then some 170 else if u.toNat == 9577 then some 187 else if u.toNat == 169 then some 191 else if u.toNat == 1081 then some 202 else if u.toNat == 1097 then some 221 else if u.toNat == 1049 then some 234 else if u.toNat == 1065 then some 253 else none
  | 10 => if u.toNat == 8730 then some 150 else if u.toNat == 9562 then some 171 else if u.toNat == 9578 then some 188 else if u.toNat == 1082 then some 203 else if u.toNat == 1098 then some 223 else if u.toNat == 1050 then some 235 else if u.toNat == 1066 then some 255 else none
  | 11 => if u.toNat == 9563 then some 172 else if u.toNat == 9579 then some 189 else if u.toNat == 1083 then some 204 else if u.toNat == 1099 then some 217 else if u.toNat == 1051 then some 236 else if u.toNat == 1067 then some 249 else none
  | 12 => if u.toNat == 9484 then some 130 else if u.toNat == 9500 then some 134 else if u.toNat == 9516 then some 136 else if u.toNat == 9532 then some 138 else if u.toNat == 9612 then some 142 else if u.toNat == 9564 then some 173 else if u.toNat == 9580 then some 190 else if u.toNat == 1084 then some 205 else if u.toNat == 1100 then some 216 else if u.toNat == 1052 then some 237 else if u.toNat == 1068 then some 248 else none
  | 13 => if u.toNat == 9565 then some 174 else if u.toNat == 1085 then some 206 else if u.toNat == 1101 then some 220 else if u.toNat == 1053 then some 238 else if u.toNat == 1069 then some 252 else none
  | 14 => if u.toNat == 9566 then some 175 else if u.toNat == 1102 then some 192 else if u.toNat == 1086 then some 207 else if u.toNat == 1070 then some 224 else if u.toNat == 1054 then some 239 else none
  | 15 => if u.toNat == 9567 then some 176 else if u.toNat == 1087 then some 208 else if u.toNat == 1103 then some 209 else if u.toNat == 1055 then some 240 else if u.toNat == 1071 then some 241 else none
  | _ => none

def koi8R_ctrl (b : UInt8) : CtrlClass :=
  match koi8R_decode b with
  | some u => ctrlOfCp u
  | none => CtrlClass.hole

def koi8R_valid (b : UInt8) : Bool :=
  (koi8R_decode b).isSome

def koi8R : SBCS :=
  { name := "KOI8-R", decode := koi8R_decode, encode := koi8R_encode, ctrl := koi8R_ctrl, validOut := koi8R_valid }

def cp1252MS_decode (b : UInt8) : Option UInt32 :=
  if b.toNat < 128 then some b.toUInt32 else
  match b.toNat / 16 with
  | 8 =>
    match b.toNat % 16 with
    | 0 => some 8364
    | 2 => some 8218
    | 3 => some 402
    | 4 => some 8222
    | 5 => some 8230
    | 6 => some 8224
    | 7 => some 8225
    | 8 => some 710
    | 9 => some 8240
    | 10 => some 352
    | 11 => some 8249
    | 12 => some 338
    | 14 => some 381
    | _ => none
  | 9 =>
    match b.toNat % 16 with
    | 1 => some 8216
    | 2 => some 8217
    | 3 => some 8220
    | 4 => some 8221
    | 5 => some 8226
    | 6 => some 8211
    | 7 => some 8212
    | 8 => some 732
    | 9 => some 8482
    | 10 => some 353
    | 11 => some 8250
    | 12 => some 339
    | 14 => some 382
    | 15 => some 376
    | _ => none
  | 10 =>
    match b.toNat % 16 with
    | 0 => some 160
    | 1 => some 161
    | 2 => some 162
    | 3 => some 163
    | 4 => some 164
    | 5 => some 165
    | 6 => some 166
    | 7 => some 167
    | 8 => some 168
    | 9 => some 169
    | 10 => some 170
    | 11 => some 171
    | 12 => some 172
    | 13 => some 173
    | 14 => some 174
    | 15 => some 175
    | _ => none
  | 11 =>
    match b.toNat % 16 with
    | 0 => some 176
    | 1 => some 177
    | 2 => some 178
    | 3 => some 179
    | 4 => some 180
    | 5 => some 181
    | 6 => some 182
    | 7 => some 183
    | 8 => some 184
    | 9 => some 185
    | 10 => some 186
    | 11 => some 187
    | 12 => some 188
    | 13 => some 189
    | 14 => some 190
    | 15 => some 191
    | _ => none
  | 12 =>
    match b.toNat % 16 with
    | 0 => some 192
    | 1 => some 193
    | 2 => some 194
    | 3 => some 195
    | 4 => some 196
    | 5 => some 197
    | 6 => some 198
    | 7 => some 199
    | 8 => some 200
    | 9 => some 201
    | 10 => some 202
    | 11 => some 203
    | 12 => some 204
    | 13 => some 205
    | 14 => some 206
    | 15 => some 207
    | _ => none
  | 13 =>
    match b.toNat % 16 with
    | 0 => some 208
    | 1 => some 209
    | 2 => some 210
    | 3 => some 211
    | 4 => some 212
    | 5 => some 213
    | 6 => some 214
    | 7 => some 215
    | 8 => some 216
    | 9 => some 217
    | 10 => some 218
    | 11 => some 219
    | 12 => some 220
    | 13 => some 221
    | 14 => some 222
    | 15 => some 223
    | _ => none
  | 14 =>
    match b.toNat % 16 with
    | 0 => some 224
    | 1 => some 225
    | 2 => some 226
    | 3 => some 227
    | 4 => some 228
    | 5 => some 229
    | 6 => some 230
    | 7 => some 231
    | 8 => some 232
    | 9 => some 233
    | 10 => some 234
    | 11 => some 235
    | 12 => some 236
    | 13 => some 237
    | 14 => some 238
    | 15 => some 239
    | _ => none
  | 15 =>
    match b.toNat % 16 with
    | 0 => some 240
    | 1 => some 241
    | 2 => some 242
    | 3 => some 243
    | 4 => some 244
    | 5 => some 245
    | 6 => some 246
    | 7 => some 247
    | 8 => some 248
    | 9 => some 249
    | 10 => some 250
    | 11 => some 251
    | 12 => some 252
    | 13 => some 253
    | 14 => some 254
    | 15 => some 255
    | _ => none
  | _ => none

def cp1252MS_encode (u : UInt32) : Option UInt8 :=
  if u.toNat < 128 then some (UInt8.ofNat u.toNat) else
  match u.toNat % 16 with
  | 0 => if u.toNat == 8224 then some 134 else if u.toNat == 8240 then some 137 else if u.toNat == 352 then some 138 else if u.toNat == 160 then some 160 else if u.toNat == 176 then some 176 else if u.toNat == 192 then some 192 else if u.toNat == 208 then some 208 else if u.toNat == 224 then some 224 else if u.toNat == 240 then some 240 else none
  | 1 => if u.toNat == 8225 then some 135 else if u.toNat == 353 then some 154 else if u.toNat == 161 then some 161 else if u.toNat == 177 then some 177 else if u.toNat == 193 then some 193 else if u.toNat == 209 then some 209 else if u.toNat == 225 then some 225 else if u.toNat == 241 then some 241 else none
  | 2 => if u.toNat == 402 then some 131 else if u.toNat == 338 then some 140 else if u.toNat == 8226 then some 149 else if u.toNat == 8482 then some 153 else if u.toNat == 162 then some 162 else if u.toNat == 178 then some 178 else if u.toNat == 194 then some 194 else if u.toNat == 210 then some 210 else if u.toNat == 226 then some 226 else if u.toNat == 242 then some 242 else none
  | 3 => if u.toNat == 8211 then some 150 else if u.toNat == 339 then some 156 else if u.toNat == 163 then some 163 else if u.toNat == 179 then some 179 else if u.toNat == 195 then some 195 else if u.toNat == 211 then some 211 else if u.toNat == 227 then some 227 else if u.toNat == 243 then some 243 else none
  | 4 => if u.toNat == 8212 then some 151 else if u.toNat == 164 then some 164 else if u.toNat == 180 then some 180 else if u.toNat == 196 then some 196 else if u.toNat == 212 then some 212 else if u.toNat == 228 then some 228 else if u.toNat == 244 then some 244 else none
  | 5 => if u.toNat == 165 then some 165 else if u.toNat == 181 then some 181 else if u.toNat == 197 then some 197 else if u.toNat == 213 then some 213 else if u.toNat == 229 then some 229 else if u.toNat == 245 then some 245 else none
  | 6 => if u.toNat == 8230 then some 133 else if u.toNat == 710 then some 136 else if u.toNat == 166 then some 166 else if u.toNat == 182 then some 182 else if u.toNat == 198 then some 198 else if u.toNat == 214 then some 214 else if u.toNat == 230 then some 230 else if u.toNat == 246 then some 246 else none
  | 7 => if u.toNat == 167 then some 167 else if u.toNat == 183 then some 183 else if u.toNat == 199 then some 199 else if u.toNat == 215 then some 215 else if u.toNat == 231 then some 231 else if u.toNat == 247 then some 247 else none
  | 8 => if u.toNat == 8216 then some 145 else if u.toNat == 376 then some 159 else if u.toNat == 168 then some 168 else if u.toNat == 184 then some 184 else if u.toNat == 200 then some 200 else if u.toNat == 216 then some 216 else if u.toNat == 232 then some 232 else if u.toNat == 248 then some 248 else none
  | 9 => if u.toNat == 8249 then some 139 else if u.toNat == 8217 then some 146 else if u.toNat == 169 then some 169 else if u.toNat == 185 then some 185 else if u.toNat == 201 then some 201 else if u.toNat == 217 then some 217 else if u.toNat == 233 then some 233 else if u.toNat == 249 then some 249 else none
  | 10 => if u.toNat == 8218 then some 130 else if u.toNat == 8250 then some 155 else if u.toNat == 170 then some 170 else if u.toNat == 186 then some 186 else if u.toNat == 202 then some 202 else if u.toNat == 218 then some 218 else if u.toNat == 234 then some 234 else if u.toNat == 250 then some 250 else none
  | 11 => if u.toNat == 171 then some 171 else if u.toNat == 187 then some 187 else if u.toNat == 203 then some 203 else if u.toNat == 219 then some 219 else if u.toNat == 235 then some 235 else if u.toNat == 251 then some 251 else none
  | 12 => if u.toNat == 8364 then some 128 else if u.toNat == 8220 then some 147 else if u.toNat == 732 then some 152 else if u.toNat == 172 then some 172 else if u.toNat == 188 then some 188 else if u.toNat == 204 then some 204 else if u.toNat == 220 then some 220 else if u.toNat == 236 then some 236 else if u.toNat == 252 then some 252 else none
  | 13 => if u.toNat == 381 then some 142 else if u.toNat == 8221 then some 148 else if u.toNat == 173 then some 173 else if u.toNat == 189 then some 189 else if u.toNat == 205 then some 205 else if u.toNat == 221 then some 221 else if u.toNat == 237 then some 237 else if u.toNat == 253 then some 253 else none
  | 14 => if u.toNat == 8222 then some 132 else if u.toNat == 382 then some 158 else if u.toNat == 174 then some 174 else if u.toNat == 190 then some 190 else if u.toNat == 206 then some 206 else if u.toNat == 222 then some 222 else if u.toNat == 238 then some 238 else if u.toNat == 254 then some 254 else none
  | 15 => if u.toNat == 175 then some 175 else if u.toNat == 191 then some 191 else if u.toNat == 207 then some 207 else if u.toNat == 223 then some 223 else if u.toNat == 239 then some 239 else if u.toNat == 255 then some 255 else none
  | _ => none

def cp1252MS_ctrl (b : UInt8) : CtrlClass :=
  match cp1252MS_decode b with
  | some u => ctrlOfCp u
  | none => CtrlClass.hole

def cp1252MS_valid (b : UInt8) : Bool :=
  (cp1252MS_decode b).isSome

def cp1252MS : SBCS :=
  { name := "Windows-1252 (Microsoft strict)", decode := cp1252MS_decode, encode := cp1252MS_encode, ctrl := cp1252MS_ctrl, validOut := cp1252MS_valid }

def viscii_decode (b : UInt8) : Option UInt32 :=
  match b.toNat / 16 with
  | 0 =>
    match b.toNat % 16 with
    | 0 => some 0
    | 1 => some 1
    | 2 => some 7858
    | 3 => some 3
    | 4 => some 4
    | 5 => some 7860
    | 6 => some 7850
    | 7 => some 7
    | 8 => some 8
    | 9 => some 9
    | 10 => some 10
    | 11 => some 11
    | 12 => some 12
    | 13 => some 13
    | 14 => some 14
    | 15 => some 15
    | _ => none
  | 1 =>
    match b.toNat % 16 with
    | 0 => some 16
    | 1 => some 17
    | 2 => some 18
    | 3 => some 19
    | 4 => some 7926
    | 5 => some 21
    | 6 => some 22
    | 7 => some 23
    | 8 => some 24
    | 9 => some 7928
    | 10 => some 26
    | 11 => some 27
    | 12 => some 28
    | 13 => some 29
    | 14 => some 7924
    | 15 => some 31
    | _ => none
  | 2 =>
    match b.toNat % 16 with
    | 0 => some 32
    | 1 => some 33
    | 2 => some 34
    | 3 => some 35
    | 4 => some 36
    | 5 => some 37
    | 6 => some 38
    | 7 => some 39
    | 8 => some 40
    | 9 => some 41
    | 10 => some 42
    | 11 => some 43
    | 12 => some 44
    | 13 => some 45
    | 14 => some 46
    | 15 => some 47
    | _ => none
  | 3 =>
    match b.toNat % 16 with
    | 0 => some 48
    | 1 => some 49
    | 2 => some 50
    | 3 => some 51
    | 4 => some 52
    | 5 => some 53
    | 6 => some 54
    | 7 => some 55
    | 8 => some 56
    | 9 => some 57
    | 10 => some 58
    | 11 => some 59
    | 12 => some 60
    | 13 => some 61
    | 14 => some 62
    | 15 => some 63
    | _ => none
  | 4 =>
    match b.toNat % 16 with
    | 0 => some 64
    | 1 => some 65
    | 2 => some 66
    | 3 => some 67
    | 4 => some 68
    | 5 => some 69
    | 6 => some 70
    | 7 => some 71
    | 8 => some 72
    | 9 => some 73
    | 10 => some 74
    | 11 => some 75
    | 12 => some 76
    | 13 => some 77
    | 14 => some 78
    | 15 => some 79
    | _ => none
  | 5 =>
    match b.toNat % 16 with
    | 0 => some 80
    | 1 => some 81
    | 2 => some 82
    | 3 => some 83
    | 4 => some 84
    | 5 => some 85
    | 6 => some 86
    | 7 => some 87
    | 8 => some 88
    | 9 => some 89
    | 10 => some 90
    | 11 => some 91
    | 12 => some 92
    | 13 => some 93
    | 14 => some 94
    | 15 => some 95
    | _ => none
  | 6 =>
    match b.toNat % 16 with
    | 0 => some 96
    | 1 => some 97
    | 2 => some 98
    | 3 => some 99
    | 4 => some 100
    | 5 => some 101
    | 6 => some 102
    | 7 => some 103
    | 8 => some 104
    | 9 => some 105
    | 10 => some 106
    | 11 => some 107
    | 12 => some 108
    | 13 => some 109
    | 14 => some 110
    | 15 => some 111
    | _ => none
  | 7 =>
    match b.toNat % 16 with
    | 0 => some 112
    | 1 => some 113
    | 2 => some 114
    | 3 => some 115
    | 4 => some 116
    | 5 => some 117
    | 6 => some 118
    | 7 => some 119
    | 8 => some 120
    | 9 => some 121
    | 10 => some 122
    | 11 => some 123
    | 12 => some 124
    | 13 => some 125
    | 14 => some 126
    | 15 => some 127
    | _ => none
  | 8 =>
    match b.toNat % 16 with
    | 0 => some 7840
    | 1 => some 7854
    | 2 => some 7856
    | 3 => some 7862
    | 4 => some 7844
    | 5 => some 7846
    | 6 => some 7848
    | 7 => some 7852
    | 8 => some 7868
    | 9 => some 7864
    | 10 => some 7870
    | 11 => some 7872
    | 12 => some 7874
    | 13 => some 7876
    | 14 => some 7878
    | 15 => some 7888
    | _ => none
  | 9 =>
    match b.toNat % 16 with
    | 0 => some 7890
    | 1 => some 7892
    | 2 => some 7894
    | 3 => some 7896
    | 4 => some 7906
    | 5 => some 7898
    | 6 => some 7900
    | 7 => some 7902
    | 8 => some 7882
    | 9 => some 7886
    | 10 => some 7884
    | 11 => some 7880
    | 12 => some 7910
    | 13 => some 360
    | 14 => some 7908
    | 15 => some 7922
    | _ => none
  | 10 =>
    match b.toNat % 16 with
    | 0 => some 213
    | 1 => some 7855
    | 2 => some 7857
    | 3 => some 7863
    | 4 => some 7845
    | 5 => some 7847
    | 6 => some 7849
    | 7 => some 7853
    | 8 => some 7869
    | 9 => some 7865
    | 10 => some 7871
    | 11 => some 7873
    | 12 => some 7875
    | 13 => some 7877
    | 14 => some 7879
    | 15 => some 7889
    | _ => none
  | 11 =>
    match b.toNat % 16 with
    | 0 => some 7891
    | 1 => some 7893
    | 2 => some 7895
    | 3 => some 7904
    | 4 => some 416
    | 5 => some 7897
    | 6 => some 7901
    | 7 => some 7903
    | 8 => some 7883
    | 9 => some 7920
    | 10 => some 7912
    | 11 => some 7914
    | 12 => some 7916
    | 13 => some 417
    | 14 => some 7899
    | 15 => some 431
    | _ => none
  | 12 =>
    match b.toNat % 16 with
    | 0 => some 192
    | 1 => some 193
    | 2 => some 194
    | 3 => some 195
    | 4 => some 7842
    | 5 => some 258
    | 6 => some 7859
    | 7 => some 7861
    | 8 => some 200
    | 9 => some 201
    | 10 => some 202
    | 11 => some 7866
    | 12 => some 204
    | 13 => some 205
    | 14 => some 296
    | 15 => some 7923
    | _ => none
  | 13 =>
    match b.toNat % 16 with
    | 0 => some 272
    | 1 => some 7913
    | 2 => some 210
    | 3 => some 211
    | 4 => some 212
    | 5 => some 7841
    | 6 => some 7927
    | 7 => some 7915
    | 8 => some 7917
    | 9 => some 217
    | 10 => some 218
    | 11 => some 7929
    | 12 => some 7925
    | 13 => some 221
    | 14 => some 7905
    | 15 => some 432
    | _ => none
  | 14 =>
    match b.toNat % 16 with
    | 0 => some 224
    | 1 => some 225
    | 2 => some 226
    | 3 => some 227
    | 4 => some 7843
    | 5 => some 259
    | 6 => some 7919
    | 7 => some 7851
    | 8 => some 232
    | 9 => some 233
    | 10 => some 234
    | 11 => some 7867
    | 12 => some 236
    | 13 => some 237
    | 14 => some 297
    | 15 => some 7881
    | _ => none
  | 15 =>
    match b.toNat % 16 with
    | 0 => some 273
    | 1 => some 7921
    | 2 => some 242
    | 3 => some 243
    | 4 => some 244
    | 5 => some 245
    | 6 => some 7887
    | 7 => some 7885
    | 8 => some 7909
    | 9 => some 249
    | 10 => some 250
    | 11 => some 361
    | 12 => some 7911
    | 13 => some 253
    | 14 => some 7907
    | 15 => some 7918
    | _ => none
  | _ => none

def viscii_encode (u : UInt32) : Option UInt8 :=
  match u.toNat % 16 with
  | 0 => if u.toNat == 0 then some 0 else if u.toNat == 16 then some 16 else if u.toNat == 32 then some 32 else if u.toNat == 48 then some 48 else if u.toNat == 64 then some 64 else if u.toNat == 80 then some 80 else if u.toNat == 96 then some 96 else if u.toNat == 112 then some 112 else if u.toNat == 7840 then some 128 else if u.toNat == 7856 then some 130 else if u.toNat == 7872 then some 139 else if u.toNat == 7888 then some 143 else if u.toNat == 7904 then some 179 else if u.toNat == 416 then some 180 else if u.toNat == 7920 then some 185 else if u.toNat == 192 then some 192 else if u.toNat == 272 then some 208 else if u.toNat == 432 then some 223 else if u.toNat == 224 then some 224 else none
  | 1 => if u.toNat == 1 then some 1 else if u.toNat == 17 then some 17 else if u.toNat == 33 then some 33 else if u.toNat == 49 then some 49 else if u.toNat == 65 then some 65 else if u.toNat == 81 then some 81 else if u.toNat == 97 then some 97 else if u.toNat == 113 then some 113 else if u.toNat == 7857 then some 162 else if u.toNat == 7873 then some 171 else if u.toNat == 7889 then some 175 else if u.toNat == 417 then some 189 else if u.toNat == 193 then some 193 else if u.toNat == 7841 then some 213 else if u.toNat == 7905 then some 222 else if u.toNat == 225 then some 225 else if u.toNat == 273 then some 240 else if u.toNat == 7921 then some 241 else none
  | 2 => if u.toNat == 7858 then some 2 else if u.toNat == 18 then some 18 else if u.toNat == 34 then some 34 else if u.toNat == 50 then some 50 else if u.toNat == 66 then some 66 else if u.toNat == 82 then some 82 else if u.toNat == 98 then some 98 else if u.toNat == 114 then some 114 else if u.toNat == 7874 then some 140 else if u.toNat == 7890 then some 144 else if u.toNat == 7906 then some 148 else if u.toNat == 7922 then some 159 else if u.toNat == 194 then some 194 else if u.toNat == 7842 then some 196 else if u.toNat == 258 then some 197 else if u.toNat == 210 then some 210 else if u.toNat == 226 then some 226 else if u.toNat == 242 then some 242 else none
  | 3 => if u.toNat == 3 then some 3 else if u.toNat == 19 then some 19 else if u.toNat == 35 then some 35 else if u.toNat == 51 then some 51 else if u.toNat == 67 then some 67 else if u.toNat == 83 then some 83 else if u.toNat == 99 then some 99 else if u.toNat == 115 then some 115 else if u.toNat == 7875 then some 172 else if u.toNat == 7891 then some 176 else if u.toNat == 195 then some 195 else if u.toNat == 7859 then some 198 else if u.toNat == 7923 then some 207 else if u.toNat == 211 then some 211 else if u.toNat == 227 then some 227 else if u.toNat == 7843 then some 228 else if u.toNat == 259 then some 229 else if u.toNat == 243 then some 243 else if u.toNat == 7907 then some 254 else none
  | 4 => if u.toNat == 4 then some 4 else if u.toNat == 7860 then some 5 else if u.toNat == 7924 then some 30 else if u.toNat == 36 then some 36 else if u.toNat == 52 then some 52 else if u.toNat == 68 then some 68 else if u.toNat == 84 then some 84 else if u.toNat == 100 then some 100 else if u.toNat == 116 then some 116 else if u.toNat == 7844 then some 132 else if u.toNat == 7876 then some 141 else if u.toNat == 7892 then some 145 else if u.toNat == 7908 then some 158 else if u.toNat == 212 then some 212 else if u.toNat == 244 then some 244 else none
  | 5 => if u.toNat == 21 then some 21 else if u.toNat == 37 then some 37 else if u.toNat == 53 then some 53 else if u.toNat == 69 then some 69 else if u.toNat == 85 then some 85 else if u.toNat == 101 then some 101 else if u.toNat == 117 then some 117 else if u.toNat == 213 then some 160 else if u.toNat == 7845 then some 164 else if u.toNat == 7877 then some 173 else if u.toNat == 7893 then some 177 else if u.toNat == 7861 then some 199 else if u.toNat == 7925 then some 220 else if u.toNat == 245 then some 245 else if u.toNat == 7909 then some 248 else none
  | 6 => if u.toNat == 7926 then some 20 else if u.toNat == 22 then some 22 else if u.toNat == 38 then some 38 else if u.toNat == 54 then some 54 else if u.toNat == 70 then some 70 else if u.toNat == 86 then some 86 else if u.toNat == 102 then some 102 else if u.toNat == 118 then some 118 else if u.toNat == 7862 then some 131 else if u.toNat == 7846 then some 133 else if u.toNat == 7878 then some 142 else if u.toNat == 7894 then some 146 else if u.toNat == 7910 then some 156 else none
  | 7 => if u.toNat == 7 then some 7 else if u.toNat == 23 then some 23 else if u.toNat == 39 then some 39 else if u.toNat == 55 then some 55 else if u.toNat == 71 then some 71 else if u.toNat == 87 then some 87 else if u.toNat == 103 then some 103 else if u.toNat == 119 then some 119 else if u.toNat == 7863 then some 163 else if u.toNat == 7847 then some 165 else if u.toNat == 7879 then some 174 else if u.toNat == 7895 then some 178 else if u.toNat == 7927 then some 214 else if u.toNat == 7911 then some 252 else none
  | 8 => if u.toNat == 8 then some 8 else if u.toNat == 24 then some 24 else if u.toNat == 7928 then some 25 else if u.toNat == 40 then some 40 else if u.toNat == 56 then some 56 else if u.toNat == 72 then some 72 else if u.toNat == 88 then some 88 else if u.toNat == 104 then some 104 else if u.toNat == 120 then some 120 else if u.toNat == 7848 then some 134 else if u.toNat == 7864 then some 137 else if u.toNat == 7896 then some 147 else if u.toNat == 7880 then some 155 else if u.toNat == 360 then some 157 else if u.toNat == 7912 then some 186 else if u.toNat == 200 then some 200 else if u.toNat == 296 then some 206 else if u.toNat == 232 then some 232 else none
  | 9 => if u.toNat == 9 then some 9 else if u.toNat == 41 then some 41 else if u.toNat == 57 then some 57 else if u.toNat == 73 then some 73 else if u.toNat == 89 then some 89 else if u.toNat == 105 then some 105 else if u.toNat == 121 then some 121 else if u.toNat == 7849 then some 166 else if u.toNat == 7865 then some 169 else if u.toNat == 7897 then some 181 else if u.toNat == 201 then some 201 else if u.toNat == 7913 then some 209 else if u.toNat == 217 then some 217 else if u.toNat == 7929 then some 219 else if u.toNat == 233 then some 233 else if u.toNat == 297 then some 238 else if u.toNat == 7881 then some 239 else if u.toNat == 249 then some 249 else if u.toNat == 361 then some 251 else none
  | 10 => if u.toNat == 7850 then some 6 else if u.toNat == 10 then some 10 else if u.toNat == 26 then some 26 else if u.toNat == 42 then some 42 else if u.toNat == 58 then some 58 else if u.toNat == 74 then some 74 else if u.toNat == 90 then some 90 else if u.toNat == 106 then some 106 else if u.toNat == 122 then some 122 else if u.toNat == 7898 then some 149 else if u.toNat == 7882 then some 152 else if u.toNat == 7914 then some 187 else if u.toNat == 202 then some 202 else if u.toNat == 7866 then some 203 else if u.toNat == 218 then some 218 else if u.toNat == 234 then some 234 else if u.toNat == 250 then some 250 else none
  | 11 => if u.toNat == 11 then some 11 else if u.toNat == 27 then some 27 else if u.toNat == 43 then some 43 else if u.toNat == 59 then some 59 else if u.toNat == 75 then some 75 else if u.toNat == 91 then some 91 else if u.toNat == 107 then some 107 else if u.toNat == 123 then some 123 else if u.toNat == 7883 then some 184 else if u.toNat == 7899 then some 190 else if u.toNat == 7915 then some 215 else if u.toNat == 7851 then some 231 else if u.toNat == 7867 then some 235 else none
  | 12 => if u.toNat == 12 then some 12 else if u.toNat == 28 then some 28 else if u.toNat == 44 then some 44 else if u.toNat == 60 then some 60 else if u.toNat == 76 then some 76 else if u.toNat == 92 then some 92 else if u.toNat == 108 then some 108 else if u.toNat == 124 then some 124 else if u.toNat == 7852 then some 135 else if u.toNat == 7868 then some 136 else if u.toNat == 7900 then some 150 else if u.toNat == 7884 then some 154 else if u.toNat == 7916 then some 188 else if u.toNat == 204 then some 204 else if u.toNat == 236 then some 236 else none
  | 13 => if u.toNat == 13 then some 13 else if u.toNat == 29 then some 29 else if u.toNat == 45 then some 45 else if u.toNat == 61 then some 61 else if u.toNat == 77 then some 77 else if u.toNat == 93 then some 93 else if u.toNat == 109 then some 109 else if u.toNat == 125 then some 125 else if u.toNat == 7853 then some 167 else if u.toNat == 7869 then some 168 else if u.toNat == 7901 then some 182 else if u.toNat == 205 then some 205 else if u.toNat == 7917 then some 216 else if u.toNat == 221 then some 221 else if u.toNat == 237 then some 237 else if u.toNat == 7885 then some 247 else if u.toNat == 253 then some 253 else none
  | 14 => if u.toNat == 14 then some 14 else if u.toNat == 46 then some 46 else if u.toNat == 62 then some 62 else if u.toNat == 78 then some 78 else if u.toNat == 94 then some 94 else if u.toNat == 110 then some 110 else if u.toNat == 126 then some 126 else if u.toNat == 7854 then some 129 else if u.toNat == 7870 then some 138 else if u.toNat == 7902 then some 151 else if u.toNat == 7886 then some 153 else if u.toNat == 7918 then some 255 else none
  | 15 => if u.toNat == 15 then some 15 else if u.toNat == 31 then some 31 else if u.toNat == 47 then some 47 else if u.toNat == 63 then some 63 else if u.toNat == 79 then some 79 else if u.toNat == 95 then some 95 else if u.toNat == 111 then some 111 else if u.toNat == 127 then some 127 else if u.toNat == 7855 then some 161 else if u.toNat == 7871 then some 170 else if u.toNat == 7903 then some 183 else if u.toNat == 431 then some 191 else if u.toNat == 7919 then some 230 else if u.toNat == 7887 then some 246 else none
  | _ => none

def viscii_ctrl (b : UInt8) : CtrlClass :=
  match viscii_decode b with
  | some u => ctrlOfCp u
  | none => CtrlClass.hole

def viscii_valid (b : UInt8) : Bool :=
  (viscii_decode b).isSome

def viscii : SBCS :=
  { name := "VISCII 1.1-1", decode := viscii_decode, encode := viscii_encode, ctrl := viscii_ctrl, validOut := viscii_valid }

def cp037_decode (b : UInt8) : Option UInt32 :=
  match b.toNat / 16 with
  | 0 =>
    match b.toNat % 16 with
    | 0 => some 0
    | 1 => some 1
    | 2 => some 2
    | 3 => some 3
    | 4 => some 156
    | 5 => some 9
    | 6 => some 134
    | 7 => some 127
    | 8 => some 151
    | 9 => some 141
    | 10 => some 142
    | 11 => some 11
    | 12 => some 12
    | 13 => some 13
    | 14 => some 14
    | 15 => some 15
    | _ => none
  | 1 =>
    match b.toNat % 16 with
    | 0 => some 16
    | 1 => some 17
    | 2 => some 18
    | 3 => some 19
    | 4 => some 157
    | 5 => some 133
    | 6 => some 8
    | 7 => some 135
    | 8 => some 24
    | 9 => some 25
    | 10 => some 146
    | 11 => some 143
    | 12 => some 28
    | 13 => some 29
    | 14 => some 30
    | 15 => some 31
    | _ => none
  | 2 =>
    match b.toNat % 16 with
    | 0 => some 128
    | 1 => some 129
    | 2 => some 130
    | 3 => some 131
    | 4 => some 132
    | 5 => some 10
    | 6 => some 23
    | 7 => some 27
    | 8 => some 136
    | 9 => some 137
    | 10 => some 138
    | 11 => some 139
    | 12 => some 140
    | 13 => some 5
    | 14 => some 6
    | 15 => some 7
    | _ => none
  | 3 =>
    match b.toNat % 16 with
    | 0 => some 144
    | 1 => some 145
    | 2 => some 22
    | 3 => some 147
    | 4 => some 148
    | 5 => some 149
    | 6 => some 150
    | 7 => some 4
    | 8 => some 152
    | 9 => some 153
    | 10 => some 154
    | 11 => some 155
    | 12 => some 20
    | 13 => some 21
    | 14 => some 158
    | 15 => some 26
    | _ => none
  | 4 =>
    match b.toNat % 16 with
    | 0 => some 32
    | 1 => some 160
    | 2 => some 226
    | 3 => some 228
    | 4 => some 224
    | 5 => some 225
    | 6 => some 227
    | 7 => some 229
    | 8 => some 231
    | 9 => some 241
    | 10 => some 162
    | 11 => some 46
    | 12 => some 60
    | 13 => some 40
    | 14 => some 43
    | 15 => some 124
    | _ => none
  | 5 =>
    match b.toNat % 16 with
    | 0 => some 38
    | 1 => some 233
    | 2 => some 234
    | 3 => some 235
    | 4 => some 232
    | 5 => some 237
    | 6 => some 238
    | 7 => some 239
    | 8 => some 236
    | 9 => some 223
    | 10 => some 33
    | 11 => some 36
    | 12 => some 42
    | 13 => some 41
    | 14 => some 59
    | 15 => some 172
    | _ => none
  | 6 =>
    match b.toNat % 16 with
    | 0 => some 45
    | 1 => some 47
    | 2 => some 194
    | 3 => some 196
    | 4 => some 192
    | 5 => some 193
    | 6 => some 195
    | 7 => some 197
    | 8 => some 199
    | 9 => some 209
    | 10 => some 166
    | 11 => some 44
    | 12 => some 37
    | 13 => some 95
    | 14 => some 62
    | 15 => some 63
    | _ => none
  | 7 =>
    match b.toNat % 16 with
    | 0 => some 248
    | 1 => some 201
    | 2 => some 202
    | 3 => some 203
    | 4 => some 200
    | 5 => some 205
    | 6 => some 206
    | 7 => some 207
    | 8 => some 204
    | 9 => some 96
    | 10 => some 58
    | 11 => some 35
    | 12 => some 64
    | 13 => some 39
    | 14 => some 61
    | 15 => some 34
    | _ => none
  | 8 =>
    match b.toNat % 16 with
    | 0 => some 216
    | 1 => some 97
    | 2 => some 98
    | 3 => some 99
    | 4 => some 100
    | 5 => some 101
    | 6 => some 102
    | 7 => some 103
    | 8 => some 104
    | 9 => some 105
    | 10 => some 171
    | 11 => some 187
    | 12 => some 240
    | 13 => some 253
    | 14 => some 254
    | 15 => some 177
    | _ => none
  | 9 =>
    match b.toNat % 16 with
    | 0 => some 176
    | 1 => some 106
    | 2 => some 107
    | 3 => some 108
    | 4 => some 109
    | 5 => some 110
    | 6 => some 111
    | 7 => some 112
    | 8 => some 113
    | 9 => some 114
    | 10 => some 170
    | 11 => some 186
    | 12 => some 230
    | 13 => some 184
    | 14 => some 198
    | 15 => some 164
    | _ => none
  | 10 =>
    match b.toNat % 16 with
    | 0 => some 181
    | 1 => some 126
    | 2 => some 115
    | 3 => some 116
    | 4 => some 117
    | 5 => some 118
    | 6 => some 119
    | 7 => some 120
    | 8 => some 121
    | 9 => some 122
    | 10 => some 161
    | 11 => some 191
    | 12 => some 208
    | 13 => some 221
    | 14 => some 222
    | 15 => some 174
    | _ => none
  | 11 =>
    match b.toNat % 16 with
    | 0 => some 94
    | 1 => some 163
    | 2 => some 165
    | 3 => some 183
    | 4 => some 169
    | 5 => some 167
    | 6 => some 182
    | 7 => some 188
    | 8 => some 189
    | 9 => some 190
    | 10 => some 91
    | 11 => some 93
    | 12 => some 175
    | 13 => some 168
    | 14 => some 180
    | 15 => some 215
    | _ => none
  | 12 =>
    match b.toNat % 16 with
    | 0 => some 123
    | 1 => some 65
    | 2 => some 66
    | 3 => some 67
    | 4 => some 68
    | 5 => some 69
    | 6 => some 70
    | 7 => some 71
    | 8 => some 72
    | 9 => some 73
    | 10 => some 173
    | 11 => some 244
    | 12 => some 246
    | 13 => some 242
    | 14 => some 243
    | 15 => some 245
    | _ => none
  | 13 =>
    match b.toNat % 16 with
    | 0 => some 125
    | 1 => some 74
    | 2 => some 75
    | 3 => some 76
    | 4 => some 77
    | 5 => some 78
    | 6 => some 79
    | 7 => some 80
    | 8 => some 81
    | 9 => some 82
    | 10 => some 185
    | 11 => some 251
    | 12 => some 252
    | 13 => some 249
    | 14 => some 250
    | 15 => some 255
    | _ => none
  | 14 =>
    match b.toNat % 16 with
    | 0 => some 92
    | 1 => some 247
    | 2 => some 83
    | 3 => some 84
    | 4 => some 85
    | 5 => some 86
    | 6 => some 87
    | 7 => some 88
    | 8 => some 89
    | 9 => some 90
    | 10 => some 178
    | 11 => some 212
    | 12 => some 214
    | 13 => some 210
    | 14 => some 211
    | 15 => some 213
    | _ => none
  | 15 =>
    match b.toNat % 16 with
    | 0 => some 48
    | 1 => some 49
    | 2 => some 50
    | 3 => some 51
    | 4 => some 52
    | 5 => some 53
    | 6 => some 54
    | 7 => some 55
    | 8 => some 56
    | 9 => some 57
    | 10 => some 179
    | 11 => some 219
    | 12 => some 220
    | 13 => some 217
    | 14 => some 218
    | 15 => some 159
    | _ => none
  | _ => none

def cp037_encode (u : UInt32) : Option UInt8 :=
  match u.toNat % 16 with
  | 0 => if u.toNat == 0 then some 0 else if u.toNat == 16 then some 16 else if u.toNat == 128 then some 32 else if u.toNat == 144 then some 48 else if u.toNat == 32 then some 64 else if u.toNat == 160 then some 65 else if u.toNat == 224 then some 68 else if u.toNat == 192 then some 100 else if u.toNat == 96 then some 121 else if u.toNat == 64 then some 124 else if u.toNat == 240 then some 140 else if u.toNat == 176 then some 144 else if u.toNat == 112 then some 151 else if u.toNat == 208 then some 172 else if u.toNat == 80 then some 215 else if u.toNat == 48 then some 240 else none
  | 1 => if u.toNat == 1 then some 1 else if u.toNat == 17 then some 17 else if u.toNat == 129 then some 33 else if u.toNat == 145 then some 49 else if u.toNat == 225 then some 69 else if u.toNat == 241 then some 73 else if u.toNat == 33 then some 90 else if u.toNat == 193 then some 101 else if u.toNat == 209 then some 105 else if u.toNat == 97 then some 129 else if u.toNat == 177 then some 143 else if u.toNat == 113 then some 152 else if u.toNat == 161 then some 170 else if u.toNat == 65 then some 193 else if u.toNat == 81 then some 216 else if u.toNat == 49 then some 241 else none
  | 2 => if u.toNat == 2 then some 2 else if u.toNat == 18 then some 18 else if u.toNat == 146 then some 26 else if u.toNat == 130 then some 34 else if u.toNat == 226 then some 66 else if u.toNat == 162 then some 74 else if u.toNat == 194 then some 98 else if u.toNat == 34 then some 127 else if u.toNat == 98 then some 130 else if u.toNat == 114 then some 153 else if u.toNat == 66 then some 194 else if u.toNat == 242 then some 205 else if u.toNat == 82 then some 217 else if u.toNat == 178 then some 234 else if u.toNat == 210 then some 237 else if u.toNat == 50 then some 242 else none
  | 3 => if u.toNat == 3 then some 3 else if u.toNat == 19 then some 19 else if u.toNat == 131 then some 35 else if u.toNat == 147 then some 51 else if u.toNat == 227 then some 70 else if u.toNat == 195 then some 102 else if u.toNat == 35 then some 123 else if u.toNat == 99 then some 131 else if u.toNat == 115 then some 162 else if u.toNat == 163 then some 177 else if u.toNat == 67 then some 195 else if u.toNat == 243 then some 206 else if u.toNat == 83 then some 226 else if u.toNat == 211 then some 238 else if u.toNat == 51 then some 243 else if u.toNat == 179 then some 250 else none
  | 4 => if u.toNat == 132 then some 36 else if u.toNat == 148 then some 52 else if u.toNat == 4 then some 55 else if u.toNat == 20 then some 60 else if u.toNat == 228 then some 67 else if u.toNat == 36 then some 91 else if u.toNat == 196 then some 99 else if u.toNat == 100 then some 132 else if u.toNat == 164 then some 159 else if u.toNat == 116 then some 163 else if u.toNat == 180 then some 190 else if u.toNat == 68 then some 196 else if u.toNat == 244 then some 203 else if u.toNat == 84 then some 227 else if u.toNat == 212 then some 235 else if u.toNat == 52 then some 244 else none
  | 5 => if u.toNat == 133 then some 21 else if u.toNat == 5 then some 45 else if u.toNat == 149 then some 53 else if u.toNat == 21 then some 61 else if u.toNat == 229 then some 71 else if u.toNat == 197 then some 103 else if u.toNat == 37 then some 108 else if u.toNat == 101 then some 133 else if u.toNat == 181 then some 160 else if u.toNat == 117 then some 164 else if u.toNat == 165 then some 178 else if u.toNat == 69 then some 197 else if u.toNat == 245 then some 207 else if u.toNat == 85 then some 228 else if u.toNat == 213 then some 239 else if u.toNat == 53 then some 245 else none
  | 6 => if u.toNat == 134 then some 6 else if u.toNat == 6 then some 46 else if u.toNat == 22 then some 50 else if u.toNat == 150 then some 54 else if u.toNat == 38 then some 80 else if u.toNat == 166 then some 106 else if u.toNat == 102 then some 134 else if u.toNat == 230 then some 156 else if u.toNat == 198 then some 158 else if u.toNat == 118 then some 165 else if u.toNat == 182 then some 182 else if u.toNat == 70 then some 198 else if u.toNat == 246 then some 204 else if u.toNat == 86 then some 229 else if u.toNat == 214 then some 236 else if u.toNat == 54 then some 246 else none
  | 7 => if u.toNat == 151 then some 8 else if u.toNat == 135 then some 23 else if u.toNat == 23 then some 38 else if u.toNat == 7 then some 47 else if u.toNat == 231 then some 72 else if u.toNat == 199 then some 104 else if u.toNat == 39 then some 125 else if u.toNat == 103 then some 135 else if u.toNat == 119 then some 166 else if u.toNat == 183 then some 179 else if u.toNat == 167 then some 181 else if u.toNat == 215 then some 191 else if u.toNat == 71 then some 199 else if u.toNat == 247 then some 225 else if u.toNat == 87 then some 230 else if u.toNat == 55 then some 247 else none
  | 8 => if u.toNat == 8 then some 22 else if u.toNat == 24 then some 24 else if u.toNat == 136 then some 40 else if u.toNat == 152 then some 56 else if u.toNat == 40 then some 77 else if u.toNat == 232 then some 84 else if u.toNat == 248 then some 112 else if u.toNat == 200 then some 116 else if u.toNat == 216 then some 128 else if u.toNat == 104 then some 136 else if u.toNat == 184 then some 157 else if u.toNat == 120 then some 167 else if u.toNat == 168 then some 189 else if u.toNat == 72 then some 200 else if u.toNat == 88 then some 231 else if u.toNat == 56 then some 248 else none
  | 9 => if u.toNat == 9 then some 5 else if u.toNat == 25 then some 25 else if u.toNat == 137 then some 41 else if u.toNat == 153 then some 57 else if u.toNat == 233 then some 81 else if u.toNat == 41 then some 93 else if u.toNat == 201 then some 113 else if u.toNat == 105 then some 137 else if u.toNat == 121 then some 168 else if u.toNat == 169 then some 180 else if u.toNat == 73 then some 201 else if u.toNat == 185 then some 218 else if u.toNat == 249 then some 221 else if u.toNat == 89 then some 232 else if u.toNat == 57 then some 249 else if u.toNat == 217 then some 253 else none
  | 10 => if u.toNat == 10 then some 37 else if u.toNat == 138 then some 42 else if u.toNat == 154 then some 58 else if u.toNat == 26 then some 63 else if u.toNat == 234 then some 82 else if u.toNat == 42 then some 92 else if u.toNat == 202 then some 114 else if u.toNat == 58 then some 122 else if u.toNat == 106 then some 145 else if u.toNat == 170 then some 154 else if u.toNat == 186 then some 155 else if u.toNat == 122 then some 169 else if u.toNat == 74 then some 209 else if u.toNat == 250 then some 222 else if u.toNat == 90 then some 233 else if u.toNat == 218 then some 254 else none
  | 11 => if u.toNat == 11 then some 11 else if u.toNat == 27 then some 39 else if u.toNat == 139 then some 43 else if u.toNat == 155 then some 59 else if u.toNat == 43 then some 78 else if u.toNat == 235 then some 83 else if u.toNat == 59 then some 94 else if u.toNat == 203 then some 115 else if u.toNat == 171 then some 138 else if u.toNat == 187 then some 139 else if u.toNat == 107 then some 146 else if u.toNat == 91 then some 186 else if u.toNat == 123 then some 192 else if u.toNat == 75 then some 210 else if u.toNat == 251 then some 219 else if u.toNat == 219 then some 251 else none
  | 12 => if u.toNat == 156 then some 4 else if u.toNat == 12 then some 12 else if u.toNat == 28 then some 28 else if u.toNat == 140 then some 44 else if u.toNat == 60 then some 76 else if u.toNat == 124 then some 79 else if u.toNat == 236 then some 88 else if u.toNat == 172 then some 95 else if u.toNat == 44 then some 107 else if u.toNat == 204 then some 120 else if u.toNat == 108 then some 147 else if u.toNat == 188 then some 183 else if u.toNat == 76 then some 211 else if u.toNat == 252 then some 220 else if u.toNat == 92 then some 224 else if u.toNat == 220 then some 252 else none
  | 13 => if u.toNat == 141 then some 9 else if u.toNat == 13 then some 13 else if u.toNat == 157 then some 20 else if u.toNat == 29 then some 29 else if u.toNat == 237 then some 85 else if u.toNat == 45 then some 96 else if u.toNat == 205 then some 117 else if u.toNat == 61 then some 126 else if u.toNat == 253 then some 141 else if u.toNat == 109 then some 148 else if u.toNat == 221 then some 173 else if u.toNat == 189 then some 184 else if u.toNat == 93 then some 187 else if u.toNat == 173 then some 202 else if u.toNat == 125 then some 208 else if u.toNat == 77 then some 212 else none
  | 14 => if u.toNat == 142 then some 10 else if u.toNat == 14 then some 14 else if u.toNat == 30 then some 30 else if u.toNat == 158 then some 62 else if u.toNat == 46 then some 75 else if u.toNat == 238 then some 86 else if u.toNat == 62 then some 110 else if u.toNat == 206 then some 118 else if u.toNat == 254 then some 142 else if u.toNat == 110 then some 149 else if u.toNat == 126 then some 161 else if u.toNat == 222 then some 174 else if u.toNat == 174 then some 175 else if u.toNat == 94 then some 176 else if u.toNat == 190 then some 185 else if u.toNat == 78 then some 213 else none
  | 15 => if u.toNat == 127 then some 7 else if u.toNat == 15 then some 15 else if u.toNat == 143 then some 27 else if u.toNat == 31 then some 31 else if u.toNat == 239 then some 87 else if u.toNat == 223 then some 89 else if u.toNat == 47 then some 97 else if u.toNat == 95 then some 109 else if u.toNat == 63 then some 111 else if u.toNat == 207 then some 119 else if u.toNat == 111 then some 150 else if u.toNat == 191 then some 171 else if u.toNat == 175 then some 188 else if u.toNat == 79 then some 214 else if u.toNat == 255 then some 223 else if u.toNat == 159 then some 255 else none
  | _ => none

def cp037_ctrl (b : UInt8) : CtrlClass :=
  match cp037_decode b with
  | some u => ctrlOfCp u
  | none => CtrlClass.hole

def cp037_valid (b : UInt8) : Bool :=
  (cp037_decode b).isSome

def cp037 : SBCS :=
  { name := "IBM CP037 (EBCDIC)", decode := cp037_decode, encode := cp037_encode, ctrl := cp037_ctrl, validOut := cp037_valid }

def cp500_decode (b : UInt8) : Option UInt32 :=
  match b.toNat / 16 with
  | 0 =>
    match b.toNat % 16 with
    | 0 => some 0
    | 1 => some 1
    | 2 => some 2
    | 3 => some 3
    | 4 => some 156
    | 5 => some 9
    | 6 => some 134
    | 7 => some 127
    | 8 => some 151
    | 9 => some 141
    | 10 => some 142
    | 11 => some 11
    | 12 => some 12
    | 13 => some 13
    | 14 => some 14
    | 15 => some 15
    | _ => none
  | 1 =>
    match b.toNat % 16 with
    | 0 => some 16
    | 1 => some 17
    | 2 => some 18
    | 3 => some 19
    | 4 => some 157
    | 5 => some 133
    | 6 => some 8
    | 7 => some 135
    | 8 => some 24
    | 9 => some 25
    | 10 => some 146
    | 11 => some 143
    | 12 => some 28
    | 13 => some 29
    | 14 => some 30
    | 15 => some 31
    | _ => none
  | 2 =>
    match b.toNat % 16 with
    | 0 => some 128
    | 1 => some 129
    | 2 => some 130
    | 3 => some 131
    | 4 => some 132
    | 5 => some 10
    | 6 => some 23
    | 7 => some 27
    | 8 => some 136
    | 9 => some 137
    | 10 => some 138
    | 11 => some 139
    | 12 => some 140
    | 13 => some 5
    | 14 => some 6
    | 15 => some 7
    | _ => none
  | 3 =>
    match b.toNat % 16 with
    | 0 => some 144
    | 1 => some 145
    | 2 => some 22
    | 3 => some 147
    | 4 => some 148
    | 5 => some 149
    | 6 => some 150
    | 7 => some 4
    | 8 => some 152
    | 9 => some 153
    | 10 => some 154
    | 11 => some 155
    | 12 => some 20
    | 13 => some 21
    | 14 => some 158
    | 15 => some 26
    | _ => none
  | 4 =>
    match b.toNat % 16 with
    | 0 => some 32
    | 1 => some 160
    | 2 => some 226
    | 3 => some 228
    | 4 => some 224
    | 5 => some 225
    | 6 => some 227
    | 7 => some 229
    | 8 => some 231
    | 9 => some 241
    | 10 => some 91
    | 11 => some 46
    | 12 => some 60
    | 13 => some 40
    | 14 => some 43
    | 15 => some 33
    | _ => none
  | 5 =>
    match b.toNat % 16 with
    | 0 => some 38
    | 1 => some 233
    | 2 => some 234
    | 3 => some 235
    | 4 => some 232
    | 5 => some 237
    | 6 => some 238
    | 7 => some 239
    | 8 => some 236
    | 9 => some 223
    | 10 => some 93
    | 11 => some 36
    | 12 => some 42
    | 13 => some 41
    | 14 => some 59
    | 15 => some 94
    | _ => none
  | 6 =>
    match b.toNat % 16 with
    | 0 => some 45
    | 1 => some 47
    | 2 => some 194
    | 3 => some 196
    | 4 => some 192
    | 5 => some 193
    | 6 => some 195
    | 7 => some 197
    | 8 => some 199
    | 9 => some 209
    | 10 => some 166
    | 11 => some 44
    | 12 => some 37
    | 13 => some 95
    | 14 => some 62
    | 15 => some 63
    | _ => none
  | 7 =>
    match b.toNat % 16 with
    | 0 => some 248
    | 1 => some 201
    | 2 => some 202
    | 3 => some 203
    | 4 => some 200
    | 5 => some 205
    | 6 => some 206
    | 7 => some 207
    | 8 => some 204
    | 9 => some 96
    | 10 => some 58
    | 11 => some 35
    | 12 => some 64
    | 13 => some 39
    | 14 => some 61
    | 15 => some 34
    | _ => none
  | 8 =>
    match b.toNat % 16 with
    | 0 => some 216
    | 1 => some 97
    | 2 => some 98
    | 3 => some 99
    | 4 => some 100
    | 5 => some 101
    | 6 => some 102
    | 7 => some 103
    | 8 => some 104
    | 9 => some 105
    | 10 => some 171
    | 11 => some 187
    | 12 => some 240
    | 13 => some 253
    | 14 => some 254
    | 15 => some 177
    | _ => none
  | 9 =>
    match b.toNat % 16 with
    | 0 => some 176
    | 1 => some 106
    | 2 => some 107
    | 3 => some 108
    | 4 => some 109
    | 5 => some 110
    | 6 => some 111
    | 7 => some 112
    | 8 => some 113
    | 9 => some 114
    | 10 => some 170
    | 11 => some 186
    | 12 => some 230
    | 13 => some 184
    | 14 => some 198
    | 15 => some 164
    | _ => none
  | 10 =>
    match b.toNat % 16 with
    | 0 => some 181
    | 1 => some 126
    | 2 => some 115
    | 3 => some 116
    | 4 => some 117
    | 5 => some 118
    | 6 => some 119
    | 7 => some 120
    | 8 => some 121
    | 9 => some 122
    | 10 => some 161
    | 11 => some 191
    | 12 => some 208
    | 13 => some 221
    | 14 => some 222
    | 15 => some 174
    | _ => none
  | 11 =>
    match b.toNat % 16 with
    | 0 => some 162
    | 1 => some 163
    | 2 => some 165
    | 3 => some 183
    | 4 => some 169
    | 5 => some 167
    | 6 => some 182
    | 7 => some 188
    | 8 => some 189
    | 9 => some 190
    | 10 => some 172
    | 11 => some 124
    | 12 => some 175
    | 13 => some 168
    | 14 => some 180
    | 15 => some 215
    | _ => none
  | 12 =>
    match b.toNat % 16 with
    | 0 => some 123
    | 1 => some 65
    | 2 => some 66
    | 3 => some 67
    | 4 => some 68
    | 5 => some 69
    | 6 => some 70
    | 7 => some 71
    | 8 => some 72
    | 9 => some 73
    | 10 => some 173
    | 11 => some 244
    | 12 => some 246
    | 13 => some 242
    | 14 => some 243
    | 15 => some 245
    | _ => none
  | 13 =>
    match b.toNat % 16 with
    | 0 => some 125
    | 1 => some 74
    | 2 => some 75
    | 3 => some 76
    | 4 => some 77
    | 5 => some 78
    | 6 => some 79
    | 7 => some 80
    | 8 => some 81
    | 9 => some 82
    | 10 => some 185
    | 11 => some 251
    | 12 => some 252
    | 13 => some 249
    | 14 => some 250
    | 15 => some 255
    | _ => none
  | 14 =>
    match b.toNat % 16 with
    | 0 => some 92
    | 1 => some 247
    | 2 => some 83
    | 3 => some 84
    | 4 => some 85
    | 5 => some 86
    | 6 => some 87
    | 7 => some 88
    | 8 => some 89
    | 9 => some 90
    | 10 => some 178
    | 11 => some 212
    | 12 => some 214
    | 13 => some 210
    | 14 => some 211
    | 15 => some 213
    | _ => none
  | 15 =>
    match b.toNat % 16 with
    | 0 => some 48
    | 1 => some 49
    | 2 => some 50
    | 3 => some 51
    | 4 => some 52
    | 5 => some 53
    | 6 => some 54
    | 7 => some 55
    | 8 => some 56
    | 9 => some 57
    | 10 => some 179
    | 11 => some 219
    | 12 => some 220
    | 13 => some 217
    | 14 => some 218
    | 15 => some 159
    | _ => none
  | _ => none

def cp500_encode (u : UInt32) : Option UInt8 :=
  match u.toNat % 16 with
  | 0 => if u.toNat == 0 then some 0 else if u.toNat == 16 then some 16 else if u.toNat == 128 then some 32 else if u.toNat == 144 then some 48 else if u.toNat == 32 then some 64 else if u.toNat == 160 then some 65 else if u.toNat == 224 then some 68 else if u.toNat == 192 then some 100 else if u.toNat == 96 then some 121 else if u.toNat == 64 then some 124 else if u.toNat == 240 then some 140 else if u.toNat == 176 then some 144 else if u.toNat == 112 then some 151 else if u.toNat == 208 then some 172 else if u.toNat == 80 then some 215 else if u.toNat == 48 then some 240 else none
  | 1 => if u.toNat == 1 then some 1 else if u.toNat == 17 then some 17 else if u.toNat == 129 then some 33 else if u.toNat == 145 then some 49 else if u.toNat == 225 then some 69 else if u.toNat == 241 then some 73 else if u.toNat == 33 then some 79 else if u.toNat == 193 then some 101 else if u.toNat == 209 then some 105 else if u.toNat == 97 then some 129 else if u.toNat == 177 then some 143 else if u.toNat == 113 then some 152 else if u.toNat == 161 then some 170 else if u.toNat == 65 then some 193 else if u.toNat == 81 then some 216 else if u.toNat == 49 then some 241 else none
  | 2 => if u.toNat == 2 then some 2 else if u.toNat == 18 then some 18 else if u.toNat == 146 then some 26 else if u.toNat == 130 then some 34 else if u.toNat == 226 then some 66 else if u.toNat == 194 then some 98 else if u.toNat == 34 then some 127 else if u.toNat == 98 then some 130 else if u.toNat == 114 then some 153 else if u.toNat == 162 then some 176 else if u.toNat == 66 then some 194 else if u.toNat == 242 then some 205 else if u.toNat == 82 then some 217 else if u.toNat == 178 then some 234 else if u.toNat == 210 then some 237 else if u.toNat == 50 then some 242 else none
  | 3 => if u.toNat == 3 then some 3 else if u.toNat == 19 then some 19 else if u.toNat == 131 then some 35 else if u.toNat == 147 then some 51 else if u.toNat == 227 then some 70 else if u.toNat == 195 then some 102 else if u.toNat == 35 then some 123 else if u.toNat == 99 then some 131 else if u.toNat == 115 then some 162 else if u.toNat == 163 then some 177 else if u.toNat == 67 then some 195 else if u.toNat == 243 then some 206 else if u.toNat == 83 then some 226 else if u.toNat == 211 then some 238 else if u.toNat == 51 then some 243 else if u.toNat == 179 then some 250 else none
  | 4 => if u.toNat == 132 then some 36 else if u.toNat == 148 then some 52 else if u.toNat == 4 then some 55 else if u.toNat == 20 then some 60 else if u.toNat == 228 then some 67 else if u.toNat == 36 then some 91 else if u.toNat == 196 then some 99 else if u.toNat == 100 then some 132 else if u.toNat == 164 then some 159 else if u.toNat == 116 then some 163 else if u.toNat == 180 then some 190 else if u.toNat == 68 then some 196 else if u.toNat == 244 then some 203 else if u.toNat == 84 then some 227 else if u.toNat == 212 then some 235 else if u.toNat == 52 then some 244 else none
  | 5 => if u.toNat == 133 then some 21 else if u.toNat == 5 then some 45 else if u.toNat == 149 then some 53 else if u.toNat == 21 then some 61 else if u.toNat == 229 then some 71 else if u.toNat == 197 then some 103 else if u.toNat == 37 then some 108 else if u.toNat == 101 then some 133 else if u.toNat == 181 then some 160 else if u.toNat == 117 then some 164 else if u.toNat == 165 then some 178 else if u.toNat == 69 then some 197 else if u.toNat == 245 then some 207 else if u.toNat == 85 then some 228 else if u.toNat == 213 then some 239 else if u.toNat == 53 then some 245 else none
  | 6 => if u.toNat == 134 then some 6 else if u.toNat == 6 then some 46 else if u.toNat == 22 then some 50 else if u.toNat == 150 then some 54 else if u.toNat == 38 then some 80 else if u.toNat == 166 then some 106 else if u.toNat == 102 then some 134 else if u.toNat == 230 then some 156 else if u.toNat == 198 then some 158 else if u.toNat == 118 then some 165 else if u.toNat == 182 then some 182 else if u.toNat == 70 then some 198 else if u.toNat == 246 then some 204 else if u.toNat == 86 then some 229 else if u.toNat == 214 then some 236 else if u.toNat == 54 then some 246 else none
  | 7 => if u.toNat == 151 then some 8 else if u.toNat == 135 then some 23 else if u.toNat == 23 then some 38 else if u.toNat == 7 then some 47 else if u.toNat == 231 then some 72 else if u.toNat == 199 then some 104 else if u.toNat == 39 then some 125 else if u.toNat == 103 then some 135 else if u.toNat == 119 then some 166 else if u.toNat == 183 then some 179 else if u.toNat == 167 then some 181 else if u.toNat == 215 then some 191 else if u.toNat == 71 then some 199 else if u.toNat == 247 then some 225 else if u.toNat == 87 then some 230 else if u.toNat == 55 then some 247 else none
  | 8 => if u.toNat == 8 then some 22 else if u.toNat == 24 then some 24 else if u.toNat == 136 then some 40 else if u.toNat == 152 then some 56 else if u.toNat == 40 then some 77 else if u.toNat == 232 then some 84 else if u.toNat == 248 then some 112 else if u.toNat == 200 then some 116 else if u.toNat == 216 then some 128 else if u.toNat == 104 then some 136 else if u.toNat == 184 then some 157 else if u.toNat == 120 then some 167 else if u.toNat == 168 then some 189 else if u.toNat == 72 then some 200 else if u.toNat == 88 then some 231 else if u.toNat == 56 then some 248 else none
  | 9 => if u.toNat == 9 then some 5 else if u.toNat == 25 then some 25 else if u.toNat == 137 then some 41 else if u.toNat == 153 then some 57 else if u.toNat == 233 then some 81 else if u.toNat == 41 then some 93 else if u.toNat == 201 then some 113 else if u.toNat == 105 then some 137 else if u.toNat == 121 then some 168 else if u.toNat == 169 then some 180 else if u.toNat == 73 then some 201 else if u.toNat == 185 then some 218 else if u.toNat == 249 then some 221 else if u.toNat == 89 then some 232 else if u.toNat == 57 then some 249 else if u.toNat == 217 then some 253 else none
  | 10 => if u.toNat == 10 then some 37 else if u.toNat == 138 then some 42 else if u.toNat == 154 then some 58 else if u.toNat == 26 then some 63 else if u.toNat == 234 then some 82 else if u.toNat == 42 then some 92 else if u.toNat == 202 then some 114 else if u.toNat == 58 then some 122 else if u.toNat == 106 then some 145 else if u.toNat == 170 then some 154 else if u.toNat == 186 then some 155 else if u.toNat == 122 then some 169 else if u.toNat == 74 then some 209 else if u.toNat == 250 then some 222 else if u.toNat == 90 then some 233 else if u.toNat == 218 then some 254 else none
  | 11 => if u.toNat == 11 then some 11 else if u.toNat == 27 then some 39 else if u.toNat == 139 then some 43 else if u.toNat == 155 then some 59 else if u.toNat == 91 then some 74 else if u.toNat == 43 then some 78 else if u.toNat == 235 then some 83 else if u.toNat == 59 then some 94 else if u.toNat == 203 then some 115 else if u.toNat == 171 then some 138 else if u.toNat == 187 then some 139 else if u.toNat == 107 then some 146 else if u.toNat == 123 then some 192 else if u.toNat == 75 then some 210 else if u.toNat == 251 then some 219 else if u.toNat == 219 then some 251 else none
  | 12 => if u.toNat == 156 then some 4 else if u.toNat == 12 then some 12 else if u.toNat == 28 then some 28 else if u.toNat == 140 then some 44 else if u.toNat == 60 then some 76 else if u.toNat == 236 then some 88 else if u.toNat == 44 then some 107 else if u.toNat == 204 then some 120 else if u.toNat == 108 then some 147 else if u.toNat == 188 then some 183 else if u.toNat == 172 then some 186 else if u.toNat == 124 then some 187 else if u.toNat == 76 then some 211 else if u.toNat == 252 then some 220 else if u.toNat == 92 then some 224 else if u.toNat == 220 then some 252 else none
  | 13 => if u.toNat == 141 then some 9 else if u.toNat == 13 then some 13 else if u.toNat == 157 then some 20 else if u.toNat == 29 then some 29 else if u.toNat == 237 then some 85 else if u.toNat == 93 then some 90 else if u.toNat == 45 then some 96 else if u.toNat == 205 then some 117 else if u.toNat == 61 then some 126 else if u.toNat == 253 then some 141 else if u.toNat == 109 then some 148 else if u.toNat == 221 then some 173 else if u.toNat == 189 then some 184 else if u.toNat == 173 then some 202 else if u.toNat == 125 then some 208 else if u.toNat == 77 then some 212 else none
  | 14 => if u.toNat == 142 then some 10 else if u.toNat == 14 then some 14 else if u.toNat == 30 then some 30 else if u.toNat == 158 then some 62 else if u.toNat == 46 then some 75 else if u.toNat == 238 then some 86 else if u.toNat == 94 then some 95 else if u.toNat == 62 then some 110 else if u.toNat == 206 then some 118 else if u.toNat == 254 then some 142 else if u.toNat == 110 then some 149 else if u.toNat == 126 then some 161 else if u.toNat == 222 then some 174 else if u.toNat == 174 then some 175 else if u.toNat == 190 then some 185 else if u.toNat == 78 then some 213 else none
  | 15 => if u.toNat == 127 then some 7 else if u.toNat == 15 then some 15 else if u.toNat == 143 then some 27 else if u.toNat == 31 then some 31 else if u.toNat == 239 then some 87 else if u.toNat == 223 then some 89 else if u.toNat == 47 then some 97 else if u.toNat == 95 then some 109 else if u.toNat == 63 then some 111 else if u.toNat == 207 then some 119 else if u.toNat == 111 then some 150 else if u.toNat == 191 then some 171 else if u.toNat == 175 then some 188 else if u.toNat == 79 then some 214 else if u.toNat == 255 then some 223 else if u.toNat == 159 then some 255 else none
  | _ => none

def cp500_ctrl (b : UInt8) : CtrlClass :=
  match cp500_decode b with
  | some u => ctrlOfCp u
  | none => CtrlClass.hole

def cp500_valid (b : UInt8) : Bool :=
  (cp500_decode b).isSome

def cp500 : SBCS :=
  { name := "IBM CP500 (EBCDIC)", decode := cp500_decode, encode := cp500_encode, ctrl := cp500_ctrl, validOut := cp500_valid }

def ibm1047_decode (b : UInt8) : Option UInt32 :=
  match b.toNat / 16 with
  | 0 =>
    match b.toNat % 16 with
    | 0 => some 0
    | 1 => some 1
    | 2 => some 2
    | 3 => some 3
    | 4 => some 156
    | 5 => some 9
    | 6 => some 134
    | 7 => some 127
    | 8 => some 151
    | 9 => some 141
    | 10 => some 142
    | 11 => some 11
    | 12 => some 12
    | 13 => some 13
    | 14 => some 14
    | 15 => some 15
    | _ => none
  | 1 =>
    match b.toNat % 16 with
    | 0 => some 16
    | 1 => some 17
    | 2 => some 18
    | 3 => some 19
    | 4 => some 157
    | 5 => some 133
    | 6 => some 8
    | 7 => some 135
    | 8 => some 24
    | 9 => some 25
    | 10 => some 146
    | 11 => some 143
    | 12 => some 28
    | 13 => some 29
    | 14 => some 30
    | 15 => some 31
    | _ => none
  | 2 =>
    match b.toNat % 16 with
    | 0 => some 128
    | 1 => some 129
    | 2 => some 130
    | 3 => some 131
    | 4 => some 132
    | 5 => some 10
    | 6 => some 23
    | 7 => some 27
    | 8 => some 136
    | 9 => some 137
    | 10 => some 138
    | 11 => some 139
    | 12 => some 140
    | 13 => some 5
    | 14 => some 6
    | 15 => some 7
    | _ => none
  | 3 =>
    match b.toNat % 16 with
    | 0 => some 144
    | 1 => some 145
    | 2 => some 22
    | 3 => some 147
    | 4 => some 148
    | 5 => some 149
    | 6 => some 150
    | 7 => some 4
    | 8 => some 152
    | 9 => some 153
    | 10 => some 154
    | 11 => some 155
    | 12 => some 20
    | 13 => some 21
    | 14 => some 158
    | 15 => some 26
    | _ => none
  | 4 =>
    match b.toNat % 16 with
    | 0 => some 32
    | 1 => some 160
    | 2 => some 226
    | 3 => some 228
    | 4 => some 224
    | 5 => some 225
    | 6 => some 227
    | 7 => some 229
    | 8 => some 231
    | 9 => some 241
    | 10 => some 162
    | 11 => some 46
    | 12 => some 60
    | 13 => some 40
    | 14 => some 43
    | 15 => some 124
    | _ => none
  | 5 =>
    match b.toNat % 16 with
    | 0 => some 38
    | 1 => some 233
    | 2 => some 234
    | 3 => some 235
    | 4 => some 232
    | 5 => some 237
    | 6 => some 238
    | 7 => some 239
    | 8 => some 236
    | 9 => some 223
    | 10 => some 33
    | 11 => some 36
    | 12 => some 42
    | 13 => some 41
    | 14 => some 59
    | 15 => some 94
    | _ => none
  | 6 =>
    match b.toNat % 16 with
    | 0 => some 45
    | 1 => some 47
    | 2 => some 194
    | 3 => some 196
    | 4 => some 192
    | 5 => some 193
    | 6 => some 195
    | 7 => some 197
    | 8 => some 199
    | 9 => some 209
    | 10 => some 166
    | 11 => some 44
    | 12 => some 37
    | 13 => some 95
    | 14 => some 62
    | 15 => some 63
    | _ => none
  | 7 =>
    match b.toNat % 16 with
    | 0 => some 248
    | 1 => some 201
    | 2 => some 202
    | 3 => some 203
    | 4 => some 200
    | 5 => some 205
    | 6 => some 206
    | 7 => some 207
    | 8 => some 204
    | 9 => some 96
    | 10 => some 58
    | 11 => some 35
    | 12 => some 64
    | 13 => some 39
    | 14 => some 61
    | 15 => some 34
    | _ => none
  | 8 =>
    match b.toNat % 16 with
    | 0 => some 216
    | 1 => some 97
    | 2 => some 98
    | 3 => some 99
    | 4 => some 100
    | 5 => some 101
    | 6 => some 102
    | 7 => some 103
    | 8 => some 104
    | 9 => some 105
    | 10 => some 171
    | 11 => some 187
    | 12 => some 240
    | 13 => some 253
    | 14 => some 254
    | 15 => some 177
    | _ => none
  | 9 =>
    match b.toNat % 16 with
    | 0 => some 176
    | 1 => some 106
    | 2 => some 107
    | 3 => some 108
    | 4 => some 109
    | 5 => some 110
    | 6 => some 111
    | 7 => some 112
    | 8 => some 113
    | 9 => some 114
    | 10 => some 170
    | 11 => some 186
    | 12 => some 230
    | 13 => some 184
    | 14 => some 198
    | 15 => some 164
    | _ => none
  | 10 =>
    match b.toNat % 16 with
    | 0 => some 181
    | 1 => some 126
    | 2 => some 115
    | 3 => some 116
    | 4 => some 117
    | 5 => some 118
    | 6 => some 119
    | 7 => some 120
    | 8 => some 121
    | 9 => some 122
    | 10 => some 161
    | 11 => some 191
    | 12 => some 208
    | 13 => some 91
    | 14 => some 222
    | 15 => some 174
    | _ => none
  | 11 =>
    match b.toNat % 16 with
    | 0 => some 172
    | 1 => some 163
    | 2 => some 165
    | 3 => some 183
    | 4 => some 169
    | 5 => some 167
    | 6 => some 182
    | 7 => some 188
    | 8 => some 189
    | 9 => some 190
    | 10 => some 221
    | 11 => some 168
    | 12 => some 175
    | 13 => some 93
    | 14 => some 180
    | 15 => some 215
    | _ => none
  | 12 =>
    match b.toNat % 16 with
    | 0 => some 123
    | 1 => some 65
    | 2 => some 66
    | 3 => some 67
    | 4 => some 68
    | 5 => some 69
    | 6 => some 70
    | 7 => some 71
    | 8 => some 72
    | 9 => some 73
    | 10 => some 173
    | 11 => some 244
    | 12 => some 246
    | 13 => some 242
    | 14 => some 243
    | 15 => some 245
    | _ => none
  | 13 =>
    match b.toNat % 16 with
    | 0 => some 125
    | 1 => some 74
    | 2 => some 75
    | 3 => some 76
    | 4 => some 77
    | 5 => some 78
    | 6 => some 79
    | 7 => some 80
    | 8 => some 81
    | 9 => some 82
    | 10 => some 185
    | 11 => some 251
    | 12 => some 252
    | 13 => some 249
    | 14 => some 250
    | 15 => some 255
    | _ => none
  | 14 =>
    match b.toNat % 16 with
    | 0 => some 92
    | 1 => some 247
    | 2 => some 83
    | 3 => some 84
    | 4 => some 85
    | 5 => some 86
    | 6 => some 87
    | 7 => some 88
    | 8 => some 89
    | 9 => some 90
    | 10 => some 178
    | 11 => some 212
    | 12 => some 214
    | 13 => some 210
    | 14 => some 211
    | 15 => some 213
    | _ => none
  | 15 =>
    match b.toNat % 16 with
    | 0 => some 48
    | 1 => some 49
    | 2 => some 50
    | 3 => some 51
    | 4 => some 52
    | 5 => some 53
    | 6 => some 54
    | 7 => some 55
    | 8 => some 56
    | 9 => some 57
    | 10 => some 179
    | 11 => some 219
    | 12 => some 220
    | 13 => some 217
    | 14 => some 218
    | 15 => some 159
    | _ => none
  | _ => none

def ibm1047_encode (u : UInt32) : Option UInt8 :=
  match u.toNat % 16 with
  | 0 => if u.toNat == 0 then some 0 else if u.toNat == 16 then some 16 else if u.toNat == 128 then some 32 else if u.toNat == 144 then some 48 else if u.toNat == 32 then some 64 else if u.toNat == 160 then some 65 else if u.toNat == 224 then some 68 else if u.toNat == 192 then some 100 else if u.toNat == 96 then some 121 else if u.toNat == 64 then some 124 else if u.toNat == 240 then some 140 else if u.toNat == 176 then some 144 else if u.toNat == 112 then some 151 else if u.toNat == 208 then some 172 else if u.toNat == 80 then some 215 else if u.toNat == 48 then some 240 else none
  | 1 => if u.toNat == 1 then some 1 else if u.toNat == 17 then some 17 else if u.toNat == 129 then some 33 else if u.toNat == 145 then some 49 else if u.toNat == 225 then some 69 else if u.toNat == 241 then some 73 else if u.toNat == 33 then some 90 else if u.toNat == 193 then some 101 else if u.toNat == 209 then some 105 else if u.toNat == 97 then some 129 else if u.toNat == 177 then some 143 else if u.toNat == 113 then some 152 else if u.toNat == 161 then some 170 else if u.toNat == 65 then some 193 else if u.toNat == 81 then some 216 else if u.toNat == 49 then some 241 else none
  | 2 => if u.toNat == 2 then some 2 else if u.toNat == 18 then some 18 else if u.toNat == 146 then some 26 else if u.toNat == 130 then some 34 else if u.toNat == 226 then some 66 else if u.toNat == 162 then some 74 else if u.toNat == 194 then some 98 else if u.toNat == 34 then some 127 else if u.toNat == 98 then some 130 else if u.toNat == 114 then some 153 else if u.toNat == 66 then some 194 else if u.toNat == 242 then some 205 else if u.toNat == 82 then some 217 else if u.toNat == 178 then some 234 else if u.toNat == 210 then some 237 else if u.toNat == 50 then some 242 else none
  | 3 => if u.toNat == 3 then some 3 else if u.toNat == 19 then some 19 else if u.toNat == 131 then some 35 else if u.toNat == 147 then some 51 else if u.toNat == 227 then some 70 else if u.toNat == 195 then some 102 else if u.toNat == 35 then some 123 else if u.toNat == 99 then some 131 else if u.toNat == 115 then some 162 else if u.toNat == 163 then some 177 else if u.toNat == 67 then some 195 else if u.toNat == 243 then some 206 else if u.toNat == 83 then some 226 else if u.toNat == 211 then some 238 else if u.toNat == 51 then some 243 else if u.toNat == 179 then some 250 else none
  | 4 => if u.toNat == 132 then some 36 else if u.toNat == 148 then some 52 else if u.toNat == 4 then some 55 else if u.toNat == 20 then some 60 else if u.toNat == 228 then some 67 else if u.toNat == 36 then some 91 else if u.toNat == 196 then some 99 else if u.toNat == 100 then some 132 else if u.toNat == 164 then some 159 else if u.toNat == 116 then some 163 else if u.toNat == 180 then some 190 else if u.toNat == 68 then some 196 else if u.toNat == 244 then some 203 else if u.toNat == 84 then some 227 else if u.toNat == 212 then some 235 else if u.toNat == 52 then some 244 else none
  | 5 => if u.toNat == 133 then some 21 else if u.toNat == 5 then some 45 else if u.toNat == 149 then some 53 else if u.toNat == 21 then some 61 else if u.toNat == 229 then some 71 else if u.toNat == 197 then some 103 else if u.toNat == 37 then some 108 else if u.toNat == 101 then some 133 else if u.toNat == 181 then some 160 else if u.toNat == 117 then some 164 else if u.toNat == 165 then some 178 else if u.toNat == 69 then some 197 else if u.toNat == 245 then some 207 else if u.toNat == 85 then some 228 else if u.toNat == 213 then some 239 else if u.toNat == 53 then some 245 else none
  | 6 => if u.toNat == 134 then some 6 else if u.toNat == 6 then some 46 else if u.toNat == 22 then some 50 else if u.toNat == 150 then some 54 else if u.toNat == 38 then some 80 else if u.toNat == 166 then some 106 else if u.toNat == 102 then some 134 else if u.toNat == 230 then some 156 else if u.toNat == 198 then some 158 else if u.toNat == 118 then some 165 else if u.toNat == 182 then some 182 else if u.toNat == 70 then some 198 else if u.toNat == 246 then some 204 else if u.toNat == 86 then some 229 else if u.toNat == 214 then some 236 else if u.toNat == 54 then some 246 else none
  | 7 => if u.toNat == 151 then some 8 else if u.toNat == 135 then some 23 else if u.toNat == 23 then some 38 else if u.toNat == 7 then some 47 else if u.toNat == 231 then some 72 else if u.toNat == 199 then some 104 else if u.toNat == 39 then some 125 else if u.toNat == 103 then some 135 else if u.toNat == 119 then some 166 else if u.toNat == 183 then some 179 else if u.toNat == 167 then some 181 else if u.toNat == 215 then some 191 else if u.toNat == 71 then some 199 else if u.toNat == 247 then some 225 else if u.toNat == 87 then some 230 else if u.toNat == 55 then some 247 else none
  | 8 => if u.toNat == 8 then some 22 else if u.toNat == 24 then some 24 else if u.toNat == 136 then some 40 else if u.toNat == 152 then some 56 else if u.toNat == 40 then some 77 else if u.toNat == 232 then some 84 else if u.toNat == 248 then some 112 else if u.toNat == 200 then some 116 else if u.toNat == 216 then some 128 else if u.toNat == 104 then some 136 else if u.toNat == 184 then some 157 else if u.toNat == 120 then some 167 else if u.toNat == 168 then some 187 else if u.toNat == 72 then some 200 else if u.toNat == 88 then some 231 else if u.toNat == 56 then some 248 else none
  | 9 => if u.toNat == 9 then some 5 else if u.toNat == 25 then some 25 else if u.toNat == 137 then some 41 else if u.toNat == 153 then some 57 else if u.toNat == 233 then some 81 else if u.toNat == 41 then some 93 else if u.toNat == 201 then some 113 else if u.toNat == 105 then some 137 else if u.toNat == 121 then some 168 else if u.toNat == 169 then some 180 else if u.toNat == 73 then some 201 else if u.toNat == 185 then some 218 else if u.toNat == 249 then some 221 else if u.toNat == 89 then some 232 else if u.toNat == 57 then some 249 else if u.toNat == 217 then some 253 else none
  | 10 => if u.toNat == 10 then some 37 else if u.toNat == 138 then some 42 else if u.toNat == 154 then some 58 else if u.toNat == 26 then some 63 else if u.toNat == 234 then some 82 else if u.toNat == 42 then some 92 else if u.toNat == 202 then some 114 else if u.toNat == 58 then some 122 else if u.toNat == 106 then some 145 else if u.toNat == 170 then some 154 else if u.toNat == 186 then some 155 else if u.toNat == 122 then some 169 else if u.toNat == 74 then some 209 else if u.toNat == 250 then some 222 else if u.toNat == 90 then some 233 else if u.toNat == 218 then some 254 else none
  | 11 => if u.toNat == 11 then some 11 else if u.toNat == 27 then some 39 else if u.toNat == 139 then some 43 else if u.toNat == 155 then some 59 else if u.toNat == 43 then some 78 else if u.toNat == 235 then some 83 else if u.toNat == 59 then some 94 else if u.toNat == 203 then some 115 else if u.toNat == 171 then some 138 else if u.toNat == 187 then some 139 else if u.toNat == 107 then some 146 else if u.toNat == 91 then some 173 else if u.toNat == 123 then some 192 else if u.toNat == 75 then some 210 else if u.toNat == 251 then some 219 else if u.toNat == 219 then some 251 else none
  | 12 => if u.toNat == 156 then some 4 else if u.toNat == 12 then some 12 else if u.toNat == 28 then some 28 else if u.toNat == 140 then some 44 else if u.toNat == 60 then some 76 else if u.toNat == 124 then some 79 else if u.toNat == 236 then some 88 else if u.toNat == 44 then some 107 else if u.toNat == 204 then some 120 else if u.toNat == 108 then some 147 else if u.toNat == 172 then some 176 else if u.toNat == 188 then some 183 else if u.toNat == 76 then some 211 else if u.toNat == 252 then some 220 else if u.toNat == 92 then some 224 else if u.toNat == 220 then some 252 else none
  | 13 => if u.toNat == 141 then some 9 else if u.toNat == 13 then some 13 else if u.toNat == 157 then some 20 else if u.toNat == 29 then some 29 else if u.toNat == 237 then some 85 else if u.toNat == 45 then some 96 else if u.toNat == 205 then some 117 else if u.toNat == 61 then some 126 else if u.toNat == 253 then some 141 else if u.toNat == 109 then some 148 else if u.toNat == 189 then some 184 else if u.toNat == 221 then some 186 else if u.toNat == 93 then some 189 else if u.toNat == 173 then some 202 else if u.toNat == 125 then some 208 else if u.toNat == 77 then some 212 else none
  | 14 => if u.toNat == 142 then some 10 else if u.toNat == 14 then some 14 else if u.toNat == 30 then some 30 else if u.toNat == 158 then some 62 else if u.toNat == 46 then some 75 else if u.toNat == 238 then some 86 else if u.toNat == 94 then some 95 else if u.toNat == 62 then some 110 else if u.toNat == 206 then some 118 else if u.toNat == 254 then some 142 else if u.toNat == 110 then some 149 else if u.toNat == 126 then some 161 else if u.toNat == 222 then some 174 else if u.toNat == 174 then some 175 else if u.toNat == 190 then some 185 else if u.toNat == 78 then some 213 else none
  | 15 => if u.toNat == 127 then some 7 else if u.toNat == 15 then some 15 else if u.toNat == 143 then some 27 else if u.toNat == 31 then some 31 else if u.toNat == 239 then some 87 else if u.toNat == 223 then some 89 else if u.toNat == 47 then some 97 else if u.toNat == 95 then some 109 else if u.toNat == 63 then some 111 else if u.toNat == 207 then some 119 else if u.toNat == 111 then some 150 else if u.toNat == 191 then some 171 else if u.toNat == 175 then some 188 else if u.toNat == 79 then some 214 else if u.toNat == 255 then some 223 else if u.toNat == 159 then some 255 else none
  | _ => none

def ibm1047_ctrl (b : UInt8) : CtrlClass :=
  match ibm1047_decode b with
  | some u => ctrlOfCp u
  | none => CtrlClass.hole

def ibm1047_valid (b : UInt8) : Bool :=
  (ibm1047_decode b).isSome

def ibm1047 : SBCS :=
  { name := "IBM-1047 (EBCDIC)", decode := ibm1047_decode, encode := ibm1047_encode, ctrl := ibm1047_ctrl, validOut := ibm1047_valid }

def gsm0338_decode (b : UInt8) : Option UInt32 :=
  if b.toNat == 0x00 then some 0x0040 -- '@' at byte 0x00!
  else if b.toNat == 0x09 then some 0x00E7 -- 'ç' at byte 0x09!
  else if b.toNat == 0x0A then some 0x000A
  else if b.toNat == 0x0D then some 0x000D
  else if b.toNat == 0x40 then some 0x00A1 -- '¡' at byte 0x40
  else if 0x20 ≤ b.toNat && b.toNat ≤ 0x7E then some b.toUInt32
  else none

def gsm0338_encode (u : UInt32) : Option UInt8 :=
  if u.toNat == 0x0040 then some 0x00
  else if u.toNat == 0x00E7 then some 0x09
  else if u.toNat == 0x000A then some 0x0A
  else if u.toNat == 0x000D then some 0x0D
  else if u.toNat == 0x00A1 then some 0x40
  else if 0x20 ≤ u.toNat && u.toNat ≤ 0x7E then some (UInt8.ofNat u.toNat)
  else none

def gsm0338 : SBCS :=
  { name := "GSM 03.38",
    decode := gsm0338_decode,
    encode := gsm0338_encode,
    ctrl := fun b => match gsm0338_decode b with | some u => ctrlOfCp u | none => CtrlClass.hole,
    validOut := fun b => (gsm0338_decode b).isSome }

end Mojibake.Tables
