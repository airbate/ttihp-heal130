`default_nettype none
// HEAL-130 self-healing cortex (v2.1):
//   - 1280-bit edge-triggered DFF scan chain (80-bit staging register,
//     zero-mux 80-bit rotate window = 40 synapses per slice, 16 slices)
//   - 640 4-state ternary synapses (pos/neg) over the 160 hub_feat wires
//   - 8 signed 8-bit saturating counters (time-folded, no popcount trees)
//   - combinational argmax: uo_result = {alert, conf[2:0], class[3:0]}
//   - ALL sequential updates gated by ena (zero transitions when disabled)

// ---- combinational slice mux: 16:1 mux of 10 hubs per evaluation cycle ----
module heal_slice_mux (
    input  wire [159:0] hub_feat,
    input  wire [3:0]   slice_sel,
    output wire [39:0]  feat_sel
);
    wire [15:0] mux_h0 = {hub_feat[10], hub_feat[20], hub_feat[30], hub_feat[40], hub_feat[50], hub_feat[60], hub_feat[70], hub_feat[80], hub_feat[90], hub_feat[100], hub_feat[110], hub_feat[120], hub_feat[130], hub_feat[140], hub_feat[150], hub_feat[0]};
    wire hub_sel_0 = mux_h0[slice_sel];
    wire [15:0] mux_h1 = {hub_feat[11], hub_feat[21], hub_feat[31], hub_feat[41], hub_feat[51], hub_feat[61], hub_feat[71], hub_feat[81], hub_feat[91], hub_feat[101], hub_feat[111], hub_feat[121], hub_feat[131], hub_feat[141], hub_feat[151], hub_feat[1]};
    wire hub_sel_1 = mux_h1[slice_sel];
    wire [15:0] mux_h2 = {hub_feat[12], hub_feat[22], hub_feat[32], hub_feat[42], hub_feat[52], hub_feat[62], hub_feat[72], hub_feat[82], hub_feat[92], hub_feat[102], hub_feat[112], hub_feat[122], hub_feat[132], hub_feat[142], hub_feat[152], hub_feat[2]};
    wire hub_sel_2 = mux_h2[slice_sel];
    wire [15:0] mux_h3 = {hub_feat[13], hub_feat[23], hub_feat[33], hub_feat[43], hub_feat[53], hub_feat[63], hub_feat[73], hub_feat[83], hub_feat[93], hub_feat[103], hub_feat[113], hub_feat[123], hub_feat[133], hub_feat[143], hub_feat[153], hub_feat[3]};
    wire hub_sel_3 = mux_h3[slice_sel];
    wire [15:0] mux_h4 = {hub_feat[14], hub_feat[24], hub_feat[34], hub_feat[44], hub_feat[54], hub_feat[64], hub_feat[74], hub_feat[84], hub_feat[94], hub_feat[104], hub_feat[114], hub_feat[124], hub_feat[134], hub_feat[144], hub_feat[154], hub_feat[4]};
    wire hub_sel_4 = mux_h4[slice_sel];
    wire [15:0] mux_h5 = {hub_feat[15], hub_feat[25], hub_feat[35], hub_feat[45], hub_feat[55], hub_feat[65], hub_feat[75], hub_feat[85], hub_feat[95], hub_feat[105], hub_feat[115], hub_feat[125], hub_feat[135], hub_feat[145], hub_feat[155], hub_feat[5]};
    wire hub_sel_5 = mux_h5[slice_sel];
    wire [15:0] mux_h6 = {hub_feat[16], hub_feat[26], hub_feat[36], hub_feat[46], hub_feat[56], hub_feat[66], hub_feat[76], hub_feat[86], hub_feat[96], hub_feat[106], hub_feat[116], hub_feat[126], hub_feat[136], hub_feat[146], hub_feat[156], hub_feat[6]};
    wire hub_sel_6 = mux_h6[slice_sel];
    wire [15:0] mux_h7 = {hub_feat[17], hub_feat[27], hub_feat[37], hub_feat[47], hub_feat[57], hub_feat[67], hub_feat[77], hub_feat[87], hub_feat[97], hub_feat[107], hub_feat[117], hub_feat[127], hub_feat[137], hub_feat[147], hub_feat[157], hub_feat[7]};
    wire hub_sel_7 = mux_h7[slice_sel];
    wire [15:0] mux_h8 = {hub_feat[18], hub_feat[28], hub_feat[38], hub_feat[48], hub_feat[58], hub_feat[68], hub_feat[78], hub_feat[88], hub_feat[98], hub_feat[108], hub_feat[118], hub_feat[128], hub_feat[138], hub_feat[148], hub_feat[158], hub_feat[8]};
    wire hub_sel_8 = mux_h8[slice_sel];
    wire [15:0] mux_h9 = {hub_feat[19], hub_feat[29], hub_feat[39], hub_feat[49], hub_feat[59], hub_feat[69], hub_feat[79], hub_feat[89], hub_feat[99], hub_feat[109], hub_feat[119], hub_feat[129], hub_feat[139], hub_feat[149], hub_feat[159], hub_feat[9]};
    wire hub_sel_9 = mux_h9[slice_sel];
    assign feat_sel[0] = hub_sel_0;
    assign feat_sel[1] = hub_sel_0;
    assign feat_sel[2] = hub_sel_0;
    assign feat_sel[3] = hub_sel_0;
    assign feat_sel[4] = hub_sel_1;
    assign feat_sel[5] = hub_sel_1;
    assign feat_sel[6] = hub_sel_1;
    assign feat_sel[7] = hub_sel_1;
    assign feat_sel[8] = hub_sel_2;
    assign feat_sel[9] = hub_sel_2;
    assign feat_sel[10] = hub_sel_2;
    assign feat_sel[11] = hub_sel_2;
    assign feat_sel[12] = hub_sel_3;
    assign feat_sel[13] = hub_sel_3;
    assign feat_sel[14] = hub_sel_3;
    assign feat_sel[15] = hub_sel_3;
    assign feat_sel[16] = hub_sel_4;
    assign feat_sel[17] = hub_sel_4;
    assign feat_sel[18] = hub_sel_4;
    assign feat_sel[19] = hub_sel_4;
    assign feat_sel[20] = hub_sel_5;
    assign feat_sel[21] = hub_sel_5;
    assign feat_sel[22] = hub_sel_5;
    assign feat_sel[23] = hub_sel_5;
    assign feat_sel[24] = hub_sel_6;
    assign feat_sel[25] = hub_sel_6;
    assign feat_sel[26] = hub_sel_6;
    assign feat_sel[27] = hub_sel_6;
    assign feat_sel[28] = hub_sel_7;
    assign feat_sel[29] = hub_sel_7;
    assign feat_sel[30] = hub_sel_7;
    assign feat_sel[31] = hub_sel_7;
    assign feat_sel[32] = hub_sel_8;
    assign feat_sel[33] = hub_sel_8;
    assign feat_sel[34] = hub_sel_8;
    assign feat_sel[35] = hub_sel_8;
    assign feat_sel[36] = hub_sel_9;
    assign feat_sel[37] = hub_sel_9;
    assign feat_sel[38] = hub_sel_9;
    assign feat_sel[39] = hub_sel_9;
endmodule

// ---- combinational slice step: 40 ternary votes -> 8 saturating counters ----
module heal_sat_step (
    input  wire [79:0]  cfg_win,
    input  wire [39:0]  feat_sel,
    input  wire [63:0]  cnt_in,
    output wire [63:0]  cnt_out
);
    wire [39:0] pos_v, neg_v;
    assign pos_v[0] = cfg_win[0] & feat_sel[0];
    assign neg_v[0] = cfg_win[1] & ~feat_sel[0];
    assign pos_v[1] = cfg_win[2] & feat_sel[1];
    assign neg_v[1] = cfg_win[3] & ~feat_sel[1];
    assign pos_v[2] = cfg_win[4] & feat_sel[2];
    assign neg_v[2] = cfg_win[5] & ~feat_sel[2];
    assign pos_v[3] = cfg_win[6] & feat_sel[3];
    assign neg_v[3] = cfg_win[7] & ~feat_sel[3];
    assign pos_v[4] = cfg_win[8] & feat_sel[4];
    assign neg_v[4] = cfg_win[9] & ~feat_sel[4];
    assign pos_v[5] = cfg_win[10] & feat_sel[5];
    assign neg_v[5] = cfg_win[11] & ~feat_sel[5];
    assign pos_v[6] = cfg_win[12] & feat_sel[6];
    assign neg_v[6] = cfg_win[13] & ~feat_sel[6];
    assign pos_v[7] = cfg_win[14] & feat_sel[7];
    assign neg_v[7] = cfg_win[15] & ~feat_sel[7];
    assign pos_v[8] = cfg_win[16] & feat_sel[8];
    assign neg_v[8] = cfg_win[17] & ~feat_sel[8];
    assign pos_v[9] = cfg_win[18] & feat_sel[9];
    assign neg_v[9] = cfg_win[19] & ~feat_sel[9];
    assign pos_v[10] = cfg_win[20] & feat_sel[10];
    assign neg_v[10] = cfg_win[21] & ~feat_sel[10];
    assign pos_v[11] = cfg_win[22] & feat_sel[11];
    assign neg_v[11] = cfg_win[23] & ~feat_sel[11];
    assign pos_v[12] = cfg_win[24] & feat_sel[12];
    assign neg_v[12] = cfg_win[25] & ~feat_sel[12];
    assign pos_v[13] = cfg_win[26] & feat_sel[13];
    assign neg_v[13] = cfg_win[27] & ~feat_sel[13];
    assign pos_v[14] = cfg_win[28] & feat_sel[14];
    assign neg_v[14] = cfg_win[29] & ~feat_sel[14];
    assign pos_v[15] = cfg_win[30] & feat_sel[15];
    assign neg_v[15] = cfg_win[31] & ~feat_sel[15];
    assign pos_v[16] = cfg_win[32] & feat_sel[16];
    assign neg_v[16] = cfg_win[33] & ~feat_sel[16];
    assign pos_v[17] = cfg_win[34] & feat_sel[17];
    assign neg_v[17] = cfg_win[35] & ~feat_sel[17];
    assign pos_v[18] = cfg_win[36] & feat_sel[18];
    assign neg_v[18] = cfg_win[37] & ~feat_sel[18];
    assign pos_v[19] = cfg_win[38] & feat_sel[19];
    assign neg_v[19] = cfg_win[39] & ~feat_sel[19];
    assign pos_v[20] = cfg_win[40] & feat_sel[20];
    assign neg_v[20] = cfg_win[41] & ~feat_sel[20];
    assign pos_v[21] = cfg_win[42] & feat_sel[21];
    assign neg_v[21] = cfg_win[43] & ~feat_sel[21];
    assign pos_v[22] = cfg_win[44] & feat_sel[22];
    assign neg_v[22] = cfg_win[45] & ~feat_sel[22];
    assign pos_v[23] = cfg_win[46] & feat_sel[23];
    assign neg_v[23] = cfg_win[47] & ~feat_sel[23];
    assign pos_v[24] = cfg_win[48] & feat_sel[24];
    assign neg_v[24] = cfg_win[49] & ~feat_sel[24];
    assign pos_v[25] = cfg_win[50] & feat_sel[25];
    assign neg_v[25] = cfg_win[51] & ~feat_sel[25];
    assign pos_v[26] = cfg_win[52] & feat_sel[26];
    assign neg_v[26] = cfg_win[53] & ~feat_sel[26];
    assign pos_v[27] = cfg_win[54] & feat_sel[27];
    assign neg_v[27] = cfg_win[55] & ~feat_sel[27];
    assign pos_v[28] = cfg_win[56] & feat_sel[28];
    assign neg_v[28] = cfg_win[57] & ~feat_sel[28];
    assign pos_v[29] = cfg_win[58] & feat_sel[29];
    assign neg_v[29] = cfg_win[59] & ~feat_sel[29];
    assign pos_v[30] = cfg_win[60] & feat_sel[30];
    assign neg_v[30] = cfg_win[61] & ~feat_sel[30];
    assign pos_v[31] = cfg_win[62] & feat_sel[31];
    assign neg_v[31] = cfg_win[63] & ~feat_sel[31];
    assign pos_v[32] = cfg_win[64] & feat_sel[32];
    assign neg_v[32] = cfg_win[65] & ~feat_sel[32];
    assign pos_v[33] = cfg_win[66] & feat_sel[33];
    assign neg_v[33] = cfg_win[67] & ~feat_sel[33];
    assign pos_v[34] = cfg_win[68] & feat_sel[34];
    assign neg_v[34] = cfg_win[69] & ~feat_sel[34];
    assign pos_v[35] = cfg_win[70] & feat_sel[35];
    assign neg_v[35] = cfg_win[71] & ~feat_sel[35];
    assign pos_v[36] = cfg_win[72] & feat_sel[36];
    assign neg_v[36] = cfg_win[73] & ~feat_sel[36];
    assign pos_v[37] = cfg_win[74] & feat_sel[37];
    assign neg_v[37] = cfg_win[75] & ~feat_sel[37];
    assign pos_v[38] = cfg_win[76] & feat_sel[38];
    assign neg_v[38] = cfg_win[77] & ~feat_sel[38];
    assign pos_v[39] = cfg_win[78] & feat_sel[39];
    assign neg_v[39] = cfg_win[79] & ~feat_sel[39];
    wire [2:0] psum_0 = {2'b0, pos_v[0]} + {2'b0, pos_v[8]} + {2'b0, pos_v[16]} + {2'b0, pos_v[24]} + {2'b0, pos_v[32]};
    wire [2:0] nsum_0 = {2'b0, neg_v[0]} + {2'b0, neg_v[8]} + {2'b0, neg_v[16]} + {2'b0, neg_v[24]} + {2'b0, neg_v[32]};
    wire signed [4:0] delta_0 = $signed({2'b0, psum_0}) - $signed({2'b0, nsum_0});
    wire signed [7:0] cnt_in_0 = cnt_in[7:0];
    wire signed [8:0] cnt_ext_0 = {cnt_in_0[7], cnt_in_0};
    wire signed [8:0] delta_ext_0 = {{4{delta_0[4]}}, delta_0};
    wire signed [8:0] sum_0 = cnt_ext_0 + delta_ext_0;
    assign cnt_out[7:0] = (sum_0 > 9'sd127) ? 8'h7F : (sum_0 < -9'sd128) ? 8'h80 : sum_0[7:0];
    wire [2:0] psum_1 = {2'b0, pos_v[1]} + {2'b0, pos_v[9]} + {2'b0, pos_v[17]} + {2'b0, pos_v[25]} + {2'b0, pos_v[33]};
    wire [2:0] nsum_1 = {2'b0, neg_v[1]} + {2'b0, neg_v[9]} + {2'b0, neg_v[17]} + {2'b0, neg_v[25]} + {2'b0, neg_v[33]};
    wire signed [4:0] delta_1 = $signed({2'b0, psum_1}) - $signed({2'b0, nsum_1});
    wire signed [7:0] cnt_in_1 = cnt_in[15:8];
    wire signed [8:0] cnt_ext_1 = {cnt_in_1[7], cnt_in_1};
    wire signed [8:0] delta_ext_1 = {{4{delta_1[4]}}, delta_1};
    wire signed [8:0] sum_1 = cnt_ext_1 + delta_ext_1;
    assign cnt_out[15:8] = (sum_1 > 9'sd127) ? 8'h7F : (sum_1 < -9'sd128) ? 8'h80 : sum_1[7:0];
    wire [2:0] psum_2 = {2'b0, pos_v[2]} + {2'b0, pos_v[10]} + {2'b0, pos_v[18]} + {2'b0, pos_v[26]} + {2'b0, pos_v[34]};
    wire [2:0] nsum_2 = {2'b0, neg_v[2]} + {2'b0, neg_v[10]} + {2'b0, neg_v[18]} + {2'b0, neg_v[26]} + {2'b0, neg_v[34]};
    wire signed [4:0] delta_2 = $signed({2'b0, psum_2}) - $signed({2'b0, nsum_2});
    wire signed [7:0] cnt_in_2 = cnt_in[23:16];
    wire signed [8:0] cnt_ext_2 = {cnt_in_2[7], cnt_in_2};
    wire signed [8:0] delta_ext_2 = {{4{delta_2[4]}}, delta_2};
    wire signed [8:0] sum_2 = cnt_ext_2 + delta_ext_2;
    assign cnt_out[23:16] = (sum_2 > 9'sd127) ? 8'h7F : (sum_2 < -9'sd128) ? 8'h80 : sum_2[7:0];
    wire [2:0] psum_3 = {2'b0, pos_v[3]} + {2'b0, pos_v[11]} + {2'b0, pos_v[19]} + {2'b0, pos_v[27]} + {2'b0, pos_v[35]};
    wire [2:0] nsum_3 = {2'b0, neg_v[3]} + {2'b0, neg_v[11]} + {2'b0, neg_v[19]} + {2'b0, neg_v[27]} + {2'b0, neg_v[35]};
    wire signed [4:0] delta_3 = $signed({2'b0, psum_3}) - $signed({2'b0, nsum_3});
    wire signed [7:0] cnt_in_3 = cnt_in[31:24];
    wire signed [8:0] cnt_ext_3 = {cnt_in_3[7], cnt_in_3};
    wire signed [8:0] delta_ext_3 = {{4{delta_3[4]}}, delta_3};
    wire signed [8:0] sum_3 = cnt_ext_3 + delta_ext_3;
    assign cnt_out[31:24] = (sum_3 > 9'sd127) ? 8'h7F : (sum_3 < -9'sd128) ? 8'h80 : sum_3[7:0];
    wire [2:0] psum_4 = {2'b0, pos_v[4]} + {2'b0, pos_v[12]} + {2'b0, pos_v[20]} + {2'b0, pos_v[28]} + {2'b0, pos_v[36]};
    wire [2:0] nsum_4 = {2'b0, neg_v[4]} + {2'b0, neg_v[12]} + {2'b0, neg_v[20]} + {2'b0, neg_v[28]} + {2'b0, neg_v[36]};
    wire signed [4:0] delta_4 = $signed({2'b0, psum_4}) - $signed({2'b0, nsum_4});
    wire signed [7:0] cnt_in_4 = cnt_in[39:32];
    wire signed [8:0] cnt_ext_4 = {cnt_in_4[7], cnt_in_4};
    wire signed [8:0] delta_ext_4 = {{4{delta_4[4]}}, delta_4};
    wire signed [8:0] sum_4 = cnt_ext_4 + delta_ext_4;
    assign cnt_out[39:32] = (sum_4 > 9'sd127) ? 8'h7F : (sum_4 < -9'sd128) ? 8'h80 : sum_4[7:0];
    wire [2:0] psum_5 = {2'b0, pos_v[5]} + {2'b0, pos_v[13]} + {2'b0, pos_v[21]} + {2'b0, pos_v[29]} + {2'b0, pos_v[37]};
    wire [2:0] nsum_5 = {2'b0, neg_v[5]} + {2'b0, neg_v[13]} + {2'b0, neg_v[21]} + {2'b0, neg_v[29]} + {2'b0, neg_v[37]};
    wire signed [4:0] delta_5 = $signed({2'b0, psum_5}) - $signed({2'b0, nsum_5});
    wire signed [7:0] cnt_in_5 = cnt_in[47:40];
    wire signed [8:0] cnt_ext_5 = {cnt_in_5[7], cnt_in_5};
    wire signed [8:0] delta_ext_5 = {{4{delta_5[4]}}, delta_5};
    wire signed [8:0] sum_5 = cnt_ext_5 + delta_ext_5;
    assign cnt_out[47:40] = (sum_5 > 9'sd127) ? 8'h7F : (sum_5 < -9'sd128) ? 8'h80 : sum_5[7:0];
    wire [2:0] psum_6 = {2'b0, pos_v[6]} + {2'b0, pos_v[14]} + {2'b0, pos_v[22]} + {2'b0, pos_v[30]} + {2'b0, pos_v[38]};
    wire [2:0] nsum_6 = {2'b0, neg_v[6]} + {2'b0, neg_v[14]} + {2'b0, neg_v[22]} + {2'b0, neg_v[30]} + {2'b0, neg_v[38]};
    wire signed [4:0] delta_6 = $signed({2'b0, psum_6}) - $signed({2'b0, nsum_6});
    wire signed [7:0] cnt_in_6 = cnt_in[55:48];
    wire signed [8:0] cnt_ext_6 = {cnt_in_6[7], cnt_in_6};
    wire signed [8:0] delta_ext_6 = {{4{delta_6[4]}}, delta_6};
    wire signed [8:0] sum_6 = cnt_ext_6 + delta_ext_6;
    assign cnt_out[55:48] = (sum_6 > 9'sd127) ? 8'h7F : (sum_6 < -9'sd128) ? 8'h80 : sum_6[7:0];
    wire [2:0] psum_7 = {2'b0, pos_v[7]} + {2'b0, pos_v[15]} + {2'b0, pos_v[23]} + {2'b0, pos_v[31]} + {2'b0, pos_v[39]};
    wire [2:0] nsum_7 = {2'b0, neg_v[7]} + {2'b0, neg_v[15]} + {2'b0, neg_v[23]} + {2'b0, neg_v[31]} + {2'b0, neg_v[39]};
    wire signed [4:0] delta_7 = $signed({2'b0, psum_7}) - $signed({2'b0, nsum_7});
    wire signed [7:0] cnt_in_7 = cnt_in[63:56];
    wire signed [8:0] cnt_ext_7 = {cnt_in_7[7], cnt_in_7};
    wire signed [8:0] delta_ext_7 = {{4{delta_7[4]}}, delta_7};
    wire signed [8:0] sum_7 = cnt_ext_7 + delta_ext_7;
    assign cnt_out[63:56] = (sum_7 > 9'sd127) ? 8'h7F : (sum_7 < -9'sd128) ? 8'h80 : sum_7[7:0];
endmodule

// ---- combinational argmax: uo_result = {alert, conf[2:0], class[3:0]} ----
// 3-stage binary tournament top-2 tree (log2(8) = 3 stages); strict '>'
// preserves the sequential loop's smaller-index-wins-tie bit-exactly.
module heal_argmax (
    input  wire [63:0] cnt_in,
    output wire [7:0]  result
);
    wire signed [7:0] a1_0 = $signed(cnt_in[7:0]);
    wire signed [7:0] b1_0 = $signed(cnt_in[15:8]);
    wire r1_0 = (b1_0 > a1_0);
    wire signed [7:0] m1_0 = r1_0 ? b1_0 : a1_0;
    wire signed [7:0] s1_0 = r1_0 ? a1_0 : b1_0;
    wire [3:0] i1_0 = r1_0 ? 4'd1 : 4'd0;
    wire signed [7:0] a1_1 = $signed(cnt_in[23:16]);
    wire signed [7:0] b1_1 = $signed(cnt_in[31:24]);
    wire r1_1 = (b1_1 > a1_1);
    wire signed [7:0] m1_1 = r1_1 ? b1_1 : a1_1;
    wire signed [7:0] s1_1 = r1_1 ? a1_1 : b1_1;
    wire [3:0] i1_1 = r1_1 ? 4'd3 : 4'd2;
    wire signed [7:0] a1_2 = $signed(cnt_in[39:32]);
    wire signed [7:0] b1_2 = $signed(cnt_in[47:40]);
    wire r1_2 = (b1_2 > a1_2);
    wire signed [7:0] m1_2 = r1_2 ? b1_2 : a1_2;
    wire signed [7:0] s1_2 = r1_2 ? a1_2 : b1_2;
    wire [3:0] i1_2 = r1_2 ? 4'd5 : 4'd4;
    wire signed [7:0] a1_3 = $signed(cnt_in[55:48]);
    wire signed [7:0] b1_3 = $signed(cnt_in[63:56]);
    wire r1_3 = (b1_3 > a1_3);
    wire signed [7:0] m1_3 = r1_3 ? b1_3 : a1_3;
    wire signed [7:0] s1_3 = r1_3 ? a1_3 : b1_3;
    wire [3:0] i1_3 = r1_3 ? 4'd7 : 4'd6;
    wire r2_0 = (m1_1 > m1_0);
    wire signed [7:0] m2_0 = r2_0 ? m1_1 : m1_0;
    wire [3:0] i2_0 = r2_0 ? i1_1 : i1_0;
    wire signed [7:0] ws2_0 = r2_0 ? s1_1 : s1_0;
    wire signed [7:0] lm2_0 = r2_0 ? m1_0 : m1_1;
    wire signed [7:0] s2_0 = (lm2_0 > ws2_0) ? lm2_0 : ws2_0;
    wire r2_1 = (m1_3 > m1_2);
    wire signed [7:0] m2_1 = r2_1 ? m1_3 : m1_2;
    wire [3:0] i2_1 = r2_1 ? i1_3 : i1_2;
    wire signed [7:0] ws2_1 = r2_1 ? s1_3 : s1_2;
    wire signed [7:0] lm2_1 = r2_1 ? m1_2 : m1_3;
    wire signed [7:0] s2_1 = (lm2_1 > ws2_1) ? lm2_1 : ws2_1;
    wire r3 = (m2_1 > m2_0);
    wire signed [7:0] best_v = r3 ? m2_1 : m2_0;
    wire [3:0] best_c = r3 ? i2_1 : i2_0;
    wire signed [7:0] ws3 = r3 ? s2_1 : s2_0;
    wire signed [7:0] lm3 = r3 ? m2_0 : m2_1;
    wire signed [7:0] second_v = (lm3 > ws3) ? lm3 : ws3;
    wire signed [8:0] margin = $signed({best_v[7], best_v}) - $signed({second_v[7], second_v});
    wire [2:0] conf = (margin >= 9'sd7) ? 3'd7 : margin[2:0];
    wire alert = (margin >= 9'sd4);
    assign result = {alert, conf, best_c};
endmodule

module heal_cortex (
    input  wire         clk,
    input  wire         rst_n,
    input  wire         ena,
    input  wire         cfg_shift_in,
    input  wire         cfg_shift_out,
    input  wire         cfg_load,
    input  wire         cfg_rot_cap,
    input  wire         cfg_bit_in,
    input  wire         eval_en,
    input  wire         cnt_clear,
    input  wire [3:0]   slice_sel,
    input  wire [159:0] hub_feat,
    output wire [15:0]  st_lo,          // staging bits [15:0] (trailer load)
    input  wire         st_cap,         // capture trailer bits into staging MSBs
    input  wire [15:0]  st_cap_bits,
    output wire         scan_bit_out,
    output wire [63:0]  counters_next_flat,
    output wire [7:0]   uo_result
);
    reg [1279:0] cfg_sr;
    reg [79:0]  st;
    // 80-bit staging register: serial shift-in/out, parallel capture of the
    // outgoing cfg chunk, or capture of the 16-bit expected-MISR trailer
    wire st_in_bit = cfg_shift_in & cfg_bit_in;
    wire [79:0] st_shift = {st[78:0], st_in_bit};
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) st <= 80'd0;
        else if (ena) begin
            if (cfg_rot_cap) st <= cfg_sr[1279:1200];
            else if (st_cap) st <= {st_cap_bits, 64'd0};
            else if (cfg_shift_in | cfg_shift_out) st <= st_shift;
        end
    end
    assign scan_bit_out = st[79];
    assign st_lo = st[15:0];
    // config chain: only the 80 injected bits need a mux; the other 1200 are wiring
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) cfg_sr <= 1280'd0;
        else if (ena) begin
            if (cfg_load) cfg_sr <= {cfg_sr[1199:0], st};
            else if (eval_en | cfg_rot_cap) cfg_sr <= {cfg_sr[1199:0], cfg_sr[1279:1200]};
        end
    end
    wire [39:0] feat_sel;
    heal_slice_mux u_mux (.hub_feat(hub_feat), .slice_sel(slice_sel), .feat_sel(feat_sel));
    reg [7:0] cnt [0:7];
    wire [63:0] cnt_flat;
    assign cnt_flat = {cnt[7], cnt[6], cnt[5], cnt[4], cnt[3], cnt[2], cnt[1], cnt[0]};
    heal_sat_step u_step (.cfg_win(cfg_sr[79:0]), .feat_sel(feat_sel),
                          .cnt_in(cnt_flat), .cnt_out(counters_next_flat));
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cnt[0] <= 8'h00;
            cnt[1] <= 8'h00;
            cnt[2] <= 8'h00;
            cnt[3] <= 8'h00;
            cnt[4] <= 8'h00;
            cnt[5] <= 8'h00;
            cnt[6] <= 8'h00;
            cnt[7] <= 8'h00;
        end else if (ena) begin
            if (cnt_clear) begin
                cnt[0] <= 8'h00;
                cnt[1] <= 8'h00;
                cnt[2] <= 8'h00;
                cnt[3] <= 8'h00;
                cnt[4] <= 8'h00;
                cnt[5] <= 8'h00;
                cnt[6] <= 8'h00;
                cnt[7] <= 8'h00;
            end else if (eval_en) begin
                cnt[0] <= counters_next_flat[7:0];
                cnt[1] <= counters_next_flat[15:8];
                cnt[2] <= counters_next_flat[23:16];
                cnt[3] <= counters_next_flat[31:24];
                cnt[4] <= counters_next_flat[39:32];
                cnt[5] <= counters_next_flat[47:40];
                cnt[6] <= counters_next_flat[55:48];
                cnt[7] <= counters_next_flat[63:56];
            end
        end
    end
    heal_argmax u_argmax (.cnt_in(cnt_flat), .result(uo_result));
endmodule
`default_nettype wire
