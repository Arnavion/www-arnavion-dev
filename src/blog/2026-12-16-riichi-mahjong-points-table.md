---
title: '2026-12-16 An alternative format for the riichi mahjong points table'
date: '2026-12-16T00:00:00Z'
---

There are two common formats for this table, but I came up with an alternative format that was much easier for me to memorize, and which I haven't found anywhere else on the internet, so I'm sharing it here.

<section>
<div class="inset-table-container">
<table>
<tbody>
<tr><th>tsumo</th><th>1</th><th>2</th><th>3</th><th>4</th></tr>
<tr><th rowspan="2">30</th><td>3</td><td>5</td><td>10</td><td>20</td><td>39</td><td>77</td></tr>
<tr><td colspan="2"></td><td>15</td><td>29</td><td>58</td><td>116</td></tr>
<tr><th rowspan="2">40</th><td>4</td><td>7</td><td>13</td><td>26</td><td>52</td><td></td></tr>
<tr><td colspan="2"></td><td>20</td><td>39</td><td>77</td><td></td></tr>
<tr><th rowspan="2">50</th><td>4</td><td>8</td><td>16</td><td>32</td><td>64</td><td></td></tr>
<tr><td colspan="2"></td><td>24</td><td>48</td><td>96</td><td></td></tr>
<tr><th rowspan="2">70</th><td>6</td><td>12</td><td>23</td><td>45</td><td></td><td></td></tr>
<tr><td colspan="2"></td><td>34</td><td>68</td><td></td><td></td></tr>
<tr><th rowspan="2">90</th><td>8</td><td>15</td><td>29</td><td>58</td><td></td><td></td></tr>
<tr><td colspan="2"></td><td>44</td><td>87</td><td></td><td></td></tr>
<tr><th rowspan="2">110</th><td>9</td><td>18</td><td>36</td><td>71</td><td></td><td></td></tr>
<tr><td colspan="2"></td><td>53</td><td>106</td><td></td><td></td></tr>
<tr><th></th><th colspan="2">ron</th><th>1</th><th>2</th><th>3</th><th>4</th></tr>
</tbody>
</table>

<div>
To use this table, first look up the fu in the first column to find the right pair of rows. Then find the cell in the first row of the pair corresponding to the han, using the top "tsumo" row in case of tsumo and the bottom "ron" row in case of ron. The points are then held in this cell and/or its right and down neighbors. Since the ron han columns are the same as the tsumo han columns but offset by 2, one can also just look up the ko ron cell as the H+2th cell in the first row.

<div class="inset-table-container">
<table>
<tbody>
<tr><th>tsumo</th><th>...</th><th>H han</th><th colspan="2">...</th></tr>
<tr><th rowspan="2">F fu</th><td>...</td><td>KT</td><td>OT</td><td>KR</td></tr>
<tr><td colspan="3">...</td><td>OR</td></tr>
<tr><th>ron</th><th colspan="3">...</th><th>H han</th></tr>
</tbody>
</table>

<div>
Ko tsumo: KT/OT, ie the Hth and H+1th cells of the first row.

Oya tsumo: OT all, ie the H+1th cell of the first row.

Ko ron: KR, ie the H+2th cell of the first row.

Oya ron: OR, ie the Hth cell of the second row.
</div>
</div>

Examples:

- Ko, tsumo, 3 han 30 fu: use the 30 fu rows -> use the 3rd and 3 + 1 = 4th cell of the first row -> 10/20
- Ko, ron, 2 han 40 fu: use the 40 fu rows -> use the 2 + 2 = 4th cell of the first row -> 26
- Oya, tsumo, 1 han 60 fu: equivalent to 2 han 30 fu -> use the 30 fu rows -> use the 2 + 1 = 3rd cell of the first row -> 10 all
- Oya, ron, 3 han 25 fu: equivalent to 2 han 50 fu -> use the 50 fu rows -> use the 2nd cell of the second row -> 48

</div>
</div>

This works because:

- The ko-ko tsumo points are 1x basic points.
- The oya-ko / ko-oya tsumo points are 2x basic points, which are also the ko-ko tsumo points for one han higher.
- The ko ron points are 4x basic points, which are also the ko-ko tsumo points for two han higher.

Therefore these three can be listed as one sequence, and oya ron (6x basic points) as another sequence.

Having only two sequences per fu makes it easier to memorize than the three or four sequences per fu in the standard table formats, at least for me. Of course I don't expect to do this list-walking forever. Just like with multiplication tables or the NATO phonetic alphabet, I've started out with sequential access but will be able to do random access with enough practice.

Beware that the table ends up containing phantom entries for tsumo which violate mangan saturation. For example, the table makes it seem that "ko, tsumo, 4 han 40 fu" is 26/52 points, but in fact it is clamped to 20/40 mangan. Those two cells exist to make "ko, ron, 2 han 40 fu" (26) and "ko, ron, 3 han 40 fu" (52) work.

</section>

---

<section>
For comparison, here are the two standard formats. The full format that lists every fu and han combination separately:

<table>
<thead>
<tr><th colspan="4">oya</th><th></th><th colspan="4">ko</th></tr>
<tr><th>4 han</th><th>3 han</th><th>2 han</th><th>1 han</th><th>Fu</th><th>1 han</th><th>2 han</th><th>3 han</th><th>4 han</th></tr>
</thead>
<tbody>
<tr><td>77 (26)</td><td>39 (13)</td><td>20 (7)</td><td></td><td>20</td><td></td><td>13 (4/7)</td><td>26 (7/13)</td><td>52 (13/26)</td></tr>
<tr><td>96 (32)</td><td>48 (16)</td><td>24</td><td></td><td>25</td><td></td><td>16</td><td>32 (8/16)</td><td>64 (16/32)</td></tr>
<tr><td>116 (39)</td><td>58 (20)</td><td>29 (10)</td><td>15 (5)</td><td>30</td><td>10 (3/5)</td><td>20 (5/10)</td><td>39 (10/20)</td><td>77 (20/39)</td></tr>
<tr><td></td><td>77 (26)</td><td>39 (13)</td><td>20 (7)</td><td>40</td><td>13 (4/7)</td><td>26 (7/13)</td><td>52 (13/26)</td><td></td></tr>
<tr><td></td><td>96 (32)</td><td>48 (16)</td><td>24 (8)</td><td>50</td><td>16 (4/8)</td><td>32 (8/16)</td><td>64 (16/32)</td><td></td></tr>
<tr><td></td><td>116 (39)</td><td>58 (20)</td><td>29 (10)</td><td>60</td><td>20 (5/10)</td><td>39 (10/20)</td><td>77 (20/39)</td><td></td></tr>
<tr><td></td><td></td><td>68 (23)</td><td>34 (12)</td><td>70</td><td>23 (6/12)</td><td>45 (12/23)</td><td></td><td></td></tr>
<tr><td></td><td></td><td>77 (26)</td><td>39 (13)</td><td>80</td><td>26 (7/13)</td><td>52 (13/26)</td><td></td><td></td></tr>
<tr><td></td><td></td><td>87 (29)</td><td>44 (15)</td><td>90</td><td>29 (8/15)</td><td>58 (15/29)</td><td></td><td></td></tr>
<tr><td></td><td></td><td>96 (32)</td><td>48 (16)</td><td>100</td><td>32 (8/16)</td><td>64 (16/32)</td><td></td><td></td></tr>
<tr><td></td><td></td><td>106 (36)</td><td>53 (18)</td><td>110</td><td>36 (9/18)</td><td>71 (18/36)</td><td></td><td></td></tr>
</tbody>
</table>


... and the compressed format that dedupes point values across han-fu combinations:

<table>
<thead>
<tr><th>1 han</th><th>2 han</th><th>3 han</th><th>4 han</th><th>oya</th><th>ko</th></tr>
</thead>
<tbody>
<tr><td>30</td><td></td><td></td><td></td><td>15 (5)</td><td>10 (3)</td></tr>
<tr><td>40</td><td>20</td><td></td><td></td><td>20 (7)</td><td>13 (4)</td></tr>
<tr><td>50</td><td>25</td><td></td><td></td><td>24 (8)</td><td>16 (4)</td></tr>
<tr><td>60</td><td>30</td><td></td><td></td><td>29 (10)</td><td>20 (5)</td></tr>
<tr><td>70</td><td></td><td></td><td></td><td>34 (12)</td><td>23 (6)</td></tr>
<tr><td>80</td><td>40</td><td>20</td><td></td><td>39 (13)</td><td>26 (7)</td></tr>
<tr><td>90</td><td></td><td></td><td></td><td>44 (15)</td><td>29 (8)</td></tr>
<tr><td>100</td><td>50</td><td>25</td><td></td><td>48 (16)</td><td>32 (8)</td></tr>
<tr><td>110</td><td></td><td></td><td></td><td>53 (18)</td><td>36 (9)</td></tr>
<tr><td></td><td>60</td><td>30</td><td></td><td>58 (20)</td><td>39 (10)</td></tr>
<tr><td></td><td>70</td><td></td><td></td><td>68 (23)</td><td>45 (12)</td></tr>
<tr><td></td><td>80</td><td>40</td><td>20</td><td>77 (26)</td><td>52 (13)</td></tr>
<tr><td></td><td>90</td><td></td><td></td><td>87 (29)</td><td>58 (15)</td></tr>
<tr><td></td><td>100</td><td>50</td><td>25</td><td>96 (32)</td><td>64 (16)</td></tr>
<tr><td></td><td>110</td><td></td><td></td><td>106 (36)</td><td>71 (18)</td></tr>
<tr><td></td><td></td><td>60</td><td>30</td><td>116 (39)</td><td>77 (20)</td></tr>
</tbody>
</table>

</section>
