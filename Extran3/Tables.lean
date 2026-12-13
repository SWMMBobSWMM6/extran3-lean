/-!
# BLOCK DATA: the three tables of normalized conduit properties (listing lines 7-60 of BLKDAT)

Each table is 26 rows (depth/full depth = 0, 0.04, ..., 1.00) by 5 conduit classes:
1 circular, 2 rectangular, 3 horseshoe, 4 egg, 5 basket-handle.  The values are the DATA
statements of the 1981 listing, times 10,000, read from `port/blkdat.f` by a script
(`tools/tables.py`), not typed by hand.  The listing came through OCR, so the checks below
are also checks on the transcription: a misread digit would most likely break one of them.
-/
namespace Extran3

/-- Normalized area, ANORM(26,5) x 10^4. -/
def anormT : List (List Nat) :=
  [[0, 134, 374, 680, 1033, 1423, 1845, 2292, 2759, 3242, 3736, 4237, 4745, 5255, 5763, 6264, 6758, 7241, 7708, 8154, 8576, 8967, 9320, 9626, 9866, 10000],
   [0, 400, 800, 1200, 1600, 2000, 2400, 2800, 3200, 3600, 4000, 4400, 4800, 5200, 5600, 6000, 6400, 6800, 7200, 7600, 8000, 8400, 8800, 9200, 9600, 10000],
   [0, 181, 508, 908, 1326, 1757, 2201, 2655, 3118, 3587, 4064, 4542, 5023, 5506, 5987, 6462, 6931, 7387, 7829, 8253, 8652, 9022, 9356, 9645, 9873, 10000],
   [0, 150, 400, 550, 850, 1200, 1555, 1900, 2250, 2750, 3200, 3700, 4200, 4700, 5150, 5700, 6200, 6800, 7300, 7800, 8350, 8850, 9250, 9550, 9800, 10000],
   [0, 173, 457, 828, 1271, 1765, 2270, 2775, 3280, 3780, 4270, 4765, 5260, 5740, 6220, 6690, 7160, 7610, 8030, 8390, 8770, 9110, 9410, 9680, 9880, 10000]]

/-- Normalized hydraulic radius, HRNORM(26,5) x 10^4. -/
def hrnormT : List (List Nat) :=
  [[100, 1048, 2052, 3016, 3944, 4824, 5664, 6456, 7204, 7912, 8568, 9176, 9736, 10240, 10700, 11100, 11440, 11740, 11940, 12100, 12170, 12150, 12030, 11780, 11320, 10000],
   [0, 400, 800, 1200, 1600, 2000, 2400, 2800, 3200, 3600, 4000, 4400, 4800, 5200, 5600, 6000, 6400, 6800, 7200, 7600, 8000, 8400, 8800, 9200, 9600, 10000],
   [100, 1040, 2065, 3243, 4322, 5284, 6147, 6927, 7636, 8268, 8873, 9417, 9905, 10360, 10770, 11130, 11430, 11690, 11890, 12020, 12080, 12060, 11950, 11700, 11260, 10000],
   [100, 970, 2160, 3020, 3860, 4650, 5360, 6110, 6760, 7350, 7910, 8540, 9040, 9410, 10080, 10450, 10760, 11150, 11460, 11620, 11860, 11930, 11860, 11620, 11070, 10000],
   [100, 952, 1890, 2730, 3690, 4630, 5600, 6530, 7430, 8220, 8830, 9490, 9990, 10550, 10950, 11410, 11610, 11880, 12060, 12060, 12060, 12050, 11960, 11680, 11270, 10000]]

/-- Normalized surface width, TWNORM(26,5) x 10^4. -/
def twnormT : List (List Nat) :=
  [[3919, 3919, 5426, 6499, 7332, 8000, 8542, 8980, 9330, 9600, 9798, 9928, 9992, 9992, 9928, 9798, 9600, 9330, 8980, 8542, 8000, 7332, 6499, 5426, 3919, 3919],
   [10000, 10000, 10000, 10000, 10000, 10000, 10000, 10000, 10000, 10000, 10000, 10000, 10000, 10000, 10000, 10000, 10000, 10000, 10000, 10000, 10000, 10000, 10000, 10000, 10000, 10000],
   [5878, 5878, 8772, 8900, 9028, 9156, 9284, 9412, 9540, 9668, 9798, 9928, 9992, 9992, 9928, 9798, 9600, 9330, 8980, 8542, 8000, 7332, 6499, 5426, 3919, 3919],
   [2980, 2980, 4330, 5080, 5820, 6420, 6960, 7460, 7910, 8360, 8660, 8960, 9260, 9560, 9700, 9850, 10000, 9850, 9700, 9400, 8960, 8360, 7640, 6420, 3100, 3100],
   [4900, 4900, 6670, 8200, 9300, 10000, 10000, 10000, 9970, 9940, 9880, 9820, 9670, 9480, 9280, 9040, 8740, 8420, 7980, 7500, 6970, 6370, 5670, 4670, 3420, 3420]]


/-- Entry (row i, class k), both counted from 0; 0 outside the table. -/
def cell (t : List (List Nat)) (k i : Nat) : Nat := (t.getD k []).getD i 0

def anorm (k i : Nat) : Nat := cell anormT k i
def hrnorm (k i : Nat) : Nat := cell hrnormT k i
def twnorm (k i : Nat) : Nat := cell twnormT k i

/-- Every table has 5 columns of 26 rows. -/
theorem tables_shape :
    anormT.length = 5 ∧ hrnormT.length = 5 ∧ twnormT.length = 5 ∧
    anormT.all (fun c => c.length == 26) ∧ hrnormT.all (fun c => c.length == 26) ∧
    twnormT.all (fun c => c.length == 26) := by decide

/-- Area starts at 0 and ends at 1 for every class. -/
theorem anorm_ends : ∀ k, k < 5 → anorm k 0 = 0 ∧ anorm k 25 = 10000 := by decide

/-- Area rises strictly from row to row, in every class.  No row of any area table is out
of order. -/
theorem anorm_strict : ∀ k, k < 5 → ∀ i, i < 25 → anorm k i < anorm k (i + 1) := by decide

/-- The radius table ends at 1 (the full-pipe radius) in every class. -/
theorem hrnorm_full : ∀ k, k < 5 → hrnorm k 25 = 10000 := by decide

/-- The radius at zero depth is 0.01 of the full radius, not zero, in the four tabulated
closed shapes.  TRANSX divides by HRAD**1.33333, so this is what keeps an empty pipe from
dividing by zero. -/
theorem hrnorm_zero_depth : ∀ k, k < 5 → k ≠ 1 → hrnorm k 0 = 100 := by decide

/-- Class 2 (rectangular) has a radius column that is just depth/full depth, with zero at
zero depth.  The listing says DO NOT USE; HYDRAD and DEPTHX branch around it. -/
theorem hrnorm_rect_is_linear : ∀ i, i < 26 → hrnorm 1 i = 400 * i := by decide
theorem anorm_rect_is_linear : ∀ i, i < 26 → anorm 1 i = 400 * i := by decide
theorem twnorm_rect_is_one : ∀ i, i < 26 → twnorm 1 i = 10000 := by decide

/-- The width at zero depth is the width at 0.04 of full depth (rows 1 and 2 are equal), and
the width at full depth is the width at 0.96 (rows 25 and 26 are equal), in every class.
A pipe that is empty or exactly full still has surface width in the table. -/
theorem twnorm_end_rows : ∀ k, k < 5 → twnorm k 0 = twnorm k 1 ∧ twnorm k 25 = twnorm k 24 := by
  decide

/-- No width entry is zero. -/
theorem twnorm_pos : ∀ k, k < 5 → ∀ i, i < 26 → 0 < twnorm k i := by decide

/-- The circular width table is exactly symmetric about half depth. -/
theorem twnorm_circ_symmetric : ∀ i, i < 26 → twnorm 0 i = twnorm 0 (25 - i) := by decide

/-- The circular area table is symmetric to the fourth decimal, A(d) + A(1-d) = 1, in all but
two pairs of rows, which are short by 0.0001. -/
theorem anorm_circ_symmetric :
    ∀ i, i < 26 → anorm 0 i + anorm 0 (25 - i) = 10000 ∨ anorm 0 i + anorm 0 (25 - i) = 9999 := by
  decide
/-- The two pairs: depth 0.20 with 0.80 (0.1423 + 0.8576) and depth 0.24 with 0.76
(0.1845 + 0.8154). -/
theorem anorm_circ_short_pairs :
    ∀ i, i < 13 → (anorm 0 i + anorm 0 (25 - i) = 9999 ↔ i = 5 ∨ i = 6) := by decide

/-- The radius peaks above the full-pipe value and comes back to it: the maximum of the
circular column is 1.217 at 0.80 of full depth. -/
theorem hrnorm_circ_peak : ∀ i, i < 26 → hrnorm 0 i ≤ hrnorm 0 20 := by decide
example : hrnorm 0 20 = 12170 := by decide

/-- Adjacent strict increase gives increase between any two rows. -/
theorem anorm_mono (k : Nat) (hk : k < 5) (i j : Nat) (hij : i ≤ j) (hj : j ≤ 25) :
    anorm k i ≤ anorm k j := by
  induction j with
  | zero => have : i = 0 := by omega
            subst this; exact Nat.le_refl _
  | succ n ih =>
    rcases Nat.lt_or_ge i (n + 1) with h | h
    · have h1 := ih (by omega) (by omega)
      have h2 := anorm_strict k hk n (by omega)
      omega
    · have : i = n + 1 := by omega
      subst this; exact Nat.le_refl _

end Extran3
